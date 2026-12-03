-- Hoàn tác 465: bỏ gia_han_theo_phat_sinh và hai cột đánh dấu gia hạn của phát sinh. Hạn đã gia hạn giữ nguyên (nhật ký thẻ còn).
begin;

drop function public.gia_han_theo_phat_sinh(uuid, text, uuid[]);
alter table public.ban_ghi_phat_sinh drop column gia_han_ben, drop column gia_han_luc;

commit;
