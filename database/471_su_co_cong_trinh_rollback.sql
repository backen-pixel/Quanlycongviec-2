-- Hoàn tác 471: bỏ trigger, hàm sự cố và cột mới của ban_ghi_phat_sinh. Sự cố đã ghi ở lại thành phát sinh thường
--   (mất mức, lúc đóng, cách xử lý; xoá lại được như trước 471). Thông báo đã gửi giữ nguyên.
begin;
drop trigger su_co_truoc_them on public.ban_ghi_phat_sinh;
drop trigger su_co_khong_xoa on public.ban_ghi_phat_sinh;
drop function public.su_co_truoc_them();
drop function public.su_co_khong_xoa();
drop function public.bao_su_co(uuid, jsonb);
drop function public.dong_su_co(uuid, text);
drop function public.trang_thai_su_co(uuid);
drop function public.bao_tin_su_co(public.ban_ghi, text, text);
alter table public.ban_ghi_phat_sinh
  drop constraint ban_ghi_phat_sinh_dong_check,
  drop column su_co, drop column dong_luc, drop column dong_boi, drop column cach_xu_ly;
commit;
