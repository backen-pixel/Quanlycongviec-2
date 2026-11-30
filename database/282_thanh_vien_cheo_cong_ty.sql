-- 282: THÀNH VIÊN CHÉO CÔNG TY TRÊN THẺ CRM / SẢN XUẤT (NỚI quyền xem dữ liệu khách — có test chéo công ty).
--   · luu_thanh_vien_the: quản trị hệ sinh thái thêm được người của công ty khác (cùng HST) vào thẻ CRM / Sản xuất;
--     quản trị / nhân viên công ty vẫn chỉ thêm người trong công ty của thẻ. Đổi vai người đã là thành viên: ai sửa được thẻ cũng đổi được.
--   · pham_vi_ban_ghi: người ngoài công ty được thêm vào thẻ có quyền theo vai — Xem / Giám sát: crm|san_xuat.xem;
--     Tham gia / Chịu trách nhiệm: thêm .sua. Chỉ đúng thẻ đó, không xem tiền (xem_tien), không xoá / chốt / bàn giao;
--     mất quyền khi bị bỏ khỏi thẻ hoặc nghỉ hết ở HST. Người trong công ty không đổi (vẫn theo vai trò + phạm vi).
--   Hoàn tác: 282_thanh_vien_cheo_cong_ty_rollback.sql (người ngoài đã thêm vẫn nằm trong ban_ghi_nguoi nhưng hết xem được).
begin;

CREATE OR REPLACE FUNCTION public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  -- 244: thẻ đã xoá (da_xoa_luc) ngoài phạm vi của MỌI người, kể cả quản trị: ẩn khỏi danh sách, tìm, báo cáo, Kanban, khối con.
  --      Quản trị xem qua the_da_xoa, khôi phục qua khoi_phuc_the. p_ban_ghi null (thẻ đang tạo) không bị ảnh hưởng.
  select not exists (select 1 from public.ban_ghi x where x.id = p_ban_ghi and x.da_xoa_luc is not null) and (exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_phu_trach = toi.nhan_vien_id or case h.pv
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
                           or exists (select 1 from public.thanh_vien d
                                      where d.nhan_vien_id = p_phu_trach and d.cong_ty_id = p_cong_ty and d.quan_ly_id = toi.nhan_vien_id
                                        and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
        else false end)
  )
  -- 282: người công ty khác được quản trị HST thêm vào thẻ CRM / Sản xuất — quyền theo vai trên thẻ:
  --      Xem / Giám sát → xem; Tham gia / Chịu trách nhiệm → xem + sửa. Chỉ thẻ đó; còn làm trong HST; không áp cho người trong công ty.
  or (p_quyen ~ '^(crm|san_xuat)\.(xem|sua)$' and exists (
    select 1 from public.ban_ghi_nguoi n
    join public.ban_ghi x on x.id = n.ban_ghi_id and x.cong_ty_id = p_cong_ty
    join public.module m on m.id = x.module_id
    where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = public.toi()
      and (p_quyen = m.ma || '.xem' or (p_quyen = m.ma || '.sua' and n.vai in ('tham_gia', 'chiu_trach_nhiem')))
      and not exists (select 1 from public.thanh_vien t where t.nhan_vien_id = n.nhan_vien_id and t.cong_ty_id = p_cong_ty and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
      and exists (select 1 from public.thanh_vien t join public.cong_ty c on c.id = t.cong_ty_id
                  where t.nhan_vien_id = n.nhan_vien_id and c.he_sinh_thai_id = x.he_sinh_thai_id and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))))
  )
$function$;

CREATE OR REPLACE FUNCTION public.luu_thanh_vien_the(p_id uuid, p_them jsonb, p_bo uuid[])
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_ten text; x record; v_moi int := 0; v_cheo boolean;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa thẻ này' using errcode = '42501'; end if;
  if p_them is null or jsonb_typeof(p_them) <> 'array' or jsonb_array_length(p_them) > 50 then raise exception 'Danh sách thành viên không hợp lệ (tối đa 50 người một lần)'; end if;
  if exists (select 1 from jsonb_array_elements(p_them) e where jsonb_typeof(e -> 'nhan_vien_id') <> 'string'
               or coalesce(e ->> 'vai', '') not in ('chiu_trach_nhiem', 'tham_gia', 'giam_sat', 'theo_doi')) then
    raise exception 'Vai thành viên không hợp lệ';
  end if;
  begin
    perform (e ->> 'nhan_vien_id')::uuid from jsonb_array_elements(p_them) e;
  exception when invalid_text_representation then raise exception 'Mã nhân viên không hợp lệ';
  end;
  -- 282: quản trị HST thêm được người công ty khác (cùng HST) vào thẻ CRM / Sản xuất; quản trị / nhân viên công ty chỉ người trong công ty.
  --      Người đã là thành viên thì ai có quyền sửa thẻ cũng đổi vai được.
  v_cheo := b.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    and exists (select 1 from public.module m where m.id = b.module_id and m.ma in ('crm', 'san_xuat'));
  if exists (select 1 from jsonb_array_elements(p_them) e where not exists (
      select 1 from public.thanh_vien t join public.cong_ty c on c.id = t.cong_ty_id
      where t.nhan_vien_id = (e ->> 'nhan_vien_id')::uuid and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date)
        and (t.cong_ty_id = b.cong_ty_id or (v_cheo and c.he_sinh_thai_id = b.he_sinh_thai_id)))
    and not exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.nhan_vien_id = (e ->> 'nhan_vien_id')::uuid)) then
    raise exception '%', case when v_cheo then 'Có người không thuộc hệ sinh thái này'
      else 'Có người không thuộc công ty này — chỉ quản trị hệ sinh thái thêm được người công ty khác (thẻ CRM / Sản xuất)' end;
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
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (p_id, x.nv, x.vai)
    on conflict (ban_ghi_id, nhan_vien_id) do update set vai = excluded.vai;
  end loop;
  perform set_config('app.dat_vai_the', '', true);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE',
          jsonb_build_object('them', jsonb_array_length(p_them), 'moi', v_moi, 'bo', coalesce(cardinality(p_bo), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $function$;

commit;
