-- 278: BẢNG LỊCH trong hộp Kế hoạch SX & VC/LĐ (theo QLCV1 "Lịch sự kiện" bên phải form thiết lập kế hoạch).
--   lich_ke_hoach(deal, xưởng, đơn vị lắp, từ, đến): mỗi ngày đếm — đơn đang làm của xưởng có ngày lắp hôm đó, lượt lấy hàng / lượt lắp
--   của đơn vị lắp — để Sale chọn ngày không trùng lịch kín. Chỉ SỐ ĐẾM (không tên, không khách) nên xem được cả xưởng / đội công ty khác.
--   Quyền: "Bàn giao Sản xuất / Lắp đặt" trên deal (như ds_cong_ty_xuong). Tối đa 62 ngày. Hoàn tác: 278_lich_ke_hoach_rollback.sql.
begin;

create function public.lich_ke_hoach(p_deal uuid, p_xuong uuid, p_ld uuid, p_tu date, p_den date) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  if p_tu is null or p_den is null or p_den < p_tu or p_den - p_tu > 62 then raise exception 'Khoảng ngày không hợp lệ (tối đa 63 ngày)'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('ngay', x.ngay, 'lap', x.lap, 'giao', x.giao, 'lap_ld', x.lap_ld) order by x.ngay), '[]') from (
    select d::date ngay,
      count(*) filter (where m.ma = 'san_xuat' and t.cong_ty_id = p_xuong and t.ngay_lap = d::date) lap,
      count(*) filter (where m.ma = 'ldvc' and t.cong_ty_id = p_ld and t.ngay_giao = d::date) giao,
      count(*) filter (where m.ma = 'ldvc' and t.cong_ty_id = p_ld and t.ngay_lap = d::date) lap_ld
    from generate_series(p_tu, p_den, interval '1 day') d
    left join public.ban_ghi t on t.he_sinh_thai_id = b.he_sinh_thai_id and t.cong_ty_id in (p_xuong, p_ld) and t.da_xoa_luc is null
      and t.ket_thuc_luc is null and (t.ngay_lap = d::date or t.ngay_giao = d::date) and t.id <> p_deal
    left join public.module m on m.id = t.module_id
    group by d) x
    where x.lap + x.giao + x.lap_ld > 0);
end $function$;

revoke execute on function public.lich_ke_hoach(uuid, uuid, uuid, date, date) from public, anon;
grant execute on function public.lich_ke_hoach(uuid, uuid, uuid, date, date) to authenticated;

commit;
