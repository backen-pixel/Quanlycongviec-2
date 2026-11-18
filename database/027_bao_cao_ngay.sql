-- 027: BÁO CÁO HẰNG NGÀY (chuyển từ QLCV cũ — "chấm công" kiểu phiếu kế hoạch / kết quả, không phải giờ vào ra).
--   Mỗi người, mỗi ngày làm việc, một phiếu theo MẪU của vai trò mình (mẫu đặt theo công ty):
--     I.  Kế hoạch  — dòng gắn module: số việc mình phụ trách, chưa xong, hạn chót ≤ ngày phiếu (quá hạn + hôm nay)
--                     [ở giai đoạn đã chọn]; hệ thống CHỐT lúc giờ kế hoạch của mẫu (mặc định 08:00)
--     II. Kết quả   — dòng gắn module + kiểu kết quả: số việc mình đã chuyển vào giai đoạn / tạo mới / tương tác trong ngày,
--                     tính tới giờ kết quả (mặc định 16:45) và CHỐT lúc đó
--     Dòng không gắn module: tự điền số. III. Mài dao, IV. Đề xuất: tự điền chữ. Người dùng thêm được dòng riêng.
--   Trước giờ chốt web hiện số TẠM TÍNH (tính lúc xem). Chốt do thợ chạy nền gọi bcn_chot_den_han() (khoá service).
--   Không bắt báo cáo: ngày nghỉ tuần (lich_lam_viec), ngày lễ, ngày nghỉ phép cả ngày đã duyệt, người đã nghỉ việc.
--   Xem phiếu người khác + nhận xét: quyền mới "bao_cao_ngay.xem" theo phạm vi 6 cấp. Mẫu: người có "to_chuc.sua".
--   Sửa phiếu của mình: hôm nay và hôm qua (sau đó khoá, giữ lịch sử thật).
begin;

-- ═════════════ 1. Dữ liệu ═════════════
create table public.bcn_mau (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  ten text not null check (length(trim(ten)) between 1 and 120),
  vai_tro text[] not null default '{}',
  gio_ke_hoach time not null default '08:00',
  gio_ket_qua time not null default '16:45',
  dang_dung boolean not null default true,
  tao_luc timestamptz not null default now(),
  check (gio_ket_qua > gio_ke_hoach)
);
create index bcn_mau_cong_ty_idx on public.bcn_mau (cong_ty_id) where dang_dung;

create table public.bcn_muc (
  id uuid primary key default gen_random_uuid(),
  mau_id uuid not null references public.bcn_mau(id) on delete cascade,
  phan text not null check (phan in ('cong_viec', 'mai_dao', 'de_xuat')),
  nhan text not null check (length(trim(nhan)) between 1 and 200),
  thu_tu int not null default 0,
  module_id uuid references public.module(id),
  buoc_id uuid references public.module_buoc(id),
  kieu_ket_qua text check (kieu_ket_qua in ('vao_buoc', 'tao_moi', 'tuong_tac')),
  check (phan = 'cong_viec' or (module_id is null and buoc_id is null and kieu_ket_qua is null)),
  check (module_id is not null or (buoc_id is null and kieu_ket_qua is null))
);
create index bcn_muc_mau_idx on public.bcn_muc (mau_id, phan, thu_tu);

create table public.bcn (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  nhan_vien_id uuid not null references public.nhan_vien(id),
  ngay date not null,
  mau_id uuid references public.bcn_mau(id) on delete set null,
  trang_thai text not null default 'nhap' check (trang_thai in ('nhap', 'da_nop')),
  nop_luc timestamptz,
  ghi_chu text check (length(ghi_chu) <= 2000),
  kh_chot_luc timestamptz,
  kq_chot_luc timestamptz,
  nhan_xet text check (length(nhan_xet) <= 2000),
  nhan_xet_boi uuid references public.nhan_vien(id),
  nhan_xet_luc timestamptz,
  tao_luc timestamptz not null default now(),
  unique (nhan_vien_id, cong_ty_id, ngay)
);
create index bcn_cong_ty_ngay_idx on public.bcn (cong_ty_id, ngay);

-- Dòng phiếu chép cấu hình từ mục lúc tạo: sửa mẫu sau đó không đổi phiếu cũ.
create table public.bcn_dong (
  id uuid primary key default gen_random_uuid(),
  bcn_id uuid not null references public.bcn(id) on delete cascade,
  muc_id uuid references public.bcn_muc(id) on delete set null,
  phan text not null check (phan in ('cong_viec', 'mai_dao', 'de_xuat')),
  nhan text not null check (length(trim(nhan)) between 1 and 200),
  thu_tu int not null default 0,
  module_id uuid,
  buoc_id uuid,
  kieu_ket_qua text,
  ke_hoach numeric check (ke_hoach >= 0 and ke_hoach < 1000000),
  ket_qua numeric check (ket_qua >= 0 and ket_qua < 1000000),
  ke_hoach_ghi_chu text check (length(ke_hoach_ghi_chu) <= 1000),
  ket_qua_ghi_chu text check (length(ket_qua_ghi_chu) <= 1000),
  unique (bcn_id, muc_id)
);
create index bcn_dong_bcn_idx on public.bcn_dong (bcn_id, phan, thu_tu);

-- Mỗi (mẫu, ngày, phần) chỉ chốt một lần — chạy nhiều bản API cùng lúc vẫn an toàn.
create table public.bcn_chot (
  mau_id uuid not null references public.bcn_mau(id) on delete cascade,
  ngay date not null,
  phan text not null check (phan in ('ke_hoach', 'ket_qua')),
  luc timestamptz not null default now(),
  so_phieu int,
  primary key (mau_id, ngay, phan)
);

-- "Kết quả" đếm theo thao tác của người đó trong nhật ký
create index nhat_ky_nguoi_luc_idx on public.nhat_ky (nguoi, luc);

-- ═════════════ 2. Quyền ═════════════
insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu, ap_pham_vi) values
  ('bao_cao_ngay.xem', 'Báo cáo hằng ngày', 'Xem báo cáo ngày của người khác',
   'Xem phiếu báo cáo hằng ngày của người trong phạm vi và ghi nhận xét', 75, true);
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi) values
  ('quan_tri', 'bao_cao_ngay.xem', 'cong_ty'), ('quan_ly_phong_ban', 'bao_cao_ngay.xem', 'phong_ban'),
  ('quan_ly_khu_vuc', 'bao_cao_ngay.xem', 'khu_vuc'), ('quan_ly_nhom', 'bao_cao_ngay.xem', 'tham_gia');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
  select v.he_sinh_thai_id, v.ma, m.quyen, m.pham_vi from public.vai_tro v
  join public.vai_tro_quyen_mau m on m.vai_tro = v.ma and m.quyen = 'bao_cao_ngay.xem'
  on conflict do nothing;

-- ═════════════ 3. Hàm phụ ═════════════
create function public.bcn_hom_nay() returns date
language sql stable set search_path = '' as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;

create function public.bcn_dau_ngay(p_ngay date) returns timestamptz
language sql immutable set search_path = '' as $$ select p_ngay::timestamp at time zone 'Asia/Ho_Chi_Minh' $$;

-- Mẫu áp cho một người ở công ty theo vai trò hiện tại (null = không phải báo cáo)
create function public.bcn_mau_cua(p_nv uuid, p_cong_ty uuid, p_ngay date) returns uuid
language sql stable security definer set search_path = '' as $$
  select m.id from public.bcn_mau m
  join public.thanh_vien tv on tv.cong_ty_id = m.cong_ty_id and tv.nhan_vien_id = p_nv
   and tv.tu_ngay <= p_ngay and (tv.den_ngay is null or tv.den_ngay >= p_ngay)
  where m.cong_ty_id = p_cong_ty and m.dang_dung and tv.vai_tro = any (m.vai_tro)
  order by m.tao_luc, m.id limit 1
$$;

-- Ngày đó người đó có phải làm báo cáo: ngày làm việc, không lễ, không nghỉ phép cả ngày đã duyệt, chưa nghỉ việc
create function public.bcn_phai_bao_cao(p_nv uuid, p_cong_ty uuid, p_ngay date) returns boolean
language sql stable security definer set search_path = '' as $$
  select (coalesce((select l.cong_ngay from public.lich_lam_viec l where l.cong_ty_id = p_cong_ty),
                   '{0,1,1,1,1,1,0.5}'::numeric[]))[extract(dow from p_ngay)::int + 1] > 0
     and not exists (select 1 from public.ngay_le where cong_ty_id = p_cong_ty and ngay = p_ngay)
     and not exists (select 1 from public.don_nghi d where d.nhan_vien_id = p_nv and d.cong_ty_id = p_cong_ty
                     and d.trang_thai = 'da_duyet' and d.nua_ngay is null and p_ngay between d.tu_ngay and d.den_ngay)
     and exists (select 1 from public.nhan_vien where id = p_nv and trang_thai <> 'nghi_viec')
$$;

-- Một con số tự động của một dòng. p_den: tính kết quả tới thời điểm này.
create function public.bcn_so(p_nv uuid, p_cong_ty uuid, p_ngay date, p_phan text, p_module uuid, p_buoc uuid, p_kieu text, p_den timestamptz)
returns numeric
language sql stable security definer set search_path = '' as $$
  select case
    when p_module is null then null
    when p_phan = 'ke_hoach' then (
      select count(*) from public.ban_ghi b
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module and b.phu_trach_id = p_nv and b.ket_thuc_luc is null
        and b.han_chot <= p_ngay and (p_buoc is null or b.buoc_id = p_buoc))
    when p_kieu = 'tao_moi' then (
      select count(*) from public.ban_ghi b
      where b.cong_ty_id = p_cong_ty and b.module_id = p_module and b.nguoi_tao = p_nv
        and b.tao_luc >= public.bcn_dau_ngay(p_ngay) and b.tao_luc <= p_den)
    when p_kieu = 'vao_buoc' then (
      select count(distinct k.ban_ghi_id) from public.nhat_ky k join public.ban_ghi b on b.id::text = k.ban_ghi_id
      where k.nguoi = (select auth_user_id from public.nhan_vien where id = p_nv) and k.bang = 'ban_ghi'
        and k.luc >= public.bcn_dau_ngay(p_ngay) and k.luc <= p_den
        and b.cong_ty_id = p_cong_ty and b.module_id = p_module
        and (k.hanh_dong = 'INSERT' or (k.hanh_dong = 'UPDATE' and (k.sau ->> 'buoc_id') is distinct from (k.truoc ->> 'buoc_id')))
        and (p_buoc is null or k.sau ->> 'buoc_id' = p_buoc::text))
    when p_kieu = 'tuong_tac' then (
      select count(distinct x) from (
        select k.ban_ghi_id x from public.nhat_ky k join public.ban_ghi b on b.id::text = k.ban_ghi_id
        where k.nguoi = (select auth_user_id from public.nhan_vien where id = p_nv)
          and k.bang in ('ban_ghi', 'ban_ghi_nguoi', 'ban_ghi_nhay_cam') and k.hanh_dong <> 'XEM'
          and k.luc >= public.bcn_dau_ngay(p_ngay) and k.luc <= p_den and b.cong_ty_id = p_cong_ty and b.module_id = p_module
        union
        select bl.ban_ghi_id::text from public.ban_ghi_binh_luan bl join public.ban_ghi b on b.id = bl.ban_ghi_id
        where bl.nguoi_id = p_nv and bl.tao_luc >= public.bcn_dau_ngay(p_ngay) and bl.tao_luc <= p_den
          and b.cong_ty_id = p_cong_ty and b.module_id = p_module) t)
  end
$$;

-- Lấy (hoặc tạo) phiếu của một người cho một ngày, chép dòng từ mẫu.
create function public.bcn_lay(p_nv uuid, p_cong_ty uuid, p_ngay date, p_mau uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  select id into v_id from public.bcn where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and ngay = p_ngay;
  if v_id is not null then return v_id; end if;
  insert into public.bcn (he_sinh_thai_id, cong_ty_id, nhan_vien_id, ngay, mau_id)
  select c.he_sinh_thai_id, c.id, p_nv, p_ngay, p_mau from public.cong_ty c where c.id = p_cong_ty
  on conflict (nhan_vien_id, cong_ty_id, ngay) do nothing
  returning id into v_id;
  if v_id is null then -- tạo song song: lấy phiếu vừa có
    select id into v_id from public.bcn where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and ngay = p_ngay;
    return v_id;
  end if;
  insert into public.bcn_dong (bcn_id, muc_id, phan, nhan, thu_tu, module_id, buoc_id, kieu_ket_qua)
  select v_id, m.id, m.phan, m.nhan, m.thu_tu, m.module_id, m.buoc_id, m.kieu_ket_qua from public.bcn_muc m where m.mau_id = p_mau;
  return v_id;
end $$;

-- Điền số tự động của một phần vào phiếu và đánh dấu đã chốt.
create function public.bcn_dien_tu_dong(p_id uuid, p_phan text, p_den timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.bcn;
begin
  select * into r from public.bcn where id = p_id;
  if p_phan = 'ke_hoach' then
    update public.bcn_dong d set ke_hoach = public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ke_hoach', d.module_id, d.buoc_id, null, p_den)
    where d.bcn_id = p_id and d.module_id is not null;
    update public.bcn set kh_chot_luc = now() where id = p_id;
  else
    update public.bcn_dong d set ket_qua = public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ket_qua', d.module_id, d.buoc_id, d.kieu_ket_qua, p_den)
    where d.bcn_id = p_id and d.kieu_ket_qua is not null;
    update public.bcn set kq_chot_luc = now() where id = p_id;
  end if;
end $$;

-- Phiếu dạng JSON cho web: chưa chốt thì số tự động là TẠM TÍNH (tính ngay lúc xem).
create function public.bcn_json(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  with r as (select * from public.bcn where id = p_id),
  m as (select * from public.bcn_mau where id = (select mau_id from r)),
  den as (select least(now(), public.bcn_dau_ngay(r.ngay) + coalesce((select gio_ket_qua from m), time '16:45')) t from r)
  select to_jsonb(r) - 'he_sinh_thai_id' || jsonb_build_object(
    'ho_ten', (select ho_ten from public.nhan_vien where id = r.nhan_vien_id),
    'nhan_xet_boi_ten', (select ho_ten from public.nhan_vien where id = r.nhan_xet_boi),
    'mau', (select jsonb_build_object('id', m.id, 'ten', m.ten, 'gio_ke_hoach', m.gio_ke_hoach, 'gio_ket_qua', m.gio_ket_qua) from m),
    'sua_duoc', r.ngay >= public.bcn_hom_nay() - 1,
    'dong', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', d.id, 'phan', d.phan, 'nhan', d.nhan, 'rieng', d.muc_id is null,
        'module', (select ten from public.module where id = d.module_id), 'giai_doan', (select ten from public.module_buoc where id = d.buoc_id),
        'kieu_ket_qua', d.kieu_ket_qua, 'tu_dong_kh', d.module_id is not null, 'tu_dong_kq', d.kieu_ket_qua is not null,
        'ke_hoach', case when d.module_id is not null and r.kh_chot_luc is null
                         then public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ke_hoach', d.module_id, d.buoc_id, null, now()) else d.ke_hoach end,
        'ket_qua', case when d.kieu_ket_qua is not null and r.kq_chot_luc is null
                        then public.bcn_so(r.nhan_vien_id, r.cong_ty_id, r.ngay, 'ket_qua', d.module_id, d.buoc_id, d.kieu_ket_qua, (select t from den)) else d.ket_qua end,
        'tam_tinh_kh', d.module_id is not null and r.kh_chot_luc is null,
        'tam_tinh_kq', d.kieu_ket_qua is not null and r.kq_chot_luc is null,
        'ke_hoach_ghi_chu', d.ke_hoach_ghi_chu, 'ket_qua_ghi_chu', d.ket_qua_ghi_chu)
      order by array_position(array['cong_viec', 'mai_dao', 'de_xuat'], d.phan), d.muc_id is null, d.thu_tu, d.nhan), '[]')
      from public.bcn_dong d where d.bcn_id = r.id))
  from r
$$;

-- Vị trí hiện tại của một người ở công ty (để xét phạm vi người xem)
create function public.bcn_xem_duoc(p_nv uuid, p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_nv = public.toi() or exists (
    select 1 from public.thanh_vien tv where tv.nhan_vien_id = p_nv and tv.cong_ty_id = p_cong_ty
      and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
      and public.trong_pham_vi(p_cong_ty, 'bao_cao_ngay.xem', p_nv, tv.phong_ban_id, tv.khu_vuc_id, tv.quan_ly_id))
$$;

-- ═════════════ 4. Phiếu của tôi ═════════════
create function public.bcn_cua_toi(p_cong_ty uuid, p_ngay date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_id uuid; v_mau uuid; v_hn date := public.bcn_hom_nay();
begin
  if v_toi is null or p_cong_ty not in (select public.cong_ty_cua_toi()) then
    raise exception 'Không thuộc công ty này' using errcode = '42501';
  end if;
  if p_ngay > v_hn then raise exception 'Chưa tới ngày này'; end if;
  select id into v_id from public.bcn where nhan_vien_id = v_toi and cong_ty_id = p_cong_ty and ngay = p_ngay;
  if v_id is null then
    v_mau := public.bcn_mau_cua(v_toi, p_cong_ty, p_ngay);
    if v_mau is null then return jsonb_build_object('phai_bao_cao', false, 'ly_do', 'Vai trò của bạn ở công ty này chưa có mẫu báo cáo hằng ngày'); end if;
    if p_ngay < v_hn - 7 then return jsonb_build_object('phai_bao_cao', false, 'ly_do', 'Ngày này không có phiếu'); end if;
    v_id := public.bcn_lay(v_toi, p_cong_ty, p_ngay, v_mau);
  end if;
  return public.bcn_json(v_id) || jsonb_build_object('phai_bao_cao', public.bcn_phai_bao_cao(v_toi, p_cong_ty, p_ngay));
end $$;

-- Lưu phiếu của mình. p_dong: [{id, ke_hoach?, ket_qua?, ke_hoach_ghi_chu?, ket_qua_ghi_chu?, nhan?} | {id, xoa: true} | {phan, nhan, …} (dòng riêng mới)]
create function public.bcn_luu(p_id uuid, p_dong jsonb, p_ghi_chu text default null, p_nop boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.bcn; d jsonb; l public.bcn_dong; v_so numeric;
begin
  select * into r from public.bcn where id = p_id for update;
  if not found or r.nhan_vien_id is distinct from public.toi() then raise exception 'Không phải phiếu của bạn' using errcode = '42501'; end if;
  if r.ngay < public.bcn_hom_nay() - 1 then raise exception 'Phiếu ngày % đã khoá (chỉ sửa được hôm nay và hôm qua)', to_char(r.ngay, 'DD/MM/YYYY'); end if;
  for d in select x from jsonb_array_elements(coalesce(p_dong, '[]')) x loop
    if d ? 'id' then
      select * into l from public.bcn_dong where id = (d ->> 'id')::uuid and bcn_id = p_id;
      if not found then raise exception 'Dòng không thuộc phiếu này'; end if;
      if coalesce((d ->> 'xoa')::boolean, false) then
        if l.muc_id is not null then raise exception 'Chỉ xoá được dòng bạn tự thêm'; end if;
        delete from public.bcn_dong where id = l.id;
        continue;
      end if;
      if d ? 'ke_hoach' and l.module_id is not null then raise exception 'Kế hoạch "%" do hệ thống tính, không sửa tay', l.nhan; end if;
      if d ? 'ket_qua' and l.kieu_ket_qua is not null then raise exception 'Kết quả "%" do hệ thống tính, không sửa tay', l.nhan; end if;
      update public.bcn_dong set
        ke_hoach = case when d ? 'ke_hoach' then nullif(d ->> 'ke_hoach', '')::numeric else ke_hoach end,
        ket_qua = case when d ? 'ket_qua' then nullif(d ->> 'ket_qua', '')::numeric else ket_qua end,
        ke_hoach_ghi_chu = case when d ? 'ke_hoach_ghi_chu' then nullif(trim(d ->> 'ke_hoach_ghi_chu'), '') else ke_hoach_ghi_chu end,
        ket_qua_ghi_chu = case when d ? 'ket_qua_ghi_chu' then nullif(trim(d ->> 'ket_qua_ghi_chu'), '') else ket_qua_ghi_chu end,
        nhan = case when d ? 'nhan' and l.muc_id is null then trim(d ->> 'nhan') else nhan end
      where id = l.id;
    else
      if (select count(*) from public.bcn_dong where bcn_id = p_id and muc_id is null) >= 20 then raise exception 'Tối đa 20 dòng tự thêm'; end if;
      insert into public.bcn_dong (bcn_id, phan, nhan, thu_tu, ke_hoach, ket_qua, ke_hoach_ghi_chu, ket_qua_ghi_chu)
      values (p_id, d ->> 'phan', trim(d ->> 'nhan'), 1000, nullif(d ->> 'ke_hoach', '')::numeric, nullif(d ->> 'ket_qua', '')::numeric,
              nullif(trim(d ->> 'ke_hoach_ghi_chu'), ''), nullif(trim(d ->> 'ket_qua_ghi_chu'), ''));
    end if;
  end loop;
  update public.bcn set ghi_chu = coalesce(nullif(trim(p_ghi_chu), ''), case when p_ghi_chu is null then ghi_chu end),
    trang_thai = case when p_nop then 'da_nop' else trang_thai end,
    nop_luc = case when p_nop then coalesce(nop_luc, now()) else nop_luc end
  where id = p_id;
  return public.bcn_json(p_id);
end $$;

-- ═════════════ 5. Quản lý: xem, nhóm, nhận xét ═════════════
create function public.bcn_xem(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r public.bcn;
begin
  select * into r from public.bcn where id = p_id;
  if not found or not public.bcn_xem_duoc(r.nhan_vien_id, r.cong_ty_id) then
    raise exception 'Không có quyền xem phiếu này' using errcode = '42501';
  end if;
  return public.bcn_json(p_id);
end $$;

-- Mọi người trong phạm vi xem của tôi có mẫu báo cáo (hoặc đã có phiếu) ở ngày đó.
create function public.bcn_nhom(p_cong_ty uuid, p_ngay date) returns jsonb
language sql stable security definer set search_path = '' as $$
  with nguoi as (
    select distinct on (tv.nhan_vien_id) tv.nhan_vien_id nv, tv.phong_ban_id, tv.khu_vuc_id
    from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= p_ngay and (tv.den_ngay is null or tv.den_ngay >= p_ngay)
      and n.trang_thai <> 'nghi_viec'
    order by tv.nhan_vien_id, tv.tu_ngay desc
  ), ds as (
    select g.*, b.id bcn_id, b.trang_thai, b.nop_luc, b.nhan_xet is not null co_nhan_xet, b.kh_chot_luc, b.kq_chot_luc,
           coalesce(b.mau_id, public.bcn_mau_cua(g.nv, p_cong_ty, p_ngay)) mau_id
    from nguoi g left join public.bcn b on b.nhan_vien_id = g.nv and b.cong_ty_id = p_cong_ty and b.ngay = p_ngay
    where public.bcn_xem_duoc(g.nv, p_cong_ty)
  )
  select coalesce(jsonb_agg(jsonb_build_object(
      'nhan_vien_id', ds.nv, 'ho_ten', n.ho_ten, 'phong_ban', pb.ten, 'khu_vuc', kv.ten, 'mau', m.ten,
      'bcn_id', ds.bcn_id, 'trang_thai', coalesce(ds.trang_thai, 'chua_co'), 'nop_luc', ds.nop_luc, 'co_nhan_xet', coalesce(ds.co_nhan_xet, false),
      'phai_bao_cao', public.bcn_phai_bao_cao(ds.nv, p_cong_ty, p_ngay),
      'tong_ke_hoach', (select sum(ke_hoach) from public.bcn_dong where bcn_id = ds.bcn_id and phan = 'cong_viec'),
      'tong_ket_qua', (select sum(ket_qua) from public.bcn_dong where bcn_id = ds.bcn_id and phan = 'cong_viec'),
      'da_chot', ds.kq_chot_luc is not null)
    order by pb.ten nulls last, n.ho_ten), '[]')
  from ds join public.nhan_vien n on n.id = ds.nv
  left join public.phong_ban pb on pb.id = ds.phong_ban_id left join public.khu_vuc kv on kv.id = ds.khu_vuc_id
  left join public.bcn_mau m on m.id = ds.mau_id
  where ds.mau_id is not null
$$;

create function public.bcn_nhan_xet(p_id uuid, p_noi_dung text) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.bcn;
begin
  select * into r from public.bcn where id = p_id for update;
  if not found or r.nhan_vien_id = public.toi() or not public.bcn_xem_duoc(r.nhan_vien_id, r.cong_ty_id) then
    raise exception 'Không nhận xét được phiếu này' using errcode = '42501';
  end if;
  if length(trim(coalesce(p_noi_dung, ''))) not between 1 and 2000 then raise exception 'Nhận xét từ 1 tới 2000 ký tự'; end if;
  update public.bcn set nhan_xet = trim(p_noi_dung), nhan_xet_boi = public.toi(), nhan_xet_luc = now() where id = p_id;
  perform public.gui_thong_bao(r.he_sinh_thai_id, r.nhan_vien_id,
    'Quản lý đã nhận xét báo cáo ngày ' || to_char(r.ngay, 'DD/MM/YYYY') || ': ' || left(trim(p_noi_dung), 200), null);
end $$;

-- ═════════════ 6. Mẫu báo cáo ═════════════
create function public.bcn_ds_mau(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_cong_ty not in (select public.cong_ty_cua_toi()) then raise exception 'Không thuộc công ty này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(to_jsonb(m) - 'he_sinh_thai_id' || jsonb_build_object('muc',
      (select coalesce(jsonb_agg(to_jsonb(i) - 'mau_id' order by array_position(array['cong_viec', 'mai_dao', 'de_xuat'], i.phan), i.thu_tu), '[]')
       from public.bcn_muc i where i.mau_id = m.id)) order by m.dang_dung desc, m.tao_luc), '[]')
    from public.bcn_mau m where m.cong_ty_id = p_cong_ty);
end $$;

-- p_du_lieu: {ten, vai_tro[], gio_ke_hoach, gio_ket_qua, dang_dung, muc: [{id?, phan, nhan, module_id?, buoc_id?, kieu_ket_qua?}]}
create function public.bcn_luu_mau(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.cong_ty; v_id uuid := p_id; i jsonb; v_thu int := 0; v_giu uuid[] := '{}'; v_muc uuid;
begin
  if not public.co_quyen(p_cong_ty, 'to_chuc.sua') then raise exception 'Cần quyền "Sửa cơ cấu tổ chức"' using errcode = '42501'; end if;
  select * into c from public.cong_ty where id = p_cong_ty;
  if jsonb_typeof(p_du_lieu -> 'muc') <> 'array' or jsonb_array_length(p_du_lieu -> 'muc') > 60 then raise exception 'Danh sách mục không hợp lệ (tối đa 60)'; end if;
  if jsonb_typeof(coalesce(p_du_lieu -> 'vai_tro', '[]')) <> 'array' then raise exception 'Vai trò phải là danh sách'; end if;
  if length(trim(coalesce(p_du_lieu ->> 'ten', ''))) = 0 then raise exception 'Nhập tên mẫu'; end if;
  if exists (select 1 from jsonb_array_elements_text(coalesce(p_du_lieu -> 'vai_tro', '[]')) v
             where not exists (select 1 from public.vai_tro where he_sinh_thai_id = c.he_sinh_thai_id and ma = v)) then
    raise exception 'Vai trò không tồn tại';
  end if;
  if v_id is null then
    insert into public.bcn_mau (he_sinh_thai_id, cong_ty_id, ten, vai_tro, gio_ke_hoach, gio_ket_qua, dang_dung)
    values (c.he_sinh_thai_id, p_cong_ty, trim(p_du_lieu ->> 'ten'), array(select jsonb_array_elements_text(coalesce(p_du_lieu -> 'vai_tro', '[]'))),
            coalesce((p_du_lieu ->> 'gio_ke_hoach')::time, '08:00'), coalesce((p_du_lieu ->> 'gio_ket_qua')::time, '16:45'),
            coalesce((p_du_lieu ->> 'dang_dung')::boolean, true))
    returning id into v_id;
  else
    update public.bcn_mau set ten = trim(p_du_lieu ->> 'ten'), vai_tro = array(select jsonb_array_elements_text(coalesce(p_du_lieu -> 'vai_tro', '[]'))),
      gio_ke_hoach = coalesce((p_du_lieu ->> 'gio_ke_hoach')::time, gio_ke_hoach), gio_ket_qua = coalesce((p_du_lieu ->> 'gio_ket_qua')::time, gio_ket_qua),
      dang_dung = coalesce((p_du_lieu ->> 'dang_dung')::boolean, dang_dung)
    where id = v_id and cong_ty_id = p_cong_ty;
    if not found then raise exception 'Không có mẫu này'; end if;
  end if;
  for i in select x from jsonb_array_elements(p_du_lieu -> 'muc') x loop
    v_thu := v_thu + 1;
    if nullif(i ->> 'module_id', '') is not null then
      if not exists (select 1 from public.cong_ty_module cm join public.module m on m.id = cm.module_id
                     where cm.cong_ty_id = p_cong_ty and m.id = (i ->> 'module_id')::uuid and m.dang_hoat_dong) then
        raise exception 'Mục "%": công ty không dùng module này', i ->> 'nhan';
      end if;
      if nullif(i ->> 'buoc_id', '') is not null and not exists (select 1 from public.module_buoc
           where id = (i ->> 'buoc_id')::uuid and module_id = (i ->> 'module_id')::uuid) then
        raise exception 'Mục "%": giai đoạn không thuộc module', i ->> 'nhan';
      end if;
    end if;
    v_muc := nullif(i ->> 'id', '')::uuid;
    if v_muc is not null and exists (select 1 from public.bcn_muc where id = v_muc and mau_id = v_id) then
      update public.bcn_muc set phan = i ->> 'phan', nhan = trim(i ->> 'nhan'), thu_tu = v_thu,
        module_id = nullif(i ->> 'module_id', '')::uuid, buoc_id = nullif(i ->> 'buoc_id', '')::uuid, kieu_ket_qua = nullif(i ->> 'kieu_ket_qua', '')
      where id = v_muc;
    else
      insert into public.bcn_muc (mau_id, phan, nhan, thu_tu, module_id, buoc_id, kieu_ket_qua)
      values (v_id, i ->> 'phan', trim(i ->> 'nhan'), v_thu, nullif(i ->> 'module_id', '')::uuid, nullif(i ->> 'buoc_id', '')::uuid, nullif(i ->> 'kieu_ket_qua', ''))
      returning id into v_muc;
    end if;
    v_giu := v_giu || v_muc;
  end loop;
  delete from public.bcn_muc where mau_id = v_id and id <> all (v_giu);
  return v_id;
end $$;

-- ═════════════ 7. Chốt theo giờ — chỉ backend (khoá service) gọi, mỗi lượt thợ chạy nền ═════════════
create function public.bcn_chot_den_han() returns int
language plpgsql security definer set search_path = '' as $$
declare m public.bcn_mau; v_phan text; v_ngay date := public.bcn_hom_nay();
  v_gio time := (now() at time zone 'Asia/Ho_Chi_Minh')::time; v_nv uuid; v_so int; v_tong int := 0;
begin
  for m in select * from public.bcn_mau where dang_dung loop
    foreach v_phan in array array['ke_hoach', 'ket_qua'] loop
      continue when v_gio < case v_phan when 'ke_hoach' then m.gio_ke_hoach else m.gio_ket_qua end;
      insert into public.bcn_chot (mau_id, ngay, phan) values (m.id, v_ngay, v_phan) on conflict do nothing;
      continue when not found;
      v_so := 0;
      for v_nv in select distinct tv.nhan_vien_id from public.thanh_vien tv
                  where tv.cong_ty_id = m.cong_ty_id and tv.vai_tro = any (m.vai_tro)
                    and tv.tu_ngay <= v_ngay and (tv.den_ngay is null or tv.den_ngay >= v_ngay) loop
        continue when public.bcn_mau_cua(v_nv, m.cong_ty_id, v_ngay) is distinct from m.id
                   or not public.bcn_phai_bao_cao(v_nv, m.cong_ty_id, v_ngay);
        perform public.bcn_dien_tu_dong(public.bcn_lay(v_nv, m.cong_ty_id, v_ngay, m.id), v_phan,
          case when v_phan = 'ket_qua' then public.bcn_dau_ngay(v_ngay) + m.gio_ket_qua else now() end);
        v_so := v_so + 1;
      end loop;
      update public.bcn_chot set so_phieu = v_so where mau_id = m.id and ngay = v_ngay and phan = v_phan;
      v_tong := v_tong + v_so;
    end loop;
  end loop;
  return v_tong;
end $$;

-- ═════════════ 8. RLS, quyền gọi ═════════════
alter table public.bcn_mau enable row level security;
alter table public.bcn_muc enable row level security;
alter table public.bcn enable row level security;
alter table public.bcn_dong enable row level security;
alter table public.bcn_chot enable row level security;
-- mọi truy cập đi qua hàm (không policy = người dùng không đọc / ghi thẳng bảng)
revoke all on public.bcn_mau, public.bcn_muc, public.bcn, public.bcn_dong, public.bcn_chot from anon, authenticated;

revoke execute on function public.bcn_hom_nay(), public.bcn_dau_ngay(date), public.bcn_mau_cua(uuid, uuid, date),
  public.bcn_phai_bao_cao(uuid, uuid, date), public.bcn_so(uuid, uuid, date, text, uuid, uuid, text, timestamptz),
  public.bcn_lay(uuid, uuid, date, uuid), public.bcn_dien_tu_dong(uuid, text, timestamptz), public.bcn_json(uuid),
  public.bcn_xem_duoc(uuid, uuid), public.bcn_chot_den_han() from public, anon, authenticated;
revoke execute on function public.bcn_cua_toi(uuid, date), public.bcn_luu(uuid, jsonb, text, boolean), public.bcn_xem(uuid),
  public.bcn_nhom(uuid, date), public.bcn_nhan_xet(uuid, text), public.bcn_ds_mau(uuid), public.bcn_luu_mau(uuid, uuid, jsonb) from public, anon;
grant execute on function public.bcn_cua_toi(uuid, date), public.bcn_luu(uuid, jsonb, text, boolean), public.bcn_xem(uuid),
  public.bcn_nhom(uuid, date), public.bcn_nhan_xet(uuid, text), public.bcn_ds_mau(uuid), public.bcn_luu_mau(uuid, uuid, jsonb) to authenticated;
grant execute on function public.bcn_chot_den_han() to service_role;

commit;
