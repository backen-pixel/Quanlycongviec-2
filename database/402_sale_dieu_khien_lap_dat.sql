-- 402: SALE (PM) ĐIỀU KHIỂN LẮP ĐẶT TỪ DEAL (tư tưởng pkmax-bit 02/12: "PM (sale) quản lý tất cả tiến trình của khách hàng, nơi điều khiển chính").
--   1. dat_ngay_giao (thân 279) / dat_gio_giao (thân 298): thêm người có quyền "Bàn giao Sản xuất / Lắp đặt" của deal gốc (không phải thành viên chéo)
--      — Sale đổi ngày / giờ lấy hàng sau khi thẻ Lắp đặt đã lập mà không cần quyền ở công ty lắp. Thẻ Lắp đặt đã kết thúc thì chặn.
--      NỚI quyền đúng hai việc này (ngày, giờ; không thấy thêm dữ liệu nào).
--   2. doi_don_vi_lap(deal, công ty lắp mới, lý do): như doi_ban_giao_sx (295) cho thẻ Lắp đặt — chỉ khi đơn vị lắp CHƯA tiếp nhận, chưa việc nào xong;
--      đổi tại chỗ (giữ mã thẻ, liên kết, ngày giao / lắp, hạng mục): công ty + số thẻ mới, cột bắt đầu, phụ trách = người mặc định chỗ mới,
--      người tham gia cũ ra, bộ việc sinh lại; báo hai bên; lịch hẹn dời theo. Đã tiếp nhận thì như cũ: nhờ điều phối.
--   Không sửa chuyen_buoc / 5 hàm chung. Hoàn tác: 402_sale_dieu_khien_lap_dat_rollback.sql.
begin;

-- quyền điều khiển từ deal: Bàn giao của deal gốc, không phải thành viên chéo
create function public.sale_dieu_khien_ld(p_ld uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select coalesce((select public.co_quyen_ban_ghi(d, 'ban_giao') and not public.toi_la_thanh_vien_cheo(d)
                   from (select public.the_deal_goc(p_ld) d) x where d is not null), false)
$function$;
revoke execute on function public.sale_dieu_khien_ld(uuid) from public, anon, authenticated;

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

create function public.doi_don_vi_lap(p_deal uuid, p_cong_ty uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare l public.ban_ghi; v_ld uuid; v_ly text := trim(coalesce(p_ly_do, '')); v_buoc uuid; v_nguoi uuid[]; v_pt uuid; v_pb uuid; v_cu uuid[];
  v_hom date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; v_tin text; n uuid;
begin
  if not exists (select 1 from public.ban_ghi where id = p_deal) or not public.co_quyen_ban_ghi(p_deal, 'ban_giao') or public.toi_la_thanh_vien_cheo(p_deal) then
    raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501';
  end if;
  v_ld := public.the_ldvc_cua(public.the_sx_cua_deal(p_deal));
  if v_ld is null then raise exception 'Deal chưa có thẻ Lắp đặt — lập kế hoạch VC / LĐ trước'; end if;
  select * into l from public.ban_ghi where id = v_ld for update;
  if l.tiep_nhan_luc is not null then raise exception 'Đơn vị lắp đã tiếp nhận lệnh — nhờ điều phối đổi'; end if;
  if l.ket_thuc_luc is not null then raise exception 'Thẻ Lắp đặt đã kết thúc'; end if;
  if exists (select 1 from public.ban_ghi_viec where ban_ghi_id = v_ld and xong_luc is not null) then raise exception 'Thẻ Lắp đặt đã có việc xong — nhờ điều phối đổi'; end if;
  if length(v_ly) < 3 then raise exception 'Ghi lý do đổi'; end if;
  if p_cong_ty is null or p_cong_ty = l.cong_ty_id then raise exception 'Chưa đổi đơn vị lắp'; end if;
  if not exists (select 1 from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = l.module_id
                 where c.id = p_cong_ty and c.he_sinh_thai_id = l.he_sinh_thai_id) then
    raise exception 'Công ty này chưa dùng module Lắp đặt – Vận chuyển';
  end if;
  v_buoc := public.buoc_bat_dau(l.module_id, p_cong_ty, null);
  if v_buoc is null then raise exception 'Module Lắp đặt của công ty này chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = p_cong_ty and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = p_cong_ty and t.tu_ngay <= v_hom and (t.den_ngay is null or t.den_ngay >= v_hom));
  v_pt := v_nguoi[1];
  select phong_ban_id into v_pb from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = p_cong_ty
    and tu_ngay <= v_hom and (den_ngay is null or den_ngay >= v_hom) order by tu_ngay desc limit 1;
  v_cu := array(select distinct x from unnest(array[l.phu_trach_id] || array(select nhan_vien_id from public.ban_ghi_nguoi where ban_ghi_id = v_ld)) x where x is not null);

  perform set_config('app.ly_do', left('Đổi đơn vị lắp: ' || v_ly, 200), true);
  delete from public.ban_ghi_viec where ban_ghi_id = v_ld;
  delete from public.ban_ghi_viec_bo where ban_ghi_id = v_ld;
  delete from public.ban_ghi_nguoi where ban_ghi_id = v_ld;
  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || l.module_id::text));
  update public.ban_ghi set
    cong_ty_id = p_cong_ty,
    so = coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = l.module_id), 0) + 1,
    khu_vuc_id = null, phong_ban_id = v_pb, phu_trach_id = v_pt, buoc_id = v_buoc, cap_nhat_luc = now()
  where id = v_ld;
  perform public.sinh_viec_tu_mau(v_ld);
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
  select v_ld, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}')) x where x is distinct from v_pt on conflict do nothing;
  perform set_config('app.ly_do', '', true);

  select concat_ws(' — ', 'Sale đổi đơn vị lắp', (select ten from public.cong_ty where id = l.cong_ty_id) || ' → ' || (select ten from public.cong_ty where id = p_cong_ty),
    'lý do: ' || v_ly, public.nhan_ban_ghi(b)) into v_tin from public.ban_ghi b where b.id = v_ld;
  foreach n in array array(select distinct x from unnest(v_cu || array[v_pt] || coalesce(v_nguoi, '{}')) x where x is not null) loop
    continue when n = public.toi();
    perform public.gui_thong_bao(l.he_sinh_thai_id, n, left(v_tin, 500), v_ld);
  end loop;
  perform public.dong_bo_lich_hen_ke_hoach(p_deal);
  return v_ld;
end $function$;
revoke execute on function public.doi_don_vi_lap(uuid, uuid, text) from public, anon;
grant execute on function public.doi_don_vi_lap(uuid, uuid, text) to authenticated;

commit;
