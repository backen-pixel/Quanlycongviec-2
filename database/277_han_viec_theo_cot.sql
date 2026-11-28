-- 277: HẠN VIỆC THEO CÔNG ĐOẠN (theo QLCV1 ganHanNhiemVuTheoCongDoan) — thẻ Sản xuất / Lắp đặt có ngày lắp.
--   Hạn cột = ngày lắp − số ngày trước lắp của cột (Cài đặt → Hạn xử lý); việc thuộc cột qua ma_chuan.
--   · Việc bắt đầu chạy (sinh ra không chờ giai đoạn, hết chờ giai đoạn, tới lượt trong bộ tuần tự) mà hạn sau hạn cột → kéo về hạn cột.
--     Hạn sớm hơn (mẫu việc cho hạn ngắn) giữ nguyên. Việc đang chờ giai đoạn / chờ lượt không đụng (không đổi cách tính lượt).
--   · Đổi ngày lắp: việc chưa xong có hạn đúng bằng hạn cột cũ thì dời theo hạn cột mới; hạn khác (người sửa tay) giữ.
--     Lần đầu có ngày lắp: việc có hạn sau hạn cột thì kéo về.
--   Chỉ trigger — không sửa sinh_viec_tu_mau / chuyen_buoc / dat_ngay_lap. Hoàn tác: 277_han_viec_theo_cot_rollback.sql.
begin;

create function public.han_cot_viec(p_ban_ghi uuid, p_ma text) returns date
language sql stable security definer set search_path to '' as $function$
  select b.ngay_lap - g.so_ngay_truoc_lap
  from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma in ('san_xuat', 'ldvc')
  join public.module_buoc h on h.id = b.buoc_id
  join public.module_buoc g on g.pipeline_id = h.pipeline_id and g.ma_chuan = p_ma and g.dang_hoat_dong
  where b.id = p_ban_ghi and b.ngay_lap is not null and g.so_ngay_truoc_lap is not null
  order by g.thu_tu limit 1
$function$;

create function public.viec_theo_han_cot() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare h date;
begin
  if new.han is null or new.ma_chuan is null or new.xong_luc is not null then return new; end if;
  if tg_op = 'INSERT' then
    if new.cho_giai_doan or new.cho_luot then return new; end if;
  elsif not ((old.cho_giai_doan and not new.cho_giai_doan) or (old.cho_luot and not new.cho_luot)) then
    return new;
  end if;
  h := public.han_cot_viec(new.ban_ghi_id, new.ma_chuan);
  if h is not null and new.han > h then new.han := h; end if;
  return new;
end $function$;
create trigger viec_theo_han_cot before insert or update of cho_giai_doan, cho_luot on public.ban_ghi_viec
  for each row execute function public.viec_theo_han_cot();

create function public.doi_han_viec_theo_lap() returns trigger
language plpgsql security definer set search_path to '' as $function$
begin
  if new.ngay_lap is not distinct from old.ngay_lap or new.ngay_lap is null then return null; end if;
  if (select ma from public.module where id = new.module_id) not in ('san_xuat', 'ldvc') then return null; end if;
  update public.ban_ghi_viec v set han = new.ngay_lap - g.so_ngay_truoc_lap
  from public.module_buoc h join public.module_buoc g on g.pipeline_id = h.pipeline_id
  where h.id = new.buoc_id and v.ban_ghi_id = new.id and v.xong_luc is null and v.han is not null
    and g.ma_chuan = v.ma_chuan and g.dang_hoat_dong and g.so_ngay_truoc_lap is not null
    and case when old.ngay_lap is null then v.han > new.ngay_lap - g.so_ngay_truoc_lap
             else v.han = old.ngay_lap - g.so_ngay_truoc_lap end;
  return null;
end $function$;
create trigger doi_han_viec_theo_lap after update of ngay_lap on public.ban_ghi
  for each row execute function public.doi_han_viec_theo_lap();

revoke execute on function public.han_cot_viec(uuid, text), public.viec_theo_han_cot(), public.doi_han_viec_theo_lap() from public, anon, authenticated;

commit;
