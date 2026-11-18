-- 029: KHUNG MODULE TẦNG 1 + KHỐI ĐỐI TÁC + MODULE MARKETING (docs/10, docs/11)
--   1. module.chuc_nang: module bật khối nào. Tắt = ẩn, không xoá dữ liệu. Chỉ quản trị HST đổi (dat_chuc_nang_module).
--   2. doi_tac (khách / nhà cung cấp của một công ty) + doi_tac_kenh (định danh trên Facebook / Zalo) + ban_ghi.doi_tac_id.
--      Xem khách: quản trị HST, người tạo, hoặc xem được một thẻ gắn khách đó. Ghi chỉ qua hàm.
--   3. Module có sẵn "marketing" (thêm vào module_mau): mã quyền marketing.*, quyền mặc định theo vai trò như CRM.
--      KHÔNG tự bật cho các công ty đang có — quản trị HST bật ở trang Quy trình.
--   Lý do module có sẵn: tao_ban_ghi chỉ nhận module có mã quyền trong public.quyen, mà module tự tạo (luu_module) chưa có.
begin;

-- ═════════════ 1. Khối bật / tắt theo module ═════════════
alter table public.module add column chuc_nang jsonb not null default '{}' check (jsonb_typeof(chuc_nang) = 'object');
alter table public.module_mau add column chuc_nang jsonb not null default '{}';

-- như 009, thêm chép chuc_nang mặc định của module mẫu
create or replace function public.chep_module_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.module (he_sinh_thai_id, ma, ten, mo_ta, mau, co_san, thu_tu, chuc_nang)
    select p_hst, ma, ten, mo_ta, mau, true, thu_tu, chuc_nang from public.module_mau on conflict do nothing;
  insert into public.module_buoc (module_id, he_sinh_thai_id, ten, loai, thu_tu)
    select m.id, p_hst, b.ten, b.loai, b.thu_tu
    from public.module_buoc_mau b join public.module m on m.he_sinh_thai_id = p_hst and m.ma = b.module_ma
    where not exists (select 1 from public.module_buoc x where x.module_id = m.id);
$$;

create function public.dat_chuc_nang_module(p_module uuid, p_chuc_nang jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_k text;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_chuc_nang is null or jsonb_typeof(p_chuc_nang) <> 'object' then raise exception 'Dữ liệu chức năng không hợp lệ'; end if;
  for v_k in select jsonb_object_keys(p_chuc_nang) loop
    -- khoá chỉ thêm vào đây khi khối đó đã có thật (tep, checklist, nhan… ở các migration sau)
    if v_k <> all (array['doi_tac', 'hoi_thoai']) then raise exception 'Không có chức năng "%"', v_k; end if;
    if jsonb_typeof(p_chuc_nang -> v_k) <> 'boolean' then raise exception 'Chức năng "%" chỉ bật hoặc tắt', v_k; end if;
  end loop;
  update public.module set chuc_nang = chuc_nang || p_chuc_nang where id = p_module;
end $$;

-- ═════════════ 2. Đối tác ═════════════
create table public.doi_tac (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  loai text not null default 'khach' check (loai in ('khach', 'ncc')),
  ten text not null check (length(trim(ten)) between 1 and 200),
  sdt text check (sdt ~ '^\+?[0-9]{8,15}$'),
  email text check (length(email) <= 200),
  dia_chi text check (length(dia_chi) <= 500),
  ghi_chu text check (length(ghi_chu) <= 2000),
  nguon text check (nguon ~ '^[a-z_]{1,30}$'),       -- kênh gặp lần đầu: facebook, zalo, nhap_tay…
  tao_boi uuid references public.nhan_vien(id),      -- null = hệ thống (webhook)
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now(),
  unique (id, cong_ty_id)
);
create index doi_tac_cong_ty_idx on public.doi_tac (cong_ty_id, ten);
create index doi_tac_sdt_idx on public.doi_tac (cong_ty_id, sdt) where sdt is not null;

create table public.doi_tac_kenh (
  doi_tac_id uuid not null references public.doi_tac(id) on delete cascade,
  kenh text not null check (kenh in ('facebook', 'zalo')),
  tai_khoan text not null check (length(tai_khoan) between 1 and 64),  -- id Page / OA phía mình
  ma text not null check (length(ma) between 1 and 64),                -- id của khách trên kênh (PSID theo Page, user id theo OA)
  ten_hien_thi text check (length(ten_hien_thi) <= 200),
  tao_luc timestamptz not null default now(),
  primary key (kenh, tai_khoan, ma)
);
create index doi_tac_kenh_dt_idx on public.doi_tac_kenh (doi_tac_id);

alter table public.ban_ghi add column doi_tac_id uuid;
-- khách phải cùng công ty với thẻ
alter table public.ban_ghi add constraint ban_ghi_doi_tac_fk foreign key (doi_tac_id, cong_ty_id) references public.doi_tac(id, cong_ty_id);
create index ban_ghi_doi_tac_idx on public.ban_ghi (doi_tac_id) where doi_tac_id is not null;

-- Nhật ký khách: chỉ ghi CỘT nào đổi, không ghi giá trị (SĐT, địa chỉ… là dữ liệu cá nhân; người xem nhật ký chưa chắc xem được thẻ)
create function public.nhat_ky_doi_tac() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_dong public.doi_tac := coalesce(new, old); v_doi jsonb;
begin
  select coalesce(jsonb_agg(k), '[]') into v_doi from jsonb_object_keys(coalesce(to_jsonb(new), to_jsonb(old))) k
  where k not in ('cap_nhat_luc') and (tg_op <> 'UPDATE' or to_jsonb(new) -> k is distinct from to_jsonb(old) -> k);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id)
  values (auth.uid(), 'doi_tac', v_dong.id::text, tg_op, jsonb_build_object('cot_doi', v_doi), v_dong.cong_ty_id);
  return null;
end $$;
create trigger nhat_ky_doi_tac after insert or update or delete on public.doi_tac for each row execute function public.nhat_ky_doi_tac();

-- Người đang hỏi còn làm ở công ty này không (dòng thành viên đang hiệu lực)
create function public.dang_lam_o(p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.thanh_vien t where t.nhan_vien_id = public.toi() and t.cong_ty_id = p_cong_ty
                 and t.tu_ngay <= current_date and (t.den_ngay is null or t.den_ngay >= current_date))
$$;

-- Xem khách: quản trị HST, người tạo (còn làm ở công ty đó), hoặc xem được một thẻ gắn khách.
create function public.xem_duoc_doi_tac(p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.doi_tac d where d.id = p_id and (
    d.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    or (d.tao_boi = public.toi() and public.dang_lam_o(d.cong_ty_id))
    or exists (select 1 from public.ban_ghi b where b.doi_tac_id = d.id and public.co_quyen_ban_ghi(b.id, 'xem'))))
$$;
-- Sửa khách: như xem nhưng qua thẻ thì phải có quyền SỬA thẻ (chỉ xem thẻ thì không đổi được SĐT / địa chỉ của khách).
create function public.sua_duoc_doi_tac(p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.doi_tac d where d.id = p_id and (
    d.he_sinh_thai_id in (select public.hst_toi_quan_tri())
    or (d.tao_boi = public.toi() and public.dang_lam_o(d.cong_ty_id))
    or exists (select 1 from public.ban_ghi b where b.doi_tac_id = d.id and public.co_quyen_ban_ghi(b.id, 'sua'))))
$$;

-- SĐT: bỏ khoảng trắng / chấm / gạch; chuỗi rỗng = không có
create function public.chuan_sdt(p text) returns text
language sql immutable set search_path = '' as $$ select nullif(regexp_replace(coalesce(p, ''), '[\s.\-()]', '', 'g'), '') $$;

-- Tạo (p_id null) hoặc sửa khách. Tạo: thành viên đang làm của công ty hoặc quản trị HST. Sửa: sua_duoc_doi_tac.
create function public.luu_doi_tac(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.cong_ty; d public.doi_tac; v_id uuid := p_id;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  if not found then raise exception 'Không có công ty này'; end if;
  d := jsonb_populate_record(null::public.doi_tac, p_du_lieu);
  if v_id is null then
    if not (c.he_sinh_thai_id in (select public.hst_toi_quan_tri()) or public.dang_lam_o(p_cong_ty)) then
      raise exception 'Không thuộc công ty này' using errcode = '42501';
    end if;
    insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, nguon, tao_boi)
    values (c.he_sinh_thai_id, p_cong_ty, coalesce(d.loai, 'khach'), d.ten, public.chuan_sdt(d.sdt), d.email, d.dia_chi, d.ghi_chu,
            coalesce(d.nguon, 'nhap_tay'), public.toi())
    returning id into v_id;
  else
    if not public.sua_duoc_doi_tac(v_id) then raise exception 'Không có quyền sửa khách này' using errcode = '42501'; end if;
    update public.doi_tac set loai = coalesce(d.loai, loai), ten = coalesce(d.ten, ten),
      sdt = case when p_du_lieu ? 'sdt' then public.chuan_sdt(d.sdt) else sdt end,
      email = case when p_du_lieu ? 'email' then d.email else email end,
      dia_chi = case when p_du_lieu ? 'dia_chi' then d.dia_chi else dia_chi end,
      ghi_chu = case when p_du_lieu ? 'ghi_chu' then d.ghi_chu else ghi_chu end,
      cap_nhat_luc = now()
    where id = v_id and cong_ty_id = p_cong_ty;
    if not found then raise exception 'Khách không thuộc công ty này'; end if;
  end if;
  return v_id;
end $$;

-- Gắn / gỡ (p_doi_tac null) khách cho thẻ: cần quyền sửa thẻ và xem được khách; khoá ngoại chặn khác công ty.
create function public.gan_doi_tac(p_ban_ghi uuid, p_doi_tac uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if p_doi_tac is not null and not public.xem_duoc_doi_tac(p_doi_tac) then
    raise exception 'Không xem được khách này' using errcode = '42501';
  end if;
  update public.ban_ghi set doi_tac_id = p_doi_tac, cap_nhat_luc = now() where id = p_ban_ghi;
end $$;

-- Tìm khách mình xem được trong một công ty (tên / SĐT), tối đa 20.
create function public.tim_doi_tac(p_cong_ty uuid, p_tu_khoa text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'ten', x.ten, 'sdt', x.sdt, 'loai', x.loai, 'nguon', x.nguon) order by x.ten), '[]')
  from (select d.* from public.doi_tac d
        where d.cong_ty_id = p_cong_ty and public.xem_duoc_doi_tac(d.id)
          and (coalesce(trim(p_tu_khoa), '') = '' or d.ten ilike '%' || trim(p_tu_khoa) || '%'
               or d.sdt like '%' || public.chuan_sdt(p_tu_khoa) || '%')
        order by d.cap_nhat_luc desc limit 20) x
$$;

-- ═════════════ 3. Module có sẵn: Marketing ═════════════
insert into public.module_mau (ma, ten, mo_ta, mau, thu_tu, chuc_nang)
values ('marketing', 'Marketing', 'Khách tiềm năng từ Facebook, Zalo, web — lọc trước khi chuyển CRM', 'hong', 5, '{"doi_tac": true, "hoi_thoai": true}');
update public.module_mau set chuc_nang = '{"doi_tac": true}' where ma = 'crm';
insert into public.module_buoc_mau values
  ('marketing', 'Mới', 'bat_dau', 1), ('marketing', 'Đang tư vấn', 'thuong', 2),
  ('marketing', 'Đủ điều kiện – chuyển CRM', 'thang', 3), ('marketing', 'Không phù hợp', 'huy', 4);
select public.tao_quyen_module('marketing', 'Marketing', 250);

-- quyền mặc định theo vai trò, cùng công thức 015 (quan_tri, nhan_vien) và 020 (3 vai trò quản lý)
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi)
select 'quan_tri', q.ma, 'cong_ty' from public.quyen q where q.module = 'marketing'
union all
select 'nhan_vien', q.ma, case when q.ma ~ '\.(xem|sua|chuyen_buoc)$' then 'tham_gia' else 'ca_nhan' end
from public.quyen q where q.module = 'marketing'
union all
select c.vai_tro, q.ma, c.pham_vi
from (values ('quan_ly_phong_ban', 'phong_ban'), ('quan_ly_khu_vuc', 'khu_vuc'), ('quan_ly_nhom', 'tham_gia')) c(vai_tro, pham_vi)
cross join public.quyen q where q.module = 'marketing'
on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select v.he_sinh_thai_id, v.ma, m.quyen, m.pham_vi
from public.vai_tro v join public.vai_tro_quyen_mau m on m.vai_tro = v.ma
where m.quyen like 'marketing.%'
on conflict do nothing;

select public.chep_module_mau(id) from public.he_sinh_thai;
-- trigger cong_ty_module_moi vừa bật Marketing cho mọi công ty đang có → gỡ; quản trị HST tự bật (dat_cong_ty_module).
-- Công ty / HST tạo SAU migration này vẫn được bật sẵn như mọi module khác.
delete from public.cong_ty_module where module_id in (select id from public.module where ma = 'marketing');

update public.module set chuc_nang = '{"doi_tac": true, "hoi_thoai": true}' where ma = 'marketing';
update public.module set chuc_nang = '{"doi_tac": true}' where ma = 'crm';

-- ═════════════ 4. RLS, quyền gọi ═════════════
alter table public.doi_tac enable row level security;
alter table public.doi_tac_kenh enable row level security;
create policy doc on public.doi_tac for select to authenticated using (public.xem_duoc_doi_tac(id));
create policy doc on public.doi_tac_kenh for select to authenticated using (public.xem_duoc_doi_tac(doi_tac_id));
revoke all on public.doi_tac, public.doi_tac_kenh from anon, authenticated;
grant select on public.doi_tac, public.doi_tac_kenh to authenticated;

revoke execute on function public.nhat_ky_doi_tac(), public.dang_lam_o(uuid), public.sua_duoc_doi_tac(uuid) from public, anon, authenticated;
revoke execute on function public.dat_chuc_nang_module(uuid, jsonb), public.xem_duoc_doi_tac(uuid), public.chuan_sdt(text),
  public.luu_doi_tac(uuid, uuid, jsonb), public.gan_doi_tac(uuid, uuid), public.tim_doi_tac(uuid, text) from public, anon;
grant execute on function public.dat_chuc_nang_module(uuid, jsonb), public.xem_duoc_doi_tac(uuid),
  public.luu_doi_tac(uuid, uuid, jsonb), public.gan_doi_tac(uuid, uuid), public.tim_doi_tac(uuid, text) to authenticated;

commit;
