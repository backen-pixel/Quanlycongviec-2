-- DOI-AI
-- 602 (T-454 PR-3, hậu kiểm PR #29 mục C "258-gia-von"): giá vốn hàng hoá là tiền nhạy cảm. 258:9 thêm cột hang_hoa.gia_von, nhưng 065:63
--   cấp đọc CẢ BẢNG cho authenticated và policy 065:62 (thay_hang_hoa) cho mọi thành viên công ty đọc → thợ, thủ kho, nhân viên không có quyền
--   xem tiền select thẳng được giá vốn (PostgREST hoặc GET /api/hang-hoa, /csv).
--   Sửa: bỏ quyền cả bảng (revoke all: trên Supabase anon / authenticated còn được cấp mặc định), cấp đọc TỪNG CỘT trừ gia_von (mẫu Móng 579);
--   giá vốn chỉ đọc qua cửa gia_von_hang_hoa: crm.xem_nhay_cam, thu_mua.xem hoặc hang_hoa.quan_ly ở công ty (co_quyen, kể cả quản trị HST);
--   không đủ quyền / sai cặp HST–công ty → null. Có trả giá vốn thì ghi MỘT dòng nhật ký XEM.
--   Không đổi hàm nào có sẵn: các hàm SECURITY DEFINER đọc hang_hoa (luu_dong_ban_ghi 563, tao_chung_tu 598, chi_tiet_chung_tu 599…) chạy như cũ.
--   LƯU Ý cho migration sau: thêm cột vào hang_hoa thì phải grant select(<cột>) cho authenticated, nếu không cột đó không đọc được (đóng).
begin;

revoke all on public.hang_hoa from anon, authenticated;
do $$
declare v_cot text;
begin
  select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into v_cot
  from pg_attribute a
  where a.attrelid = 'public.hang_hoa'::regclass and a.attnum > 0 and not a.attisdropped and a.attname <> 'gia_von';
  execute 'grant select (' || v_cot || ') on public.hang_hoa to authenticated';
end $$;

-- Giá vốn hàng hoá trong phạm vi (p_hst, p_cong_ty): hàng chung của HST + hàng riêng của công ty. Trả {id hàng: giá vốn} (chỉ hàng có giá vốn),
-- '{}' khi chưa hàng nào có giá vốn, null khi không có quyền.
create function public.gia_von_hang_hoa(p_hst uuid, p_cong_ty uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb;
begin
  if p_hst is null or p_cong_ty is null
     or not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id = p_hst)
     or not (public.co_quyen(p_cong_ty, 'crm.xem_nhay_cam') or public.co_quyen(p_cong_ty, 'thu_mua.xem')
             or public.co_quyen(p_cong_ty, 'hang_hoa.quan_ly')) then
    return null;
  end if;
  select coalesce(jsonb_object_agg(h.id, h.gia_von), '{}'::jsonb) into v from public.hang_hoa h
  where h.he_sinh_thai_id = p_hst and (h.cong_ty_id is null or h.cong_ty_id = p_cong_ty) and h.gia_von is not null;
  if v <> '{}'::jsonb then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'hang_hoa', 'gia_von', 'XEM', p_cong_ty, p_hst);
  end if;
  return v;
end $$;
revoke all on function public.gia_von_hang_hoa(uuid, uuid) from public, anon;
grant execute on function public.gia_von_hang_hoa(uuid, uuid) to authenticated;

insert into public.schema_migrations (ten) values ('602_gia_von_hang_hoa_theo_quyen');
commit;
