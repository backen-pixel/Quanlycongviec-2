-- 581: chuyển hẳn sang công ty khác trong MỘT giao dịch (NS-1, PR #23) + công theo từng đoạn vị trí (lỗi tiền từ 012). Không sửa 050–580.
--   chuyen_han_cong_ty: mở vị trí ở công ty mới từ p_ngay bằng đúng chuyen_cong_tac (048: B2, vai trò, quản trị, không tự đổi vai mình…),
--          kết thúc MỌI vị trí đang hiệu lực (den_ngay trống hoặc >= p_ngay) ở các công ty KHÁC cùng HST vào ngày p_ngay − 1. Người gọi phải có
--          nhan_vien.sua trên người đó ở mỗi công ty cũ (vị trí cũ là quản trị công ty → thêm to_chuc.sua ở công ty đó), và ở công ty mới (do
--          chuyen_cong_tac kiểm), hoặc là quản trị HST của người đó. Không tự chuyển mình (trừ quản trị HST); quản trị HST khác HST chỉ do
--          chính quản trị HST đó; không nhận ngày trong tháng đã chốt lương ở công ty cũ / mới; khoá hàng nhan_vien; không đặt "nghỉ việc".
--          A.den_ngay = p_ngay − 1 và B.tu_ngay = p_ngay nên 050 (L3) tự áp: tháng đó công ty cũ đóng BH, công ty mới không.
--   tinh_lai_phieu: công làm việc / ngày nghỉ của công ty đếm theo TỪNG đoạn thanh_vien ở công ty đó (hàm phụ ngay_o_cong_ty), không theo
--          khoảng min–max; ngưỡng 14 ngày: ngày làm ở công ty khác cùng HST trong chuỗi chuyển (A→B→A, A→B) không tính là "không làm việc".
begin;

-- Các ngày trong tháng p_thang mà p_nv có vị trí (thanh_vien hiệu lực, trong khoảng ngày vào – ngày nghỉ): ở công ty p_cong_ty (p_khac = false)
-- hoặc ở các công ty KHÁC cùng HST (p_khac = true). Nội bộ.
create function public.ngay_o_cong_ty(p_cong_ty uuid, p_nv uuid, p_thang date, p_khac boolean default false) returns setof date
language sql stable security definer set search_path = '' as $$
  select d::date
  from generate_series(p_thang, (p_thang + interval '1 month - 1 day')::date, interval '1 day') d
  join public.nhan_vien n on n.id = p_nv
  where d::date >= n.ngay_vao and (n.ngay_nghi is null or d::date <= n.ngay_nghi)
    and exists (select 1 from public.thanh_vien tv join public.cong_ty c on c.id = tv.cong_ty_id
                where tv.nhan_vien_id = p_nv and tv.tu_ngay <= d::date and (tv.den_ngay is null or tv.den_ngay >= d::date)
                  and case when p_khac
                           then tv.cong_ty_id <> p_cong_ty and c.he_sinh_thai_id = (select x.he_sinh_thai_id from public.cong_ty x where x.id = p_cong_ty)
                           else tv.cong_ty_id = p_cong_ty end)
$$;

-- tinh_lai_phieu: thân hàm 350 (nguyên văn, gồm mọi khối `-- 350 (...)`) + các khối đánh dấu `-- 581` (công theo đoạn; ngưỡng 14 cho chuỗi chuyển).
-- Chỗ hai bên chồng nhau (C1 đếm ngày nghỉ không lương, nửa ngày theo lịch) được viết lại theo ĐOẠN vị trí và ghi `-- 350 (C1) + 581`.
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
  v_chup jsonb; v_khong_lv numeric; v_chuyen_di boolean := false; v_chuyen_den boolean := false; v_cty_cu text; v_quay_lai boolean := false;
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
  -- 581: công làm việc của công ty = tổng ngày trong TỪNG đoạn thanh_vien ở công ty này (giao tháng, ngày vào / nghỉ việc);
  -- không lấy khoảng min–max (trước đây A→B→A đếm cả ngày làm ở B, đoạn trống cũng được tính công)
  select coalesce(sum(public.cong_trong_khoang(k.cong_ty_id, x, x, false)), 0) into v_lv
  from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x;
  select coalesce(sum(t.c) filter (where t.loai in ('khong_luong', 'om_dau', 'thai_san')), 0),
         coalesce(sum(t.c) filter (where t.loai in ('phep_nam', 'viec_rieng')), 0)
    into v_kl, v_cl
  from (select d.loai,
               case when d.nua_ngay is not null
                    then (case when exists (select 1 from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x where x = d.tu_ngay)
                               then least(d.so_ngay, public.cong_trong_khoang(k.cong_ty_id, d.tu_ngay, d.tu_ngay, true)) else 0 end)   -- 581: nửa ngày chỉ khi ngày đó nằm trong đoạn ở công ty; 350 (CHẶN 1 Codex): và không quá công của ngày theo lịch / lễ HIỆN TẠI
                    else (select coalesce(sum(public.cong_trong_khoang(k.cong_ty_id, x, x, true)), 0)
                          from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x where x between d.tu_ngay and d.den_ngay) end as c
        from public.don_nghi d
        where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.tu_ngay <= v_cuoi and d.den_ngay >= k.thang) t;
  select count(*) into v_cho from public.don_nghi
  where nhan_vien_id = p_nv and cong_ty_id = k.cong_ty_id and trang_thai = 'cho_duyet' and tu_ngay <= v_cuoi and den_ngay >= k.thang;

  -- 350 (C1) + 581: số NGÀY (không phải công) nghỉ không hưởng lương cho ngưỡng 14, đếm trong các ĐOẠN vị trí ở công ty này (ngay_o_cong_ty), không theo min–max.
  -- Nghỉ trọn ngày: mỗi ngày làm việc (công > 0, không lễ) có ít nhất một đơn phủ = 1 ngày (hai đơn chồng nhau không đếm trùng).
  -- Nửa ngày: so_ngay (0,5) nhưng không quá công của ngày theo lịch hiện tại, chỉ khi ngày đó thuộc một đoạn ở công ty này.
  select coalesce(count(*), 0) into v_ngay_kl
  from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x
  where public.ngay_lam_viec_trong_khoang(k.cong_ty_id, x, x) = 1
    and exists (select 1 from public.don_nghi d
                where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.nua_ngay is null
                  and d.loai in ('khong_luong', 'om_dau', 'thai_san') and d.tu_ngay <= x and d.den_ngay >= x);
  v_ngay_kl := v_ngay_kl + coalesce((select sum(least(d.so_ngay, public.cong_trong_khoang(k.cong_ty_id, d.tu_ngay, d.tu_ngay, true))) from public.don_nghi d
                where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.nua_ngay is not null
                  and d.loai in ('khong_luong', 'om_dau', 'thai_san') and d.tu_ngay <= v_cuoi and d.tu_ngay >= k.thang
                  and exists (select 1 from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x where x = d.tu_ngay)), 0);

  v_hl := greatest(v_lv - v_kl, 0);
  -- 350 (T-473 2): công chuẩn theo lịch HIỆN TẠI (phiếu đang sửa); cả kỳ chốt sau khi Tính lại
  v_cc := public.cong_trong_khoang(k.cong_ty_id, k.thang, v_cuoi, false);
  if v_cc <= 0 then v_cc := k.cong_chuan; end if;
  -- 350 (N3): KHÔNG ghi lại ky_luong.cong_chuan ở đây; chỉ tinh_ky_luong đổi, chot_ky_luong chặn khi lệch lịch hiện tại.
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
  -- 581: quay lại công ty này trong tháng (A→B→A) cũng là "chuỗi chuyển": ngày làm ở công ty khác cùng HST không tính là "không làm việc"
  select exists (select 1 from public.thanh_vien b join public.thanh_vien a on a.nhan_vien_id = b.nhan_vien_id and a.cong_ty_id <> b.cong_ty_id and a.den_ngay = b.tu_ngay - 1
                   join public.cong_ty cc on cc.id = a.cong_ty_id join public.cong_ty cb on cb.id = b.cong_ty_id and cb.he_sinh_thai_id = cc.he_sinh_thai_id
                 where b.nhan_vien_id = p_nv and b.cong_ty_id = k.cong_ty_id and b.tu_ngay > k.thang and b.tu_ngay <= v_cuoi
                   and exists (select 1 from public.thanh_vien r where r.nhan_vien_id = p_nv and r.cong_ty_id = k.cong_ty_id and r.id <> b.id
                               and r.tu_ngay < b.tu_ngay and (r.den_ngay is null or r.den_ngay >= k.thang)))
    into v_quay_lai;
  v_khong_lv := public.ngay_lam_viec_trong_khoang(k.cong_ty_id, k.thang, v_cuoi)
              - (select count(*) from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x where public.ngay_lam_viec_trong_khoang(k.cong_ty_id, x, x) = 1)
              - case when v_chuyen_di or v_quay_lai
                     then (select count(*) from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, true) y
                           where public.ngay_lam_viec_trong_khoang(k.cong_ty_id, y, y) = 1
                             and y not in (select x from public.ngay_o_cong_ty(k.cong_ty_id, p_nv, k.thang, false) x)) else 0 end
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

-- chuyen_han_cong_ty
create function public.chuyen_han_cong_ty(
  p_nv uuid, p_cong_ty_moi uuid, p_ngay date, p_phong_ban uuid, p_khu_vuc uuid, p_chuc_danh uuid,
  p_vai_tro text, p_quan_ly uuid, p_ly_do text default null
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_ngay date := coalesce(p_ngay, (now() at time zone 'Asia/Ho_Chi_Minh')::date);   -- "hôm nay" theo giờ Việt Nam (như 049)
  v_hst uuid; v_ct uuid; v_admin boolean; v_cts uuid[] := '{}';   -- v_cts: các công ty cũ bị ảnh hưởng
begin
  select c.he_sinh_thai_id into v_hst from public.cong_ty c where c.id = p_cong_ty_moi;
  -- khoá hồ sơ; người ở HST khác hoặc không tồn tại: không nói gì thêm
  perform 1 from public.nhan_vien n where n.id = p_nv and n.he_sinh_thai_id = v_hst for no key update;   -- NO KEY UPDATE (không FOR UPDATE): tinh_ky_luong giữ ky_luong rồi chèn phiếu cần KEY SHARE trên nhan_vien; FOR UPDATE ở đây + chờ ky_luong FOR SHARE = vòng khoá 40P01
  if v_hst is null or not found then raise exception 'Không có quyền' using errcode = '42501'; end if;
  v_admin := public.la_quan_tri_hst_cua_nv(p_nv);
  if p_nv = public.toi() and not v_admin then
    raise exception 'Không tự chuyển công ty của chính mình' using errcode = '42501';
  end if;
  if exists (select 1 from public.quan_tri_he_sinh_thai q
             where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri())) then
    raise exception 'Chỉ quản trị hệ sinh thái mới chuyển công ty cho quản trị hệ sinh thái' using errcode = '42501';
  end if;

  -- mọi công ty KHÁC (cùng HST) mà người này còn vị trí từ ngày p_ngay trở đi
  for v_ct in
    select distinct tv.cong_ty_id from public.thanh_vien tv join public.cong_ty c on c.id = tv.cong_ty_id
    where tv.nhan_vien_id = p_nv and tv.cong_ty_id <> p_cong_ty_moi and c.he_sinh_thai_id = v_hst
      and (tv.den_ngay is null or tv.den_ngay >= v_ngay)
  loop
    if not v_admin then
      if not public.co_quyen_tren_nv_tai(p_nv, v_ct, 'nhan_vien.sua') then
        raise exception 'Không có quyền sửa người này ở công ty cũ — nhờ quản lý công ty đó hoặc quản trị hệ sinh thái chuyển' using errcode = '42501';
      end if;
      if exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = p_nv and tv.cong_ty_id = v_ct and tv.vai_tro = 'quan_tri'
                 and (tv.den_ngay is null or tv.den_ngay >= v_ngay)) and not public.co_quyen(v_ct, 'to_chuc.sua') then
        raise exception 'Người này là quản trị công ty cũ — cần quyền sửa tổ chức ở công ty đó' using errcode = '42501';
      end if;
    end if;
    if exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = p_nv and tv.cong_ty_id = v_ct and tv.tu_ngay >= v_ngay
               and (tv.den_ngay is null or tv.den_ngay >= v_ngay)) then
      raise exception 'Người này có vị trí ở công ty cũ bắt đầu từ ngày hiệu lực trở đi — chọn ngày muộn hơn';
    end if;
    v_cts := array_append(v_cts, v_ct);
  end loop;

  -- PR #26 Codex v1 (CHẶN 1 + NÊN SỬA 3): khoá FOR SHARE mọi kỳ lương bị ảnh hưởng (công ty cũ + mới, từ tháng của ngày hiệu lực trở đi, KỂ CẢ kỳ
  -- tương lai) theo thứ tự cố định (công ty, tháng) TRƯỚC khi kiểm đã chốt, giữ tới commit. Cùng cơ chế duyet_don_nghi (050): chot_ky_luong giữ
  -- FOR UPDATE nên chốt đang chạy thì ta chờ xong rồi thấy da_chot; ta đang chạy thì chốt chờ, rồi từ chối vì vị trí thanh_vien đổi sau tinh_luc (LUONG-3).
  perform 1 from public.ky_luong kl where kl.cong_ty_id = any (v_cts || p_cong_ty_moi) and kl.thang >= date_trunc('month', v_ngay)::date
  order by kl.cong_ty_id, kl.thang for share;
  if exists (select 1 from public.ky_luong kl where kl.cong_ty_id = any (v_cts) and kl.trang_thai = 'da_chot' and kl.thang >= date_trunc('month', v_ngay)::date) then
    raise exception 'Tháng này đã chốt lương ở công ty cũ';
  end if;
  if exists (select 1 from public.ky_luong kl where kl.cong_ty_id = p_cong_ty_moi and kl.trang_thai = 'da_chot' and kl.thang >= date_trunc('month', v_ngay)::date) then
    raise exception 'Tháng này đã chốt lương ở công ty mới';
  end if;

  -- mở vị trí mới: đúng mọi luật của chuyen_cong_tac (048), không chép lại
  perform public.chuyen_cong_tac(p_nv, p_cong_ty_moi, p_phong_ban, p_khu_vuc, p_chuc_danh, p_vai_tro, p_quan_ly, v_ngay, p_ly_do);
  -- đóng mọi vị trí đang hiệu lực ở công ty khác cùng HST vào ngày hôm trước
  update public.thanh_vien tv set den_ngay = v_ngay - 1
  where tv.nhan_vien_id = p_nv and tv.cong_ty_id <> p_cong_ty_moi and (tv.den_ngay is null or tv.den_ngay >= v_ngay)
    and tv.cong_ty_id in (select c.id from public.cong_ty c where c.he_sinh_thai_id = v_hst);
end $$;

revoke execute on function public.ngay_o_cong_ty(uuid, uuid, date, boolean) from public, anon, authenticated;
revoke execute on function public.chuyen_han_cong_ty(uuid, uuid, date, uuid, uuid, uuid, text, uuid, text) from public, anon;
grant execute on function public.chuyen_han_cong_ty(uuid, uuid, date, uuid, uuid, uuid, text, uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('581_chuyen_han_cong_ty');
commit;
