-- 011 — Lịch làm việc, ngày lễ, đơn nghỉ (nhân viên tự gửi), bảng lương tháng.
--   • Lịch làm việc + ngày lễ theo CÔNG TY (Tết do từng người sử dụng lao động chọn ngày). Công ty mới tự chép ngày lễ mẫu.
--   • Đơn nghỉ: nhân viên tự gửi → người có 'nghi_phep.duyet' trong phạm vi duyệt (không tự duyệt). DB tự đếm số ngày
--     theo lịch, trừ cuối tuần / ngày lễ; phép năm theo Điều 113–114 BLLĐ 2019, chia theo tháng làm việc (NĐ 145/2020).
--   • Bảng lương: chưa có chấm công → coi như đủ công, trừ ngày nghỉ KHÔNG hưởng lương đã duyệt.
--     Lương theo công → BH người lao động (trần 20 × lương cơ sở / 20 × lương tối thiểu vùng) → thuế TNCN (tinh_thue_tncn) → thực lĩnh.
--     Chốt kỳ = khoá; nhân viên chỉ thấy phiếu của mình sau khi chốt. Bảng lương chỉ đi qua hàm, mỗi lần mở ghi nhật ký.
--   • Tỷ lệ bảo hiểm, lương cơ sở là dữ liệu có ngày hiệu lực (như biểu thuế ở 010).

begin;

-- ═════════════ 1. Quyền ═════════════
insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu, ap_pham_vi) values
  ('nghi_phep.duyet', 'Nghỉ phép & Lương', 'Duyệt đơn nghỉ', 'Đồng ý / từ chối / huỷ đơn nghỉ của người trong phạm vi (không tự duyệt đơn của mình)', 70, true),
  ('luong.tinh', 'Nghỉ phép & Lương', 'Tính & chốt bảng lương', 'Xem lương cả công ty, nhập phụ cấp / thưởng, chốt kỳ — mỗi lần mở bảng lương đều ghi nhật ký', 80, false);
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi) values
  ('quan_tri', 'nghi_phep.duyet', 'cong_ty'), ('quan_tri', 'luong.tinh', 'cong_ty'),
  ('nhan_su', 'nghi_phep.duyet', 'cong_ty'), ('nhan_su', 'luong.tinh', 'cong_ty');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
  select v.he_sinh_thai_id, v.ma, q.quyen, 'cong_ty' from public.vai_tro v
  join (values ('quan_tri', 'nghi_phep.duyet'), ('quan_tri', 'luong.tinh'), ('nhan_su', 'nghi_phep.duyet'), ('nhan_su', 'luong.tinh')) q(vt, quyen)
    on q.vt = v.ma
  on conflict do nothing;

-- Phép năm cơ bản: 12 (thường), 14 (chưa thành niên, khuyết tật, nặng nhọc độc hại), 16 (đặc biệt nặng nhọc) — Điều 113.
alter table public.nhan_vien add column phep_nam_co_ban smallint not null default 12 check (phep_nam_co_ban in (12, 14, 16));
grant update (phep_nam_co_ban) on public.nhan_vien to authenticated;

-- ═════════════ 2. Lịch làm việc (theo công ty) ═════════════
-- cong_ngay[1..7] = CN, T2 … T7; mỗi ô 0 / 0,5 / 1 công. Không có dòng = mặc định T2–T6 cả ngày, T7 nửa ngày.
create table public.lich_lam_viec (
  cong_ty_id uuid primary key references public.cong_ty(id),
  cong_ngay numeric(2, 1)[] not null default '{0,1,1,1,1,1,0.5}'
    check (array_length(cong_ngay, 1) = 7 and cong_ngay <@ '{0,0.5,1}'::numeric[]),
  gio_vao time not null default '08:00',
  gio_ra time not null default '17:00',
  nghi_trua_phut smallint not null default 60 check (nghi_trua_phut between 0 and 240),
  check (gio_ra > gio_vao),
  -- Điều 105 BLLĐ 2019: giờ làm bình thường ≤ 10 giờ/ngày (theo tuần) và ≤ 48 giờ/tuần
  constraint lich_toi_da_10_gio_ngay check (extract(epoch from gio_ra - gio_vao) / 3600 - nghi_trua_phut / 60.0 <= 10),
  constraint lich_toi_da_48_gio_tuan check ((extract(epoch from gio_ra - gio_vao) / 3600 - nghi_trua_phut / 60.0)
    * (cong_ngay[1] + cong_ngay[2] + cong_ngay[3] + cong_ngay[4] + cong_ngay[5] + cong_ngay[6] + cong_ngay[7]) <= 48)
);
alter table public.lich_lam_viec enable row level security;
create policy doc on public.lich_lam_viec for select to authenticated using (cong_ty_id in (select public.cong_ty_cua_toi()));
create policy them on public.lich_lam_viec for insert to authenticated with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
create policy sua on public.lich_lam_viec for update to authenticated
  using (public.co_quyen(cong_ty_id, 'to_chuc.sua')) with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
revoke all on public.lich_lam_viec from anon, authenticated;
grant select, insert on public.lich_lam_viec to authenticated;
grant update (cong_ngay, gio_vao, gio_ra, nghi_trua_phut) on public.lich_lam_viec to authenticated;
create trigger nhat_ky_lich after insert or update on public.lich_lam_viec for each row execute function public.ghi_nhat_ky();

-- ═════════════ 3. Ngày lễ ═════════════
create table public.ngay_le_mau (ngay date primary key, ten text not null);
insert into public.ngay_le_mau values
  ('2026-01-01', 'Tết Dương lịch'),
  ('2026-02-16', 'Tết Nguyên đán (giao thừa)'), ('2026-02-17', 'Tết Nguyên đán (mùng 1)'), ('2026-02-18', 'Tết Nguyên đán (mùng 2)'),
  ('2026-02-19', 'Tết Nguyên đán (mùng 3)'), ('2026-02-20', 'Tết Nguyên đán (mùng 4)'),
  ('2026-04-26', 'Giỗ Tổ Hùng Vương (10/3 âm lịch)'), ('2026-04-27', 'Nghỉ bù Giỗ Tổ Hùng Vương'),
  ('2026-04-30', 'Ngày Chiến thắng'), ('2026-05-01', 'Ngày Quốc tế Lao động'),
  ('2026-09-01', 'Quốc khánh (ngày liền kề)'), ('2026-09-02', 'Quốc khánh'),
  ('2026-11-24', 'Ngày Văn hóa Việt Nam (NQ 28/2026/QH16)');

create table public.ngay_le (
  cong_ty_id uuid not null references public.cong_ty(id),
  ngay date not null,
  ten text not null check (length(trim(ten)) between 1 and 200),
  primary key (cong_ty_id, ngay)
);
insert into public.ngay_le select c.id, m.ngay, m.ten from public.cong_ty c cross join public.ngay_le_mau m;

create function public.cong_ty_moi_ngay_le() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.ngay_le (cong_ty_id, ngay, ten) select new.id, ngay, ten from public.ngay_le_mau on conflict do nothing;
  return null;
end $$;
create trigger chep_ngay_le after insert on public.cong_ty for each row execute function public.cong_ty_moi_ngay_le();

alter table public.ngay_le_mau enable row level security;
alter table public.ngay_le enable row level security;
create policy doc on public.ngay_le_mau for select to authenticated using (true);
create policy doc on public.ngay_le for select to authenticated using (cong_ty_id in (select public.cong_ty_cua_toi()));
create policy them on public.ngay_le for insert to authenticated with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
create policy xoa on public.ngay_le for delete to authenticated using (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
revoke all on public.ngay_le_mau, public.ngay_le from anon, authenticated;
grant select on public.ngay_le_mau to authenticated;
grant select, insert, delete on public.ngay_le to authenticated;

-- Số công trong [p_tu, p_den] theo lịch công ty. p_tru_le: bỏ ngày lễ (đếm ngày nghỉ) / giữ (công chuẩn: lễ vẫn hưởng lương).
create function public.cong_trong_khoang(p_cong_ty uuid, p_tu date, p_den date, p_tru_le boolean) returns numeric
language sql stable security definer set search_path = '' as $$
  select coalesce(sum(l.cn[extract(dow from d)::int + 1]), 0)
  from generate_series(p_tu, p_den, interval '1 day') d
  cross join (select coalesce((select cong_ngay from public.lich_lam_viec where cong_ty_id = p_cong_ty), '{0,1,1,1,1,1,0.5}') as cn) l
  where p_den >= p_tu
    and (not p_tru_le or not exists (select 1 from public.ngay_le where cong_ty_id = p_cong_ty and ngay = d::date))
$$;

-- ═════════════ 4. Đơn nghỉ ═════════════
-- phep_nam, viec_rieng: công ty trả lương · khong_luong: không lương · om_dau, thai_san: BHXH chi trả (công ty không trả)
create table public.don_nghi (
  id uuid primary key default gen_random_uuid(),
  nhan_vien_id uuid not null references public.nhan_vien(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  loai text not null check (loai in ('phep_nam', 'viec_rieng', 'khong_luong', 'om_dau', 'thai_san')),
  tu_ngay date not null,
  den_ngay date not null,
  nua_ngay text check (nua_ngay in ('sang', 'chieu')),
  so_ngay numeric(5, 1) not null check (so_ngay > 0),
  ly_do text check (length(ly_do) <= 1000),
  trang_thai text not null default 'cho_duyet' check (trang_thai in ('cho_duyet', 'da_duyet', 'tu_choi', 'da_huy')),
  nguoi_duyet uuid references public.nhan_vien(id),
  duyet_luc timestamptz,
  ghi_chu_duyet text check (length(ghi_chu_duyet) <= 500),
  tao_luc timestamptz not null default now(),
  check (den_ngay >= tu_ngay),
  check (nua_ngay is null or tu_ngay = den_ngay)
);
create index don_nghi_nv_idx on public.don_nghi (nhan_vien_id, tu_ngay);
create index don_nghi_ct_idx on public.don_nghi (cong_ty_id, trang_thai, tu_ngay);
alter table public.don_nghi enable row level security;
create policy doc on public.don_nghi for select to authenticated using (
  nhan_vien_id = (select public.toi())
  or public.co_quyen_tren_nv_tai(nhan_vien_id, cong_ty_id, 'nghi_phep.duyet')
  or public.co_quyen(cong_ty_id, 'luong.tinh'));
revoke all on public.don_nghi from anon, authenticated;
grant select on public.don_nghi to authenticated;  -- ghi chỉ qua hàm

-- Quỹ phép năm (Điều 113, 114 BLLĐ; Điều 65–66 NĐ 145/2020): cơ bản + 1 ngày mỗi đủ 5 năm, chia theo tháng làm trong năm, làm tròn.
-- shortcut: tính theo ngày vào của hồ sơ (một chủ sử dụng); chưa chuyển phép tồn năm trước — thêm khi công ty có chính sách.
create function public.phep_nam_quy(p_nv uuid, p_nam int) returns numeric
language sql stable security definer set search_path = '' as $$
  select case when x.tu > x.den then 0 else round(
    (n.phep_nam_co_ban + floor(((p_nam || '-12-31')::date - n.ngay_vao) / 365.25 / 5))
    * ((extract(year from age(x.den, x.tu)) * 12 + extract(month from age(x.den, x.tu)) + 1)) / 12) end
  from public.nhan_vien n
  cross join lateral (select greatest(n.ngay_vao, make_date(p_nam, 1, 1)) as tu,
                             least(coalesce(n.ngay_nghi, make_date(p_nam, 12, 31)), make_date(p_nam, 12, 31)) as den) x
  where n.id = p_nv
$$;

create function public.so_du_phep(p_nv uuid, p_nam int default extract(year from current_date)::int) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_quy numeric; v_duyet numeric; v_cho numeric;
begin
  if p_nv is distinct from public.toi() and not public.co_quyen_tren_nv(p_nv, 'nghi_phep.duyet') then
    raise exception 'Không có quyền xem số ngày phép' using errcode = '42501';
  end if;
  v_quy := public.phep_nam_quy(p_nv, p_nam);
  select coalesce(sum(so_ngay) filter (where trang_thai = 'da_duyet'), 0), coalesce(sum(so_ngay) filter (where trang_thai = 'cho_duyet'), 0)
    into v_duyet, v_cho
  from public.don_nghi where nhan_vien_id = p_nv and loai = 'phep_nam' and extract(year from tu_ngay) = p_nam;
  return jsonb_build_object('nam', p_nam, 'quy', v_quy, 'da_dung', v_duyet, 'cho_duyet', v_cho, 'con', v_quy - v_duyet - v_cho);
end $$;


-- ═════════════ 5. Bảng lương ═════════════
create table public.tham_so_bao_hiem (
  tu_ngay date primary key,
  can_cu text not null,
  luong_co_so numeric(14, 0) not null check (luong_co_so > 0),
  nld_bhxh numeric(5, 2) not null, nld_bhyt numeric(5, 2) not null, nld_bhtn numeric(5, 2) not null,
  dn_bhxh numeric(5, 2) not null, dn_bhyt numeric(5, 2) not null, dn_bhtn numeric(5, 2) not null, dn_kpcd numeric(5, 2) not null
);
insert into public.tham_so_bao_hiem values
  ('2024-07-01', 'Lương cơ sở 2.340.000 (NĐ 73/2024) · BHXH 8% + BHYT 1,5% + BHTN 1% (NLĐ) · 17,5% + 3% + 1% + KPCĐ 2% (DN)',
   2340000, 8, 1.5, 1, 17.5, 3, 1, 2),
  ('2026-07-01', 'Lương cơ sở 2.530.000 (NĐ 161/2026) · tỷ lệ đóng không đổi', 2530000, 8, 1.5, 1, 17.5, 3, 1, 2);
alter table public.tham_so_bao_hiem enable row level security;
create policy doc on public.tham_so_bao_hiem for select to authenticated using (true);
revoke all on public.tham_so_bao_hiem from anon, authenticated;
grant select on public.tham_so_bao_hiem to authenticated;

create table public.ky_luong (
  id uuid primary key default gen_random_uuid(),
  cong_ty_id uuid not null references public.cong_ty(id),
  thang date not null check (extract(day from thang) = 1),
  trang_thai text not null default 'nhap' check (trang_thai in ('nhap', 'da_chot')),
  cong_chuan numeric(5, 1) not null,
  tinh_luc timestamptz not null default now(),
  chot_luc timestamptz,
  nguoi_chot uuid references public.nhan_vien(id),
  unique (cong_ty_id, thang)
);
create function public.thang_da_chot(p_cong_ty uuid, p_tu date, p_den date) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.ky_luong where cong_ty_id = p_cong_ty and trang_thai = 'da_chot'
                 and thang between date_trunc('month', p_tu)::date and date_trunc('month', p_den)::date)
$$;

create table public.phieu_luong (
  id uuid primary key default gen_random_uuid(),
  ky_luong_id uuid not null references public.ky_luong(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id),
  -- ảnh chụp lúc tính (hồ sơ đổi sau đó không làm đổi kỳ đã chốt)
  luong_thoa_thuan numeric(14, 0) not null default 0,
  muc_dong_bh numeric(14, 0) not null default 0,
  cong_lam_viec numeric(5, 1) not null default 0,     -- công trong thời gian làm việc của tháng (gồm lễ)
  nghi_co_luong numeric(5, 1) not null default 0,
  nghi_khong_luong numeric(5, 1) not null default 0,
  cong_huong_luong numeric(5, 1) not null default 0,
  luong_theo_cong numeric(14, 0) not null default 0,
  -- nhân sự nhập
  phu_cap_chiu_thue numeric(14, 0) not null default 0 check (phu_cap_chiu_thue >= 0),
  phu_cap_khong_chiu_thue numeric(14, 0) not null default 0 check (phu_cap_khong_chiu_thue >= 0),
  thuong numeric(14, 0) not null default 0 check (thuong >= 0),
  khau_tru_khac numeric(14, 0) not null default 0 check (khau_tru_khac >= 0),
  ghi_chu text check (length(ghi_chu) <= 500),
  -- kết quả
  bh_nld numeric(14, 0) not null default 0,
  bh_dn numeric(14, 0) not null default 0,
  kpcd numeric(14, 0) not null default 0,
  so_npt int not null default 0,
  cach_tinh_thue text not null default 'luy_tien',
  thu_nhap_chiu_thue numeric(14, 0) not null default 0,
  thue_tncn numeric(14, 0) not null default 0,
  thuc_linh numeric(14, 0) not null default 0,
  chi_phi_dn numeric(14, 0) not null default 0,
  canh_bao text[] not null default '{}',
  unique (ky_luong_id, nhan_vien_id)
);
create index phieu_luong_nv_idx on public.phieu_luong (nhan_vien_id);
alter table public.ky_luong enable row level security;
alter table public.phieu_luong enable row level security;  -- không policy: chỉ qua hàm
revoke all on public.ky_luong, public.phieu_luong from anon, authenticated;

-- Tính lại MỘT phiếu (giữ phần nhân sự đã nhập). Nội bộ — hàm gọi đã kiểm quyền và kỳ chưa chốt.
create function public.tinh_lai_phieu(p_ky uuid, p_nv uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; bh public.tham_so_bao_hiem; rt public.nhan_vien_rieng_tu; n public.nhan_vien; p public.phieu_luong;
  v_cuoi date; v_tv_tu date; v_tv_den date; v_vung smallint; v_ltt numeric; w_tu date; w_den date;
  v_lv numeric := 0; v_kl numeric := 0; v_cl numeric := 0; v_cho int; v_hl numeric; v_ltc numeric;
  v_nen numeric; v_nen_bhxh numeric; v_nen_bhtn numeric; v_bh_nld numeric := 0; v_bh_dn numeric := 0; v_kpcd numeric := 0;
  v_npt int; v_cach text; v_tnct numeric; v_thue numeric; v_cb text[] := '{}';
begin
  select * into k from public.ky_luong where id = p_ky;
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;
  select * into bh from public.tham_so_bao_hiem where tu_ngay <= k.thang order by tu_ngay desc limit 1;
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
  if v_kl >= 14 then
    v_cb := array_append(v_cb, 'Nghỉ không lương từ 14 ngày: không đóng bảo hiểm tháng này');
  elsif v_hl > 0 then
    v_nen_bhxh := least(v_nen, 20 * bh.luong_co_so);
    v_nen_bhtn := least(v_nen, 20 * coalesce(v_ltt, v_nen));
    v_bh_nld := round(v_nen_bhxh * (bh.nld_bhxh + bh.nld_bhyt) / 100 + v_nen_bhtn * bh.nld_bhtn / 100);
    v_bh_dn := round(v_nen_bhxh * (bh.dn_bhxh + bh.dn_bhyt) / 100 + v_nen_bhtn * bh.dn_bhtn / 100);
    v_kpcd := round(v_nen_bhxh * bh.dn_kpcd / 100);
  end if;

  select count(*) into v_npt from public.nguoi_phu_thuoc
  where nhan_vien_id = p_nv and giam_tru_tu <= k.thang and (giam_tru_den is null or giam_tru_den >= k.thang);
  v_cach := coalesce(rt.cach_tinh_thue, 'luy_tien');
  v_tnct := greatest(v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.thuong, 0) - v_bh_nld, 0);
  v_thue := case when v_cach = 'khau_tru' and coalesce(rt.cam_ket_08, false) then 0
                 else (public.tinh_thue_tncn(v_tnct, v_npt, v_cach, k.thang) ->> 'thue')::numeric end;

  if rt.luong is null then v_cb := array_append(v_cb, 'Chưa có lương thoả thuận'); end if;
  if rt.muc_dong_bhxh is null and v_hl > 0 then v_cb := array_append(v_cb, 'Chưa có mức đóng BHXH'); end if;
  if v_vung is null then v_cb := array_append(v_cb, 'Chưa gán vùng lương tối thiểu');
  elsif v_nen > 0 and v_nen < v_ltt then v_cb := array_append(v_cb, 'Mức đóng BHXH dưới lương tối thiểu vùng'); end if;
  if v_cho > 0 then v_cb := array_append(v_cb, (v_cho || ' đơn nghỉ trong tháng chưa duyệt')); end if;

  insert into public.phieu_luong as x (ky_luong_id, nhan_vien_id, luong_thoa_thuan, muc_dong_bh, cong_lam_viec, nghi_co_luong, nghi_khong_luong,
    cong_huong_luong, luong_theo_cong, bh_nld, bh_dn, kpcd, so_npt, cach_tinh_thue, thu_nhap_chiu_thue, thue_tncn, thuc_linh, chi_phi_dn, canh_bao)
  values (p_ky, p_nv, coalesce(rt.luong, 0), v_nen, v_lv, v_cl, v_kl, v_hl, v_ltc, v_bh_nld, v_bh_dn, v_kpcd, v_npt, v_cach, v_tnct, v_thue,
    v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.phu_cap_khong_chiu_thue, 0) + coalesce(p.thuong, 0) - v_bh_nld - v_thue - coalesce(p.khau_tru_khac, 0),
    v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.phu_cap_khong_chiu_thue, 0) + coalesce(p.thuong, 0) + v_bh_dn + v_kpcd,
    v_cb)
  on conflict (ky_luong_id, nhan_vien_id) do update set
    luong_thoa_thuan = excluded.luong_thoa_thuan, muc_dong_bh = excluded.muc_dong_bh, cong_lam_viec = excluded.cong_lam_viec,
    nghi_co_luong = excluded.nghi_co_luong, nghi_khong_luong = excluded.nghi_khong_luong, cong_huong_luong = excluded.cong_huong_luong,
    luong_theo_cong = excluded.luong_theo_cong, bh_nld = excluded.bh_nld, bh_dn = excluded.bh_dn, kpcd = excluded.kpcd,
    so_npt = excluded.so_npt, cach_tinh_thue = excluded.cach_tinh_thue, thu_nhap_chiu_thue = excluded.thu_nhap_chiu_thue,
    thue_tncn = excluded.thue_tncn, thuc_linh = excluded.thuc_linh, chi_phi_dn = excluded.chi_phi_dn,
    canh_bao = excluded.canh_bao || case when excluded.thuc_linh < 0 then array['Thực lĩnh âm — kiểm tra khấu trừ'] else '{}' end;
end $$;

create function public.kiem_ky_mo(p_ky uuid) returns public.ky_luong
language plpgsql security definer set search_path = '' as $$
declare k public.ky_luong;
begin
  select * into k from public.ky_luong where id = p_ky for update;
  if not found or not public.co_quyen(k.cong_ty_id, 'luong.tinh') then
    raise exception 'Không có quyền với kỳ lương này' using errcode = '42501';
  end if;
  if k.trang_thai = 'da_chot' then raise exception 'Kỳ lương đã chốt — không sửa được'; end if;
  return k;
end $$;

-- Tạo / tính lại cả kỳ: mọi người thuộc công ty trong tháng.
create function public.tinh_ky_luong(p_cong_ty uuid, p_thang date) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date; v_cuoi date; v_cc numeric; v_id uuid; v_nv uuid;
begin
  if not public.co_quyen(p_cong_ty, 'luong.tinh') then raise exception 'Không có quyền tính lương' using errcode = '42501'; end if;
  v_cuoi := (v_thang + interval '1 month - 1 day')::date;
  v_cc := public.cong_trong_khoang(p_cong_ty, v_thang, v_cuoi, false);
  if v_cc <= 0 then raise exception 'Lịch làm việc không có ngày công nào trong tháng'; end if;

  select id into v_id from public.ky_luong where cong_ty_id = p_cong_ty and thang = v_thang;
  if v_id is null then
    insert into public.ky_luong (cong_ty_id, thang, cong_chuan) values (p_cong_ty, v_thang, v_cc) returning id into v_id;
  else
    perform public.kiem_ky_mo(v_id);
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
    perform public.tinh_lai_phieu(v_id, v_nv);
  end loop;
  return v_id;
end $$;

-- Mở bảng lương (ghi nhật ký XEM một lần cho cả kỳ).
create function public.xem_ky_luong(p_cong_ty uuid, p_thang date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ky_luong;
begin
  if not public.co_quyen(p_cong_ty, 'luong.tinh') then raise exception 'Không có quyền xem bảng lương' using errcode = '42501'; end if;
  select * into k from public.ky_luong where cong_ty_id = p_cong_ty and thang = date_trunc('month', p_thang)::date;
  if not found then return jsonb_build_object('ky', null, 'phieu', '[]'::jsonb); end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'bang_luong', k.id::text, 'XEM', k.cong_ty_id, c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id;
  return jsonb_build_object(
    'ky', to_jsonb(k) || jsonb_build_object('nguoi_chot_ten', (select ho_ten from public.nhan_vien where id = k.nguoi_chot)),
    'phieu', (select coalesce(jsonb_agg(to_jsonb(pl) || jsonb_build_object('ho_ten', n.ho_ten, 'ma_nv', n.ma_nv) order by n.ma_nv), '[]')
              from public.phieu_luong pl join public.nhan_vien n on n.id = pl.nhan_vien_id where pl.ky_luong_id = k.id));
end $$;

create function public.sua_phieu_luong(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.phieu_luong; k public.ky_luong; r public.phieu_luong;
begin
  select * into p from public.phieu_luong where id = p_id;
  if not found then raise exception 'Không có quyền với kỳ lương này' using errcode = '42501'; end if;
  k := public.kiem_ky_mo(p.ky_luong_id);
  r := jsonb_populate_record(p, p_du_lieu);
  update public.phieu_luong set phu_cap_chiu_thue = coalesce(r.phu_cap_chiu_thue, 0), phu_cap_khong_chiu_thue = coalesce(r.phu_cap_khong_chiu_thue, 0),
    thuong = coalesce(r.thuong, 0), khau_tru_khac = coalesce(r.khau_tru_khac, 0), ghi_chu = r.ghi_chu
  where id = p_id;
  perform public.tinh_lai_phieu(p.ky_luong_id, p.nhan_vien_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'phieu_luong', p_id::text, 'UPDATE',
    jsonb_build_object('cot_doi', (select coalesce(jsonb_agg(key), '[]') from jsonb_object_keys(p_du_lieu) key
      where key in ('phu_cap_chiu_thue', 'phu_cap_khong_chiu_thue', 'thuong', 'khau_tru_khac', 'ghi_chu'))),
    k.cong_ty_id, p.nhan_vien_id, c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

create function public.chot_ky_luong(p_ky uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ky_luong;
begin
  k := public.kiem_ky_mo(p_ky);
  update public.ky_luong set trang_thai = 'da_chot', chot_luc = now(), nguoi_chot = public.toi() where id = p_ky;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'ky_luong', p_ky::text, 'CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, c.he_sinh_thai_id
  from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

-- Mở khoá kỳ đã chốt: chỉ quản trị hệ sinh thái, bắt buộc lý do.
create function public.mo_chot_ky_luong(p_ky uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ky_luong; v_hst uuid;
begin
  select * into k from public.ky_luong where id = p_ky for update;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = k.cong_ty_id;
  if not found or v_hst is null or v_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới mở khoá được kỳ lương' using errcode = '42501';
  end if;
  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi lý do mở khoá'; end if;
  update public.ky_luong set trang_thai = 'nhap', chot_luc = null, nguoi_chot = null where id = p_ky;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'ky_luong', p_ky::text, 'MO_CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, v_hst, p_ly_do);
end $$;

-- Phiếu lương của chính mình (chỉ kỳ đã chốt).
create function public.phieu_luong_cua_toi() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(to_jsonb(pl) || jsonb_build_object('thang', k.thang, 'cong_chuan', k.cong_chuan, 'cong_ty', c.ten)
                            order by k.thang desc, c.ten), '[]')
  from public.phieu_luong pl join public.ky_luong k on k.id = pl.ky_luong_id join public.cong_ty c on c.id = k.cong_ty_id
  where pl.nhan_vien_id = public.toi() and k.trang_thai = 'da_chot'
$$;

-- ═════════════ 6. Gửi / duyệt / huỷ đơn nghỉ ═════════════
create function public.gui_don_nghi(p_cong_ty uuid, p_loai text, p_tu date, p_den date, p_nua_ngay text default null, p_ly_do text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_nv uuid := public.toi(); v_so numeric; v_con numeric; v_id uuid;
begin
  if v_nv is null or not exists (select 1 from public.thanh_vien where nhan_vien_id = v_nv and cong_ty_id = p_cong_ty
                                  and tu_ngay <= p_den and (den_ngay is null or den_ngay >= p_tu)) then
    raise exception 'Bạn không thuộc công ty này trong thời gian xin nghỉ' using errcode = '42501';
  end if;
  if p_den < p_tu then raise exception 'Ngày kết thúc trước ngày bắt đầu'; end if;
  if p_den - p_tu > 366 then raise exception 'Mỗi đơn tối đa một năm'; end if;
  if p_nua_ngay is not null and p_tu <> p_den then raise exception 'Nghỉ nửa ngày chỉ chọn một ngày'; end if;
  if public.thang_da_chot(p_cong_ty, p_tu, p_den) then raise exception 'Tháng này đã chốt lương — liên hệ nhân sự'; end if;

  v_so := public.cong_trong_khoang(p_cong_ty, p_tu, p_den, true);
  if p_nua_ngay is not null then v_so := least(v_so, 0.5); end if;
  if v_so <= 0 then raise exception 'Khoảng ngày này không có ngày làm việc (cuối tuần hoặc ngày lễ)'; end if;
  if exists (select 1 from public.don_nghi where nhan_vien_id = v_nv and trang_thai in ('cho_duyet', 'da_duyet')
             and tu_ngay <= p_den and den_ngay >= p_tu) then
    raise exception 'Trùng với một đơn nghỉ khác đang chờ hoặc đã duyệt';
  end if;
  if p_loai = 'viec_rieng' and v_so > 3 then
    raise exception 'Nghỉ việc riêng có lương tối đa 3 ngày mỗi lần (Điều 115) — phần còn lại chọn phép năm hoặc không lương';
  end if;
  if p_loai = 'phep_nam' then
    if extract(year from p_tu) <> extract(year from p_den) then raise exception 'Đơn phép năm qua hai năm: tách thành hai đơn'; end if;
    v_con := (public.so_du_phep(v_nv, extract(year from p_tu)::int) ->> 'con')::numeric;
    if v_so > v_con then raise exception 'Không đủ ngày phép năm (còn % ngày, xin % ngày)', v_con, v_so; end if;
  end if;

  insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, nua_ngay, so_ngay, ly_do)
  values (v_nv, p_cong_ty, p_loai, p_tu, p_den, p_nua_ngay, v_so, nullif(trim(p_ly_do), ''))
  returning id into v_id;
  return v_id;
end $$;

create function public.duyet_don_nghi(p_id uuid, p_dong_y boolean, p_ghi_chu text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_nghi;
begin
  select * into d from public.don_nghi where id = p_id for update;
  if not found or not public.co_quyen_tren_nv_tai(d.nhan_vien_id, d.cong_ty_id, 'nghi_phep.duyet') then
    raise exception 'Không có quyền duyệt đơn này' using errcode = '42501';
  end if;
  if d.nhan_vien_id = public.toi() and not exists (
       select 1 from public.cong_ty c where c.id = d.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    raise exception 'Không tự duyệt đơn nghỉ của mình' using errcode = '42501';
  end if;
  if d.trang_thai <> 'cho_duyet' then raise exception 'Đơn đã được xử lý'; end if;
  if p_dong_y and public.thang_da_chot(d.cong_ty_id, d.tu_ngay, d.den_ngay) then raise exception 'Tháng này đã chốt lương'; end if;
  update public.don_nghi set trang_thai = case when p_dong_y then 'da_duyet' else 'tu_choi' end,
    nguoi_duyet = public.toi(), duyet_luc = now(), ghi_chu_duyet = nullif(trim(p_ghi_chu), '')
  where id = p_id;
end $$;

-- Người gửi: huỷ đơn chờ duyệt, hoặc đơn đã duyệt chưa tới ngày. Người duyệt: huỷ đơn chờ / đã duyệt.
create function public.huy_don_nghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_nghi; v_toi uuid := public.toi();
begin
  select * into d from public.don_nghi where id = p_id for update;
  if not found or not (
       (d.nhan_vien_id = v_toi and (d.trang_thai = 'cho_duyet' or (d.trang_thai = 'da_duyet' and d.tu_ngay > current_date)))
    or (d.nhan_vien_id <> v_toi and d.trang_thai in ('cho_duyet', 'da_duyet')
        and public.co_quyen_tren_nv_tai(d.nhan_vien_id, d.cong_ty_id, 'nghi_phep.duyet'))) then
    raise exception 'Không huỷ được đơn này' using errcode = '42501';
  end if;
  if public.thang_da_chot(d.cong_ty_id, d.tu_ngay, d.den_ngay) then raise exception 'Tháng này đã chốt lương'; end if;
  update public.don_nghi set trang_thai = 'da_huy' where id = p_id;
end $$;

-- ═════════════ 7. Quyền thực thi ═════════════
revoke execute on function public.cong_ty_moi_ngay_le(), public.cong_trong_khoang(uuid, date, date, boolean), public.phep_nam_quy(uuid, int),
  public.thang_da_chot(uuid, date, date), public.tinh_lai_phieu(uuid, uuid), public.kiem_ky_mo(uuid),
  public.so_du_phep(uuid, int), public.tinh_ky_luong(uuid, date), public.xem_ky_luong(uuid, date), public.sua_phieu_luong(uuid, jsonb),
  public.chot_ky_luong(uuid), public.mo_chot_ky_luong(uuid, text), public.phieu_luong_cua_toi(),
  public.gui_don_nghi(uuid, text, date, date, text, text), public.duyet_don_nghi(uuid, boolean, text), public.huy_don_nghi(uuid)
  from public, anon;
revoke execute on function public.cong_ty_moi_ngay_le(), public.cong_trong_khoang(uuid, date, date, boolean),
  public.phep_nam_quy(uuid, int), public.thang_da_chot(uuid, date, date),
  public.tinh_lai_phieu(uuid, uuid), public.kiem_ky_mo(uuid) from authenticated;
grant execute on function public.so_du_phep(uuid, int), public.tinh_ky_luong(uuid, date), public.xem_ky_luong(uuid, date), public.sua_phieu_luong(uuid, jsonb),
  public.chot_ky_luong(uuid), public.mo_chot_ky_luong(uuid, text), public.phieu_luong_cua_toi(),
  public.gui_don_nghi(uuid, text, date, date, text, text), public.duyet_don_nghi(uuid, boolean, text), public.huy_don_nghi(uuid)
  to authenticated;

insert into public.schema_migrations (ten) values ('011_nghi_phep_bang_luong');

commit;
