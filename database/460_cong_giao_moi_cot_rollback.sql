-- Hoàn tác 460: bỏ trigger chặn nhảy qua cổng, trả thân 262 của thieu_thanh_toan, thân 275 của ghi_de_cong_giao.
--   Thông báo và bình luận ghi đè đã ghi trên deal giữ nguyên (là dấu vết). Không mất dữ liệu tiền.
begin;

drop trigger if exists chan_nhay_cong_giao on public.ban_ghi;
drop function if exists public.chan_nhay_cong_giao();

create or replace function public.thieu_thanh_toan(p_id uuid) returns text
language plpgsql stable security definer set search_path to '' as $function$
declare v_deal uuid; v_thu numeric; v_ton numeric := 0; r record; v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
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

create or replace function public.ghi_de_cong_giao(p_id uuid, p_buoc uuid, p_ly_do text)
 returns void language plpgsql security definer set search_path to '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_id, 'ghi_de_cong') then raise exception 'Cần quyền "Ghi đè cổng giao hàng"' using errcode = '42501'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 10 then raise exception 'Ghi lý do ghi đè (ít nhất 10 ký tự)'; end if;
  perform set_config('app.ghi_de_cong', p_id::text, true);
  perform public.chuyen_buoc(p_id, p_buoc, 'Ghi đè cổng giao hàng: ' || trim(p_ly_do));
  perform set_config('app.ghi_de_cong', '', true);
end $function$;

drop function if exists public.cong_tren_duong(uuid, uuid);

delete from public.schema_migrations where ten = '460_cong_giao_moi_cot';

commit;
