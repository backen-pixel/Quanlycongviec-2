-- Hoàn tác 565: trả thân 460 của thieu_thanh_toan (đợt không hạn không tính, kể cả khi đứng trước đợt đã tới hạn). Không mất dữ liệu.
begin;

create or replace function public.thieu_thanh_toan(p_id uuid) returns text
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid; v_thu numeric; v_ton numeric := 0; r record;
        v_hom date := greatest((now() at time zone 'Asia/Ho_Chi_Minh')::date, (select ngay_giao from public.ban_ghi where id = p_id));
begin
  v_deal := public.the_deal_goc(p_id);
  if v_deal is null then return 'không tìm thấy deal gốc để kiểm thanh toán'; end if;
  if not exists (select 1 from public.ban_ghi_dot_tt where ban_ghi_id = v_deal) then return 'deal chưa có lịch thanh toán (đợt cọc)'; end if;
  select coalesce(sum(k.so_tien), 0) into v_thu from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id
  where c.ban_ghi_id = v_deal and c.trang_thai <> 'huy';
  for r in select ten, so_tien, han from public.ban_ghi_dot_tt where ban_ghi_id = v_deal and han <= v_hom order by han, thu_tu loop
    v_ton := v_ton + r.so_tien;
    if v_ton > v_thu then return format('đợt "%s" (hạn %s) chưa thu đủ', r.ten, to_char(r.han, 'DD/MM/YYYY')); end if;
  end loop;
  return null;
end $function$;
revoke execute on function public.thieu_thanh_toan(uuid) from public, anon, authenticated;

delete from public.schema_migrations where ten = '565_cong_giao_dot_khong_han';
commit;
