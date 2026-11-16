-- 004 — Phục vụ các màn Stitch ERP (phân quyền, hồ sơ 360°, wizard, chức danh, tổng quan, đăng ký workspace)
--   1. Danh mục quyền (quyen) để vẽ ma trận.
--   2. VAI TRÒ THEO HỆ SINH THÁI: trước đây vai_tro/vai_tro_quyen dùng chung mọi HST → HST A sửa quyền thì HST B đổi theo.
--      Bảng cũ thành bảng MẪU; mỗi HST có bản riêng, HST mới tự chép mẫu.
--   3. Hồ sơ mở rộng: thông tin cá nhân (bảng nhan_vien) + hợp đồng/thuế/BHXH/ngân hàng/CCCD (bảng riêng tư, chỉ qua hàm).
--   4. Quản lý trực tiếp + chuyển công tác. 5. Chức danh có nhóm, mã, thứ tự; lý do thay đổi vào nhật ký.
--   6. Khoá tài khoản, ghi lần đăng nhập. 7. Đăng ký workspace (chỉ service_role gọi được).
--   8. SIẾT GRANT UPDATE theo cột: trước đây client sửa được cong_ty.he_sinh_thai_id (chuyển công ty sang HST khác).

begin;

-- ═════════════ 1. Danh mục quyền ═════════════
create table public.quyen (
  ma text primary key,
  nhom text not null,
  ten text not null,
  mo_ta text,
  thu_tu int not null default 100
);
insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu) values
  ('nhan_vien.them', 'Hồ sơ nhân sự', 'Thêm mới nhân sự', 'Tạo hồ sơ và gán vào công ty', 10),
  ('nhan_vien.sua', 'Hồ sơ nhân sự', 'Chỉnh sửa hồ sơ', 'Sửa thông tin, chuyển công tác, xác nhận chính thức, cho nghỉ việc', 20),
  ('nhan_vien.xem_rieng_tu', 'Hồ sơ nhân sự', 'Xem lương & thông tin riêng', 'Lương, hợp đồng, CCCD, ngân hàng — mỗi lần xem đều ghi nhật ký', 30),
  ('nhan_vien.tai_khoan', 'Tài khoản & bảo mật', 'Quản lý tài khoản đăng nhập', 'Cấp tài khoản, đặt lại mật khẩu, khoá / mở khoá', 40),
  ('nhat_ky.xem', 'Tài khoản & bảo mật', 'Xem nhật ký kiểm toán', 'Ai sửa gì, lúc nào, ai đã xem lương', 50),
  ('to_chuc.sua', 'Cơ cấu tổ chức', 'Sửa cơ cấu tổ chức', 'Phòng ban, khu vực, chức danh, thông tin công ty', 60);
alter table public.quyen enable row level security;
create policy doc on public.quyen for select to authenticated using (true);
grant select on public.quyen to authenticated;

-- ═════════════ 2. Vai trò theo hệ sinh thái ═════════════
alter table public.vai_tro rename to vai_tro_mau;
alter table public.vai_tro_quyen rename to vai_tro_quyen_mau;
alter table public.vai_tro_mau add column mo_ta text, add column thu_tu int not null default 100;
update public.vai_tro_mau set mo_ta = 'Toàn quyền trong công ty', thu_tu = 10 where ma = 'quan_tri';
update public.vai_tro_mau set mo_ta = 'Thêm, sửa nhân viên, xem thông tin riêng, quản lý tài khoản', thu_tu = 20 where ma = 'nhan_su';
update public.vai_tro_mau set mo_ta = 'Xem hồ sơ đồng nghiệp cùng công ty', thu_tu = 30 where ma = 'nhan_vien';
insert into public.vai_tro_quyen_mau (vai_tro, quyen) values ('quan_tri', 'nhan_vien.tai_khoan'), ('nhan_su', 'nhan_vien.tai_khoan');
alter table public.vai_tro_quyen_mau add foreign key (quyen) references public.quyen(ma);

create table public.vai_tro (
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  ma text not null check (ma ~ '^[a-z][a-z0-9_]{1,39}$'),
  ten text not null check (length(trim(ten)) > 0),
  mo_ta text,
  he_thong boolean not null default false,  -- vai trò mặc định: không xoá được
  thu_tu int not null default 100,
  tao_luc timestamptz not null default now(),
  primary key (he_sinh_thai_id, ma)
);
create table public.vai_tro_quyen (
  he_sinh_thai_id uuid not null,
  vai_tro text not null,
  quyen text not null references public.quyen(ma),
  primary key (he_sinh_thai_id, vai_tro, quyen),
  foreign key (he_sinh_thai_id, vai_tro) references public.vai_tro(he_sinh_thai_id, ma) on delete cascade
);

create function public.chep_vai_tro_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu)
    select p_hst, ma, ten, mo_ta, true, thu_tu from public.vai_tro_mau on conflict do nothing;
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen)
    select p_hst, vai_tro, quyen from public.vai_tro_quyen_mau on conflict do nothing;
$$;
select public.chep_vai_tro_mau(id) from public.he_sinh_thai;

create function public.he_sinh_thai_moi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin perform public.chep_vai_tro_mau(new.id); return new; end $$;
create trigger chep_vai_tro after insert on public.he_sinh_thai for each row execute function public.he_sinh_thai_moi();

alter table public.thanh_vien drop constraint thanh_vien_vai_tro_fkey;
alter table public.thanh_vien add constraint thanh_vien_vai_tro_cung_hst
  foreign key (he_sinh_thai_id, vai_tro) references public.vai_tro(he_sinh_thai_id, ma);

-- ═════════════ 6a. Khoá tài khoản (cần trước khi viết lại toi()) ═════════════
alter table public.nhan_vien add column tai_khoan_bi_khoa boolean not null default false;

create or replace function public.toi() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.nhan_vien
  where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec' and not tai_khoan_bi_khoa
$$;

-- Quyền: vẫn MỘT đường duy nhất, giờ đọc vai trò của đúng hệ sinh thái.
create or replace function public.co_quyen(p_cong_ty uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.thanh_vien tv
    join public.vai_tro_quyen vq on vq.he_sinh_thai_id = tv.he_sinh_thai_id and vq.vai_tro = tv.vai_tro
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

create or replace function public.quyen_cua_toi() returns table (cong_ty_id uuid, quyen text)
language sql stable security definer set search_path = '' as $$
  select c.id, q.ma
  from public.cong_ty c cross join public.quyen q
  where c.id in (select public.cong_ty_cua_toi()) and public.co_quyen(c.id, q.ma)
$$;

-- Quản lý vai trò: CHỈ quản trị hệ sinh thái, chỉ trong HST của mình.
create function public.kiem_quan_tri_hst(p_hst uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_hst is null or p_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới quản lý được vai trò' using errcode = '42501';
  end if;
end $$;

create function public.luu_vai_tro(p_hst uuid, p_ma text, p_ten text, p_mo_ta text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta) values (p_hst, p_ma, p_ten, p_mo_ta)
  on conflict (he_sinh_thai_id, ma) do update set ten = excluded.ten, mo_ta = excluded.mo_ta;
end $$;

create function public.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen text[]) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  -- giữ Quản trị luôn đủ quyền để công ty không bao giờ mất người quản trị
  if p_ma = 'quan_tri' then raise exception 'Vai trò Quản trị luôn có toàn quyền, không chỉnh được'; end if;
  if not exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma) then
    raise exception 'Không có vai trò này';
  end if;
  delete from public.vai_tro_quyen where he_sinh_thai_id = p_hst and vai_tro = p_ma and quyen <> all (coalesce(p_quyen, '{}'));
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen)
    select p_hst, p_ma, unnest(coalesce(p_quyen, '{}')) on conflict do nothing;
end $$;

create function public.xoa_vai_tro(p_hst uuid, p_ma text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma and he_thong) then
    raise exception 'Vai trò mặc định không xoá được';
  end if;
  if exists (select 1 from public.thanh_vien where he_sinh_thai_id = p_hst and vai_tro = p_ma) then
    raise exception 'Vai trò đang được gán cho nhân viên — đổi vai trò của họ trước khi xoá';
  end if;
  delete from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma;
end $$;

-- ═════════════ Nhật ký: thêm hệ sinh thái + lý do ═════════════
alter table public.nhat_ky add column he_sinh_thai_id uuid, add column ly_do text;
create index nhat_ky_hst_idx on public.nhat_ky (he_sinh_thai_id);
create index nhat_ky_luc_idx on public.nhat_ky (luc desc);

create or replace function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
begin
  if tg_table_name = 'nhan_vien_rieng_tu' then
    -- không chép lương / CCCD / số tài khoản vào nhật ký: chỉ tên cột đã đổi
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where k <> 'nhan_vien_id' and (v_cu is null or v_moi -> k is distinct from v_cu -> k)));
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

create trigger nhat_ky_vai_tro after insert or update or delete on public.vai_tro for each row execute function public.ghi_nhat_ky();
create trigger nhat_ky_vai_tro_quyen after insert or delete on public.vai_tro_quyen for each row execute function public.ghi_nhat_ky();

drop policy doc on public.nhat_ky;
create policy doc on public.nhat_ky for select to authenticated
  using (public.co_quyen(cong_ty_id, 'nhat_ky.xem')
         or (nhan_vien_id is not null and public.co_quyen_tren_nv(nhan_vien_id, 'nhat_ky.xem'))
         or he_sinh_thai_id in (select public.hst_toi_quan_tri()));

-- Ghi lần đăng nhập (backend gọi bằng token của chính người vừa đăng nhập).
create function public.ghi_dang_nhap(p_thong_tin jsonb default '{}') returns void
language plpgsql security definer set search_path = '' as $$
declare v_nv uuid := public.toi();
begin
  if v_nv is null then return; end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'tai_khoan', v_nv::text, 'DANG_NHAP',
         jsonb_build_object('ip', left(p_thong_tin ->> 'ip', 64), 'thiet_bi', left(p_thong_tin ->> 'thiet_bi', 200)),
         v_nv, he_sinh_thai_id
  from public.nhan_vien where id = v_nv;
end $$;

-- ═════════════ 3. Hồ sơ mở rộng ═════════════
alter table public.nhan_vien
  add column gioi_tinh text check (gioi_tinh in ('nam', 'nu', 'khac')),
  add column email_ca_nhan text,
  add column quoc_tich text,
  add column dan_toc text;

alter table public.nhan_vien_rieng_tu
  add column cccd text,
  add column ngay_cap_cccd date,
  add column noi_cap_cccd text,
  add column ma_so_thue text,
  add column so_so_bhxh text,
  add column muc_dong_bhxh numeric(14, 0) check (muc_dong_bhxh is null or muc_dong_bhxh >= 0),
  add column so_nguoi_phu_thuoc int check (so_nguoi_phu_thuoc is null or so_nguoi_phu_thuoc between 0 and 20),
  add column ngan_hang text,
  add column so_tai_khoan text,
  add column loai_hop_dong text check (loai_hop_dong in ('thu_viec', 'xac_dinh_thoi_han', 'khong_xac_dinh_thoi_han', 'thoi_vu')),
  add column so_hop_dong text,
  add column ngay_ky_hop_dong date,
  add column ngay_het_han_hop_dong date;

-- Ghi một phần: chỉ các khoá có trong p_du_lieu được đổi, khoá lạ bị bỏ qua.
drop function public.ghi_rieng_tu(uuid, numeric, text, text);
create function public.ghi_rieng_tu(p_nv uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa thông tin riêng' using errcode = '42501';
  end if;
  insert into public.nhan_vien_rieng_tu (nhan_vien_id) values (p_nv) on conflict do nothing;
  update public.nhan_vien_rieng_tu t set
    (luong, dia_chi, lien_he_khan_cap, cccd, ngay_cap_cccd, noi_cap_cccd, ma_so_thue, so_so_bhxh, muc_dong_bhxh,
     so_nguoi_phu_thuoc, ngan_hang, so_tai_khoan, loai_hop_dong, so_hop_dong, ngay_ky_hop_dong, ngay_het_han_hop_dong)
  = (select r.luong, r.dia_chi, r.lien_he_khan_cap, r.cccd, r.ngay_cap_cccd, r.noi_cap_cccd, r.ma_so_thue, r.so_so_bhxh, r.muc_dong_bhxh,
            r.so_nguoi_phu_thuoc, r.ngan_hang, r.so_tai_khoan, r.loai_hop_dong, r.so_hop_dong, r.ngay_ky_hop_dong, r.ngay_het_han_hop_dong
     from jsonb_populate_record(t, p_du_lieu) r)
  where t.nhan_vien_id = p_nv;
end $$;

-- ═════════════ 4. Quản lý trực tiếp + chuyển công tác + xác nhận chính thức ═════════════
alter table public.thanh_vien add column quan_ly_id uuid;
alter table public.thanh_vien add constraint thanh_vien_quan_ly_cung_hst
  foreign key (quan_ly_id, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id);
alter table public.thanh_vien add constraint thanh_vien_khong_tu_quan_ly check (quan_ly_id is distinct from nhan_vien_id);

-- Tạo nhân viên đầy đủ trong MỘT giao dịch (wizard): lõi + hồ sơ mở rộng + thông tin riêng.
drop function public.tao_nhan_vien(uuid, text, text, text, uuid, uuid, uuid, text, date);
create function public.tao_nhan_vien(
  p_cong_ty uuid, p_ho_ten text,
  p_email text default null, p_so_dien_thoai text default null,
  p_phong_ban uuid default null, p_chuc_danh uuid default null, p_khu_vuc uuid default null,
  p_vai_tro text default 'nhan_vien', p_ngay_vao date default current_date,
  p_quan_ly uuid default null, p_ho_so jsonb default null, p_rieng_tu jsonb default null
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
  if p_rieng_tu is not null and p_rieng_tu <> '{}'::jsonb and not public.co_quyen(p_cong_ty, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền nhập lương / hợp đồng' using errcode = '42501';
  end if;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;

  insert into public.nhan_vien (he_sinh_thai_id, ho_ten, email, so_dien_thoai, ngay_vao,
                                ngay_sinh, gioi_tinh, email_ca_nhan, quoc_tich, dan_toc)
  select v_hst, p_ho_ten, p_email, p_so_dien_thoai, p_ngay_vao,
         r.ngay_sinh, r.gioi_tinh, r.email_ca_nhan, r.quoc_tich, r.dan_toc
  from jsonb_populate_record(null::public.nhan_vien, coalesce(p_ho_so, '{}')) r
  returning id into v_id;

  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, chuc_danh_id, khu_vuc_id, vai_tro, tu_ngay, quan_ly_id)
  values (v_id, p_cong_ty, p_phong_ban, p_chuc_danh, p_khu_vuc, p_vai_tro, p_ngay_vao, p_quan_ly);

  if p_rieng_tu is not null and p_rieng_tu <> '{}'::jsonb then
    perform public.ghi_rieng_tu(v_id, p_rieng_tu);
  end if;
  return v_id;
end $$;

-- Đóng dòng thành viên đang mở ở công ty đó (đến hôm trước) và mở dòng mới từ p_ngay.
create function public.chuyen_cong_tac(
  p_nv uuid, p_cong_ty uuid, p_phong_ban uuid, p_khu_vuc uuid, p_chuc_danh uuid,
  p_vai_tro text, p_quan_ly uuid, p_ngay date, p_ly_do text default null
) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen(p_cong_ty, 'nhan_vien.sua') then
    raise exception 'Không có quyền chuyển công tác ở công ty này' using errcode = '42501';
  end if;
  if p_vai_tro = 'quan_tri' and not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
    raise exception 'Không có quyền cấp vai trò quản trị' using errcode = '42501';
  end if;
  if exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty
             and (den_ngay is null or den_ngay >= p_ngay) and tu_ngay >= p_ngay) then
    raise exception 'Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại';
  end if;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.thanh_vien set den_ngay = p_ngay - 1
  where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and (den_ngay is null or den_ngay >= p_ngay);
  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, khu_vuc_id, chuc_danh_id, vai_tro, quan_ly_id, tu_ngay)
  values (p_nv, p_cong_ty, p_phong_ban, p_khu_vuc, p_chuc_danh, coalesce(p_vai_tro, 'nhan_vien'), p_quan_ly, p_ngay);
end $$;

create function public.xac_nhan_chinh_thuc(p_nv uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.sua') then
    raise exception 'Không có quyền' using errcode = '42501';
  end if;
  update public.nhan_vien set trang_thai = 'chinh_thuc' where id = p_nv and trang_thai = 'thu_viec';
end $$;

-- ═════════════ 5. Chức danh: nhóm, mã, thứ tự; lưu kèm lý do ═════════════
alter table public.chuc_danh add column ma text, add column nhom text, add column thu_tu int not null default 100;

create function public.luu_chuc_danh(
  p_id uuid, p_cong_ty uuid, p_ten text, p_nhom text, p_ma text, p_thu_tu int, p_dang_hoat_dong boolean, p_ly_do text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id; v_ct uuid;
begin
  v_ct := coalesce((select cong_ty_id from public.chuc_danh where id = p_id), p_cong_ty);
  if not public.co_quyen(v_ct, 'to_chuc.sua') then
    raise exception 'Không có quyền sửa danh mục chức danh' using errcode = '42501';
  end if;
  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi lý do điều chỉnh / tạo mới'; end if;
  if p_id is not null and not p_dang_hoat_dong and exists (
      select 1 from public.thanh_vien where chuc_danh_id = p_id and (den_ngay is null or den_ngay >= current_date)) then
    raise exception 'Còn nhân viên đang giữ chức danh này — chuyển họ sang chức danh khác trước khi ngừng';
  end if;
  perform set_config('app.ly_do', p_ly_do, true);
  if p_id is null then
    insert into public.chuc_danh (cong_ty_id, ten, nhom, ma, thu_tu, dang_hoat_dong)
    values (v_ct, p_ten, p_nhom, p_ma, coalesce(p_thu_tu, 100), coalesce(p_dang_hoat_dong, true)) returning id into v_id;
  else
    update public.chuc_danh set ten = p_ten, nhom = p_nhom, ma = p_ma, thu_tu = coalesce(p_thu_tu, thu_tu),
                                dang_hoat_dong = coalesce(p_dang_hoat_dong, dang_hoat_dong)
    where id = p_id;
  end if;
  return v_id;
end $$;

-- ═════════════ 7. Workspace ═════════════
alter table public.he_sinh_thai add column quy_mo text, add column nganh_nghe text, add column phan_he text[] not null default '{}';
alter table public.cong_ty add column ma_so_thue text, add column dia_chi text, add column so_dien_thoai text, add column email text;

-- Gọi bởi backend bằng khoá service SAU KHI đã tạo tài khoản Supabase Auth. Không mở cho client.
create function public.tao_workspace(
  p_auth_user uuid, p_ma text, p_ten text, p_ma_so_thue text, p_quy_mo text, p_nganh_nghe text, p_phan_he text[],
  p_ho_ten text, p_email text, p_so_dien_thoai text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_ct uuid; v_nv uuid;
begin
  insert into public.he_sinh_thai (ma, ten, quy_mo, nganh_nghe, phan_he)
  values (lower(p_ma), p_ten, p_quy_mo, p_nganh_nghe, coalesce(p_phan_he, '{}')) returning id into v_hst;
  insert into public.cong_ty (he_sinh_thai_id, ma, ten, ma_so_thue, email, so_dien_thoai)
  values (v_hst, upper(left(p_ma, 10)), p_ten, p_ma_so_thue, p_email, p_so_dien_thoai) returning id into v_ct;
  insert into public.nhan_vien (he_sinh_thai_id, auth_user_id, ho_ten, email, so_dien_thoai, trang_thai)
  values (v_hst, p_auth_user, p_ho_ten, p_email, p_so_dien_thoai, 'chinh_thuc') returning id into v_nv;
  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro) values (v_nv, v_ct, 'quan_tri');
  insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values (v_hst, v_nv);
  return v_hst;
end $$;
revoke execute on function public.tao_workspace(uuid, text, text, text, text, text, text[], text, text, text) from public, anon, authenticated;
grant execute on function public.tao_workspace(uuid, text, text, text, text, text, text[], text, text, text) to service_role;

-- ═════════════ 8. RLS + GRANT ═════════════
alter table public.vai_tro enable row level security;
alter table public.vai_tro_quyen enable row level security;
create policy doc on public.vai_tro for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
create policy doc on public.vai_tro_quyen for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
grant select on public.vai_tro, public.vai_tro_quyen to authenticated;

-- Siết UPDATE theo cột: không ai đổi được cong_ty.he_sinh_thai_id / phong_ban.cong_ty_id / thanh_vien.nhan_vien_id… từ client.
revoke update on public.cong_ty, public.phong_ban, public.khu_vuc, public.chuc_danh, public.thanh_vien from authenticated;
grant update (ma, ten, ma_so_thue, dia_chi, so_dien_thoai, email, dang_hoat_dong) on public.cong_ty to authenticated;
grant update (ten, dang_hoat_dong) on public.phong_ban to authenticated;
grant update (ma, ten, dia_chi, dang_hoat_dong) on public.khu_vuc to authenticated;
grant update (ten, nhom, ma, thu_tu, dang_hoat_dong) on public.chuc_danh to authenticated;
grant update (phong_ban_id, khu_vuc_id, chuc_danh_id, vai_tro, quan_ly_id, den_ngay) on public.thanh_vien to authenticated;
grant update (gioi_tinh, email_ca_nhan, quoc_tich, dan_toc) on public.nhan_vien to authenticated;

grant execute on function
  public.luu_vai_tro(uuid, text, text, text), public.dat_quyen_vai_tro(uuid, text, text[]), public.xoa_vai_tro(uuid, text),
  public.ghi_dang_nhap(jsonb), public.ghi_rieng_tu(uuid, jsonb),
  public.tao_nhan_vien(uuid, text, text, text, uuid, uuid, uuid, text, date, uuid, jsonb, jsonb),
  public.chuyen_cong_tac(uuid, uuid, uuid, uuid, uuid, text, uuid, date, text),
  public.xac_nhan_chinh_thuc(uuid),
  public.luu_chuc_danh(uuid, uuid, text, text, text, int, boolean, text)
to authenticated;

-- v_nhan_vien: thêm quản lý trực tiếp + tình trạng tài khoản (cho thẻ thống kê và danh sách)
create or replace view public.v_nhan_vien with (security_invoker = true) as
select distinct on (tv.nhan_vien_id, tv.cong_ty_id)
  nv.id, nv.ma_nv, nv.ho_ten, nv.email, nv.so_dien_thoai, nv.trang_thai, nv.ngay_vao, nv.ngay_nghi,
  tv.he_sinh_thai_id, tv.cong_ty_id,
  tv.phong_ban_id, pb.ten as phong_ban,
  tv.khu_vuc_id,   kv.ten as khu_vuc,
  tv.chuc_danh_id, cd.ten as chuc_danh,
  tv.vai_tro, tv.tu_ngay, tv.den_ngay,
  (tv.den_ngay is null or tv.den_ngay >= current_date) as con_lam,
  tv.quan_ly_id, ql.ho_ten as quan_ly,
  (nv.auth_user_id is not null) as co_tai_khoan,
  nv.tai_khoan_bi_khoa
from public.thanh_vien tv
join public.nhan_vien nv on nv.id = tv.nhan_vien_id
left join public.phong_ban pb on pb.id = tv.phong_ban_id
left join public.khu_vuc kv on kv.id = tv.khu_vuc_id
left join public.chuc_danh cd on cd.id = tv.chuc_danh_id
left join public.nhan_vien ql on ql.id = tv.quan_ly_id
order by tv.nhan_vien_id, tv.cong_ty_id, tv.tu_ngay desc;

insert into public.schema_migrations (ten) values ('004_vai_tro_hst_ho_so_mo_rong');

commit;
