-- 002 — Phân cấp nhiều hệ sinh thái:
--   Hệ sinh thái ─┬─ Công ty ─┬─ Phòng ban  (trục chức năng)
--                 │           ├─ Khu vực    (trục địa điểm — ngang hàng phòng ban, như company_regions cũ)
--                 │           └─ Chức danh
--                 └─ Nhân viên (thuộc đúng 1 hệ sinh thái) ── thanh_vien ──> công ty + phòng ban + khu vực + chức danh
-- Cách ly giữa các hệ sinh thái ép bằng KHOÁ NGOẠI GHÉP, không dựa vào code: một dòng thanh_vien
-- không thể nối nhân viên của hệ sinh thái này với công ty / khu vực / phòng ban của hệ sinh thái khác.

begin;

-- ───────────────────────── Hệ sinh thái ─────────────────────────
create table public.he_sinh_thai (
  id uuid primary key default gen_random_uuid(),
  ma text not null unique,
  ten text not null,
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now()
);

-- Công ty thuộc đúng 1 hệ sinh thái; mã công ty chỉ cần duy nhất trong hệ sinh thái của nó.
alter table public.cong_ty add column he_sinh_thai_id uuid not null references public.he_sinh_thai(id);
alter table public.cong_ty add constraint cong_ty_id_hst_uq unique (id, he_sinh_thai_id);
alter table public.cong_ty drop constraint cong_ty_ma_key;
alter table public.cong_ty add constraint cong_ty_hst_ma_uq unique (he_sinh_thai_id, ma);

-- Nhân viên thuộc đúng 1 hệ sinh thái.
alter table public.nhan_vien add column he_sinh_thai_id uuid not null references public.he_sinh_thai(id);
alter table public.nhan_vien add constraint nhan_vien_id_hst_uq unique (id, he_sinh_thai_id);
create index nhan_vien_hst_idx on public.nhan_vien (he_sinh_thai_id);

-- ───────────────────────── Khu vực ─────────────────────────
create table public.khu_vuc (
  id uuid primary key default gen_random_uuid(),
  cong_ty_id uuid not null references public.cong_ty(id),
  ma text,
  ten text not null,
  dia_chi text,
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now(),
  unique (id, cong_ty_id),
  unique (cong_ty_id, ten)
);

-- ───────────────────────── Thành viên: thêm hệ sinh thái + khu vực ─────────────────────────
alter table public.thanh_vien add column he_sinh_thai_id uuid;
alter table public.thanh_vien add column khu_vuc_id uuid;

-- he_sinh_thai_id luôn lấy từ công ty — client không tự đặt được.
create function public.thanh_vien_dien_hst() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.he_sinh_thai_id := (select he_sinh_thai_id from public.cong_ty where id = new.cong_ty_id);
  return new;
end $$;
create trigger dien_hst before insert or update of cong_ty_id, he_sinh_thai_id on public.thanh_vien
  for each row execute function public.thanh_vien_dien_hst();

alter table public.thanh_vien alter column he_sinh_thai_id set not null;
alter table public.thanh_vien
  add constraint thanh_vien_nv_cung_hst foreign key (nhan_vien_id, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id),
  add constraint thanh_vien_ct_cung_hst foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id),
  add constraint thanh_vien_kv_cung_ct  foreign key (khu_vuc_id, cong_ty_id)     references public.khu_vuc(id, cong_ty_id);
create index thanh_vien_kv_idx on public.thanh_vien (khu_vuc_id);

-- ───────────────────────── Quản trị hệ sinh thái ─────────────────────────
-- Toàn quyền mọi công ty trong hệ sinh thái của mình, không vượt sang hệ sinh thái khác.
create table public.quan_tri_he_sinh_thai (
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  nhan_vien_id uuid not null,
  tao_luc timestamptz not null default now(),
  primary key (he_sinh_thai_id, nhan_vien_id),
  foreign key (nhan_vien_id, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id)
);

create function public.hst_toi_quan_tri() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select he_sinh_thai_id from public.quan_tri_he_sinh_thai where nhan_vien_id = public.toi()
$$;

-- Công ty tôi thấy = công ty tôi đang là thành viên + mọi công ty trong hệ sinh thái tôi quản trị.
create or replace function public.cong_ty_cua_toi() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select tv.cong_ty_id from public.thanh_vien tv
  where tv.nhan_vien_id = public.toi()
    and tv.tu_ngay <= current_date
    and (tv.den_ngay is null or tv.den_ngay >= current_date)
  union
  select c.id from public.cong_ty c where c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
$$;

-- Vẫn là đường quyết định quyền DUY NHẤT; thêm nhánh quản trị hệ sinh thái.
create or replace function public.co_quyen(p_cong_ty uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.thanh_vien tv
    join public.vai_tro_quyen vq on vq.vai_tro = tv.vai_tro
    where tv.nhan_vien_id = public.toi()
      and tv.cong_ty_id = p_cong_ty
      and tv.tu_ngay <= current_date
      and (tv.den_ngay is null or tv.den_ngay >= current_date)
      and vq.quyen = p_quyen
  ) or exists (
    select 1 from public.cong_ty c
    where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  )
$$;

-- ───────────────────────── Thao tác ─────────────────────────
drop function public.tao_nhan_vien(uuid, text, text, text, uuid, uuid, text, date);
create function public.tao_nhan_vien(
  p_cong_ty uuid, p_ho_ten text,
  p_email text default null, p_so_dien_thoai text default null,
  p_phong_ban uuid default null, p_chuc_danh uuid default null, p_khu_vuc uuid default null,
  p_vai_tro text default 'nhan_vien', p_ngay_vao date default current_date
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_hst uuid;
begin
  if not public.co_quyen(p_cong_ty, 'nhan_vien.them') then
    raise exception 'Không có quyền thêm nhân viên ở công ty này' using errcode = '42501';
  end if;
  if p_vai_tro = 'quan_tri' and not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
    raise exception 'Không có quyền cấp vai trò quản trị' using errcode = '42501';
  end if;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;

  insert into public.nhan_vien (he_sinh_thai_id, ho_ten, email, so_dien_thoai, ngay_vao)
  values (v_hst, p_ho_ten, p_email, p_so_dien_thoai, p_ngay_vao)
  returning id into v_id;

  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, chuc_danh_id, khu_vuc_id, vai_tro, tu_ngay)
  values (v_id, p_cong_ty, p_phong_ban, p_chuc_danh, p_khu_vuc, p_vai_tro, p_ngay_vao);
  return v_id;
end $$;

-- Chỉ quản trị hệ sinh thái mới mở công ty mới trong hệ sinh thái đó.
create function public.tao_cong_ty(p_he_sinh_thai uuid, p_ma text, p_ten text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if p_he_sinh_thai not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới tạo được công ty' using errcode = '42501';
  end if;
  insert into public.cong_ty (he_sinh_thai_id, ma, ten) values (p_he_sinh_thai, p_ma, p_ten) returning id into v_id;
  return v_id;
end $$;

-- ───────────────────────── Nhật ký ─────────────────────────
create trigger nhat_ky_khu_vuc after insert or update or delete on public.khu_vuc
  for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_quan_tri_hst after insert or update or delete on public.quan_tri_he_sinh_thai
  for each row execute function public.ghi_nhat_ky();

-- ───────────────────────── RLS ─────────────────────────
alter table public.he_sinh_thai          enable row level security;
alter table public.khu_vuc               enable row level security;
alter table public.quan_tri_he_sinh_thai enable row level security;

create policy doc on public.he_sinh_thai for select to authenticated
  using (id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));

create policy doc on public.khu_vuc for select to authenticated
  using (cong_ty_id in (select public.cong_ty_cua_toi()));
create policy them on public.khu_vuc for insert to authenticated
  with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
create policy sua on public.khu_vuc for update to authenticated
  using (public.co_quyen(cong_ty_id, 'to_chuc.sua')) with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));

create policy doc on public.quan_tri_he_sinh_thai for select to authenticated
  using (nhan_vien_id = public.toi() or he_sinh_thai_id in (select public.hst_toi_quan_tri()));

grant select on public.he_sinh_thai, public.quan_tri_he_sinh_thai to authenticated;
grant select, insert, update on public.khu_vuc to authenticated;
grant execute on function
  public.hst_toi_quan_tri(),
  public.tao_nhan_vien(uuid, text, text, text, uuid, uuid, uuid, text, date),
  public.tao_cong_ty(uuid, text, text)
to authenticated;

insert into public.schema_migrations (ten) values ('002_he_sinh_thai_khu_vuc');

commit;
