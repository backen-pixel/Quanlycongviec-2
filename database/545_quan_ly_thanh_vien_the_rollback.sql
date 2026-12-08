-- Hoàn tác 545: trả luu_thanh_vien_the, dat_nguoi_ban_ghi về thân 282 (ai sửa được thẻ thì quản lý thành viên), bỏ quan_ly_thanh_vien_the.
begin;

CREATE OR REPLACE FUNCTION public.luu_thanh_vien_the(p_id uuid, p_them jsonb, p_bo uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_ten text; x record; v_moi int := 0; v_cheo boolean;
begin
  select * into b from public.ban_ghi where id = p_id;
  -- 282: thành viên chéo (người ngoài công ty) không quản lý thành viên, kể cả khi vai của họ cho sửa thẻ
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') or public.vai_thanh_vien_cheo(p_id, v_toi) is not null then
    raise exception 'Không có quyền sửa thẻ này' using errcode = '42501';
  end if;
  if p_them is null or jsonb_typeof(p_them) <> 'array' or jsonb_array_length(p_them) > 50 then raise exception 'Danh sách thành viên không hợp lệ (tối đa 50 người một lần)'; end if;
  if exists (select 1 from jsonb_array_elements(p_them) e where jsonb_typeof(e -> 'nhan_vien_id') <> 'string'
               or coalesce(e ->> 'vai', '') not in ('chiu_trach_nhiem', 'tham_gia', 'giam_sat', 'theo_doi')) then
    raise exception 'Vai thành viên không hợp lệ';
  end if;
  begin
    perform (e ->> 'nhan_vien_id')::uuid from jsonb_array_elements(p_them) e;
  exception when invalid_text_representation then raise exception 'Mã nhân viên không hợp lệ';
  end;
  -- 282: quản trị HST thêm được người công ty khác (cùng HST) vào thẻ CRM / Sản xuất → dòng cheo; người khác chỉ thêm người trong công ty.
  --      Dòng cheo đã có: chỉ quản trị HST đổi vai (nâng Xem → Tham gia là cấp quyền sửa). Dòng cũ không cheo của người đã rời công ty:
  --      đổi vai được vì không còn cho quyền gì.
  v_cheo := b.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    and exists (select 1 from public.module m where m.id = b.module_id and m.ma in ('crm', 'san_xuat'));
  if exists (select 1 from jsonb_array_elements(p_them) e cross join lateral (select (e ->> 'nhan_vien_id')::uuid as nv) k
      where not exists (select 1 from public.thanh_vien t where t.nhan_vien_id = k.nv and t.cong_ty_id = b.cong_ty_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
        and not (v_cheo and exists (select 1 from public.thanh_vien t join public.cong_ty c on c.id = t.cong_ty_id
                                    where t.nhan_vien_id = k.nv and c.he_sinh_thai_id = b.he_sinh_thai_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)))
        and not exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.nhan_vien_id = k.nv and not n.cheo)) then
    raise exception '%', case when v_cheo then 'Có người không thuộc hệ sinh thái này'
      else 'Có người không thuộc công ty này — chỉ quản trị hệ sinh thái thêm / đổi vai được người công ty khác (thẻ CRM / Sản xuất)' end;
  end if;
  perform set_config('app.dat_vai_the', '1', true);
  delete from public.ban_ghi_nguoi where ban_ghi_id = p_id and nhan_vien_id = any (coalesce(p_bo, '{}'));
  select ho_ten into v_ten from public.nhan_vien where id = v_toi;
  for x in select distinct on ((e ->> 'nhan_vien_id')::uuid) (e ->> 'nhan_vien_id')::uuid as nv, e ->> 'vai' as vai
           from jsonb_array_elements(p_them) e loop
    if not exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.nhan_vien_id = x.nv) and x.nv is distinct from v_toi then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x.nv, coalesce(v_ten, 'Có người') || ' thêm bạn vào ' || public.nhan_ban_ghi(b) || ' — vai '
        || case x.vai when 'chiu_trach_nhiem' then 'Chịu trách nhiệm' when 'giam_sat' then 'Giám sát' when 'theo_doi' then 'Xem' else 'Tham gia' end, b.id);
      v_moi := v_moi + 1;
    end if;
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai, cheo) values (p_id, x.nv, x.vai,
      v_cheo and not exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nv and t.cong_ty_id = b.cong_ty_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)))
    on conflict (ban_ghi_id, nhan_vien_id) do update set vai = excluded.vai, cheo = excluded.cheo;
  end loop;
  perform set_config('app.dat_vai_the', '', true);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE',
          jsonb_build_object('them', jsonb_array_length(p_them), 'moi', v_moi, 'bo', coalesce(cardinality(p_bo), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $function$;

CREATE OR REPLACE FUNCTION public.dat_nguoi_ban_ghi(p_id uuid, p_nguoi uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') or public.vai_thanh_vien_cheo(p_id, public.toi()) is not null then   -- 282: thành viên chéo không đổi danh sách người
    raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501';
  end if;
  if exists (select 1 from unnest(coalesce(p_nguoi, '{}')) x where not exists (
      select 1 from public.thanh_vien where nhan_vien_id = x and cong_ty_id = b.cong_ty_id
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date))) then
    raise exception 'Có người không thuộc công ty này';
  end if;
  delete from public.ban_ghi_nguoi where ban_ghi_id = p_id and vai = 'tham_gia' and nhan_vien_id <> all (coalesce(p_nguoi, '{}'));
  insert into public.ban_ghi_nguoi select p_id, x, 'tham_gia' from unnest(coalesce(p_nguoi, '{}')) x
  on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE', jsonb_build_object('so_nguoi', coalesce(array_length(p_nguoi, 1), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $function$;

drop function if exists public.quan_ly_thanh_vien_the(uuid);
commit;
