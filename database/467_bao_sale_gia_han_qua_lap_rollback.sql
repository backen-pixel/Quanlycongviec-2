-- Hoàn tác 467: bỏ trigger báo Sale khi xưởng gia hạn thẻ Sản xuất qua ngày lắp. Tin đã gửi giữ nguyên.
begin;

drop trigger bao_sale_gia_han_qua_lap on public.ban_ghi;
drop function public.bao_sale_gia_han_qua_lap();

commit;
