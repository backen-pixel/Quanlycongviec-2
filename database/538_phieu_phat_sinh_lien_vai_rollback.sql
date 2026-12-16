-- Hoàn tác 538: bỏ ô phiếu phát sinh (trigger, hàm, cột, bảng cấu hình). Việc đã tạo làm ô ở lại thành việc phát sinh thường
--   (mất nối phiếu, vai, đã xem, lý do đóng). Đơn SX mất nối phiếu. Kiểu hạn theo loại mất.
begin;
drop trigger ps_tao_o on public.ban_ghi_phat_sinh;
drop trigger ps_dong_o on public.ban_ghi_phat_sinh;
drop trigger ps_xoa_o on public.ban_ghi_phat_sinh;
drop trigger ps_hoa_don on public.chung_tu;
drop trigger ps_the_doi on public.ban_ghi;
drop trigger ps_bao_khach on public.ban_ghi_binh_luan;
drop function public.ps_sau_them(), public.ps_sau_sua(), public.ps_truoc_xoa(), public.ps_hoa_don_doi(), public.ps_the_doi(), public.ps_bao_khach(),
  public.them_o_phat_sinh(uuid, text), public.dong_o_phat_sinh(uuid, text), public.xem_o_phat_sinh(uuid), public.noi_don_phat_sinh(uuid, uuid),
  public.o_phat_sinh_the(uuid), public.phat_sinh_dang_mo(uuid), public.nhac_phat_sinh(), public.ps_o_json(public.ban_ghi_viec),
  public.ps_xem_duoc_o(public.ban_ghi_viec), public.tao_o_phat_sinh(uuid, text), public.dong_o_phieu(uuid, text, text, boolean),
  public.ps_the_dich(public.ban_ghi_phat_sinh, text), public.cong_ngay_lam(uuid, date, int), public.dat_cau_hinh_phat_sinh(uuid, jsonb),
  public.ps_cau_hinh(uuid);
drop table public.phat_sinh_cau_hinh;
alter table public.module_phat_sinh_loai drop constraint module_phat_sinh_loai_gio_chot_check, drop column gio_chot, drop column kieu_han;
alter table public.ban_ghi_phat_sinh drop constraint ban_ghi_phat_sinh_ps_loi_check, drop column ps_khoi_loi, drop column ps_nguon;
alter table public.ban_ghi drop column phat_sinh_id;
drop index public.ban_ghi_viec_phat_sinh_idx;
alter table public.ban_ghi_viec drop constraint ban_ghi_viec_ps_vai_nguon_check, drop column dong_ly_do, drop column da_bao_ql_xem,
  drop column da_nhac_xem, drop column xem_luc, drop column ps_vai, drop column phat_sinh_id;
delete from public.schema_migrations where ten = '538_phieu_phat_sinh_lien_vai';
commit;
