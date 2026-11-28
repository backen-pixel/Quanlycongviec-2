-- 271: KẾ HOẠCH VC / LĐ TỪ DEAL (theo QLCV1: Sale chọn công ty VC + ngày lấy hàng khi lập kế hoạch, dự án vào cột "Lắp đặt tạm" để VC thấy trước).
--   · ke_hoach_ldvc(p_deal, p_cong_ty, { ngay_giao, ghi_chu }): người sửa được deal tạo trước thẻ Lắp đặt từ thẻ Sản xuất của deal
--     (thẻ SX ở xưởng khác công ty thì Sale không có quyền sửa — đi qua cờ phiên app.ldvc_tu_deal như app.ghi_de_cong).
--     Thẻ Lắp đặt có sẵn thì cột "Bàn giao Lắp đặt" của xưởng không chặn nữa; lịch lắp tuần hiện ngay.
--   · tao_the_ldvc: nhận ghi_chu (ghi chú VC → cuối mô tả), báo đội lắp kiểu "kế hoạch — xưởng đang sản xuất" khi tạo từ deal.
--   · erp_vao_buoc: thẻ Sản xuất vào cột có cờ "Bàn giao Lắp đặt" mà thẻ Lắp đặt đã có → báo đội lắp hàng sẵn sàng.
--   · ds_cong_ty_xuong: thêm cong_ty_ld (công ty dùng Lắp đặt – Vận chuyển trong HST).
--   Hoàn tác: 271_ke_hoach_vc_ld_rollback.sql.
begin;

create or replace function public.ds_cong_ty_xuong(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare b public.ban_ghi; v_sx uuid;
begin
  select * into b from public.ban_ghi where id = p_deal;
  if not found or not public.co_quyen_ban_ghi(p_deal, 'sua') then
    raise exception 'Cần quyền sửa deal để bàn giao Sản xuất' using errcode = '42501';
  end if;
  select id into v_sx from public.module where he_sinh_thai_id = b.he_sinh_thai_id and ma = 'san_xuat' and dang_hoat_dong;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten,
                  -- 270: cột (trừ huỷ) của pipeline chứa cột bắt đầu ở xưởng này, kèm số ngày trước lắp
                  'buoc', (select coalesce(jsonb_agg(jsonb_build_object('ten', g.ten, 'loai', g.loai, 'so_ngay_truoc_lap', g.so_ngay_truoc_lap) order by g.thu_tu), '[]')
                           from public.module_buoc g
                           where g.pipeline_id = (select pipeline_id from public.module_buoc where id = public.buoc_bat_dau(v_sx, c.id, null))
                             and g.dang_hoat_dong and g.loai <> 'huy'))
                  order by c.id <> b.cong_ty_id, c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id and cm.module_id = v_sx
                where c.he_sinh_thai_id = b.he_sinh_thai_id),
    -- 271: đơn vị lắp đặt chọn được khi lập kế hoạch
    'cong_ty_ld', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.id <> b.cong_ty_id, c.ten), '[]')
                   from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id
                   join public.module m on m.id = cm.module_id and m.ma = 'ldvc' and m.dang_hoat_dong and m.he_sinh_thai_id = b.he_sinh_thai_id
                   where c.he_sinh_thai_id = b.he_sinh_thai_id),
    'truong', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'ten', t.ten, 'kieu', t.kieu, 'lua_chon', t.lua_chon, 'bat_buoc', t.bat_buoc) order by t.thu_tu), '[]')
               from public.module_truong t where t.module_id = v_sx),
    'ngay_lap', b.ngay_lap,
    'co_san_xuat', public.the_sx_cua_deal(p_deal) is not null);
end $function$;

-- Thân 262 + (271) quyền qua cờ phiên app.ldvc_tu_deal, ghi_chu, lời báo khi tạo từ kế hoạch deal.
create or replace function public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid default null, p_du_lieu jsonb default '{}') returns uuid
language plpgsql security definer set search_path to '' as $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean;
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  -- 271: ke_hoach_ldvc đã kiểm quyền sửa deal rồi đặt cờ phiên = id thẻ Sản xuất (không gọi được qua API: chỉ hàm public lộ ra)
  -- coalesce: cờ chưa đặt thì current_setting trả null — so sánh null làm lệnh kiểm quyền dưới bị bỏ qua
  v_tu_deal := found and coalesce(current_setting('app.ldvc_tu_deal', true) = p_sx::text, false);
  if not found or not (v_tu_deal or public.co_quyen_ban_ghi(p_sx, 'sua')) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ bàn giao Lắp đặt từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if public.the_ldvc_cua(p_sx) is not null then raise exception 'Thẻ Sản xuất này đã bàn giao Lắp đặt'; end if;
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' then raise exception 'Dữ liệu bàn giao không hợp lệ'; end if;
  v_ct := coalesce(p_cong_ty, s.cong_ty_id);
  select m.id into v_ld from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'ldvc' and m.dang_hoat_dong;
  if v_ld is null then raise exception 'Công ty này chưa dùng module Lắp đặt – Vận chuyển'; end if;
  begin v_giao := nullif(p_du_lieu ->> 'ngay_giao', '')::date; exception when others then raise exception 'Ngày giao không hợp lệ'; end;
  if v_giao is null then raise exception 'Chọn ngày giao hàng'; end if;
  v_ghi_chu := nullif(left(trim(coalesce(p_du_lieu ->> 'ghi_chu', '')), 1000), '');
  v_deal := public.the_deal_goc(p_sx);
  select * into dl from public.ban_ghi where id = v_deal;

  v_buoc := public.buoc_bat_dau(v_ld, v_ct, null);
  if v_buoc is null then raise exception 'Module Lắp đặt chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  v_pt := v_nguoi[1];
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_ld::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao)
  values (s.he_sinh_thai_id, v_ct, v_ld, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_ld), 0) + 1,
          s.tieu_de,
          nullif(concat_ws(E'\n\n',
            case when dl.id is not null and v_ct = dl.cong_ty_id then dl.mo_ta
                 else nullif(concat_ws(E'\n\n', (select nullif(concat_ws(' — ', 'Khách: ' || d.ten, 'SĐT: ' || nullif(d.sdt, ''), 'Địa chỉ lắp: ' || nullif(d.dia_chi, '')), '')
                                                 from public.doi_tac d where d.id = dl.doi_tac_id),
                                       case when dl.id is null then s.mo_ta end), '') end,
            'Ghi chú VC: ' || v_ghi_chu), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, coalesce(s.ngay_lap - v_so_ngay, v_giao), s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end, coalesce(dl.ngay_lap, s.ngay_lap), v_giao)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
  select v_id, d.thu_tu, d.hang_hoa_id, d.ten, d.don_vi, d.so_luong, 0, 0, 0, d.mo_ta, d.nhom, d.quy_cach, d.he_so, d.tang
  from public.ban_ghi_dong d where d.ban_ghi_id = p_sx;
  foreach n in array coalesce(v_nguoi, '{}') loop
    perform public.gui_thong_bao(s.he_sinh_thai_id, n,
      case when v_tu_deal
        then 'Kế hoạch lắp đặt ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — xưởng đang sản xuất, dự kiến lấy hàng ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.'
        else 'Lệnh lắp đặt mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
             || ' — giao ngày ' || to_char(v_giao, 'DD/MM/YYYY') || '. Bấm "Tiếp nhận" khi nhận lệnh.' end, v_id);
  end loop;
  -- tạo từ kế hoạch deal: người lập là Sale của deal — không tự báo cho mình
  if dl.id is not null and not v_tu_deal then
    perform public.gui_thong_bao(dl.he_sinh_thai_id, dl.phu_trach_id, public.nhan_ban_ghi(dl) || ' đã bàn giao lắp đặt cho '
      || (select ten from public.cong_ty where id = v_ct) || ', giao ngày ' || to_char(v_giao, 'DD/MM/YYYY'), dl.id);
  end if;
  if nullif(p_du_lieu ->> 'buoc_id', '') is not null then perform public.chuyen_buoc(p_sx, (p_du_lieu ->> 'buoc_id')::uuid, null); end if;
  return v_id;
end $function$;

-- Kế hoạch VC / LĐ từ deal: đơn vị lắp + ngày lấy hàng (+ ghi chú VC). Cần quyền sửa deal; deal phải đã có thẻ Sản xuất.
create function public.ke_hoach_ldvc(p_deal uuid, p_cong_ty uuid, p_du_lieu jsonb default '{}') returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_sx uuid; v_id uuid;
begin
  if not exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_deal and m.ma = 'crm') then
    raise exception 'Kế hoạch lắp đặt lập từ deal CRM';
  end if;
  if not public.co_quyen_ban_ghi(p_deal, 'sua') then raise exception 'Cần quyền sửa deal để lập kế hoạch lắp đặt' using errcode = '42501'; end if;
  v_sx := public.the_sx_cua_deal(p_deal);
  if v_sx is null then raise exception 'Deal chưa bàn giao Sản xuất — bàn giao xưởng trước'; end if;
  if p_cong_ty is null then raise exception 'Chọn đơn vị lắp đặt'; end if;
  perform set_config('app.ldvc_tu_deal', v_sx::text, true);
  v_id := public.tao_the_ldvc(v_sx, p_cong_ty, coalesce(p_du_lieu, '{}') - 'buoc_id');
  perform set_config('app.ldvc_tu_deal', '', true);
  return v_id;
end $function$;

-- Thân 262 + (271) báo đội lắp khi thẻ Sản xuất vào cột "Bàn giao Lắp đặt" mà thẻ Lắp đặt đã lập sẵn từ kế hoạch
create or replace function public.erp_vao_buoc() returns trigger
language plpgsql security definer set search_path to '' as $function$
declare g public.module_buoc; l public.ban_ghi;
begin
  if new.buoc_id is not distinct from old.buoc_id then return null; end if;
  select * into g from public.module_buoc where id = new.buoc_id;
  if g.dong_het_viec then
    update public.ban_ghi_viec set xong_luc = now(), xong_boi = public.toi() where ban_ghi_id = new.id and xong_luc is null;
  end if;
  if g.dong_bo_crm is not null then perform public.dong_bo_deal(new.id, g.dong_bo_crm, g.ten); end if;
  if g.tao_ldvc then
    select * into l from public.ban_ghi where id = public.the_ldvc_cua(new.id);
    if l.id is not null and l.ket_thuc_luc is null then
      perform public.gui_thong_bao(l.he_sinh_thai_id, n, 'Xưởng đã tới "' || g.ten || '" — hàng của ' || public.nhan_ban_ghi(l)
        || ' sẵn sàng' || coalesce(', lấy hàng ngày ' || to_char(l.ngay_giao, 'DD/MM/YYYY'), '') || '.', l.id)
      from unnest(array[l.phu_trach_id] || array(select x.nhan_vien_id from public.ban_ghi_nguoi x where x.ban_ghi_id = l.id)) n
      where n is not null group by n;
    end if;
  end if;
  return null;
end $function$;

revoke execute on function public.ke_hoach_ldvc(uuid, uuid, jsonb) from public, anon;
grant execute on function public.ke_hoach_ldvc(uuid, uuid, jsonb) to authenticated;

commit;
