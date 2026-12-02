-- 296: BA LỖ GẶP KHI CHẠY LẠI MỘT ĐƠN THẬT CỦA QLCV1 (đơn tủ bếp đã hoàn thành, chạy thử 01/12 trên PGlite, docs/24):
--   1. Dời hạn mất lý do: sua_ban_ghi nhận thêm "ly_do" (+ "ben_tre": khach / noi_bo / ben_thu_ba — TT4 mục 2 [duyệt 21/11]) khi hạn chót đổi;
--      nhật ký thẻ ghi "Gia hạn (bên): lý do". Không bắt buộc ở SQL (kéo thẻ / sửa hàng loạt vẫn chạy); hộp sửa hạn ở chi tiết thẻ bắt nhập.
--      Hạn gốc bất biến (TT4 mục 1, cột han_goc) CHƯA làm — thuộc bước Nội quy, tên cột còn đề xuất.
--   2. Ngày lấy hàng đặt vào ngày đã qua vẫn nhận (QLCV1: lập bàn giao lắp sau ngày lấy hàng 2 ngày): trigger chặn khi đặt / đổi ngay_giao
--      về trước hôm nay (giờ VN). Giữ nguyên ngày cũ thì không chặn; việc hệ thống (không đăng nhập: chuyển dữ liệu, migration) không chặn.
--   3. Đơn phát sinh: tao_sx_con nhận cả id deal — Sale có quyền "Bàn giao Sản xuất / Lắp đặt" của deal tạo được đơn phát sinh
--      (chỉ kiểu phat_sinh) cho thẻ Sản xuất của deal mà không cần quyền ở xưởng (QLCV1: Sale tạo); NỚI quyền đúng một việc này.
--      Ngày lắp của thẻ mới lấy theo deal (trước: chép thẻ Sản xuất gốc — thẻ gốc đã xong thì không được dời theo, ra ngày cũ).
--   Hoàn tác: 296_lo_don_that_qlcv1_rollback.sql.
begin;

-- ── 1. sua_ban_ghi: thân 269 + lý do gia hạn ──
CREATE OR REPLACE FUNCTION public.sua_ban_ghi(p_id uuid, p_du_lieu jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; r public.ban_ghi; m public.module; v_gia numeric; v_ly text; v_ly_cu text;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  -- 048 B7 (gộp ở 269): thẻ đã kết thúc (thắng / huỷ) không sửa — người có quyền chốt mở lại giai đoạn trước (nguyên văn 048).
  -- Ngoại lệ: thẻ ở pipeline Khách (056 — toàn giai đoạn "thắng" mà thẻ khách vẫn đang làm: sản xuất, lắp, hoá đơn, chăm sóc) sửa như thường,
  -- riêng giá trị (doanh thu đã chốt) cần quyền chốt.
  if b.ket_thuc_luc is not null then
    if (select nhom from public.module_buoc where id = b.buoc_id) is distinct from 'khach' then
      raise exception 'Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa';
    elsif p_du_lieu ? 'gia_tri' and not public.co_quyen_ban_ghi(p_id, 'chot') then
      raise exception 'Thẻ khách đã chốt — cần quyền "Chốt / thắng" để sửa giá trị' using errcode = '42501';
    end if;
  end if;
  select * into m from public.module where id = b.module_id;
  r := jsonb_populate_record(b, p_du_lieu - 'id' - 'cong_ty_id' - 'module_id' - 'buoc_id' - 'so' - 'nguoi_tao' - 'he_sinh_thai_id' - 'ly_do' - 'ben_tre');
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(b.cong_ty_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, false) p;
  if (r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) is distinct from (b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
     and not public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.sua', p_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Vị trí mới nằm ngoài phạm vi của bạn' using errcode = '42501';
  end if;
  -- 296: lý do gia hạn (chỉ khi hạn chót đổi) vào nhật ký thẻ; trả lại lý do cũ của giao dịch sau khi ghi
  v_ly := nullif(trim(coalesce(p_du_lieu ->> 'ly_do', '')), '');
  if v_ly is not null and r.han_chot is distinct from b.han_chot then
    if length(v_ly) > 500 then raise exception 'Lý do tối đa 500 ký tự'; end if;
    if coalesce(p_du_lieu ->> 'ben_tre', 'khach') not in ('khach', 'noi_bo', 'ben_thu_ba') then raise exception 'Bên gây trễ không hợp lệ'; end if;
    v_ly_cu := current_setting('app.ly_do', true);
    perform set_config('app.ly_do', 'Gia hạn' || case p_du_lieu ->> 'ben_tre' when 'khach' then ' (khách)' when 'noi_bo' then ' (nội bộ)'
      when 'ben_thu_ba' then ' (bên thứ ba)' else '' end || ': ' || v_ly, true);
  end if;
  update public.ban_ghi set tieu_de = r.tieu_de, mo_ta = r.mo_ta, phu_trach_id = r.phu_trach_id, phong_ban_id = r.phong_ban_id,
    khu_vuc_id = r.khu_vuc_id, han_chot = r.han_chot, uu_tien = r.uu_tien, cap_nhat_luc = now(),
    han_gio = case when r.han_chot is not null then r.han_gio end   -- 241: bỏ hạn thì bỏ cả giờ
  where id = p_id;
  if v_ly is not null and r.han_chot is distinct from b.han_chot then perform set_config('app.ly_do', coalesce(v_ly_cu, ''), true); end if;
  if p_du_lieu ? 'gia_tri' then
    if not public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam') then raise exception 'Không có quyền sửa giá trị tiền' using errcode = '42501'; end if;
    v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
    insert into public.ban_ghi_nhay_cam values (p_id, v_gia) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri')), b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $function$;

-- ── 2. Chặn ngày lấy hàng đã qua ──
create function public.ban_ghi_chan_ngay_giao_qua() returns trigger
language plpgsql set search_path to '' as $function$
begin
  if auth.uid() is not null and new.ngay_giao is not null and new.ngay_giao < (now() at time zone 'Asia/Ho_Chi_Minh')::date
     and (tg_op = 'INSERT' or new.ngay_giao is distinct from old.ngay_giao) then
    raise exception 'Ngày lấy hàng % đã qua — chọn ngày từ hôm nay', to_char(new.ngay_giao, 'DD/MM/YYYY');
  end if;
  return new;
end $function$;
create trigger chan_ngay_giao_qua before insert or update of ngay_giao on public.ban_ghi
  for each row execute function public.ban_ghi_chan_ngay_giao_qua();

-- ── 3. tao_sx_con: thân 275 + nhận id deal (Sale tạo đơn phát sinh) + ngày lắp theo deal ──
CREATE OR REPLACE FUNCTION public.tao_sx_con(p_sx uuid, p_kieu text, p_du_lieu jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.ban_ghi; dl public.ban_ghi; v_sx uuid; v_ct uuid; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_ten text; v_ghi text;
        v_dong uuid[]; v_nguoi uuid[]; n uuid; v_so_ngay int; d jsonb := coalesce(p_du_lieu, '{}'); v_lap date;
begin
  select * into s from public.ban_ghi where id = p_sx;
  -- 296: từ deal — quyền bàn giao của deal, chỉ đơn phát sinh, trên thẻ Sản xuất của deal
  if found and (select ma from public.module where id = s.module_id) = 'crm' then
    if not public.co_quyen_ban_ghi(p_sx, 'ban_giao') then raise exception 'Cần quyền "Bàn giao Sản xuất / Lắp đặt" của deal' using errcode = '42501'; end if;
    if p_kieu is distinct from 'phat_sinh' then raise exception 'Từ deal chỉ tạo được đơn phát sinh — đặt xưởng khác do xưởng làm'; end if;
    p_sx := public.the_sx_cua_deal(p_sx);
    if p_sx is null then raise exception 'Deal chưa bàn giao Sản xuất'; end if;
    select * into s from public.ban_ghi where id = p_sx for update;
  else
    perform 1 from public.ban_ghi where id = p_sx for update;
    if not found or not public.co_quyen_ban_ghi(p_sx, 'dat_xuong') then raise exception 'Cần quyền "Đơn phát sinh / Đặt xưởng khác" của thẻ Sản xuất' using errcode = '42501'; end if;
  end if;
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
  v_lap := coalesce(dl.ngay_lap, s.ngay_lap);   -- 296: ngày lắp theo deal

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
          v_pt, tv.phong_ban_id, tv.khu_vuc_id, v_lap - v_so_ngay, s.uu_tien, coalesce(public.toi(), s.nguoi_tao),
          case when p_kieu = 'phat_sinh' then s.doi_tac_id when dl.id is not null and v_ct = dl.cong_ty_id then dl.doi_tac_id end,
          v_lap, s.truong)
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

commit;
