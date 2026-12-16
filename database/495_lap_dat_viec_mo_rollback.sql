-- Hoàn tác 495: bỏ chặn mềm nghiệm thu, sự cố → đơn làm lại, giao không thành, hạn nhận hàng. Đơn làm lại đã tạo (thẻ SX) giữ nguyên;
-- mất nối sự cố → đơn và lịch sử các lần giao không thành.
begin;

drop trigger if exists chan_nghiem_thu_mo on public.ban_ghi;
drop trigger if exists su_co_xet_han_nhan on public.ban_ghi_phat_sinh;
drop function if exists public.giao_khong_thanh(uuid, text, text, date);
drop function if exists public.tao_don_lam_lai(uuid, text);
drop function if exists public.su_co_cho_xuong(uuid);
drop function if exists public.tinh_hinh_lap(uuid);
drop function if exists public.nghiem_thu_co_ly_do(uuid, uuid, text);
drop function if exists public.su_co_xet_han_nhan();
drop function if exists public.chan_nghiem_thu_mo();
drop function if exists public.viec_mo_lap_chu(jsonb);
drop function if exists public.viec_mo_lap(uuid);
drop function if exists public.the_sx_cua_ld(uuid);
drop table if exists public.giao_khong_thanh;
alter table public.ban_ghi_phat_sinh drop column if exists sau_han_nhan, drop column if exists don_lam_lai_id;

delete from public.schema_migrations where ten = '495_lap_dat_viec_mo';

commit;
