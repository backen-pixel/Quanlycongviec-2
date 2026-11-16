-- 012: Cập nhật tham số pháp lý tính lương theo văn bản mới nhất (tra ngày 16/11/2026).
--  • Thuế TNCN — Luật 109/2025/QH15 + NĐ 253/2026/NĐ-CP (hiệu lực 1/7/2026):
--      khấu trừ 10% chỉ bắt buộc khi trả từ 5 triệu/lần (trước 2 triệu);
--      tiền ăn giữa ca miễn thuế đến 1,2 triệu/tháng (trước 730 nghìn);
--      hưu trí tự nguyện / BH nhân thọ được trừ đến 3 triệu/tháng (trước 1 triệu).
--  • Bảo hiểm — Luật BHXH 2024 (từ 1/7/2025), Luật Việc làm 2025 + NĐ 374/2025 (BHTN từ 1/1/2026), NĐ 188/2025 (BHYT):
--      tách quỹ TNLĐ-BNN (0,5%, công ty được duyệt mức 0,3% thì chỉnh riêng); lao động nước ngoài không đóng BHTN.
--  • Công đoàn — Luật Công đoàn 2024, NĐ 105/2026 (KPCĐ 2%), QĐ 61/QĐ-TLĐ (đoàn phí đoàn viên 0,5% từ 1/7/2025, tối đa 10% lương cơ sở).
-- Chưa đưa vào: dự thảo thay NĐ 58/2020 (TNLĐ 0,3% chung từ 1/1/2027) — chưa ban hành.
begin;

-- ═════════════ 1. Thuế TNCN ═════════════
alter table public.chinh_sach_thue_tncn
  add column nguong_khau_tru numeric(14, 0),          -- trả từ mức này / lần mới bắt buộc khấu trừ 10%
  add column tran_an_giua_ca numeric(14, 0),          -- tiền ăn giữa ca trả bằng tiền: không chịu thuế đến mức này / tháng
  add column tran_huu_tri_tu_nguyen numeric(14, 0);   -- hưu trí tự nguyện, BH nhân thọ được trừ / tháng
update public.chinh_sach_thue_tncn set nguong_khau_tru = 2000000, tran_an_giua_ca = 730000, tran_huu_tri_tu_nguyen = 1000000;
alter table public.chinh_sach_thue_tncn
  alter column nguong_khau_tru set not null, alter column tran_an_giua_ca set not null, alter column tran_huu_tri_tu_nguyen set not null;

insert into public.chinh_sach_thue_tncn (tu_ngay, can_cu, giam_tru_ban_than, giam_tru_npt, thue_suat_khau_tru, thue_suat_khong_cu_tru,
  nguong_khau_tru, tran_an_giua_ca, tran_huu_tri_tu_nguyen)
select '2026-07-01', 'Luật Thuế TNCN 109/2025/QH15 · Nghị định 253/2026/NĐ-CP (khấu trừ 10% từ 5 triệu/lần, ăn giữa ca 1,2 triệu, hưu trí tự nguyện 3 triệu)',
  giam_tru_ban_than, giam_tru_npt, thue_suat_khau_tru, thue_suat_khong_cu_tru, 5000000, 1200000, 3000000
from public.chinh_sach_thue_tncn where tu_ngay = '2026-01-01';
insert into public.bac_thue_tncn (tu_ngay, bac, den, thue_suat)
select '2026-07-01', bac, den, thue_suat from public.bac_thue_tncn where tu_ngay = '2026-01-01';

create or replace function public.tinh_thue_tncn(p_thu_nhap numeric, p_so_npt int default 0, p_cach text default 'luy_tien',
  p_ngay date default current_date) returns jsonb
language plpgsql stable set search_path = '' as $$
declare cs public.chinh_sach_thue_tncn; v_gt numeric := 0; v_tn numeric; v_bac jsonb := '[]'; v_thue numeric;
begin
  if p_thu_nhap is null or p_thu_nhap < 0 or coalesce(p_so_npt, 0) < 0 or p_so_npt > 50 then
    raise exception 'Thu nhập hoặc số người phụ thuộc không hợp lệ';
  end if;
  if coalesce(p_cach, 'luy_tien') not in ('luy_tien', 'khau_tru', 'khong_cu_tru') then raise exception 'Cách tính thuế không hợp lệ'; end if;
  select * into cs from public.chinh_sach_thue_tncn where tu_ngay <= p_ngay order by tu_ngay desc limit 1;
  if not found then raise exception 'Chưa có biểu thuế cho ngày %', p_ngay; end if;

  if p_cach = 'khau_tru' then
    -- dưới ngưỡng / lần: không bắt buộc khấu trừ (người nhận tự quyết toán)
    v_tn := p_thu_nhap; v_thue := case when p_thu_nhap < cs.nguong_khau_tru then 0 else round(p_thu_nhap * cs.thue_suat_khau_tru / 100) end;
  elsif p_cach = 'khong_cu_tru' then
    v_tn := p_thu_nhap; v_thue := round(p_thu_nhap * cs.thue_suat_khong_cu_tru / 100);
  else
    v_gt := cs.giam_tru_ban_than + coalesce(p_so_npt, 0) * cs.giam_tru_npt;
    v_tn := greatest(p_thu_nhap - v_gt, 0);
    select coalesce(jsonb_agg(jsonb_build_object('bac', b.bac, 'tu', b.tu, 'den', b.den, 'thue_suat', b.thue_suat,
             'tien', t.tien, 'thue', round(t.tien * b.thue_suat / 100)) order by b.bac) filter (where t.tien > 0), '[]'),
           round(coalesce(sum(t.tien * b.thue_suat / 100), 0))
      into v_bac, v_thue
    from (select bac, den, thue_suat, coalesce(lag(den) over (order by bac), 0) as tu
          from public.bac_thue_tncn where tu_ngay = cs.tu_ngay) b
    cross join lateral (select greatest(least(v_tn, coalesce(b.den, v_tn)) - b.tu, 0) as tien) t;
  end if;
  return jsonb_build_object('ap_dung_tu', cs.tu_ngay, 'can_cu', cs.can_cu, 'cach', coalesce(p_cach, 'luy_tien'),
    'thu_nhap', p_thu_nhap, 'giam_tru', v_gt, 'thu_nhap_tinh_thue', v_tn, 'thue', v_thue, 'bac', v_bac,
    'nguong_khau_tru', cs.nguong_khau_tru);
end $$;


-- ═════════════ 2. Bảo hiểm & công đoàn ═════════════
-- dn_bhxh từ nay = hưu trí-tử tuất 14% + ốm đau-thai sản 3%; quỹ TNLĐ-BNN tách sang dn_tnld.
alter table public.tham_so_bao_hiem
  add column dn_tnld numeric(5, 2),
  add column nld_doan_phi numeric(5, 2),      -- đoàn phí, chỉ đoàn viên công đoàn
  add column tran_doan_phi numeric(14, 0);    -- đoàn phí tối đa / tháng
update public.tham_so_bao_hiem set dn_bhxh = 17, dn_tnld = 0.5, nld_doan_phi = 1, tran_doan_phi = 234000,
  can_cu = 'Lương cơ sở 2.340.000 (NĐ 73/2024) · NLĐ: BHXH 8%, BHYT 1,5%, BHTN 1%, đoàn phí 1% · DN: BHXH 14% + 3%, TNLĐ-BNN 0,5% (NĐ 58/2020), BHYT 3%, BHTN 1%, KPCĐ 2%'
where tu_ngay = '2024-07-01';
insert into public.tham_so_bao_hiem (tu_ngay, can_cu, luong_co_so, nld_bhxh, nld_bhyt, nld_bhtn, dn_bhxh, dn_bhyt, dn_bhtn, dn_kpcd,
  dn_tnld, nld_doan_phi, tran_doan_phi)
values ('2025-07-01', 'Luật BHXH 41/2024/QH15 · Luật Công đoàn 50/2024/QH15 · QĐ 61/QĐ-TLĐ: đoàn phí giảm còn 0,5% (tối đa 10% lương cơ sở)',
  2340000, 8, 1.5, 1, 17, 3, 1, 2, 0.5, 0.5, 234000);
update public.tham_so_bao_hiem set dn_bhxh = 17, dn_tnld = 0.5, nld_doan_phi = 0.5, tran_doan_phi = 253000,
  can_cu = 'Lương cơ sở 2.530.000 (NĐ 161/2026) · trần BHXH/BHYT 50.600.000 · BHTN theo Luật Việc làm 2025 + NĐ 374/2025 (trần 20 lần lương tối thiểu vùng) · KPCĐ 2% (NĐ 105/2026)'
where tu_ngay = '2026-07-01';
alter table public.tham_so_bao_hiem
  alter column dn_tnld set not null, alter column nld_doan_phi set not null, alter column tran_doan_phi set not null;

-- Công ty được cơ quan BHXH chấp thuận mức TNLĐ-BNN thấp hơn (0,3%) thì ghi riêng; null = theo quy định chung.
alter table public.cong_ty add column ty_le_tnld numeric(3, 1) check (ty_le_tnld in (0, 0.3, 0.5));
grant update (ty_le_tnld) on public.cong_ty to authenticated;

-- Hồ sơ riêng: đoàn viên công đoàn (trừ đoàn phí), lao động nước ngoài (không đóng BHTN).
alter table public.nhan_vien_rieng_tu
  add column doan_vien_cong_doan boolean,
  add column lao_dong_nuoc_ngoai boolean;

create or replace function public.ghi_rieng_tu(p_nv uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa thông tin riêng' using errcode = '42501';
  end if;
  insert into public.nhan_vien_rieng_tu (nhan_vien_id) values (p_nv) on conflict do nothing;
  update public.nhan_vien_rieng_tu t set
    (luong, dia_chi, lien_he_khan_cap, cccd, ngay_cap_cccd, noi_cap_cccd, ma_so_thue, so_so_bhxh, muc_dong_bhxh,
     ngan_hang, so_tai_khoan, loai_hop_dong, so_hop_dong, ngay_ky_hop_dong, ngay_het_han_hop_dong,
     cach_tinh_thue, cam_ket_08, nam_uy_quyen_qtt, doan_vien_cong_doan, lao_dong_nuoc_ngoai)
  = (select r.luong, r.dia_chi, r.lien_he_khan_cap, r.cccd, r.ngay_cap_cccd, r.noi_cap_cccd, r.ma_so_thue, r.so_so_bhxh, r.muc_dong_bhxh,
            r.ngan_hang, r.so_tai_khoan, r.loai_hop_dong, r.so_hop_dong, r.ngay_ky_hop_dong, r.ngay_het_han_hop_dong,
            r.cach_tinh_thue, r.cam_ket_08, r.nam_uy_quyen_qtt, r.doan_vien_cong_doan, r.lao_dong_nuoc_ngoai
     from jsonb_populate_record(t, p_du_lieu) r)
  where t.nhan_vien_id = p_nv;
end $$;

create or replace function public.xem_thue(p_nv uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_rt public.nhan_vien_rieng_tu; v_hst uuid; v_vung smallint; v_ltt numeric; v_thang date := date_trunc('month', current_date)::date;
begin
  if p_nv is distinct from public.toi() and not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền xem thông tin thuế' using errcode = '42501';
  end if;
  select he_sinh_thai_id into v_hst from public.nhan_vien where id = p_nv;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id)
  values (auth.uid(), 'thue', p_nv::text, 'XEM', p_nv, v_hst);

  select * into v_rt from public.nhan_vien_rieng_tu where nhan_vien_id = p_nv;
  select coalesce(kv.vung_luong, ct.vung_luong) into v_vung
  from public.thanh_vien tv
  join public.cong_ty ct on ct.id = tv.cong_ty_id
  left join public.khu_vuc kv on kv.id = tv.khu_vuc_id
  where tv.nhan_vien_id = p_nv and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
  order by tv.tu_ngay desc limit 1;
  select muc_thang into v_ltt from public.luong_toi_thieu_vung
  where vung = v_vung and tu_ngay <= current_date order by tu_ngay desc limit 1;

  return jsonb_build_object(
    'ma_so_thue', v_rt.ma_so_thue,
    'cach_tinh_thue', coalesce(v_rt.cach_tinh_thue, 'luy_tien'),
    'cam_ket_08', coalesce(v_rt.cam_ket_08, false),
    'nam_uy_quyen_qtt', v_rt.nam_uy_quyen_qtt,
    'doan_vien_cong_doan', coalesce(v_rt.doan_vien_cong_doan, false),
    'lao_dong_nuoc_ngoai', coalesce(v_rt.lao_dong_nuoc_ngoai, false),
    'vung', v_vung,
    'luong_toi_thieu', v_ltt,
    'luong_duoi_toi_thieu', v_rt.luong < v_ltt,
    'bhxh_duoi_toi_thieu', v_rt.muc_dong_bhxh < v_ltt,
    'so_npt_thang_nay', (select count(*) from public.nguoi_phu_thuoc
      where nhan_vien_id = p_nv and giam_tru_tu <= v_thang and (giam_tru_den is null or giam_tru_den >= v_thang)),
    'nguoi_phu_thuoc', (select coalesce(jsonb_agg(to_jsonb(n) - 'he_sinh_thai_id' - 'nhan_vien_id' order by n.giam_tru_tu, n.ho_ten), '[]')
      from public.nguoi_phu_thuoc n where n.nhan_vien_id = p_nv));
end $$;


-- ═════════════ 3. Phiếu lương: khoản mới ═════════════
alter table public.phieu_luong
  add column tien_an_giua_ca numeric(14, 0) not null default 0 check (tien_an_giua_ca >= 0),       -- nhân sự nhập
  add column huu_tri_tu_nguyen numeric(14, 0) not null default 0 check (huu_tri_tu_nguyen >= 0),   -- nhân sự nhập, trừ vào lương
  add column doan_phi numeric(14, 0) not null default 0;                                            -- kết quả

create or replace function public.tinh_lai_phieu(p_ky uuid, p_nv uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; bh public.tham_so_bao_hiem; ts public.chinh_sach_thue_tncn; rt public.nhan_vien_rieng_tu; n public.nhan_vien; p public.phieu_luong;
  v_cuoi date; v_tv_tu date; v_tv_den date; v_vung smallint; v_ltt numeric; w_tu date; w_den date;
  v_lv numeric := 0; v_kl numeric := 0; v_cl numeric := 0; v_cho int; v_hl numeric; v_ltc numeric;
  v_nen numeric; v_nen_bhxh numeric; v_nen_bhtn numeric; v_bh_nld numeric := 0; v_bh_dn numeric := 0; v_kpcd numeric := 0; v_dp numeric := 0;
  v_tnld numeric; v_bhtn boolean; v_an numeric; v_an_vuot numeric; v_htn numeric; v_thu numeric;
  v_npt int; v_cach text; v_tnct numeric; v_thue numeric; v_cb text[] := '{}';
begin
  select * into k from public.ky_luong where id = p_ky;
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;
  select * into bh from public.tham_so_bao_hiem where tu_ngay <= k.thang order by tu_ngay desc limit 1;
  select * into ts from public.chinh_sach_thue_tncn where tu_ngay <= k.thang order by tu_ngay desc limit 1;
  select coalesce(ty_le_tnld, bh.dn_tnld) into v_tnld from public.cong_ty where id = k.cong_ty_id;
  select * into n from public.nhan_vien where id = p_nv;
  select * into rt from public.nhan_vien_rieng_tu where nhan_vien_id = p_nv;
  select * into p from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = p_nv;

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
    select coalesce(sum(case when d.nua_ngay is not null then d.so_ngay
                        else public.cong_trong_khoang(k.cong_ty_id, greatest(d.tu_ngay, w_tu), least(d.den_ngay, w_den), true) end)
                    filter (where d.loai in ('khong_luong', 'om_dau', 'thai_san')), 0),
           coalesce(sum(case when d.nua_ngay is not null then d.so_ngay
                        else public.cong_trong_khoang(k.cong_ty_id, greatest(d.tu_ngay, w_tu), least(d.den_ngay, w_den), true) end)
                    filter (where d.loai in ('phep_nam', 'viec_rieng')), 0)
      into v_kl, v_cl
    from public.don_nghi d
    where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.tu_ngay <= w_den and d.den_ngay >= w_tu;
  end if;
  select count(*) into v_cho from public.don_nghi
  where nhan_vien_id = p_nv and cong_ty_id = k.cong_ty_id and trang_thai = 'cho_duyet' and tu_ngay <= v_cuoi and den_ngay >= k.thang;

  v_hl := greatest(v_lv - v_kl, 0);
  v_ltc := round(coalesce(rt.luong, 0) * v_hl / k.cong_chuan);

  -- Bảo hiểm bắt buộc: không đóng khi nghỉ không hưởng lương từ 14 ngày làm việc trở lên trong tháng
  v_nen := coalesce(rt.muc_dong_bhxh, 0);
  v_bhtn := not coalesce(rt.lao_dong_nuoc_ngoai, false);   -- lao động nước ngoài không thuộc diện BHTN
  if v_kl >= 14 then
    v_cb := array_append(v_cb, 'Nghỉ không lương từ 14 ngày: không đóng bảo hiểm tháng này');
  elsif v_hl > 0 then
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
  if rt.muc_dong_bhxh is null and v_hl > 0 then v_cb := array_append(v_cb, 'Chưa có mức đóng BHXH'); end if;
  if v_vung is null then v_cb := array_append(v_cb, 'Chưa gán vùng lương tối thiểu');
  elsif v_nen > 0 and v_nen < v_ltt then v_cb := array_append(v_cb, 'Mức đóng BHXH dưới lương tối thiểu vùng'); end if;
  if v_cho > 0 then v_cb := array_append(v_cb, (v_cho || ' đơn nghỉ trong tháng chưa duyệt')); end if;

  v_thu := v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.phu_cap_khong_chiu_thue, 0) + coalesce(p.thuong, 0) + v_an;
  insert into public.phieu_luong as x (ky_luong_id, nhan_vien_id, luong_thoa_thuan, muc_dong_bh, cong_lam_viec, nghi_co_luong, nghi_khong_luong,
    cong_huong_luong, luong_theo_cong, bh_nld, bh_dn, kpcd, doan_phi, so_npt, cach_tinh_thue, thu_nhap_chiu_thue, thue_tncn, thuc_linh, chi_phi_dn, canh_bao)
  values (p_ky, p_nv, coalesce(rt.luong, 0), v_nen, v_lv, v_cl, v_kl, v_hl, v_ltc, v_bh_nld, v_bh_dn, v_kpcd, v_dp, v_npt, v_cach, v_tnct, v_thue,
    v_thu - v_bh_nld - v_dp - v_htn - v_thue - coalesce(p.khau_tru_khac, 0),
    v_thu + v_bh_dn + v_kpcd,
    v_cb)
  on conflict (ky_luong_id, nhan_vien_id) do update set
    luong_thoa_thuan = excluded.luong_thoa_thuan, muc_dong_bh = excluded.muc_dong_bh, cong_lam_viec = excluded.cong_lam_viec,
    nghi_co_luong = excluded.nghi_co_luong, nghi_khong_luong = excluded.nghi_khong_luong, cong_huong_luong = excluded.cong_huong_luong,
    luong_theo_cong = excluded.luong_theo_cong, bh_nld = excluded.bh_nld, bh_dn = excluded.bh_dn, kpcd = excluded.kpcd, doan_phi = excluded.doan_phi,
    so_npt = excluded.so_npt, cach_tinh_thue = excluded.cach_tinh_thue, thu_nhap_chiu_thue = excluded.thu_nhap_chiu_thue,
    thue_tncn = excluded.thue_tncn, thuc_linh = excluded.thuc_linh, chi_phi_dn = excluded.chi_phi_dn,
    canh_bao = excluded.canh_bao || case when excluded.thuc_linh < 0 then array['Thực lĩnh âm — kiểm tra khấu trừ'] else '{}' end;
end $$;

create or replace function public.sua_phieu_luong(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.phieu_luong; k public.ky_luong; r public.phieu_luong;
begin
  select * into p from public.phieu_luong where id = p_id;
  if not found then raise exception 'Không có quyền với kỳ lương này' using errcode = '42501'; end if;
  k := public.kiem_ky_mo(p.ky_luong_id);
  r := jsonb_populate_record(p, p_du_lieu);
  update public.phieu_luong set phu_cap_chiu_thue = coalesce(r.phu_cap_chiu_thue, 0), phu_cap_khong_chiu_thue = coalesce(r.phu_cap_khong_chiu_thue, 0),
    thuong = coalesce(r.thuong, 0), khau_tru_khac = coalesce(r.khau_tru_khac, 0), ghi_chu = r.ghi_chu,
    tien_an_giua_ca = coalesce(r.tien_an_giua_ca, 0), huu_tri_tu_nguyen = coalesce(r.huu_tri_tu_nguyen, 0)
  where id = p_id;
  perform public.tinh_lai_phieu(p.ky_luong_id, p.nhan_vien_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'phieu_luong', p_id::text, 'UPDATE',
    jsonb_build_object('cot_doi', (select coalesce(jsonb_agg(key), '[]') from jsonb_object_keys(p_du_lieu) key
      where key in ('phu_cap_chiu_thue', 'phu_cap_khong_chiu_thue', 'thuong', 'khau_tru_khac', 'ghi_chu', 'tien_an_giua_ca', 'huu_tri_tu_nguyen'))),
    k.cong_ty_id, p.nhan_vien_id, c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

insert into public.schema_migrations (ten) values ('012_cap_nhat_phap_ly_luong');
commit;
