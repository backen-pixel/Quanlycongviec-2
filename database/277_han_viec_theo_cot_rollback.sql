-- Hoàn tác 277: bỏ hạn việc theo công đoạn (hạn đã ghi vào việc giữ nguyên).
begin;
drop trigger doi_han_viec_theo_lap on public.ban_ghi;
drop trigger viec_theo_han_cot on public.ban_ghi_viec;
drop function public.doi_han_viec_theo_lap();
drop function public.viec_theo_han_cot();
drop function public.han_cot_viec(uuid, text);
commit;
