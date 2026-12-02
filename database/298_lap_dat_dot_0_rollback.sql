-- Hoàn tác 298: tao_the_ldvc về 282, tien_du_an về 286, tra_lap_dat về 262, thong_tin_lenh về 279; bỏ ten_viet_tat, xem_sdt_lenh_lap, dat_gio_giao,
--   trigger báo khi deal dừng. Thẻ Lắp đặt đã bỏ gắn khách / SĐT trong mô tả KHÔNG gắn lại (không còn dữ liệu gốc).
begin;
drop trigger bao_lenh_khi_deal_dung on public.ban_ghi;
drop function public.bao_lenh_khi_deal_dung();
drop function public.dat_gio_giao(uuid, time);
drop function public.xem_sdt_lenh_lap(uuid);

CREATE OR REPLACE FUNCTION public.tao_the_ldvc(p_sx uuid, p_cong_ty uuid DEFAULT NULL::uuid, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_ld uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao date;
        v_so_ngay int; v_nguoi uuid[]; n uuid; v_deal uuid; v_ghi_chu text; v_tu_deal boolean;
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  -- 271: ke_hoach_ldvc đã kiểm quyền sửa deal rồi đặt cờ phiên = id thẻ Sản xuất (không gọi được qua API: chỉ hàm public lộ ra)
  -- coalesce: cờ chưa đặt thì current_setting trả null — so sánh null làm lệnh kiểm quyền dưới bị bỏ qua
  v_tu_deal := found and coalesce(current_setting('app.ldvc_tu_deal', true) = p_sx::text, false);
  if not found or not (v_tu_deal or (public.co_quyen_ban_ghi(p_sx, 'sua') and not public.toi_la_thanh_vien_cheo(p_sx))) then raise exception 'Cần quyền sửa thẻ Sản xuất để bàn giao Lắp đặt' using errcode = '42501'; end if;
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
  -- 279: lấy hàng không ở quá khứ, không sau ngày lắp
  if v_giao < (now() at time zone 'Asia/Ho_Chi_Minh')::date then raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(v_giao, 'DD/MM/YYYY'); end if;
  if v_giao > coalesce(dl.ngay_lap, s.ngay_lap) then
    raise exception 'Ngày lấy hàng % sau ngày lắp % — chọn ngày từ ngày lắp trở về trước', to_char(v_giao, 'DD/MM/YYYY'), to_char(coalesce(dl.ngay_lap, s.ngay_lap), 'DD/MM/YYYY');
  end if;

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
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, ngay_giao, gio_lap, so_ngay_lap)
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
          case when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end, coalesce(dl.ngay_lap, s.ngay_lap), v_giao, coalesce(dl.gio_lap, s.gio_lap), coalesce(dl.so_ngay_lap, s.so_ngay_lap))
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:ldvc', null, 'tom_tat');
  -- 279: người lắp (phụ trách + người mặc định) vào thành viên deal nếu thuộc công ty của deal (như QLCV1 thêm người VC vào deal)
  if dl.id is not null then
    insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai)
    select distinct dl.id, x, 'tham_gia' from unnest(coalesce(v_nguoi, '{}') || v_pt) x
    where x is not null and x is distinct from dl.phu_trach_id and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x and t.cong_ty_id = dl.cong_ty_id
      and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
    on conflict do nothing;
  end if;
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
  if dl.id is not null then perform public.dong_bo_lich_hen_ke_hoach(dl.id); end if;   -- 279
  return v_id;
end $function$;


CREATE OR REPLACE FUNCTION public.thong_tin_lenh(p_the uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; v_ma text; v_deal uuid; v_goc uuid; v_canh text;
begin
  select * into b from public.ban_ghi where id = p_the;
  if not found or not public.co_quyen_ban_ghi(p_the, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  select ma into v_ma from public.module where id = b.module_id;
  if v_ma not in ('san_xuat', 'ldvc') then raise exception 'Thông tin lệnh chỉ có ở thẻ Sản xuất / Lắp đặt'; end if;
  v_deal := public.the_deal_goc(p_the);
  -- thẻ nguồn trực tiếp là thẻ Sản xuất: đơn gốc (thẻ SX) hoặc thẻ SX của thẻ Lắp đặt
  select lk.nguon_id, lk.canh_id into v_goc, v_canh from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id
  join public.module m on m.id = s.module_id where lk.dich_id = p_the and m.ma = 'san_xuat' order by lk.tao_luc limit 1;
  return jsonb_build_object(
    'deal', (select jsonb_build_object('id', d.id, 'so', d.so, 'tieu_de', d.tieu_de, 'cong_ty', c.ten, 'sale', nv.ho_ten, 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem'))
             from public.ban_ghi d join public.cong_ty c on c.id = d.cong_ty_id left join public.nhan_vien nv on nv.id = d.phu_trach_id where d.id = v_deal),
    'goc', case when v_goc is not null then public.tom_tat_the(v_goc) || jsonb_build_object('kieu', case split_part(v_canh, ':', 2) when 'phat_sinh' then 'phat_sinh'
             when 'xuong_khac' then 'xuong_khac' when 'ldvc' then 'lap_dat' else 'khac' end) end,
    'lap_dat', case when v_ma = 'san_xuat' then (select public.tom_tat_the(x) from (select public.the_ldvc_cua(p_the) x) y where x is not null) end,
    'con', (select coalesce(jsonb_agg(public.tom_tat_the(lk.dich_id) || jsonb_build_object('kieu', split_part(lk.canh_id, ':', 2)) order by lk.tao_luc), '[]')
            from public.ban_ghi_lien_ket lk where lk.nguon_id = p_the and (lk.canh_id like 'tay:phat_sinh:%' or lk.canh_id like 'tay:xuong_khac:%')),
    'ngay_xong_kh', b.ngay_xong_kh,
    'cho_xuong', v_ma = 'ldvc' and v_goc is not null and not public.xuong_da_ban_giao(v_goc));   -- 279: Lắp đặt tạm
end $function$;


create or replace function public.tien_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi; v_the uuid[]; v_dt numeric; v_thue numeric; v_thu numeric; v_cp jsonb; v_tong numeric; v_thieu jsonb;
begin
  b := public.kiem_quyen_tien(p_deal, null);
  if (select ma from public.module where id = b.module_id) <> 'crm' then raise exception 'Tiền dự án chỉ xem từ deal (thẻ CRM)'; end if;

  -- thẻ Sản xuất / Lắp đặt của chuỗi (chỉ đi qua thẻ hai phần này, cùng hệ sinh thái)
  with recursive c(id, sau) as (
    select p_deal, 0
    union all
    select t.id, c.sau + 1 from c join public.ban_ghi_lien_ket lk on lk.nguon_id = c.id
    join public.ban_ghi t on t.id = lk.dich_id and t.da_xoa_luc is null and t.he_sinh_thai_id = b.he_sinh_thai_id
    join public.module m on m.id = t.module_id and m.ma in ('san_xuat', 'ldvc')
    where c.sau < 4)
  select coalesce(array_agg(distinct id) filter (where sau > 0), '{}') into v_the from c;

  select sum(c.tong_tien), sum(c.tien_thue), coalesce(sum((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id)), 0)
    into v_dt, v_thue, v_thu
  from public.chung_tu c where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy';

  with dong as (
    select 'mua_hang' nguon, round(l.so_luong * l.don_gia) so_tien, public.co_quyen(d.cong_ty_id, 'thu_mua.xem') duoc
    from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id join public.don_mua d on d.id = l.don_mua_id
    where y.ban_ghi_id = any (v_the) and d.trang_thai not in ('nhap', 'huy')
    union all
    select 'phat_sinh', ps.so_tien, public.co_quyen_ban_ghi(ps.ban_ghi_id, 'xem_nhay_cam')
    from public.ban_ghi_phat_sinh ps where ps.ban_ghi_id = any (v_the) and ps.co_phi
  ), nguon as (
    select n.nguon, n.thu_tu, sum(d.so_tien) filter (where d.duoc) so_tien, count(*) filter (where d.duoc) so_dong,
           coalesce(bool_or(not d.duoc), false) bi_an
    from (values ('dat_xuong', 1), ('mua_hang', 2), ('phi_vc_ld', 3), ('phat_sinh', 4)) n(nguon, thu_tu)
    left join dong d on d.nguon = n.nguon group by n.nguon, n.thu_tu)
  select jsonb_agg(jsonb_build_object('nguon', nguon, 'so_tien', so_tien, 'so_dong', so_dong, 'co_du_lieu', so_dong > 0, 'bi_an', bi_an) order by thu_tu),
         sum(so_tien),
         coalesce(jsonb_agg(nguon order by thu_tu) filter (where so_dong = 0 or bi_an), '[]')
    into v_cp, v_tong, v_thieu from nguon;
  if v_dt is null then v_thieu := '["hoa_don"]'::jsonb || v_thieu; end if;

  return jsonb_build_object(
    'doanh_thu', v_dt, 'tien_thue', v_thue, 'doanh_thu_truoc_thue', v_dt - v_thue, 'da_thu', v_thu, 'con_phai_thu', v_dt - v_thu,
    'dot', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
        'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.dot_id = d.id), 0)) order by d.thu_tu)
        from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_deal), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('ngay', k.ngay, 'so_tien', k.so_tien, 'hinh_thuc', k.hinh_thuc,
        'hoa_don', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'dot', d.ten) order by k.ngay, k.tao_luc)
        from public.khoan_thu k join public.chung_tu c on c.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
        where c.ban_ghi_id = p_deal and c.loai = 'hoa_don' and c.trang_thai <> 'huy'), '[]'),
    'chi_phi', v_cp, 'tong_chi_phi', v_tong, 'lai_gop', v_dt - v_thue - v_tong, 'thieu_nguon', v_thieu);
end $$;


create or replace function public.tra_lap_dat(p_tu date, p_den date) returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(j order by k), '[]') from (
    select least(coalesce(b.ngay_giao, b.ngay_lap), coalesce(b.ngay_lap, b.ngay_giao)) k, jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de,
      'cong_ty', c.ten, 'giai_doan', g.ten, 'ket_thuc', b.ket_thuc_luc is not null, 'ngay_giao', b.ngay_giao, 'ngay_lap', b.ngay_lap,
      'phu_trach', nv.ho_ten, 'da_tiep_nhan', b.tiep_nhan_luc is not null,
      'nguoi_tham_gia', (select jsonb_agg(x.ho_ten) from public.ban_ghi_nguoi n join public.nhan_vien x on x.id = n.nhan_vien_id where n.ban_ghi_id = b.id)) j
    from public.ban_ghi b
    join public.module m on m.id = b.module_id and m.ma = 'ldvc'
    join public.cong_ty c on c.id = b.cong_ty_id
    join public.module_buoc g on g.id = b.buoc_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    where b.da_xoa_luc is null and (b.ngay_giao between p_tu and p_den or b.ngay_lap between p_tu and p_den)
      and b.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                           union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      and public.pham_vi_ban_ghi(b.cong_ty_id, 'ldvc.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    limit 200) x
$function$;


drop function public.ten_viet_tat(text);
commit;
