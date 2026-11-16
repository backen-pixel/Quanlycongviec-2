-- 001 — Module Nhân viên (Tổ chức + Nhân sự + Quyền + Nhật ký)
-- Bài học áp dụng (docs/01-ke-hoach-nhan-vien.md mục 4):
--   B1 tách tài khoản / hồ sơ / riêng tư (lương)   B2 một bảng thành viên có ngày
--   B3 một hàm quyền duy nhất: co_quyen()          B4 fail-closed: không grant mặc định
--   B5 vai trò & quyền là dữ liệu                  B8 nghỉ việc có ngày, không xoá
-- Chạy một lần trong một transaction. Không sửa file này sau khi đã chạy — thêm file 002.

begin;

-- ───────────────────────── Sổ migration ─────────────────────────
create table public.schema_migrations (
  ten text primary key,
  luc timestamptz not null default now()
);

-- ───────────────────────── Tổ chức ─────────────────────────
create table public.cong_ty (
  id uuid primary key default gen_random_uuid(),
  ma text not null unique,
  ten text not null,
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now()
);

create table public.phong_ban (
  id uuid primary key default gen_random_uuid(),
  cong_ty_id uuid not null references public.cong_ty(id),
  ten text not null,
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now(),
  unique (id, cong_ty_id),            -- cho khoá ngoại ghép ở thanh_vien
  unique (cong_ty_id, ten)
);

create table public.chuc_danh (
  id uuid primary key default gen_random_uuid(),
  cong_ty_id uuid not null references public.cong_ty(id),
  ten text not null,
  dang_hoat_dong boolean not null default true,
  tao_luc timestamptz not null default now(),
  unique (id, cong_ty_id),
  unique (cong_ty_id, ten)
);

-- ───────────────────────── Quyền là dữ liệu (B5) ─────────────────────────
create table public.vai_tro (
  ma text primary key,
  ten text not null
);

create table public.vai_tro_quyen (
  vai_tro text not null references public.vai_tro(ma),
  quyen text not null,
  primary key (vai_tro, quyen)
);

insert into public.vai_tro (ma, ten) values
  ('quan_tri', 'Quản trị công ty'),
  ('nhan_su', 'Nhân sự'),
  ('nhan_vien', 'Nhân viên');

insert into public.vai_tro_quyen (vai_tro, quyen) values
  ('quan_tri', 'to_chuc.sua'),
  ('quan_tri', 'nhan_vien.them'),
  ('quan_tri', 'nhan_vien.sua'),
  ('quan_tri', 'nhan_vien.xem_rieng_tu'),
  ('quan_tri', 'nhat_ky.xem'),
  ('nhan_su',  'nhan_vien.them'),
  ('nhan_su',  'nhan_vien.sua'),
  ('nhan_su',  'nhan_vien.xem_rieng_tu');

-- ───────────────────────── Nhân sự (B1, B8) ─────────────────────────
create sequence public.ma_nv_seq;

create table public.nhan_vien (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique references auth.users(id) on delete set null,  -- tài khoản đăng nhập, tách khỏi hồ sơ
  ma_nv text not null unique default 'NV' || lpad(nextval('public.ma_nv_seq')::text, 5, '0'),
  ho_ten text not null check (length(trim(ho_ten)) > 0),
  email text,
  so_dien_thoai text,
  ngay_sinh date,
  trang_thai text not null default 'thu_viec' check (trang_thai in ('thu_viec', 'chinh_thuc', 'nghi_viec')),
  ngay_vao date not null default current_date,
  ngay_nghi date,
  tao_luc timestamptz not null default now(),
  check ((trang_thai = 'nghi_viec') = (ngay_nghi is not null)),
  check (ngay_nghi is null or ngay_nghi >= ngay_vao)
);
create unique index nhan_vien_email_uq on public.nhan_vien (lower(email)) where email is not null;

-- Lương & thông tin riêng: bảng riêng, client không có quyền bảng — chỉ đi qua hàm có ghi nhật ký.
create table public.nhan_vien_rieng_tu (
  nhan_vien_id uuid primary key references public.nhan_vien(id),
  luong numeric(14, 0) check (luong is null or luong >= 0),
  dia_chi text,
  lien_he_khan_cap text
);

-- Một bảng "thuộc về" duy nhất, có ngày (B2).
create table public.thanh_vien (
  id uuid primary key default gen_random_uuid(),
  nhan_vien_id uuid not null references public.nhan_vien(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  phong_ban_id uuid,
  chuc_danh_id uuid,
  vai_tro text not null default 'nhan_vien' references public.vai_tro(ma),
  tu_ngay date not null default current_date,
  den_ngay date,
  check (den_ngay is null or den_ngay >= tu_ngay),
  -- phòng ban / chức danh phải cùng công ty với dòng thành viên
  foreign key (phong_ban_id, cong_ty_id) references public.phong_ban(id, cong_ty_id),
  foreign key (chuc_danh_id, cong_ty_id) references public.chuc_danh(id, cong_ty_id)
);
-- shortcut: chưa chặn hai dòng thành viên chồng ngày cùng công ty; cần btree_gist exclusion khi có chuyển phòng ban thật.
create index thanh_vien_nv_idx on public.thanh_vien (nhan_vien_id);
create index thanh_vien_ct_idx on public.thanh_vien (cong_ty_id);

-- ───────────────────────── Nhật ký ─────────────────────────
create table public.nhat_ky (
  id bigint generated always as identity primary key,
  luc timestamptz not null default now(),
  nguoi uuid,                 -- auth.uid(); null = chạy bằng SQL/service
  bang text not null,
  ban_ghi_id text not null,
  hanh_dong text not null,    -- INSERT / UPDATE / XEM
  truoc jsonb,
  sau jsonb,
  cong_ty_id uuid,
  nhan_vien_id uuid
);
create index nhat_ky_nv_idx on public.nhat_ky (nhan_vien_id);
create index nhat_ky_ct_idx on public.nhat_ky (cong_ty_id);

-- ───────────────────────── Hàm nền ─────────────────────────
-- Nhân viên đang đăng nhập (null nếu chưa nối tài khoản hoặc đã nghỉ việc).
create function public.toi() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.nhan_vien
  where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec'
$$;

-- Công ty mà người đang đăng nhập còn là thành viên hôm nay.
create function public.cong_ty_cua_toi() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select tv.cong_ty_id from public.thanh_vien tv
  where tv.nhan_vien_id = public.toi()
    and tv.tu_ngay <= current_date
    and (tv.den_ngay is null or tv.den_ngay >= current_date)
$$;

-- Đường quyết định quyền DUY NHẤT (B3). Không có nhánh "cho qua khi dev" (B4).
create function public.co_quyen(p_cong_ty uuid, p_quyen text) returns boolean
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
  )
$$;

-- Người đang đăng nhập có quyền p_quyen ở một công ty mà nhân viên p_nv từng thuộc về.
-- Không lọc theo ngày của p_nv: người đã nghỉ vẫn tra được (B8).
create function public.co_quyen_tren_nv(p_nv uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.thanh_vien tv
    where tv.nhan_vien_id = p_nv and public.co_quyen(tv.cong_ty_id, p_quyen)
  )
$$;

-- ───────────────────────── Nhật ký tự động ─────────────────────────
create function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
  v_ct uuid;
  v_nv uuid;
begin
  if tg_table_name = 'nhan_vien_rieng_tu' then
    -- không chép lương/địa chỉ vào nhật ký: chỉ ghi tên cột đã đổi (B1)
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where v_cu is null or v_moi -> k is distinct from v_cu -> k));
    v_cu := null;
  end if;

  v_ct := case when tg_table_name in ('cong_ty') then (v_dong ->> 'id')::uuid
               else (v_dong ->> 'cong_ty_id')::uuid end;
  v_nv := case when tg_table_name = 'nhan_vien' then (v_dong ->> 'id')::uuid
               else (v_dong ->> 'nhan_vien_id')::uuid end;

  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, nhan_vien_id)
  values (auth.uid(), tg_table_name,
          coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id'),
          tg_op, v_cu, v_moi, v_ct, v_nv);
  return null;
end $$;

create trigger nhat_ky_cong_ty   after insert or update or delete on public.cong_ty            for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_phong_ban after insert or update or delete on public.phong_ban          for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_chuc_danh after insert or update or delete on public.chuc_danh          for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_nhan_vien after insert or update or delete on public.nhan_vien          for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_rieng_tu  after insert or update or delete on public.nhan_vien_rieng_tu for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_thanh_vien after insert or update or delete on public.thanh_vien        for each row execute function public.ghi_nhat_ky();

-- ───────────────────────── Thao tác nghiệp vụ ─────────────────────────
-- Tạo nhân viên + dòng thành viên trong một lần, kiểm quyền ở công ty đích.
create function public.tao_nhan_vien(
  p_cong_ty uuid, p_ho_ten text,
  p_email text default null, p_so_dien_thoai text default null,
  p_phong_ban uuid default null, p_chuc_danh uuid default null,
  p_vai_tro text default 'nhan_vien', p_ngay_vao date default current_date
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if not public.co_quyen(p_cong_ty, 'nhan_vien.them') then
    raise exception 'Không có quyền thêm nhân viên ở công ty này' using errcode = '42501';
  end if;
  -- chỉ quản trị mới cấp được vai trò quản trị
  if p_vai_tro = 'quan_tri' and not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
    raise exception 'Không có quyền cấp vai trò quản trị' using errcode = '42501';
  end if;

  insert into public.nhan_vien (ho_ten, email, so_dien_thoai, ngay_vao)
  values (p_ho_ten, p_email, p_so_dien_thoai, p_ngay_vao)
  returning id into v_id;

  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, chuc_danh_id, vai_tro, tu_ngay)
  values (v_id, p_cong_ty, p_phong_ban, p_chuc_danh, p_vai_tro, p_ngay_vao);

  return v_id;
end $$;

-- Cho nghỉ việc: đóng mọi dòng thành viên còn mở, không xoá gì (B8).
create function public.cho_nghi_viec(p_nv uuid, p_ngay date default current_date) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.sua') then
    raise exception 'Không có quyền' using errcode = '42501';
  end if;
  update public.nhan_vien set trang_thai = 'nghi_viec', ngay_nghi = p_ngay where id = p_nv;
  update public.thanh_vien set den_ngay = p_ngay
  where nhan_vien_id = p_nv and (den_ngay is null or den_ngay > p_ngay);
end $$;

-- Xem thông tin riêng: kiểm quyền và GHI NHẬT KÝ mỗi lần xem.
create function public.xem_rieng_tu(p_nv uuid) returns public.nhan_vien_rieng_tu
language plpgsql security definer set search_path = '' as $$
declare v public.nhan_vien_rieng_tu;
begin
  if p_nv is distinct from public.toi() and not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền xem thông tin riêng' using errcode = '42501';
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id)
  values (auth.uid(), 'nhan_vien_rieng_tu', p_nv::text, 'XEM', p_nv);
  select * into v from public.nhan_vien_rieng_tu where nhan_vien_id = p_nv;
  return v;
end $$;

create function public.ghi_rieng_tu(p_nv uuid, p_luong numeric, p_dia_chi text, p_lien_he_khan_cap text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa thông tin riêng' using errcode = '42501';
  end if;
  insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, dia_chi, lien_he_khan_cap)
  values (p_nv, p_luong, p_dia_chi, p_lien_he_khan_cap)
  on conflict (nhan_vien_id) do update
    set luong = excluded.luong, dia_chi = excluded.dia_chi, lien_he_khan_cap = excluded.lien_he_khan_cap;
end $$;

-- ───────────────────────── RLS: bật hết, mở từng cửa (B4) ─────────────────────────
alter table public.schema_migrations  enable row level security;
alter table public.cong_ty            enable row level security;
alter table public.phong_ban          enable row level security;
alter table public.chuc_danh          enable row level security;
alter table public.vai_tro            enable row level security;
alter table public.vai_tro_quyen      enable row level security;
alter table public.nhan_vien          enable row level security;
alter table public.nhan_vien_rieng_tu enable row level security;  -- không policy: client không chạm được
alter table public.thanh_vien         enable row level security;
alter table public.nhat_ky            enable row level security;

create policy doc on public.cong_ty for select to authenticated
  using (id in (select public.cong_ty_cua_toi()));
create policy sua on public.cong_ty for update to authenticated
  using (public.co_quyen(id, 'to_chuc.sua')) with check (public.co_quyen(id, 'to_chuc.sua'));

create policy doc on public.phong_ban for select to authenticated
  using (cong_ty_id in (select public.cong_ty_cua_toi()));
create policy them on public.phong_ban for insert to authenticated
  with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
create policy sua on public.phong_ban for update to authenticated
  using (public.co_quyen(cong_ty_id, 'to_chuc.sua')) with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));

create policy doc on public.chuc_danh for select to authenticated
  using (cong_ty_id in (select public.cong_ty_cua_toi()));
create policy them on public.chuc_danh for insert to authenticated
  with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));
create policy sua on public.chuc_danh for update to authenticated
  using (public.co_quyen(cong_ty_id, 'to_chuc.sua')) with check (public.co_quyen(cong_ty_id, 'to_chuc.sua'));

create policy doc on public.vai_tro       for select to authenticated using (true);
create policy doc on public.vai_tro_quyen for select to authenticated using (true);

-- Thấy hồ sơ của người từng thuộc một công ty mình đang ở, và của chính mình.
create policy doc on public.nhan_vien for select to authenticated
  using (id = public.toi() or exists (
    select 1 from public.thanh_vien tv
    where tv.nhan_vien_id = nhan_vien.id and tv.cong_ty_id in (select public.cong_ty_cua_toi())));
create policy sua on public.nhan_vien for update to authenticated
  using (public.co_quyen_tren_nv(id, 'nhan_vien.sua')) with check (public.co_quyen_tren_nv(id, 'nhan_vien.sua'));

create policy doc on public.thanh_vien for select to authenticated
  using (cong_ty_id in (select public.cong_ty_cua_toi()) or nhan_vien_id = public.toi());
create policy them on public.thanh_vien for insert to authenticated
  with check (public.co_quyen(cong_ty_id, 'nhan_vien.sua')
              and (vai_tro <> 'quan_tri' or public.co_quyen(cong_ty_id, 'to_chuc.sua')));
create policy sua on public.thanh_vien for update to authenticated
  using (public.co_quyen(cong_ty_id, 'nhan_vien.sua'))
  with check (public.co_quyen(cong_ty_id, 'nhan_vien.sua')
              and (vai_tro <> 'quan_tri' or public.co_quyen(cong_ty_id, 'to_chuc.sua')));

create policy doc on public.nhat_ky for select to authenticated
  using (public.co_quyen(cong_ty_id, 'nhat_ky.xem')
         or (nhan_vien_id is not null and public.co_quyen_tren_nv(nhan_vien_id, 'nhat_ky.xem')));

-- ───────────────────────── Grant tường minh (B4) ─────────────────────────
grant select, update on public.cong_ty to authenticated;
grant select, insert, update on public.phong_ban, public.chuc_danh, public.thanh_vien to authenticated;
grant select on public.vai_tro, public.vai_tro_quyen, public.nhat_ky to authenticated;
grant select on public.nhan_vien to authenticated;
-- không cho sửa auth_user_id / ma_nv / trang_thai từ client; nghỉ việc đi qua cho_nghi_viec()
grant update (ho_ten, email, so_dien_thoai, ngay_sinh, ngay_vao) on public.nhan_vien to authenticated;

grant execute on function
  public.toi(), public.cong_ty_cua_toi(), public.co_quyen(uuid, text), public.co_quyen_tren_nv(uuid, text),
  public.tao_nhan_vien(uuid, text, text, text, uuid, uuid, text, date),
  public.cho_nghi_viec(uuid, date),
  public.xem_rieng_tu(uuid), public.ghi_rieng_tu(uuid, numeric, text, text)
to authenticated;
-- policy chạy hàm bằng quyền người gọi nên cong_ty_cua_toi phải grant; ghi_nhat_ky chỉ chạy trong trigger: không grant.

insert into public.schema_migrations (ten) values ('001_nhan_vien');

commit;
