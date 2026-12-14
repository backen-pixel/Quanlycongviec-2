-- Hoàn tác 575: bỏ trigger điền người làm khi thẻ có phụ trách. Việc đã được điền (kể cả phần bù) giữ nguyên.
begin;
drop trigger if exists giao_viec_khi_co_phu_trach on public.ban_ghi;
drop function if exists public.giao_viec_khi_co_phu_trach();
commit;
