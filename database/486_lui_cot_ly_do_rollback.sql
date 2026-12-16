-- Hoàn tác 486: bỏ trigger bắt lý do lùi cột / mở lại thẻ. Thông báo đã gửi giữ nguyên.
begin;

drop trigger if exists bat_ly_do_lui_cot on public.ban_ghi;
drop function if exists public.bat_ly_do_lui_cot();

delete from public.schema_migrations where ten = '486_lui_cot_ly_do';

commit;
