-- Hoàn tác 402: dat_ngay_giao về 279, dat_gio_giao về 298; bỏ doi_don_vi_lap, sale_dieu_khien_ld (thẻ đã đổi đơn vị giữ nguyên).
begin;
CREATE OR REPLACE FUNCTION public.dat_ngay_giao(p_id uuid, p_ngay date)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; s public.ban_ghi; v_deal uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi ngày giao' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Ngày giao đặt ở thẻ Lắp đặt'; end if;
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
  if v_deal is not null then perform public.dong_bo_lich_hen_ke_hoach(v_deal); end if;   -- 279
end $function$;

create or replace function public.dat_gio_giao(p_id uuid, p_gio time) returns void
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v_deal uuid;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Cần quyền sửa thẻ Lắp đặt để đổi giờ lấy hàng' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'ldvc' then raise exception 'Giờ lấy hàng đặt ở thẻ Lắp đặt'; end if;
  if b.gio_giao is not distinct from p_gio then return; end if;
  update public.ban_ghi set gio_giao = p_gio, cap_nhat_luc = now() where id = p_id;
  v_deal := public.the_deal_goc(p_id);
  if v_deal is not null then perform public.dong_bo_lich_hen_ke_hoach(v_deal); end if;
end $function$;

drop function public.doi_don_vi_lap(uuid, uuid, text);
drop function public.sale_dieu_khien_ld(uuid);
commit;
