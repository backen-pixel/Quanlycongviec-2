-- 015: KHUNG BẢN GHI CHUNG CHO MỌI MODULE (docs/04 §2.3–2.6, bước Q2).
--   ban_ghi            : một bản ghi của một module ở một công ty (cơ hội CRM, lệnh sản xuất, lệnh giao lắp, module tự tạo…).
--   ban_ghi_nguoi      : người tham gia / theo dõi (phạm vi "tham_gia").
--   ban_ghi_nhay_cam   : giá trị tiền — chỉ đọc qua hàm, cần quyền xem_nhay_cam, mỗi lần đọc ghi nhật ký.
--   ban_ghi_binh_luan  : bình luận trên dòng thời gian.
-- Quyền: mỗi module có 7 quyền "<module>.<hành động>" (xem, xem_nhay_cam, tao, sua, chuyen_buoc, chot, huy), có phạm vi:
--   ca_nhan = mình phụ trách · tham_gia = mình có tên trên bản ghi · phong_ban · khu_vuc · cong_ty. Người phụ trách luôn trong phạm vi.
--   Vào giai đoạn "thắng" cần thêm quyền chot, vào "huỷ" cần quyền huy (và lý do). Hành động quan_tri (sửa giai đoạn) vẫn là quản trị HST.
-- Mọi ghi đi qua hàm (bảng không cấp insert/update). Đổi giai đoạn chỉ qua chuyen_buoc().
-- Chưa có: bàn giao tự động theo luồng (Q5), trường tuỳ chỉnh (Q7), xuất Excel.
begin;

-- ═════════════ 1. Quyền theo module ═════════════
alter table public.quyen add column module text;   -- null = quyền hệ thống; có giá trị = mã module (quyền trên bản ghi)

create function public.tao_quyen_module(p_ma text, p_ten text, p_thu_tu int) returns void
language sql security definer set search_path = '' as $$
  insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu, ap_pham_vi, module)
  select p_ma || '.' || h.ma, p_ten, h.ten, h.mo_ta, p_thu_tu + h.so, true, p_ma
  from (values
    (1, 'xem', 'Xem', 'Thấy bản ghi trong Kanban, danh sách, chi tiết'),
    (2, 'xem_nhay_cam', 'Xem giá trị tiền', 'Thấy giá trị, tổng tiền theo giai đoạn — ghi nhật ký mỗi lần xem'),
    (3, 'tao', 'Tạo', 'Tạo bản ghi mới'),
    (4, 'sua', 'Sửa', 'Sửa thông tin, đổi người phụ trách, người tham gia'),
    (5, 'chuyen_buoc', 'Chuyển giai đoạn', 'Kéo bản ghi sang giai đoạn khác'),
    (6, 'chot', 'Chốt / thắng', 'Đưa vào giai đoạn hoàn thành (thắng deal, QC đạt, nghiệm thu)'),
    (7, 'huy', 'Huỷ / thua', 'Đưa vào giai đoạn huỷ — phải ghi lý do')
  ) h(so, ma, ten, mo_ta)
  on conflict (ma) do nothing;
$$;
select public.tao_quyen_module(ma, ten, 200 + thu_tu * 10) from public.module_mau;

-- Mặc định: Quản trị toàn công ty; Nhân viên làm việc trên bản ghi của mình / mình tham gia. Nhân sự: không.
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi)
select 'quan_tri', q.ma, 'cong_ty' from public.quyen q where q.module is not null
union all
select 'nhan_vien', q.ma, case when q.ma ~ '\.(xem|sua|chuyen_buoc)$' then 'tham_gia' else 'ca_nhan' end
from public.quyen q where q.module is not null;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select v.he_sinh_thai_id, v.ma, m.quyen, m.pham_vi
from public.vai_tro v join public.vai_tro_quyen_mau m on m.vai_tro = v.ma
join public.quyen q on q.ma = m.quyen and q.module is not null
on conflict do nothing;

-- Quyền trên một NHÂN VIÊN chỉ là quyền hệ thống (quyền module không áp lên người).
create or replace function public.quyen_cua_toi_tren_nv(p_nv uuid) returns table (cong_ty_id uuid, quyen text)
language sql stable security definer set search_path = '' as $$
  select ct.cong_ty_id, q.ma
  from (select distinct cong_ty_id from public.thanh_vien where nhan_vien_id = p_nv) ct
  cross join public.quyen q
  where q.ap_pham_vi and q.module is null and public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, q.ma)
$$;


-- ═════════════ 2. Bảng ═════════════
create table public.ban_ghi (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null,
  cong_ty_id uuid not null references public.cong_ty(id),
  module_id uuid not null,
  buoc_id uuid not null references public.module_buoc(id),
  so int not null,
  tieu_de text not null check (length(trim(tieu_de)) between 1 and 300),
  mo_ta text check (length(mo_ta) <= 5000),
  phu_trach_id uuid references public.nhan_vien(id),
  phong_ban_id uuid,
  khu_vuc_id uuid,
  han_chot date,
  uu_tien text not null default 'thuong' check (uu_tien in ('thap', 'thuong', 'cao')),
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now(),
  ket_thuc_luc timestamptz,              -- vào giai đoạn thắng / huỷ
  unique (cong_ty_id, module_id, so),
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id),
  foreign key (phong_ban_id, cong_ty_id) references public.phong_ban(id, cong_ty_id),
  foreign key (khu_vuc_id, cong_ty_id) references public.khu_vuc(id, cong_ty_id)
);
create index ban_ghi_ds_idx on public.ban_ghi (cong_ty_id, module_id, buoc_id);
create index ban_ghi_phu_trach_idx on public.ban_ghi (phu_trach_id);

create table public.ban_ghi_nguoi (
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id),
  vai text not null default 'tham_gia' check (vai in ('tham_gia', 'theo_doi')),
  primary key (ban_ghi_id, nhan_vien_id)
);
create index ban_ghi_nguoi_nv_idx on public.ban_ghi_nguoi (nhan_vien_id, ban_ghi_id);

create table public.ban_ghi_nhay_cam (
  ban_ghi_id uuid primary key references public.ban_ghi(id) on delete cascade,
  gia_tri numeric(16, 0) check (gia_tri >= 0)
);

create table public.ban_ghi_binh_luan (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  nguoi_id uuid not null references public.nhan_vien(id),
  noi_dung text not null check (length(trim(noi_dung)) between 1 and 5000),
  tao_luc timestamptz not null default now()
);
create index ban_ghi_binh_luan_idx on public.ban_ghi_binh_luan (ban_ghi_id, tao_luc);

create trigger nhat_ky_ban_ghi after insert or update on public.ban_ghi for each row execute function public.ghi_nhat_ky();


-- ═════════════ 3. Phạm vi trên một bản ghi ═════════════
-- p_ban_ghi null = bản ghi sắp tạo / vị trí mới (chỉ xét người phụ trách, phòng ban, khu vực).
-- shortcut: gọi theo từng dòng trong RLS và danh sách — ổn tới vài chục nghìn bản ghi / công ty; nhiều hơn thì tính sẵn tập phạm vi mỗi câu lệnh (docs/04 §4).
create function public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid)
returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    join public.vai_tro_quyen vq on vq.he_sinh_thai_id = toi.he_sinh_thai_id and vq.vai_tro = toi.vai_tro and vq.quyen = p_quyen
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and (p_phu_trach = toi.nhan_vien_id or case vq.pham_vi
        when 'cong_ty'   then true
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
        else false end)
  )
$$;

create function public.co_quyen_ban_ghi(p_id uuid, p_hanh_dong text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.' || p_hanh_dong, b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    from public.ban_ghi b join public.module m on m.id = b.module_id where b.id = p_id), false)
$$;

alter table public.ban_ghi enable row level security;
alter table public.ban_ghi_nguoi enable row level security;
alter table public.ban_ghi_nhay_cam enable row level security;     -- không policy: chỉ qua hàm
alter table public.ban_ghi_binh_luan enable row level security;
create policy doc on public.ban_ghi for select to authenticated
  using (public.pham_vi_ban_ghi(cong_ty_id, (select m.ma from public.module m where m.id = module_id) || '.xem',
                                id, phu_trach_id, phong_ban_id, khu_vuc_id));
create policy doc on public.ban_ghi_nguoi for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
create policy doc on public.ban_ghi_binh_luan for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.ban_ghi, public.ban_ghi_nguoi, public.ban_ghi_nhay_cam, public.ban_ghi_binh_luan from anon, authenticated;
grant select on public.ban_ghi, public.ban_ghi_nguoi, public.ban_ghi_binh_luan to authenticated;


-- ═════════════ 4. Ghi ═════════════
-- Kiểm người phụ trách / phòng ban / khu vực thuộc công ty; mặc định phòng ban, khu vực theo vị trí hiện tại của người phụ trách.
create function public.kiem_vi_tri_ban_ghi(p_cong_ty uuid, inout p_phu_trach uuid, inout p_phong_ban uuid, inout p_khu_vuc uuid, p_mac_dinh boolean)
language plpgsql stable security definer set search_path = '' as $$
declare tv public.thanh_vien;
begin
  if p_phu_trach is not null then
    select * into tv from public.thanh_vien where nhan_vien_id = p_phu_trach and cong_ty_id = p_cong_ty
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if not found then raise exception 'Người phụ trách không thuộc công ty này'; end if;
    if p_mac_dinh then p_phong_ban := coalesce(p_phong_ban, tv.phong_ban_id); p_khu_vuc := coalesce(p_khu_vuc, tv.khu_vuc_id); end if;
  end if;
end $$;

create function public.tao_ban_ghi(p_cong_ty uuid, p_module uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  m public.module; c public.cong_ty; r public.ban_ghi; v_buoc public.module_buoc; v_gia numeric; v_id uuid;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  select * into m from public.module where id = p_module and he_sinh_thai_id = c.he_sinh_thai_id and dang_hoat_dong;
  if not found or not exists (select 1 from public.quyen where module = m.ma) then raise exception 'Không có module này'; end if;
  r := jsonb_populate_record(null::public.ban_ghi, p_du_lieu);
  if (p_du_lieu ->> 'buoc_id') is not null then
    select * into v_buoc from public.module_buoc where id = r.buoc_id and module_id = m.id and dang_hoat_dong and loai in ('bat_dau', 'thuong');
  else
    select * into v_buoc from public.module_buoc where module_id = m.id and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  end if;
  if v_buoc.id is null then raise exception 'Giai đoạn không hợp lệ (không tạo thẳng vào giai đoạn kết thúc)'; end if;

  r.phu_trach_id := case when p_du_lieu ? 'phu_trach_id' then r.phu_trach_id else public.toi() end;
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, true) p;
  if not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.tao', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền tạo bản ghi ở vị trí này' using errcode = '42501';
  end if;
  v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
  if v_gia is not null and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.xem_nhay_cam', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền nhập giá trị tiền' using errcode = '42501';
  end if;

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || p_module::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao)
  values (c.he_sinh_thai_id, p_cong_ty, m.id, v_buoc.id,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = m.id), 0) + 1,
          r.tieu_de, r.mo_ta, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, r.han_chot, coalesce(r.uu_tien, 'thuong'), public.toi())
  returning id into v_id;
  -- người tạo khác người phụ trách vẫn theo dõi được (phạm vi "tham_gia")
  if public.toi() is distinct from r.phu_trach_id and public.toi() is not null then
    insert into public.ban_ghi_nguoi values (v_id, public.toi(), 'theo_doi');
  end if;
  if v_gia is not null then insert into public.ban_ghi_nhay_cam values (v_id, v_gia); end if;
  return v_id;
end $$;

-- Sửa trường thường (+ giá trị nếu có quyền). Đổi người phụ trách / phòng ban / khu vực: vị trí MỚI cũng phải trong phạm vi sửa.
create function public.sua_ban_ghi(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; r public.ban_ghi; m public.module; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  select * into m from public.module where id = b.module_id;
  r := jsonb_populate_record(b, p_du_lieu - 'id' - 'cong_ty_id' - 'module_id' - 'buoc_id' - 'so' - 'nguoi_tao' - 'he_sinh_thai_id');
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(b.cong_ty_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, false) p;
  if (r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) is distinct from (b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
     and not public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.sua', p_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Vị trí mới nằm ngoài phạm vi của bạn' using errcode = '42501';
  end if;
  update public.ban_ghi set tieu_de = r.tieu_de, mo_ta = r.mo_ta, phu_trach_id = r.phu_trach_id, phong_ban_id = r.phong_ban_id,
    khu_vuc_id = r.khu_vuc_id, han_chot = r.han_chot, uu_tien = r.uu_tien, cap_nhat_luc = now()
  where id = p_id;
  if p_du_lieu ? 'gia_tri' then
    if not public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam') then raise exception 'Không có quyền sửa giá trị tiền' using errcode = '42501'; end if;
    v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
    insert into public.ban_ghi_nhay_cam values (p_id, v_gia) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri')), b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $$;

-- Một cửa đổi giai đoạn (docs/04 §2.6).
create function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; d public.module_buoc;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong;
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then now() end
  where id = p_id;
end $$;

-- Người tham gia (thay cả danh sách). Người theo dõi do hệ thống thêm thì giữ.
create function public.dat_nguoi_ban_ghi(p_id uuid, p_nguoi uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if exists (select 1 from unnest(coalesce(p_nguoi, '{}')) x where not exists (
      select 1 from public.thanh_vien where nhan_vien_id = x and cong_ty_id = b.cong_ty_id
        and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date))) then
    raise exception 'Có người không thuộc công ty này';
  end if;
  delete from public.ban_ghi_nguoi where ban_ghi_id = p_id and vai = 'tham_gia' and nhan_vien_id <> all (coalesce(p_nguoi, '{}'));
  insert into public.ban_ghi_nguoi select p_id, x, 'tham_gia' from unnest(coalesce(p_nguoi, '{}')) x
  on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nguoi', p_id::text, 'UPDATE', jsonb_build_object('so_nguoi', coalesce(array_length(p_nguoi, 1), 0)), b.cong_ty_id, b.he_sinh_thai_id);
end $$;

create function public.binh_luan_ban_ghi(p_id uuid, p_noi_dung text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if public.toi() is null or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền với bản ghi này' using errcode = '42501'; end if;
  insert into public.ban_ghi_binh_luan (ban_ghi_id, nguoi_id, noi_dung) values (p_id, public.toi(), trim(p_noi_dung)) returning id into v_id;
  return v_id;
end $$;


-- ═════════════ 5. Đọc ═════════════
-- Danh sách cho Kanban / bảng / hoạt động. Giá trị tiền chỉ ở dòng có quyền xem_nhay_cam; có trả tiền thì ghi MỘT dòng nhật ký XEM.
create function public.ds_ban_ghi(p_cong_ty uuid, p_module uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_ma text; v_co_tien boolean;
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc) order by b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

-- Chi tiết + quyền của tôi + dòng thời gian (bình luận, tạo, đổi giai đoạn, sửa trường, đổi giá trị, người tham gia).
create function public.chi_tiet_ban_ghi(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v_tien boolean; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  v_tien := public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam');
  if v_tien then
    select gia_tri into v_gia from public.ban_ghi_nhay_cam where ban_ghi_id = p_id;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  end if;
  return to_jsonb(b) || jsonb_build_object(
    'gia_tri', v_gia,
    'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = b.nguoi_tao),
    'nguoi', (select coalesce(jsonb_agg(jsonb_build_object('id', n.nhan_vien_id, 'ho_ten', nv.ho_ten, 'vai', n.vai) order by nv.ho_ten), '[]')
              from public.ban_ghi_nguoi n join public.nhan_vien nv on nv.id = n.nhan_vien_id where n.ban_ghi_id = p_id),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_id, 'sua'), 'chuyen_buoc', public.co_quyen_ban_ghi(p_id, 'chuyen_buoc'),
              'chot', public.co_quyen_ban_ghi(p_id, 'chot'), 'huy', public.co_quyen_ban_ghi(p_id, 'huy'), 'xem_tien', v_tien),
    'dong_thoi_gian', (select coalesce(jsonb_agg(x order by x ->> 'luc' desc), '[]') from (
        select jsonb_build_object('loai', 'binh_luan', 'luc', bl.tao_luc, 'nguoi', nv.ho_ten, 'noi_dung', bl.noi_dung) x
        from public.ban_ghi_binh_luan bl join public.nhan_vien nv on nv.id = bl.nguoi_id where bl.ban_ghi_id = p_id
        union all
        select jsonb_build_object('loai', case
                 when k.hanh_dong = 'INSERT' then 'tao'
                 when k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id') then 'buoc'
                 when k.bang = 'ban_ghi_nhay_cam' then 'gia_tri'
                 when k.bang = 'ban_ghi_nguoi' then 'nguoi'
                 else 'sua' end,
               'luc', k.luc, 'nguoi', nv.ho_ten, 'ly_do', k.ly_do,
               'tu_buoc', (select ten from public.module_buoc where id = (k.truoc ->> 'buoc_id')::uuid),
               'den_buoc', (select ten from public.module_buoc where id = (k.sau ->> 'buoc_id')::uuid),
               'cot_doi', case when k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE' then
                 (select coalesce(jsonb_agg(c), '[]') from jsonb_object_keys(k.sau) c
                  where c not in ('cap_nhat_luc', 'buoc_id', 'ket_thuc_luc') and (k.sau -> c) is distinct from (k.truoc -> c)) end)
        from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
        where k.ban_ghi_id = p_id::text and k.bang in ('ban_ghi', 'ban_ghi_nhay_cam', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
      ) t(x)));
end $$;

revoke execute on function public.tao_quyen_module(text, text, int), public.kiem_vi_tri_ban_ghi(uuid, uuid, uuid, uuid, boolean)
  from public, anon, authenticated;
revoke execute on function public.pham_vi_ban_ghi(uuid, text, uuid, uuid, uuid, uuid), public.co_quyen_ban_ghi(uuid, text),
  public.tao_ban_ghi(uuid, uuid, jsonb), public.sua_ban_ghi(uuid, jsonb), public.chuyen_buoc(uuid, uuid, text),
  public.dat_nguoi_ban_ghi(uuid, uuid[]), public.binh_luan_ban_ghi(uuid, text), public.ds_ban_ghi(uuid, uuid), public.chi_tiet_ban_ghi(uuid)
  from public, anon;
grant execute on function public.pham_vi_ban_ghi(uuid, text, uuid, uuid, uuid, uuid), public.co_quyen_ban_ghi(uuid, text),
  public.tao_ban_ghi(uuid, uuid, jsonb), public.sua_ban_ghi(uuid, jsonb), public.chuyen_buoc(uuid, uuid, text),
  public.dat_nguoi_ban_ghi(uuid, uuid[]), public.binh_luan_ban_ghi(uuid, text), public.ds_ban_ghi(uuid, uuid), public.chi_tiet_ban_ghi(uuid)
  to authenticated;

insert into public.schema_migrations (ten) values ('015_ban_ghi_module');
commit;
