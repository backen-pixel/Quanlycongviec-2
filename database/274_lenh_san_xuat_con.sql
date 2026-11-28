-- 274: CHI TIẾT THẺ SẢN XUẤT theo QLCV1 ProductionDetail — thông tin lệnh, đơn phát sinh, đặt xưởng khác, sự cố xưởng.
--   · thong_tin_lenh(thẻ SX / LĐ): deal gốc (số, tên, Sale phụ trách, công ty), đơn gốc (thẻ SX sinh ra thẻ này + kiểu), thẻ Lắp đặt
--     (đơn vị, cột, ngày lấy hàng, tiếp nhận), thẻ SX của thẻ Lắp đặt, các đơn con (phát sinh / xưởng khác), ngày xong kế hoạch. Không tiền, không SĐT.
--   · ds_xuong_khac(thẻ SX): xưởng khác trong HST (có Sản xuất) + hạng mục của thẻ (có id, không giá) để chọn khi đặt xưởng khác.
--   · tao_sx_con(thẻ SX, 'phat_sinh' | 'xuong_khac', { tieu_de, ghi_chu, cong_ty_id, dong_ids }) — quyền sửa thẻ SX:
--       phat_sinh: thẻ SX mới cùng xưởng (QLCV1 "Đơn phát sinh": giữ khách + ngày lắp, không tạo deal), chưa có hạng mục.
--       xuong_khac: thẻ SX ở xưởng khác (QLCV1 "Đặt xưởng khác"), chép hạng mục đã chọn (bỏ trống = tất cả), khách ghi vào mô tả (không SĐT).
--     Nối đơn gốc → đơn con (tom_tat) nên hành trình deal, the_deal_goc, tài liệu từ CRM (273) đi theo. Không tự tạo yêu cầu mua (đơn gốc đã tạo).
--   · Loại phát sinh "Sự cố xưởng" (không phí) cho module Sản xuất các HST đang có (như "Sự cố" của Lắp đặt — 263).
--   Hoàn tác: 274_lenh_san_xuat_con_rollback.sql.
begin;

create function public.thong_tin_lenh(p_the uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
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
    'ngay_xong_kh', b.ngay_xong_kh);
end $function$;

create function public.ds_xuong_khac(p_sx uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare s public.ban_ghi;
begin
  select * into s from public.ban_ghi where id = p_sx;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'sua') then raise exception 'Cần quyền sửa thẻ Sản xuất' using errcode = '42501'; end if;
  return jsonb_build_object(
    'cong_ty', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'ten', c.ten) order by c.ten), '[]')
                from public.cong_ty c join public.cong_ty_module cm on cm.cong_ty_id = c.id
                join public.module m on m.id = cm.module_id and m.ma = 'san_xuat' and m.dang_hoat_dong and m.he_sinh_thai_id = s.he_sinh_thai_id
                where c.he_sinh_thai_id = s.he_sinh_thai_id and c.id <> s.cong_ty_id),
    'hang_muc', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'nhom', d.nhom, 'don_vi', d.don_vi, 'so_luong', d.so_luong,
                  'quy_cach', d.quy_cach) order by d.thu_tu), '[]') from public.ban_ghi_dong d where d.ban_ghi_id = p_sx));
end $function$;

create function public.tao_sx_con(p_sx uuid, p_kieu text, p_du_lieu jsonb default '{}') returns uuid
language plpgsql security definer set search_path to '' as $function$
declare s public.ban_ghi; dl public.ban_ghi; v_sx uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_ten text; v_ghi text;
        v_dong uuid[]; v_nguoi uuid[]; n uuid; v_so_ngay int; d jsonb := coalesce(p_du_lieu, '{}');
begin
  select * into s from public.ban_ghi where id = p_sx for update;
  if not found or not public.co_quyen_ban_ghi(p_sx, 'sua') then raise exception 'Cần quyền sửa thẻ Sản xuất' using errcode = '42501'; end if;
  if (select ma from public.module where id = s.module_id) <> 'san_xuat' then raise exception 'Chỉ tạo đơn phát sinh / đặt xưởng khác từ thẻ Sản xuất'; end if;
  if exists (select 1 from public.module_buoc where id = s.buoc_id and loai = 'huy') then raise exception 'Thẻ Sản xuất đã huỷ'; end if;
  if p_kieu is null or p_kieu not in ('phat_sinh', 'xuong_khac') then raise exception 'Kiểu không hợp lệ'; end if;
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  v_ten := nullif(trim(coalesce(d ->> 'tieu_de', '')), '');
  v_ghi := nullif(left(trim(coalesce(d ->> 'ghi_chu', '')), 1000), '');
  if p_kieu = 'phat_sinh' then
    v_ct := s.cong_ty_id; v_ten := coalesce(v_ten, 'Phát sinh — ' || s.tieu_de);
  else
    v_ct := nullif(d ->> 'cong_ty_id', '')::uuid; v_ten := coalesce(v_ten, s.tieu_de);
    if v_ct is null or v_ct = s.cong_ty_id then raise exception 'Chọn xưởng khác với xưởng đang làm'; end if;
    if jsonb_typeof(coalesce(d -> 'dong_ids', '[]')) <> 'array' then raise exception 'Hạng mục không hợp lệ'; end if;
    select array_agg(x::uuid) into v_dong from jsonb_array_elements_text(coalesce(d -> 'dong_ids', '[]')) x;
  end if;
  if length(v_ten) > 300 then raise exception 'Tên tối đa 300 ký tự'; end if;
  select m.id into v_sx from public.module m join public.cong_ty_module cm on cm.module_id = m.id and cm.cong_ty_id = v_ct
  join public.cong_ty c on c.id = v_ct and c.he_sinh_thai_id = s.he_sinh_thai_id
  where m.he_sinh_thai_id = s.he_sinh_thai_id and m.ma = 'san_xuat' and m.dang_hoat_dong;
  if v_sx is null then raise exception 'Công ty này chưa dùng module Sản xuất'; end if;
  select * into dl from public.ban_ghi where id = public.the_deal_goc(p_sx);

  v_buoc := public.buoc_bat_dau(v_sx, v_ct, null);
  if v_buoc is null then raise exception 'Module Sản xuất chưa có giai đoạn bắt đầu'; end if;
  select array_agg(x.nhan_vien_id order by x.thu_tu) into v_nguoi from public.module_buoc_nguoi x
  where x.buoc_id = v_buoc and x.cong_ty_id = v_ct and exists (select 1 from public.thanh_vien t where t.nhan_vien_id = x.nhan_vien_id
    and t.cong_ty_id = v_ct and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date));
  v_pt := case when p_kieu = 'phat_sinh' then coalesce(s.phu_trach_id, v_nguoi[1]) else v_nguoi[1] end;
  if v_pt is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
  end if;
  select so_ngay_truoc_lap into v_so_ngay from public.module_buoc where id = v_buoc;
  perform pg_advisory_xact_lock(hashtext(v_ct::text || v_sx::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, doi_tac_id, ngay_lap, truong)
  values (s.he_sinh_thai_id, v_ct, v_sx, v_buoc,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = v_sx), 0) + 1,
          v_ten,
          nullif(concat_ws(E'\n\n',
            case when p_kieu = 'phat_sinh' or dl.id is null then s.mo_ta
                 when v_ct = dl.cong_ty_id then dl.mo_ta
                 else (select nullif(concat_ws(' — ', 'Khách: ' || dt.ten, 'Địa chỉ lắp: ' || nullif(dt.dia_chi, '')), '') from public.doi_tac dt where dt.id = dl.doi_tac_id) end,
            'Ghi chú: ' || v_ghi), ''),
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, s.ngay_lap - v_so_ngay, s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when p_kieu = 'phat_sinh' then s.doi_tac_id when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end,
          s.ngay_lap, s.truong)
  returning id into v_id;
  insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) select v_id, x, 'tham_gia' from unnest(v_nguoi) x where x is distinct from v_pt
  on conflict do nothing;
  -- khoá chính liên kết là (nguồn, canh_id): mỗi đơn con một canh riêng để một đơn có nhiều phát sinh / nhiều xưởng khác
  insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values (p_sx, v_id, 'tay:' || p_kieu || ':' || v_id, null, 'tom_tat');
  if p_kieu = 'xuong_khac' then
    insert into public.ban_ghi_dong (ban_ghi_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue, mo_ta, nhom, quy_cach, he_so, tang)
    select v_id, x.thu_tu, x.hang_hoa_id, x.ten, x.don_vi, x.so_luong, 0, 0, 0, x.mo_ta, x.nhom, x.quy_cach, x.he_so, x.tang
    from public.ban_ghi_dong x where x.ban_ghi_id = p_sx and (v_dong is null or x.id = any (v_dong));
  end if;
  foreach n in array (coalesce(v_nguoi, '{}') || case when v_pt is not null and not v_pt = any (coalesce(v_nguoi, '{}')) then array[v_pt] else '{}'::uuid[] end) loop
    continue when n = public.toi();
    perform public.gui_thong_bao(s.he_sinh_thai_id, n, 'Lệnh sản xuất mới ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id))
      || case when p_kieu = 'phat_sinh' then ' — đơn phát sinh của ' else ' — đặt từ xưởng ' || (select ten from public.cong_ty where id = s.cong_ty_id) || ', đơn ' end
      || public.nhan_ban_ghi(s) || '. Bấm "Tiếp nhận" khi nhận lệnh.', v_id);
  end loop;
  return v_id;
end $function$;

insert into public.module_phat_sinh_loai (module_id, he_sinh_thai_id, ten, co_phi, thu_tu, dang_dung)
select m.id, m.he_sinh_thai_id, 'Sự cố xưởng', false,
       coalesce((select max(l.thu_tu) from public.module_phat_sinh_loai l where l.module_id = m.id), 0) + 1, true
from public.module m
where m.ma = 'san_xuat' and not exists (select 1 from public.module_phat_sinh_loai l where l.module_id = m.id and lower(l.ten) = 'sự cố xưởng');

revoke execute on function public.thong_tin_lenh(uuid), public.ds_xuong_khac(uuid), public.tao_sx_con(uuid, text, jsonb) from public, anon;
grant execute on function public.thong_tin_lenh(uuid), public.ds_xuong_khac(uuid), public.tao_sx_con(uuid, text, jsonb) to authenticated;

commit;
