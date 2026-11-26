-- 350: SỬA SAU CODEX HẬU KIỂM PR #25 (T-474): 6 CHẶN trong 050 lương + nợ T-473 cùng hàm. Không sửa migration cũ.
--   Thân hàm = bản 050 nguyên văn + khối sửa đánh dấu `-- 350 (Cx)` / `-- 350 (T-473 n)` (để chép sang 353 / 367 sau này).
--   C1  tinh_lai_phieu: ngưỡng 14 đếm NGÀY làm việc nghỉ không hưởng lương (tách khỏi CÔNG v_kl dùng trừ lương). Nghỉ trọn ngày
--       có công > 0 và không phải ngày lễ = 1 ngày (không đếm trùng khi hai đơn chồng nhau); đơn nửa ngày vẫn tính theo so_ngay (0,5).
--   C2  tinh_lai_phieu: người CHUYỂN đi không bị loại khỏi BH chỉ vì đoạn làm ở công ty cũ không có công hưởng lương (L3: đóng cả tháng).
--   C3  tinh_ky_luong / tinh_lai_phieu: p_lay_lai_ho_so NULL = false (NULL không được lách cổng quyền / nhật ký TINH_LAI_HO_SO).
--   C4  chot_ky_luong: kiểm nguồn đổi xét cả nhân viên có vị trí ở công ty trong tháng nhưng chưa có phiếu; và đối chiếu tập người đủ
--       điều kiện nhận lương với tập phiếu (lệch → Tính lại).
--   C5  chot_ky_luong: kiểm nguồn thêm cấu hình tiền của công ty (ty_le_tnld, vung_luong của công ty và khu vực) + lịch làm việc + ngày lễ
--       (T-473 3) + vị trí thanh_vien ở công ty KHÁC cùng HST của người có dòng ở công ty này (chuỗi chuyển công ty). Trigger nhật ký mới
--       cho ngay_le (chỉ khi người dùng thêm / xoá trực tiếp, không ghi lúc chép ngày lễ mẫu cho công ty mới).
--   C6  chot_ky_luong: mốc tách nhiệm tính THEO TỪNG NGƯỜI CÓ PHIẾU = lần chốt gần nhất, do người KHÁC, của một kỳ trước mà người đó có phiếu;
--       chưa có thì xét toàn bộ lịch sử. Người sửa không dời được mốc bằng cách tự chốt kỳ trước không có phiếu của người đó.
--   T-473 (2) tinh_lai_phieu: công chuẩn lấy theo lịch HIỆN TẠI (kỳ mở lúc áp 050 giữ cong_chuan cũ khi sửa phiếu).
--   T-473 (4) huy_don_nghi: "ngày mai trở đi" tính theo giờ Việt Nam (Asia/Ho_Chi_Minh), không theo current_date của phiên (UTC).
--   cho_nghi_viec (049, bổ sung T-474): khoá ky_luong FOR SHARE (thứ tự cong_ty_id, thang) trước thang_da_chot; giữ chữ ký và quyền EXECUTE.
--   Backend: routes/lich.js MAC_DINH thứ Bảy 1 (T-473 6).  Để nợ: T-473 (5) mốc now() = giờ bắt đầu giao dịch (tinh_luc / duyet_luc / huy_luc).
begin;

-- ═════════════ 1. tinh_lai_phieu (C1, C2, C3, T-473 2) ═════════════
create or replace function public.tinh_lai_phieu(p_ky uuid, p_nv uuid, p_lay_lai_ho_so boolean default false) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; bh public.tham_so_bao_hiem; ts public.chinh_sach_thue_tncn; rt public.nhan_vien_rieng_tu; n public.nhan_vien; p public.phieu_luong;
  v_cuoi date; v_tv_tu date; v_tv_den date; v_vung smallint; v_ltt numeric; w_tu date; w_den date;
  v_lv numeric := 0; v_kl numeric := 0; v_cl numeric := 0; v_cho int; v_hl numeric; v_ltc numeric;
  v_nen numeric; v_nen_bhxh numeric; v_nen_bhtn numeric; v_bh_nld numeric := 0; v_bh_dn numeric := 0; v_kpcd numeric := 0; v_dp numeric := 0;
  v_tnld numeric; v_bhtn boolean; v_an numeric; v_an_vuot numeric; v_htn numeric; v_thu numeric;
  v_npt int; v_cach text; v_tnct numeric; v_thue numeric; v_cb text[] := '{}';
  v_ngay_kl numeric := 0; v_cc numeric;   -- 350 (C1) số NGÀY nghỉ không hưởng lương cho ngưỡng 14; 350 (T-473 2) công chuẩn theo lịch hiện tại
  v_chup jsonb; v_khong_lv numeric; v_chuyen_di boolean := false; v_chuyen_den boolean := false; v_cty_cu text; w_den_bh date;
begin
  select * into k from public.ky_luong where id = p_ky;
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;
  select * into bh from public.tham_so_bao_hiem where tu_ngay <= k.thang order by tu_ngay desc limit 1;
  select * into ts from public.chinh_sach_thue_tncn where tu_ngay <= k.thang order by tu_ngay desc limit 1;
  select coalesce(ty_le_tnld, bh.dn_tnld) into v_tnld from public.cong_ty where id = k.cong_ty_id;
  select * into n from public.nhan_vien where id = p_nv;
  select * into rt from public.nhan_vien_rieng_tu where nhan_vien_id = p_nv;
  select * into p from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = p_nv;

  -- 050 LUONG-1: chỉ kỳ ĐÃ TỪNG CHỐT (mở chốt lại) mới giữ ảnh chụp hồ sơ của phiếu đã có (ô còn trống mới đọc hồ sơ hiện tại);
  -- kỳ chưa từng chốt luôn lấy hồ sơ hiện tại. p_lay_lai_ho_so do tinh_ky_luong kiểm quyền (quản trị HST).
  if p.id is not null and not coalesce(p_lay_lai_ho_so, false) and k.lan_chot_dau_luc is not null then   -- 350 (C3): NULL = false
    -- phiếu từ trước 050 chưa có ảnh chụp: dựng từ các cột đã chụp sẵn (cờ BH / thuế khác thì đọc hồ sơ hiện tại một lần)
    v_chup := coalesce(p.ho_so_chup, jsonb_build_object('luong', nullif(p.luong_thoa_thuan, 0),
      'muc_dong_bhxh', nullif(p.muc_dong_bh, 0), 'cach_tinh_thue', p.cach_tinh_thue));
    rt.luong := coalesce((v_chup ->> 'luong')::numeric, rt.luong);
    rt.muc_dong_bhxh := coalesce((v_chup ->> 'muc_dong_bhxh')::numeric, rt.muc_dong_bhxh);
    rt.cach_tinh_thue := coalesce(v_chup ->> 'cach_tinh_thue', rt.cach_tinh_thue);
    rt.cam_ket_08 := coalesce((v_chup ->> 'cam_ket_08')::boolean, rt.cam_ket_08);
    rt.doan_vien_cong_doan := coalesce((v_chup ->> 'doan_vien_cong_doan')::boolean, rt.doan_vien_cong_doan);
    rt.lao_dong_nuoc_ngoai := coalesce((v_chup ->> 'lao_dong_nuoc_ngoai')::boolean, rt.lao_dong_nuoc_ngoai);
  end if;

  -- thời gian thuộc công ty trong tháng
  select min(tu_ngay), max(coalesce(den_ngay, 'infinity'::date)) into v_tv_tu, v_tv_den
  from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = k.cong_ty_id and tu_ngay <= v_cuoi and (den_ngay is null or den_ngay >= k.thang);
  select coalesce(kv.vung_luong, ct.vung_luong) into v_vung
  from public.thanh_vien tv join public.cong_ty ct on ct.id = tv.cong_ty_id left join public.khu_vuc kv on kv.id = tv.khu_vuc_id
  where tv.nhan_vien_id = p_nv and tv.cong_ty_id = k.cong_ty_id and tv.tu_ngay <= v_cuoi order by tv.tu_ngay desc limit 1;
  select muc_thang into v_ltt from public.luong_toi_thieu_vung where vung = v_vung and tu_ngay <= k.thang order by tu_ngay desc limit 1;
  w_tu := greatest(k.thang, n.ngay_vao, v_tv_tu);
  w_den := least(v_cuoi, coalesce(n.ngay_nghi, v_cuoi), v_tv_den);

  if w_den >= w_tu then
    v_lv := public.cong_trong_khoang(k.cong_ty_id, w_tu, w_den, false);
    select coalesce(sum(case when d.nua_ngay is not null then least(d.so_ngay, public.cong_trong_khoang(k.cong_ty_id, d.tu_ngay, d.tu_ngay, true))   -- 350 (CHẶN 1 Codex): nửa ngày theo lịch / ngày lễ HIỆN TẠI (ngày nghỉ, ngày lễ thì không trừ)
                        else public.cong_trong_khoang(k.cong_ty_id, greatest(d.tu_ngay, w_tu), least(d.den_ngay, w_den), true) end)
                    filter (where d.loai in ('khong_luong', 'om_dau', 'thai_san')), 0),
           coalesce(sum(case when d.nua_ngay is not null then least(d.so_ngay, public.cong_trong_khoang(k.cong_ty_id, d.tu_ngay, d.tu_ngay, true))   -- 350 (CHẶN 1 Codex): nửa ngày theo lịch / ngày lễ HIỆN TẠI (ngày nghỉ, ngày lễ thì không trừ)
                        else public.cong_trong_khoang(k.cong_ty_id, greatest(d.tu_ngay, w_tu), least(d.den_ngay, w_den), true) end)
                    filter (where d.loai in ('phep_nam', 'viec_rieng')), 0)
      into v_kl, v_cl
    from public.don_nghi d
    where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.tu_ngay <= w_den and d.den_ngay >= w_tu;
    -- 350 (C1): số NGÀY (không phải công) nghỉ không hưởng lương trong [w_tu, w_den] cho ngưỡng 14. Nghỉ trọn ngày: mỗi ngày làm việc
    -- (công > 0, không phải ngày lễ) có ít nhất một đơn phủ = 1 ngày (hai đơn chồng nhau không đếm trùng). Nửa ngày: theo so_ngay (0,5) nhưng
    -- không quá công của ngày đó theo lịch hiện tại (ngày nghỉ / ngày lễ = 0) — cùng quy tắc với v_kl / v_cl (CHẶN 1 Codex).
    select coalesce(count(*), 0) into v_ngay_kl
    from generate_series(w_tu, w_den, interval '1 day') g(x)
    where public.ngay_lam_viec_trong_khoang(k.cong_ty_id, g.x::date, g.x::date) = 1
      and exists (select 1 from public.don_nghi d
                  where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.nua_ngay is null
                    and d.loai in ('khong_luong', 'om_dau', 'thai_san') and d.tu_ngay <= g.x::date and d.den_ngay >= g.x::date);
    v_ngay_kl := v_ngay_kl + coalesce((select sum(least(d.so_ngay, public.cong_trong_khoang(k.cong_ty_id, d.tu_ngay, d.tu_ngay, true))) from public.don_nghi d
                  where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.nua_ngay is not null
                    and d.loai in ('khong_luong', 'om_dau', 'thai_san') and d.tu_ngay between w_tu and w_den), 0);
  end if;
  select count(*) into v_cho from public.don_nghi
  where nhan_vien_id = p_nv and cong_ty_id = k.cong_ty_id and trang_thai = 'cho_duyet' and tu_ngay <= v_cuoi and den_ngay >= k.thang;

  v_hl := greatest(v_lv - v_kl, 0);
  -- 350 (T-473 2): công chuẩn theo lịch HIỆN TẠI. Kỳ đang mở lúc áp 050 (lịch thứ Bảy đổi 0,5 → 1) giữ cong_chuan cũ khi chỉ sửa một phiếu.
  v_cc := public.cong_trong_khoang(k.cong_ty_id, k.thang, v_cuoi, false);   -- phiếu đang sửa theo lịch hiện tại; cả kỳ chốt sau khi Tính lại
  if v_cc <= 0 then v_cc := k.cong_chuan; end if;
  -- 350 (N3): KHÔNG ghi lại ky_luong.cong_chuan ở đây: sửa một phiếu mà đổi công chuẩn của CẢ kỳ thì các phiếu khác vẫn theo số cũ.
  -- cong_chuan chỉ đổi ở tinh_ky_luong (tính lại cả kỳ); chot_ky_luong chặn khi cong_chuan đã lưu lệch lịch hiện tại.
  v_ltc := round(coalesce(rt.luong, 0) * v_hl / v_cc);

  -- 050 LUONG-2: số ngày làm việc không làm = ngày làm việc ngoài khoảng [vào, nghỉ / hết vị trí] của tháng + nghỉ không hưởng lương
  -- L4: đếm theo NGÀY làm việc (thứ Bảy như ngày thường). L3: người CHUYỂN đi (dòng ở công ty này hết giữa tháng, cùng người có dòng
  -- ở công ty khác cùng HST bắt đầu đúng ngày hôm sau) vẫn đóng cả tháng ở đây → ngày sau khi rời không tính là "không làm việc".
  select exists (select 1 from public.thanh_vien a join public.thanh_vien b on b.nhan_vien_id = a.nhan_vien_id and b.cong_ty_id <> a.cong_ty_id
                   and b.tu_ngay = a.den_ngay + 1
                 join public.cong_ty ca on ca.id = a.cong_ty_id join public.cong_ty cb on cb.id = b.cong_ty_id and cb.he_sinh_thai_id = ca.he_sinh_thai_id
                 where a.nhan_vien_id = p_nv and a.cong_ty_id = k.cong_ty_id and a.den_ngay >= k.thang and a.den_ngay < v_cuoi)
    into v_chuyen_di;
  -- L3: người chuyển ĐẾN (dòng ở công ty này bắt đầu giữa tháng, đúng ngày sau khi dòng ở công ty khác cùng HST hết) → BH đã đóng ở công ty cũ
  select cc.ten into v_cty_cu
  from public.thanh_vien b join public.thanh_vien a on a.nhan_vien_id = b.nhan_vien_id and a.cong_ty_id <> b.cong_ty_id and a.den_ngay = b.tu_ngay - 1
    join public.cong_ty cc on cc.id = a.cong_ty_id join public.cong_ty cb on cb.id = b.cong_ty_id and cb.he_sinh_thai_id = cc.he_sinh_thai_id
  where b.nhan_vien_id = p_nv and b.cong_ty_id = k.cong_ty_id and b.tu_ngay > k.thang and b.tu_ngay <= v_cuoi
    -- quay lại công ty này trong cùng tháng (A→B→A): công ty này đã có đoạn trước trong tháng → đây là nơi đóng BH, không phải nơi "chuyển đến"
    and not exists (select 1 from public.thanh_vien r where r.nhan_vien_id = p_nv and r.cong_ty_id = k.cong_ty_id and r.id <> b.id
                    and r.tu_ngay < b.tu_ngay and (r.den_ngay is null or r.den_ngay >= k.thang))
  order by b.tu_ngay desc limit 1;
  v_chuyen_den := v_cty_cu is not null;
  w_den_bh := case when v_chuyen_di then v_cuoi else w_den end;
  v_khong_lv := public.ngay_lam_viec_trong_khoang(k.cong_ty_id, k.thang, v_cuoi)
              - case when w_den_bh >= w_tu then public.ngay_lam_viec_trong_khoang(k.cong_ty_id, w_tu, w_den_bh) else 0 end
              + v_ngay_kl;   -- 350 (C1): ngày, không phải công (v_kl)

  -- Bảo hiểm bắt buộc: không đóng khi không làm việc và không hưởng lương từ 14 ngày làm việc trở lên trong tháng
  -- (quy tắc chú thích ở 012; anh Hùng 20/11: L1 ngày trước vào / sau nghỉ tính vào 14 ngày; L2 BHYT chung ngưỡng với BHXH / BHTN; L3 chuyển công ty → công ty cũ đóng)
  v_nen := coalesce(rt.muc_dong_bhxh, 0);
  v_bhtn := not coalesce(rt.lao_dong_nuoc_ngoai, false);   -- lao động nước ngoài không thuộc diện BHTN
  if v_chuyen_den then
    v_cb := array_append(v_cb, 'Chuyển từ ' || v_cty_cu || ' giữa tháng: bảo hiểm tháng này đóng ở công ty cũ');
  elsif v_khong_lv >= 14 then
    v_cb := array_append(v_cb, 'Không làm việc và không hưởng lương từ 14 ngày làm việc (chưa vào / đã nghỉ / nghỉ không lương): không đóng bảo hiểm tháng này');
  elsif v_hl > 0 or v_chuyen_di then   -- 350 (C2): người chuyển đi đóng cả tháng dù đoạn làm ở đây không có công hưởng lương
    v_nen_bhxh := least(v_nen, 20 * bh.luong_co_so);
    v_nen_bhtn := case when v_bhtn then least(v_nen, 20 * coalesce(v_ltt, v_nen)) else 0 end;
    v_bh_nld := round(v_nen_bhxh * (bh.nld_bhxh + bh.nld_bhyt) / 100 + v_nen_bhtn * bh.nld_bhtn / 100);
    v_bh_dn := round(v_nen_bhxh * (bh.dn_bhxh + v_tnld + bh.dn_bhyt) / 100 + v_nen_bhtn * bh.dn_bhtn / 100);
    v_kpcd := round(v_nen_bhxh * bh.dn_kpcd / 100);
    if coalesce(rt.doan_vien_cong_doan, false) then v_dp := least(round(v_nen_bhxh * bh.nld_doan_phi / 100), bh.tran_doan_phi); end if;
  end if;

  -- Thuế: tiền ăn giữa ca vượt trần và lương/thưởng chịu thuế; trừ BH bắt buộc và hưu trí tự nguyện (trong trần)
  v_an := coalesce(p.tien_an_giua_ca, 0);
  v_an_vuot := greatest(v_an - ts.tran_an_giua_ca, 0);
  v_htn := coalesce(p.huu_tri_tu_nguyen, 0);
  if v_an_vuot > 0 then v_cb := array_append(v_cb, 'Tiền ăn giữa ca vượt ' || replace(to_char(ts.tran_an_giua_ca, 'FM999,999,999'), ',', '.') || ' đ: phần vượt tính thuế'); end if;
  if v_htn > ts.tran_huu_tri_tu_nguyen then v_cb := array_append(v_cb, 'Hưu trí tự nguyện chỉ được trừ thuế ' || replace(to_char(ts.tran_huu_tri_tu_nguyen, 'FM999,999,999'), ',', '.') || ' đ'); end if;
  select count(*) into v_npt from public.nguoi_phu_thuoc
  where nhan_vien_id = p_nv and giam_tru_tu <= k.thang and (giam_tru_den is null or giam_tru_den >= k.thang);
  v_cach := coalesce(rt.cach_tinh_thue, 'luy_tien');
  v_tnct := greatest(v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.thuong, 0) + v_an_vuot - v_bh_nld - least(v_htn, ts.tran_huu_tri_tu_nguyen), 0);
  v_thue := case when v_cach = 'khau_tru' and coalesce(rt.cam_ket_08, false) then 0
                 else (public.tinh_thue_tncn(v_tnct, v_npt, v_cach, k.thang) ->> 'thue')::numeric end;

  if rt.luong is null then v_cb := array_append(v_cb, 'Chưa có lương thoả thuận'); end if;
  if rt.muc_dong_bhxh is null and (v_hl > 0 or v_chuyen_di) then v_cb := array_append(v_cb, 'Chưa có mức đóng BHXH'); end if;   -- 350 (C2)
  if v_vung is null then v_cb := array_append(v_cb, 'Chưa gán vùng lương tối thiểu');
  elsif v_nen > 0 and v_nen < v_ltt then v_cb := array_append(v_cb, 'Mức đóng BHXH dưới lương tối thiểu vùng'); end if;
  if v_cho > 0 then v_cb := array_append(v_cb, (v_cho || ' đơn nghỉ trong tháng chưa duyệt')); end if;

  v_thu := v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.phu_cap_khong_chiu_thue, 0) + coalesce(p.thuong, 0) + v_an;
  insert into public.phieu_luong as x (ky_luong_id, nhan_vien_id, luong_thoa_thuan, muc_dong_bh, cong_lam_viec, nghi_co_luong, nghi_khong_luong,
    cong_huong_luong, luong_theo_cong, bh_nld, bh_dn, kpcd, doan_phi, so_npt, cach_tinh_thue, thu_nhap_chiu_thue, thue_tncn, thuc_linh, chi_phi_dn, canh_bao,
    ho_so_chup)
  values (p_ky, p_nv, coalesce(rt.luong, 0), v_nen, v_lv, v_cl, v_kl, v_hl, v_ltc, v_bh_nld, v_bh_dn, v_kpcd, v_dp, v_npt, v_cach, v_tnct, v_thue,
    v_thu - v_bh_nld - v_dp - v_htn - v_thue - coalesce(p.khau_tru_khac, 0),
    v_thu + v_bh_dn + v_kpcd,
    v_cb,
    jsonb_build_object('luong', rt.luong, 'muc_dong_bhxh', rt.muc_dong_bhxh, 'cach_tinh_thue', v_cach,   -- trống (null) chỉ với lương / mức đóng; cờ và cách tính thuế lưu giá trị hiệu lực
      'cam_ket_08', coalesce(rt.cam_ket_08, false), 'doan_vien_cong_doan', coalesce(rt.doan_vien_cong_doan, false),
      'lao_dong_nuoc_ngoai', coalesce(rt.lao_dong_nuoc_ngoai, false)))
  on conflict (ky_luong_id, nhan_vien_id) do update set
    luong_thoa_thuan = excluded.luong_thoa_thuan, muc_dong_bh = excluded.muc_dong_bh, cong_lam_viec = excluded.cong_lam_viec,
    nghi_co_luong = excluded.nghi_co_luong, nghi_khong_luong = excluded.nghi_khong_luong, cong_huong_luong = excluded.cong_huong_luong,
    luong_theo_cong = excluded.luong_theo_cong, bh_nld = excluded.bh_nld, bh_dn = excluded.bh_dn, kpcd = excluded.kpcd, doan_phi = excluded.doan_phi,
    so_npt = excluded.so_npt, cach_tinh_thue = excluded.cach_tinh_thue, thu_nhap_chiu_thue = excluded.thu_nhap_chiu_thue,
    thue_tncn = excluded.thue_tncn, thuc_linh = excluded.thuc_linh, chi_phi_dn = excluded.chi_phi_dn,
    ho_so_chup = excluded.ho_so_chup,
    canh_bao = excluded.canh_bao || case when excluded.thuc_linh < 0 then array['Thực lĩnh âm — kiểm tra khấu trừ'] else '{}' end;
end $$;

-- ═════════════ 2. tinh_ky_luong (C3) ═════════════
create or replace function public.tinh_ky_luong(p_cong_ty uuid, p_thang date, p_lay_lai_ho_so boolean default false) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date; v_cuoi date; v_cc numeric; v_id uuid; v_nv uuid; k public.ky_luong;
begin
  p_lay_lai_ho_so := coalesce(p_lay_lai_ho_so, false);   -- 350 (C3): NULL = false, không lách được cổng quyền / nhật ký TINH_LAI_HO_SO
  if not public.co_quyen(p_cong_ty, 'luong.tinh') then raise exception 'Không có quyền tính lương' using errcode = '42501'; end if;
  v_cuoi := (v_thang + interval '1 month - 1 day')::date;
  v_cc := public.cong_trong_khoang(p_cong_ty, v_thang, v_cuoi, false);
  if v_cc <= 0 then raise exception 'Lịch làm việc không có ngày công nào trong tháng'; end if;

  select id into v_id from public.ky_luong where cong_ty_id = p_cong_ty and thang = v_thang;
  if v_id is null then
    insert into public.ky_luong (cong_ty_id, thang, cong_chuan) values (p_cong_ty, v_thang, v_cc) returning id into v_id;
  else
    k := public.kiem_ky_mo(v_id);
    -- 050: kỳ đã từng chốt → lấy lại hồ sơ mới chỉ do quản trị HST, có nhật ký; kỳ chưa từng chốt: cờ không cần (đã luôn lấy hồ sơ mới)
    if p_lay_lai_ho_so and k.lan_chot_dau_luc is not null then
      if not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
        raise exception 'Kỳ này đã từng chốt: chỉ quản trị hệ sinh thái mới được tính lại theo hồ sơ mới' using errcode = '42501';
      end if;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id)
      select auth.uid(), 'ky_luong', v_id::text, 'TINH_LAI_HO_SO', jsonb_build_object('thang', v_thang), p_cong_ty, c.he_sinh_thai_id, public.toi()
      from public.cong_ty c where c.id = p_cong_ty;
    end if;
    update public.ky_luong set cong_chuan = v_cc, tinh_luc = now() where id = v_id;
  end if;

  delete from public.phieu_luong pl where pl.ky_luong_id = v_id and not exists (
    select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.nhan_vien_id = pl.nhan_vien_id and tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_cuoi
      and (tv.den_ngay is null or tv.den_ngay >= v_thang) and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= v_thang));
  for v_nv in
    select distinct tv.nhan_vien_id from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= v_thang)
      and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= v_thang)
  loop
    perform public.tinh_lai_phieu(v_id, v_nv, p_lay_lai_ho_so);
  end loop;
  return v_id;
end $$;

-- ═════════════ 3. chot_ky_luong (C4, C5, C6, T-473 3) ═════════════
create or replace function public.chot_ky_luong(p_ky uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; v_toi uuid := public.toi(); v_cuoi date;
begin
  k := public.kiem_ky_mo(p_ky);   -- khoá hàng ky_luong (FOR UPDATE) + kiểm quyền + kỳ chưa chốt
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;

  -- 050 tách nhiệm: quản trị HST của công ty này được miễn
  if not exists (select 1 from public.cong_ty c where c.id = k.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    if exists (select 1 from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = v_toi) then
      raise exception 'Không tự chốt kỳ có phiếu lương của chính mình' using errcode = '42501';
    end if;
    -- 350 (C6): mốc tính THEO TỪNG NGƯỜI có phiếu = lần chốt gần nhất, do người KHÁC, của một kỳ trước (cùng công ty) mà người đó có phiếu;
    -- chưa có lần nào thì xét toàn bộ lịch sử. (050 lấy chot_luc của kỳ liền trước: người sửa tự chốt kỳ trước không có phiếu của người
    -- bị sửa là dời được mốc qua lần sửa.) Mở chốt không đặt lại mốc: lần chốt lấy từ nhật ký CHOT, không phải ky_luong.chot_luc.
    if exists (select 1 from public.nhat_ky_tien t
               where t.nguoi_nv = v_toi
                 and t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky)
                 and t.luc > coalesce(   -- lần sửa PHẢI sau lần chốt của người khác mới tính; bằng nhau chỉ xảy ra khi cùng một giao dịch (now() không đổi)
                   (select max(n.luc) from public.nhat_ky n join public.ky_luong x on x.id::text = n.ban_ghi_id
                    where n.bang = 'ky_luong' and n.hanh_dong = 'CHOT' and x.cong_ty_id = k.cong_ty_id and x.thang < k.thang
                      and n.nguoi is distinct from auth.uid()
                      and exists (select 1 from public.phieu_luong pl where pl.ky_luong_id = x.id and pl.nhan_vien_id = t.nhan_vien_id)),
                   '-infinity'::timestamptz)) then
      raise exception 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ' using errcode = '42501';
    end if;
  end if;

  -- 050 dữ liệu nguồn đổi sau lần tính gần nhất → phải Tính lại (áp cho cả quản trị HST)
  if exists (select 1 from public.don_nghi d
             where d.cong_ty_id = k.cong_ty_id and d.tu_ngay <= v_cuoi and d.den_ngay >= k.thang
               and ((d.trang_thai = 'da_duyet' and d.duyet_luc > k.tinh_luc) or d.huy_luc > k.tinh_luc))
     -- 350 (N3): công chuẩn đã lưu của kỳ lệch lịch hiện tại (đổi lịch theo đường không ghi nhật ký, hoặc kỳ mở lúc áp 050) → phải Tính lại cả kỳ
     or k.cong_chuan is distinct from public.cong_trong_khoang(k.cong_ty_id, k.thang, v_cuoi, false)
     or exists (select 1 from public.nhat_ky_tien t
                where t.luc > k.tinh_luc and t.bang <> 'phieu_luong'
                  and (t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky)
                       -- 350 (C4): cả người có vị trí ở công ty trong tháng nhưng chưa có phiếu (vd. ngày vào nhập nhầm sau cuối tháng, sửa lại sau lần Tính)
                       or t.nhan_vien_id in (select tv.nhan_vien_id from public.thanh_vien tv where tv.cong_ty_id = k.cong_ty_id
                                             and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= k.thang))))
     -- 350 (C4): tập người đủ điều kiện nhận lương (cùng điều kiện với tinh_ky_luong) khác tập phiếu → phải Tính lại
     or exists (select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
                where tv.cong_ty_id = k.cong_ty_id and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= k.thang)
                  and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= k.thang)
                  and not exists (select 1 from public.phieu_luong pl where pl.ky_luong_id = p_ky and pl.nhan_vien_id = tv.nhan_vien_id))
     or exists (select 1 from public.phieu_luong pl where pl.ky_luong_id = p_ky and not exists (
                  select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
                  where tv.nhan_vien_id = pl.nhan_vien_id and tv.cong_ty_id = k.cong_ty_id and tv.tu_ngay <= v_cuoi
                    and (tv.den_ngay is null or tv.den_ngay >= k.thang) and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= k.thang)))
     or exists (select 1 from public.nhat_ky nk
                where nk.luc > k.tinh_luc
                  and (-- 050: vị trí thanh_vien của công ty
                       (nk.bang = 'thanh_vien' and nk.cong_ty_id = k.cong_ty_id)
                       -- 350 (T-473 3): vị trí ở công ty KHÁC cùng HST của người có dòng ở công ty này (chuỗi chuyển công ty: v_chuyen_di / v_chuyen_den)
                    or (nk.bang = 'thanh_vien' and nk.he_sinh_thai_id = (select c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id)
                        and nk.nhan_vien_id in (select tv.nhan_vien_id from public.thanh_vien tv where tv.cong_ty_id = k.cong_ty_id
                                                and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= k.thang)))
                       -- 350 (C5): cấu hình tiền của công ty dùng khi tính: tỷ lệ TNLĐ, vùng lương (công ty và khu vực)
                    or (nk.bang = 'cong_ty' and nk.cong_ty_id = k.cong_ty_id and nk.hanh_dong = 'UPDATE'
                        and ((nk.truoc -> 'ty_le_tnld') is distinct from (nk.sau -> 'ty_le_tnld')
                          or (nk.truoc -> 'vung_luong') is distinct from (nk.sau -> 'vung_luong')))
                    or (nk.bang = 'khu_vuc' and nk.cong_ty_id = k.cong_ty_id and nk.hanh_dong = 'UPDATE'
                        and (nk.truoc -> 'vung_luong') is distinct from (nk.sau -> 'vung_luong'))
                       -- 350 (T-473 3): lịch làm việc; ngày lễ nằm trong tháng của kỳ
                    or (nk.bang = 'lich_lam_viec' and nk.cong_ty_id = k.cong_ty_id)
                    or (nk.bang = 'ngay_le' and nk.cong_ty_id = k.cong_ty_id
                        and (coalesce(nk.sau, nk.truoc) ->> 'ngay')::date between k.thang and v_cuoi))) then
    if k.lan_chot_dau_luc is not null then
      raise exception 'Dữ liệu đã đổi sau lần tính (%) — kỳ này đã từng chốt nên Tính giữ số cũ; quản trị hệ sinh thái tính lại có lấy hồ sơ mới nếu cần',
        to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
    end if;
    raise exception 'Dữ liệu đã đổi sau lần tính (%) — bấm Tính lại trước khi chốt',
      to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
  end if;

  update public.ky_luong set trang_thai = 'da_chot', chot_luc = now(), nguoi_chot = v_toi,
    lan_chot_dau_luc = coalesce(lan_chot_dau_luc, now()) where id = p_ky;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'ky_luong', p_ky::text, 'CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, c.he_sinh_thai_id
  from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

-- 350 (C5 / T-473 3): nhật ký cho ngay_le (trước đây không ghi). Chỉ khi người dùng thêm / xoá trực tiếp: pg_trigger_depth() = 0 loại
-- câu chép ngày lễ mẫu do trigger chep_ngay_le chạy khi tạo công ty (lồng trong trigger khác).
create trigger nhat_ky_ngay_le after insert or delete on public.ngay_le
  for each row when (pg_trigger_depth() = 0) execute function public.ghi_nhat_ky();

-- ═════════════ 4. huy_don_nghi (T-473 4) ═════════════
create or replace function public.huy_don_nghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_nghi; v_toi uuid := public.toi();
begin
  select * into d from public.don_nghi where id = p_id for update;
  -- 350 (T-473 4): hạn huỷ đơn đã duyệt = "ngày mai trở đi" theo giờ Việt Nam (không dùng current_date của phiên, là UTC)
  if not found or not (
       (d.nhan_vien_id = v_toi and (d.trang_thai = 'cho_duyet' or (d.trang_thai = 'da_duyet' and d.tu_ngay > (now() at time zone 'Asia/Ho_Chi_Minh')::date)))
    or (d.nhan_vien_id <> v_toi and d.trang_thai in ('cho_duyet', 'da_duyet')
        and public.co_quyen_tren_nv_tai(d.nhan_vien_id, d.cong_ty_id, 'nghi_phep.duyet'))) then
    raise exception 'Không huỷ được đơn này' using errcode = '42501';
  end if;
  perform 1 from public.ky_luong where cong_ty_id = d.cong_ty_id   -- 050
    and thang between date_trunc('month', d.tu_ngay)::date and date_trunc('month', d.den_ngay)::date order by thang for share;
  if public.thang_da_chot(d.cong_ty_id, d.tu_ngay, d.den_ngay) then raise exception 'Tháng này đã chốt lương'; end if;
  update public.don_nghi set trang_thai = 'da_huy', huy_luc = now() where id = p_id;
end $$;

-- ═════════════ 5. cho_nghi_viec (049): khoá ky_luong trước khi kiểm đã chốt ═════════════
create or replace function public.cho_nghi_viec(p_nv uuid, p_ngay date default (now() at time zone 'Asia/Ho_Chi_Minh')::date,
                                      p_cong_ty uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
-- "hôm nay" theo giờ Việt Nam (như bcn_hom_nay, 027): máy chủ CSDL chạy UTC, web gửi ngày theo giờ trình duyệt VN (soát V1)
declare v_ct uuid[]; c uuid; v_hom_nay constant date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.sua') then
    raise exception 'Không có quyền' using errcode = '42501';
  end if;
  if p_nv = public.toi() then
    raise exception 'Không tự cho mình nghỉ việc' using errcode = '42501';
  end if;
  if exists (select 1 from public.quan_tri_he_sinh_thai q
             where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri())) then
    raise exception 'Chỉ quản trị hệ sinh thái mới cho quản trị hệ sinh thái nghỉ việc' using errcode = '42501';
  end if;

  -- khoá hồ sơ: chuyen_cong_tac / cho_nghi_viec chạy song song trên cùng người không đọc lệch "còn vị trí nào" (soát N4)
  -- 350 (N1): FOR NO KEY UPDATE, không phải FOR UPDATE. tinh_ky_luong giữ ky_luong rồi chèn phiếu → khoá FK (KEY SHARE) trên đúng hàng nhan_vien này;
  -- FOR UPDATE xung đột với KEY SHARE nên cho_nghi_viec (giữ nhan_vien rồi chờ ky_luong FOR SHARE) và tinh_ky_luong (giữ ky_luong rồi chờ nhan_vien)
  -- chờ nhau (40P01). NO KEY UPDATE vẫn loại trừ nhau giữa chuyen_cong_tac / cho_nghi_viec (cùng người) mà không xung đột KEY SHARE,
  -- nên không còn vòng chờ; thứ tự khoá ky_luong (cong_ty_id, thang) giữ nguyên.
  perform 1 from public.nhan_vien where id = p_nv for no key update;
  -- ngày nghỉ tương lai: trước đây trạng thái "nghỉ việc" (mất danh tính) đặt NGAY dù ngày nghỉ còn xa → nay từ chối (soát N2)
  if p_ngay is null or p_ngay > v_hom_nay then
    raise exception 'Ngày nghỉ không được sau hôm nay — cho nghỉ vào đúng ngày đó';
  end if;

  -- vị trí đang làm vào ngày nghỉ = đã bắt đầu (tu_ngay <= p_ngay) và chưa kết thúc trước ngày nghỉ
  if p_cong_ty is not null then
    v_ct := array[p_cong_ty];
  else
    select coalesce(array_agg(distinct tv.cong_ty_id), '{}') into v_ct
    from public.thanh_vien tv
    where tv.nhan_vien_id = p_nv and tv.tu_ngay <= p_ngay and (tv.den_ngay is null or tv.den_ngay > p_ngay)
      and public.co_quyen_tren_nv_tai(p_nv, tv.cong_ty_id, 'nhan_vien.sua');
    if cardinality(v_ct) = 0 then
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and tu_ngay <= p_ngay
                     and (den_ngay is null or den_ngay > p_ngay)) then
        raise exception 'Người này không còn vị trí đang làm nào để cho nghỉ';
      end if;
      raise exception 'Không có quyền ở công ty người này đang làm' using errcode = '42501';
    end if;
  end if;

  foreach c in array v_ct loop
    if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = c)
       or not public.co_quyen_tren_nv_tai(p_nv, c, 'nhan_vien.sua') then
      raise exception 'Không có quyền ở công ty này' using errcode = '42501';
    end if;
    if exists (select 1 from public.thanh_vien
               where nhan_vien_id = p_nv and cong_ty_id = c and vai_tro = 'quan_tri'
                 and (den_ngay is null or den_ngay >= v_hom_nay))
       and not public.co_quyen(c, 'to_chuc.sua') then
      raise exception 'Không có quyền cho quản trị công ty nghỉ việc' using errcode = '42501';
    end if;
    if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = c
                   and tu_ngay <= p_ngay and (den_ngay is null or den_ngay > p_ngay)) then
      raise exception 'Người này không có vị trí đang làm ở công ty này vào ngày nghỉ';
    end if;
    -- vị trí sắp bắt đầu ở cùng công ty: đặt den_ngay = ngày nghỉ sẽ phạm check (den_ngay >= tu_ngay) → báo rõ (soát N1)
    if exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = c and tu_ngay > p_ngay) then
      raise exception 'Người này còn vị trí sắp bắt đầu ở công ty này — sửa vị trí đó trước khi cho nghỉ';
    end if;
  end loop;

  -- 350 (cho_nghi_viec): khoá các kỳ lương bị ảnh hưởng (FOR SHARE, thứ tự cố định cong_ty_id, thang — cùng thứ tự với tinh_ky_luong /
  -- chot_ky_luong, chốt giữ FOR UPDATE) TRƯỚC khi kiểm đã chốt, để chốt chạy đồng thời không lọt qua
  perform 1 from public.ky_luong
  where cong_ty_id = any (v_ct) and thang between date_trunc('month', p_ngay)::date and date_trunc('month', greatest(p_ngay, v_hom_nay))::date
  order by cong_ty_id, thang for share;
  foreach c in array v_ct loop
    if public.thang_da_chot(c, p_ngay, greatest(p_ngay, v_hom_nay)) then
      raise exception 'Đã chốt lương tháng của ngày nghỉ — chọn ngày sau kỳ đã chốt hoặc nhờ quản trị HST mở chốt';
    end if;
  end loop;

  update public.thanh_vien set den_ngay = p_ngay
  where nhan_vien_id = p_nv and cong_ty_id = any (v_ct) and tu_ngay <= p_ngay and (den_ngay is null or den_ngay > p_ngay);
  -- hết vị trí ở mọi công ty mới là nghỉ việc (mất danh tính, toi() null)
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and (den_ngay is null or den_ngay > p_ngay)) then
    update public.nhan_vien set trang_thai = 'nghi_viec', ngay_nghi = p_ngay where id = p_nv;
  end if;
end $$;

insert into public.schema_migrations (ten) values ('350_sua_luong_codex');
commit;
