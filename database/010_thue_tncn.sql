-- 010 — Thuế TNCN: hồ sơ thuế của nhân viên, người phụ thuộc (giảm trừ gia cảnh), biểu thuế & mức giảm trừ
--        theo ngày hiệu lực, vùng lương tối thiểu theo nơi làm việc.
-- Nguyên tắc: con số của pháp luật là DỮ LIỆU có ngày hiệu lực (bài học L8: không hằng số trong code).
--   Luật đổi → thêm một dòng tu_ngay mới bằng migration; tính thuế tháng cũ vẫn ra đúng số cũ.
-- Quyền: dùng chung 'nhan_vien.xem_rieng_tu' (cùng độ nhạy cảm với lương, CCCD). Người phụ thuộc chỉ đi qua hàm,
--   nhật ký chỉ ghi tên cột đổi — không chép tên / số định danh của người thân.

begin;

-- 008, 009 quên ghi sổ
insert into public.schema_migrations (ten) values ('008_pham_vi_quyen'), ('009_module_luong') on conflict do nothing;

-- ═════════════ 1. Tham số pháp luật (toàn quốc) ═════════════
create table public.chinh_sach_thue_tncn (
  tu_ngay date primary key,
  can_cu text not null,
  giam_tru_ban_than numeric(14, 0) not null check (giam_tru_ban_than > 0),
  giam_tru_npt numeric(14, 0) not null check (giam_tru_npt > 0),
  thue_suat_khau_tru numeric(5, 2) not null check (thue_suat_khau_tru between 0 and 100),         -- HĐ dưới 3 tháng / không HĐ
  thue_suat_khong_cu_tru numeric(5, 2) not null check (thue_suat_khong_cu_tru between 0 and 100)
);
create table public.bac_thue_tncn (
  tu_ngay date not null references public.chinh_sach_thue_tncn(tu_ngay),
  bac smallint not null check (bac between 1 and 10),
  den numeric(14, 0) check (den is null or den > 0),   -- thu nhập tính thuế / tháng; null = bậc cuối
  thue_suat numeric(5, 2) not null check (thue_suat between 0 and 100),
  primary key (tu_ngay, bac)
);
create table public.luong_toi_thieu_vung (
  tu_ngay date not null,
  vung smallint not null check (vung between 1 and 4),
  muc_thang numeric(14, 0) not null check (muc_thang > 0),
  muc_gio numeric(14, 0) not null check (muc_gio > 0),
  can_cu text not null,
  primary key (tu_ngay, vung)
);

insert into public.chinh_sach_thue_tncn values
  ('2020-07-01', 'Nghị quyết 954/2020/UBTVQH14 · biểu 7 bậc Luật Thuế TNCN 2007 (sửa 2012)', 11000000, 4400000, 10, 20),
  ('2026-01-01', 'Nghị quyết 110/2025/UBTVQH15 · biểu 5 bậc Luật Thuế TNCN 2025 (tiền lương áp dụng từ kỳ tính thuế 2026)', 15500000, 6200000, 10, 20);
insert into public.bac_thue_tncn values
  ('2020-07-01', 1, 5000000, 5), ('2020-07-01', 2, 10000000, 10), ('2020-07-01', 3, 18000000, 15), ('2020-07-01', 4, 32000000, 20),
  ('2020-07-01', 5, 52000000, 25), ('2020-07-01', 6, 80000000, 30), ('2020-07-01', 7, null, 35),
  ('2026-01-01', 1, 10000000, 5), ('2026-01-01', 2, 30000000, 10), ('2026-01-01', 3, 60000000, 20),
  ('2026-01-01', 4, 100000000, 30), ('2026-01-01', 5, null, 35);
insert into public.luong_toi_thieu_vung values
  ('2024-07-01', 1, 4960000, 23800, 'Nghị định 74/2024/NĐ-CP'), ('2024-07-01', 2, 4410000, 21200, 'Nghị định 74/2024/NĐ-CP'),
  ('2024-07-01', 3, 3860000, 18600, 'Nghị định 74/2024/NĐ-CP'), ('2024-07-01', 4, 3450000, 16600, 'Nghị định 74/2024/NĐ-CP'),
  ('2026-01-01', 1, 5310000, 25500, 'Nghị định 293/2025/NĐ-CP'), ('2026-01-01', 2, 4730000, 22700, 'Nghị định 293/2025/NĐ-CP'),
  ('2026-01-01', 3, 4140000, 20000, 'Nghị định 293/2025/NĐ-CP'), ('2026-01-01', 4, 3700000, 17800, 'Nghị định 293/2025/NĐ-CP');

alter table public.chinh_sach_thue_tncn enable row level security;
alter table public.bac_thue_tncn enable row level security;
alter table public.luong_toi_thieu_vung enable row level security;
create policy doc on public.chinh_sach_thue_tncn for select to authenticated using (true);
create policy doc on public.bac_thue_tncn for select to authenticated using (true);
create policy doc on public.luong_toi_thieu_vung for select to authenticated using (true);
revoke all on public.chinh_sach_thue_tncn, public.bac_thue_tncn, public.luong_toi_thieu_vung from anon, authenticated;
grant select on public.chinh_sach_thue_tncn, public.bac_thue_tncn, public.luong_toi_thieu_vung to authenticated;

-- ═════════════ 2. Vùng lương tối thiểu theo nơi làm việc ═════════════
-- Vùng của nhân viên = vùng của khu vực đang làm, không có thì vùng của công ty.
alter table public.cong_ty add column vung_luong smallint check (vung_luong between 1 and 4);
alter table public.khu_vuc add column vung_luong smallint check (vung_luong between 1 and 4);
grant update (vung_luong) on public.cong_ty, public.khu_vuc to authenticated;

-- ═════════════ 3. Hồ sơ thuế (trong thông tin riêng) ═════════════
-- so_nguoi_phu_thuoc (con số gõ tay) thay bằng danh sách người phụ thuộc có ngày — DB dev không có dòng nào > 0.
alter table public.nhan_vien_rieng_tu
  drop column so_nguoi_phu_thuoc,
  add column cach_tinh_thue text check (cach_tinh_thue in ('luy_tien', 'khau_tru', 'khong_cu_tru')),  -- null = lũy tiến
  add column cam_ket_08 boolean,              -- mẫu 08/CK-TNCN: thu nhập cả năm dưới mức phải nộp → không khấu trừ 10%
  add column nam_uy_quyen_qtt smallint check (nam_uy_quyen_qtt between 2000 and 2100);  -- năm gần nhất uỷ quyền quyết toán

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
     cach_tinh_thue, cam_ket_08, nam_uy_quyen_qtt)
  = (select r.luong, r.dia_chi, r.lien_he_khan_cap, r.cccd, r.ngay_cap_cccd, r.noi_cap_cccd, r.ma_so_thue, r.so_so_bhxh, r.muc_dong_bhxh,
            r.ngan_hang, r.so_tai_khoan, r.loai_hop_dong, r.so_hop_dong, r.ngay_ky_hop_dong, r.ngay_het_han_hop_dong,
            r.cach_tinh_thue, r.cam_ket_08, r.nam_uy_quyen_qtt
     from jsonb_populate_record(t, p_du_lieu) r)
  where t.nhan_vien_id = p_nv;
end $$;

-- ═════════════ 4. Người phụ thuộc ═════════════
create table public.nguoi_phu_thuoc (
  id uuid primary key default gen_random_uuid(),
  nhan_vien_id uuid not null,
  he_sinh_thai_id uuid not null,
  ho_ten text not null check (length(trim(ho_ten)) > 0),
  quan_he text not null check (quan_he in ('con', 'vo_chong', 'cha_me', 'cha_me_vo_chong', 'khac')),
  ngay_sinh date,
  so_dinh_danh text check (so_dinh_danh ~ '^[0-9]{9,13}$'),  -- CCCD 12 số (cũng là MST cá nhân từ 1/7/2025) hoặc MST cũ 10 số
  giam_tru_tu date not null,      -- luôn là ngày 1 của tháng
  giam_tru_den date,              -- luôn là ngày cuối tháng; null = đang giảm trừ
  da_dang_ky boolean not null default false,  -- đã nộp đăng ký người phụ thuộc cho cơ quan thuế
  ghi_chu text,
  tao_luc timestamptz not null default now(),
  foreign key (nhan_vien_id, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id),
  check (giam_tru_den is null or giam_tru_den >= giam_tru_tu)
);
create index nguoi_phu_thuoc_nv_idx on public.nguoi_phu_thuoc (nhan_vien_id);
create index nguoi_phu_thuoc_dd_idx on public.nguoi_phu_thuoc (he_sinh_thai_id, so_dinh_danh) where so_dinh_danh is not null;
alter table public.nguoi_phu_thuoc enable row level security;  -- không policy, không grant: chỉ đi qua hàm
revoke all on public.nguoi_phu_thuoc from anon, authenticated;

-- Nhật ký: người phụ thuộc giống thông tin riêng — chỉ ghi tên cột đổi.
create or replace function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
begin
  if tg_table_name in ('nhan_vien_rieng_tu', 'nguoi_phu_thuoc') then
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where k not in ('id', 'nhan_vien_id', 'he_sinh_thai_id', 'tao_luc')
        and (v_moi -> k) is distinct from coalesce(v_cu -> k, 'null'::jsonb)));
    v_cu := null;
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (
    auth.uid(), tg_table_name,
    coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id', (v_dong ->> 'vai_tro') || ':' || (v_dong ->> 'quyen'), v_dong ->> 'ma', ''),
    tg_op, v_cu, v_moi,
    case when tg_table_name = 'cong_ty' then (v_dong ->> 'id')::uuid else (v_dong ->> 'cong_ty_id')::uuid end,
    case when tg_table_name = 'nhan_vien' then (v_dong ->> 'id')::uuid else (v_dong ->> 'nhan_vien_id')::uuid end,
    coalesce((v_dong ->> 'he_sinh_thai_id')::uuid,
             (select c.he_sinh_thai_id from public.cong_ty c where c.id = (v_dong ->> 'cong_ty_id')::uuid)),
    nullif(current_setting('app.ly_do', true), '')
  );
  return null;
end $$;
create trigger nhat_ky_npt after insert or update or delete on public.nguoi_phu_thuoc
  for each row execute function public.ghi_nhat_ky();

create function public.luu_nguoi_phu_thuoc(p_nv uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare r public.nguoi_phu_thuoc; v_hst uuid; v_id uuid;
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa người phụ thuộc' using errcode = '42501';
  end if;
  select he_sinh_thai_id into v_hst from public.nhan_vien where id = p_nv;
  r := jsonb_populate_record(null::public.nguoi_phu_thuoc, p_du_lieu);
  if r.giam_tru_tu is null then raise exception 'Cần tháng bắt đầu giảm trừ'; end if;
  -- giảm trừ tính theo tháng
  r.giam_tru_tu := date_trunc('month', r.giam_tru_tu)::date;
  r.giam_tru_den := (date_trunc('month', r.giam_tru_den) + interval '1 month - 1 day')::date;
  -- một người chỉ được tính giảm trừ cho MỘT người nộp thuế trong cùng thời gian (không nêu tên người kia)
  if r.so_dinh_danh is not null and exists (
    select 1 from public.nguoi_phu_thuoc x
    where x.he_sinh_thai_id = v_hst and x.so_dinh_danh = r.so_dinh_danh and x.id is distinct from p_id
      and daterange(x.giam_tru_tu, x.giam_tru_den, '[]') && daterange(r.giam_tru_tu, r.giam_tru_den, '[]')) then
    raise exception 'Người này đã được đăng ký giảm trừ (ở hồ sơ này hoặc của nhân viên khác) trong khoảng thời gian trùng';
  end if;

  if p_id is null then
    insert into public.nguoi_phu_thuoc (nhan_vien_id, he_sinh_thai_id, ho_ten, quan_he, ngay_sinh, so_dinh_danh,
      giam_tru_tu, giam_tru_den, da_dang_ky, ghi_chu)
    values (p_nv, v_hst, trim(r.ho_ten), r.quan_he, r.ngay_sinh, r.so_dinh_danh,
      r.giam_tru_tu, r.giam_tru_den, coalesce(r.da_dang_ky, false), r.ghi_chu)
    returning id into v_id;
  else
    update public.nguoi_phu_thuoc set ho_ten = trim(r.ho_ten), quan_he = r.quan_he, ngay_sinh = r.ngay_sinh,
      so_dinh_danh = r.so_dinh_danh, giam_tru_tu = r.giam_tru_tu, giam_tru_den = r.giam_tru_den,
      da_dang_ky = coalesce(r.da_dang_ky, false), ghi_chu = r.ghi_chu
    where id = p_id and nhan_vien_id = p_nv
    returning id into v_id;
    if v_id is null then raise exception 'Không tìm thấy người phụ thuộc'; end if;
  end if;
  return v_id;
end $$;

create function public.xoa_nguoi_phu_thuoc(p_nv uuid, p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa người phụ thuộc' using errcode = '42501';
  end if;
  delete from public.nguoi_phu_thuoc where id = p_id and nhan_vien_id = p_nv;
  if not found then raise exception 'Không tìm thấy người phụ thuộc'; end if;
end $$;

-- Ẩn danh hoá nhân viên (NĐ 13) → xoá dữ liệu định danh của người thân, giữ quan hệ + tháng giảm trừ để đối chiếu thuế.
create function public.an_danh_npt() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.nguoi_phu_thuoc set ho_ten = 'Đã ẩn danh', ngay_sinh = null, so_dinh_danh = null, ghi_chu = null
  where nhan_vien_id = new.id;
  return null;
end $$;
create trigger an_danh_npt after update of da_an_danh_luc on public.nhan_vien
  for each row when (old.da_an_danh_luc is null and new.da_an_danh_luc is not null)
  execute function public.an_danh_npt();

-- ═════════════ 5. Tính thuế TNCN một tháng (theo biểu có hiệu lực ở p_ngay) ═════════════
create function public.tinh_thue_tncn(p_thu_nhap numeric, p_so_npt int default 0, p_cach text default 'luy_tien',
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
    v_tn := p_thu_nhap; v_thue := round(p_thu_nhap * cs.thue_suat_khau_tru / 100);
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
    'thu_nhap', p_thu_nhap, 'giam_tru', v_gt, 'thu_nhap_tinh_thue', v_tn, 'thue', v_thue, 'bac', v_bac);
end $$;

-- ═════════════ 6. Xem hồ sơ thuế (ghi nhật ký mỗi lần xem) ═════════════
create function public.xem_thue(p_nv uuid) returns jsonb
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
    'vung', v_vung,
    'luong_toi_thieu', v_ltt,
    'luong_duoi_toi_thieu', v_rt.luong < v_ltt,
    'bhxh_duoi_toi_thieu', v_rt.muc_dong_bhxh < v_ltt,
    'so_npt_thang_nay', (select count(*) from public.nguoi_phu_thuoc
      where nhan_vien_id = p_nv and giam_tru_tu <= v_thang and (giam_tru_den is null or giam_tru_den >= v_thang)),
    'nguoi_phu_thuoc', (select coalesce(jsonb_agg(to_jsonb(n) - 'he_sinh_thai_id' - 'nhan_vien_id' order by n.giam_tru_tu, n.ho_ten), '[]')
      from public.nguoi_phu_thuoc n where n.nhan_vien_id = p_nv));
end $$;

update public.quyen set mo_ta = 'Lương, hợp đồng, CCCD, ngân hàng, thuế & người phụ thuộc — mỗi lần xem đều ghi nhật ký'
where ma = 'nhan_vien.xem_rieng_tu';

revoke execute on function public.luu_nguoi_phu_thuoc(uuid, uuid, jsonb), public.xoa_nguoi_phu_thuoc(uuid, uuid),
  public.tinh_thue_tncn(numeric, int, text, date), public.xem_thue(uuid), public.an_danh_npt() from public, anon;
revoke execute on function public.an_danh_npt() from authenticated;
grant execute on function public.luu_nguoi_phu_thuoc(uuid, uuid, jsonb), public.xoa_nguoi_phu_thuoc(uuid, uuid),
  public.tinh_thue_tncn(numeric, int, text, date), public.xem_thue(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('010_thue_tncn');

commit;
