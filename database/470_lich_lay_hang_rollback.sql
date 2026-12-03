-- Hoàn tác 470: bỏ dat_lich_giao; dat_ngay_giao / dat_gio_giao về thân 402 (2 tham số). Lịch đã ghi giữ nguyên.
begin;
drop function public.dat_lich_giao(uuid, date, time, text);
drop function public.dat_ngay_giao(uuid, date, text);
drop function public.dat_gio_giao(uuid, time, text);

CREATE OR REPLACE FUNCTION public.dat_ngay_giao(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; s public.ban_ghi; v_deal uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  -- 402: hoặc Sale của deal gốc (quyền Bàn giao) — điều khiển lắp đặt từ deal
  if not found or not (public.co_quyen_ban_ghi(p_id, 'sua') or public.sale_dieu_khien_ld(p_id)) then
    raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi ngày giao' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Ngày giao đặt ở thẻ Lắp đặt'; end if;
  if b.ket_thuc_luc is not null and not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Thẻ Lắp đặt đã kết thúc'; end if;   -- 402
  if p_ngay is null then raise exception 'Chọn ngày giao hàng'; end if;
  if b.ngay_giao is not distinct from p_ngay then return; end if;
  if p_ngay > b.ngay_lap then   -- 279
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(p_ngay, 'DD/MM/YYYY'), to_char(b.ngay_lap, 'DD/MM/YYYY');
  end if;
  update public.ban_ghi set ngay_giao = p_ngay, cap_nhat_luc = now() where id = p_id;
  v_deal := public.the_deal_goc(p_id);
  for s in select x.* from public.ban_ghi x where x.id in (select lk.nguon_id from public.ban_ghi_lien_ket lk where lk.dich_id = p_id) or x.id = v_deal loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, s.phu_trach_id, 'Ngày giao của ' || public.nhan_ban_ghi(b) || ' đổi: '
      || coalesce(to_char(b.ngay_giao, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY'), s.id);
  end loop;
  -- 402: Sale đổi thì đơn vị lắp cũng được báo
  if b.phu_trach_id is not null and b.phu_trach_id is distinct from public.toi() then
    perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id, 'Ngày lấy hàng của ' || public.nhan_ban_ghi(b) || ' đổi: '
      || coalesce(to_char(b.ngay_giao, 'DD/MM/YYYY'), 'chưa có') || ' → ' || to_char(p_ngay, 'DD/MM/YYYY'), b.id);
  end if;
  if v_deal is not null then perform public.dong_bo_lich_hen_ke_hoach(v_deal); end if;   -- 279
end $function$;

CREATE OR REPLACE FUNCTION public.dat_gio_giao(p_id uuid, p_gio time)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_deal uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not (public.co_quyen_ban_ghi(p_id, 'sua') or public.sale_dieu_khien_ld(p_id)) then   -- 402
    raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi giờ lấy hàng' using errcode = '42501';
  end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Giờ lấy hàng đặt ở thẻ Lắp đặt'; end if;
  if b.ket_thuc_luc is not null and not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Thẻ Lắp đặt đã kết thúc'; end if;   -- 402
  if b.gio_giao is not distinct from p_gio then return; end if;
  update public.ban_ghi set gio_giao = p_gio, cap_nhat_luc = now() where id = p_id;
  v_deal := public.the_deal_goc(p_id);
  if v_deal is not null then perform public.dong_bo_lich_hen_ke_hoach(v_deal); end if;
end $function$;

revoke execute on function public.dat_ngay_giao(uuid, date), public.dat_gio_giao(uuid, time) from public, anon;
grant execute on function public.dat_ngay_giao(uuid, date), public.dat_gio_giao(uuid, time) to authenticated;
commit;
