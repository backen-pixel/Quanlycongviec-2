-- 540: THẺ SẢN XUẤT / LẮP ĐẶT ĐỔI CÔNG TY THÌ XOÁ GIÁ CỦA CÔNG TY CŨ ([pkmax-bit 07/12], vòng 6 tình huống L5, docs/nghien-cuu/thu-vai/vong-6/doi-lap.md).
--   Lỗi: đổi đơn vị lắp (402 doi_don_vi_lap), đổi xưởng (522 doi_ban_giao_sx) hay chuyển công ty (244 chuyen_cong_ty_the) giữ nguyên
--   ban_ghi_nhay_cam.gia_tri — giá nội bộ đã thoả với công ty cũ — nên công ty mới thấy giá của đơn vị cũ.
--   Sửa: trigger sau khi cong_ty_id của thẻ san_xuat / ldvc đổi → xoá dòng giá của thẻ (giữ nguyên app.ly_do của hàm gọi để nhật ký ghi đúng lý do đổi).
--   Thẻ CRM (deal) chuyển công ty giữ giá: đó là giá bán cho khách, đi theo deal.
--   SIẾT, không mở thêm gì cho ai. Không sửa doi_don_vi_lap, doi_ban_giao_sx, chuyen_cong_ty_the, 5 hàm chung, gop_doi_tac.
--   Hoàn tác: 540_doi_cong_ty_xoa_gia_rollback.sql.
begin;

create function public.doi_cong_ty_xoa_gia() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select ma from public.module where id = new.module_id) in ('san_xuat', 'ldvc') then
    delete from public.ban_ghi_nhay_cam where ban_ghi_id = new.id;
  end if;
  return null;
end $$;
revoke execute on function public.doi_cong_ty_xoa_gia() from public, anon, authenticated;

create trigger doi_cong_ty_xoa_gia after update of cong_ty_id on public.ban_ghi
  for each row when (new.cong_ty_id is distinct from old.cong_ty_id) execute function public.doi_cong_ty_xoa_gia();

insert into public.schema_migrations (ten) values ('540_doi_cong_ty_xoa_gia');
commit;
