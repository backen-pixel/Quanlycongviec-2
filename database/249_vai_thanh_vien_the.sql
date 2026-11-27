-- 249: VAI THÀNH VIÊN TRÊN THẺ (QLCV1 tab Thành viên: Chịu trách nhiệm / Tham gia / Giám sát / Xem)
--   ban_ghi_nguoi.vai thêm 'chiu_trach_nhiem', 'giam_sat'; 'theo_doi' (người tạo tự theo dõi) hiện là "Xem". Phân quyền không đổi:
--   pham_vi 'tham_gia' vẫn xét có dòng ban_ghi_nguoi (mọi vai) — vai chỉ là nhãn + ai được @Tất cả + ai được báo.
--   giu_vai_thanh_vien: các hàm giao việc upsert vai = 'tham_gia' (061/180/215/240/241/242) — không hạ người đang Chịu trách nhiệm /
--     Giám sát xuống Tham gia; chỉ luu_thanh_vien_the (đặt app.dat_vai_the) đổi vai tự do.
--   luu_thanh_vien_the(thẻ, thêm [{nhan_vien_id, vai}], bỏ [id]): quyền sửa thẻ; người thêm phải đang làm ở công ty của thẻ (như dat_nguoi_ban_ghi);
--     người mới được báo; ghi nhật ký. binh_luan_ban_ghi: @Tất cả gồm phụ trách + Chịu trách nhiệm + Tham gia + Giám sát (không gồm Xem).
begin;

alter table public.ban_ghi_nguoi drop constraint if exists ban_ghi_nguoi_vai_check;
alter table public.ban_ghi_nguoi add constraint ban_ghi_nguoi_vai_check check (vai in ('chiu_trach_nhiem', 'tham_gia', 'giam_sat', 'theo_doi'));

create function public.giu_vai_thanh_vien() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.vai = 'tham_gia' and old.vai in ('chiu_trach_nhiem', 'giam_sat') and coalesce(current_setting('app.dat_vai_the', true), '') <> '1' then
    new.vai := old.vai;
  end if;
  return new;
end $$;
create trigger giu_vai_thanh_vien before update of vai on public.ban_ghi_nguoi for each row execute function public.giu_vai_thanh_vien();

create function public.luu_thanh_vien_the(p_id uuid, p_them jsonb, p_bo uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_toi uuid := public.toi(); v_ten text; x record; v_moi int := 0;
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
  if exists (select 1 from jsonb_array_elements(p_them) e where not exists (
      select 1 from public.thanh_vien t where t.nhan_vien_id = (e ->> 'nhan_vien_id')::uuid and t.cong_ty_id = b.cong_ty_id
        and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))) then
    raise exception 'Có người không thuộc công ty này';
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
end $$;

revoke execute on function public.giu_vai_thanh_vien() from public, anon, authenticated;
revoke execute on function public.luu_thanh_vien_the(uuid, jsonb, uuid[]) from public, anon;
grant execute on function public.luu_thanh_vien_the(uuid, jsonb, uuid[]) to authenticated;

-- @Tất cả: thêm Chịu trách nhiệm + Giám sát (thân hàm như đang chạy, chỉ đổi điều kiện vai)
CREATE OR REPLACE FUNCTION public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text, p_nhac uuid[] DEFAULT '{}'::uuid[], p_loai text DEFAULT 'ghi_chu'::text, p_ket_qua text DEFAULT NULL::text, p_tep uuid[] DEFAULT '{}'::uuid[], p_tat_ca boolean DEFAULT false, p_tra_loi uuid DEFAULT NULL::uuid, p_rieng boolean DEFAULT false)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_id uuid; v_nhac uuid[]; v_nv uuid; b public.ban_ghi; v_loai text := coalesce(p_loai, 'ghi_chu'); v_tep uuid[];
        g public.ban_ghi_binh_luan; v_rieng boolean := coalesce(p_rieng, false);
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  if v_loai not in ('ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia') then raise exception 'Loại hoạt động không hợp lệ'; end if;
  select * into b from public.ban_ghi where id = p_id;
  -- 243: trả lời một cấp, cùng thẻ, bình luận gốc mình xem được; trả lời theo cờ riêng tư của bình luận gốc
  if p_tra_loi is not null then
    select * into g from public.ban_ghi_binh_luan where id = p_tra_loi;
    if not found or g.ban_ghi_id <> p_id or not public.nv_xem_binh_luan(public.toi(), g.id) then
      raise exception 'Không tìm thấy bình luận để trả lời' using errcode = '22023';
    end if;
    if g.tra_loi_id is not null then raise exception 'Chỉ trả lời được bình luận gốc (một cấp)' using errcode = '22023'; end if;
    v_rieng := g.rieng;
  end if;
  select coalesce(array_agg(x), '{}') into v_nhac from (
    select x from (
      select distinct x from unnest(coalesce(p_nhac, '{}')) x
      where x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id) limit 20) s
    union
    select x from (select b.phu_trach_id union all select n.nhan_vien_id from public.ban_ghi_nguoi n where n.ban_ghi_id = p_id and n.vai in ('chiu_trach_nhiem', 'tham_gia', 'giam_sat')) a(x)
    where coalesce(p_tat_ca, false) and x is distinct from public.toi() and public.nv_xem_ban_ghi(x, p_id)) u;
  select coalesce(array_agg(t.id), '{}') into v_tep from (
    select id from public.ban_ghi_tep where ban_ghi_id = p_id and id = any(coalesce(p_tep, '{}')) order by tao_luc, id limit 10) t;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung, nhac_ten, loai, ket_qua, tep, tra_loi_id, rieng)
  values (p_id, public.toi(), trim(p_noi_dung), v_nhac, v_loai,
    case when v_loai <> 'ghi_chu' then nullif(trim(left(p_ket_qua, 500)), '') end, v_tep, p_tra_loi, v_rieng) returning id into v_id;
  if cardinality(v_nhac) > 0 then
    foreach v_nv in array v_nhac loop
      perform public.gui_thong_bao(b.he_sinh_thai_id, v_nv,
        (select ho_ten from public.nhan_vien where id = public.toi()) || ' nhắc bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
    end loop;
  end if;
  -- 243: báo người viết bình luận gốc (không phải mình, chưa được nhắc ở trên, còn xem được thẻ)
  if p_tra_loi is not null and g.nguoi_id is distinct from public.toi() and not (g.nguoi_id = any(v_nhac)) and public.nv_xem_ban_ghi(g.nguoi_id, p_id) then
    perform public.gui_thong_bao(b.he_sinh_thai_id, g.nguoi_id,
      (select ho_ten from public.nhan_vien where id = public.toi()) || ' trả lời bình luận của bạn trong ' || public.nhan_ban_ghi(b) || ': ' || left(trim(p_noi_dung), 200), b.id);
  end if;
  return v_id;
end $function$;

commit;
