-- 076: NHÃN THẺ (docs/10 khối Nhãn, docs/14 #5)
--   1. module_nhan: bộ nhãn của module (tên, màu theo bảng màu Nhan của giao diện, thứ tự). Đọc: thành viên HST (như module_nguon 054);
--      ghi: luu_module_nhan (thay cả danh sách), chỉ quản trị HST. Xoá nhãn → gỡ khỏi mọi thẻ (cascade).
--   2. ban_ghi_nhan: thẻ ↔ nhãn, nhiều–nhiều. Đọc theo quyền xem thẻ (co_quyen_ban_ghi); gắn qua dat_nhan_ban_ghi (quyền sửa thẻ,
--      nhãn phải thuộc module của thẻ), ghi một dòng nhat_ky.
--   Không thêm khoá module.chuc_nang: module chưa có nhãn nào thì giao diện không hiện khối.
--   Hoàn tác: 076_nhan_the_rollback.sql.
begin;

create table public.module_nhan (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ten text not null check (length(trim(ten)) between 1 and 40),
  mau text not null default 'xam' check (mau in ('xanh', 'vang', 'do', 'lam', 'xam', 'den')),
  thu_tu int not null default 0,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id)
);
create index module_nhan_module_idx on public.module_nhan (module_id, thu_tu);

create table public.ban_ghi_nhan (
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  nhan_id uuid not null references public.module_nhan(id) on delete cascade,
  primary key (ban_ghi_id, nhan_id)
);
create index ban_ghi_nhan_nhan_idx on public.ban_ghi_nhan (nhan_id);

alter table public.module_nhan enable row level security;
alter table public.ban_ghi_nhan enable row level security;
create policy doc on public.module_nhan for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
create policy doc on public.ban_ghi_nhan for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.module_nhan, public.ban_ghi_nhan from anon, authenticated;
grant select on public.module_nhan, public.ban_ghi_nhan to authenticated;

-- Thay cả danh sách theo thứ tự mảng: có id thì sửa, không id thì thêm, id không còn trong mảng thì xoá.
create function public.luu_module_nhan(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_n jsonb; v_i int := 0;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách nhãn không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 50 then raise exception 'Tối đa 50 nhãn'; end if;
  if (select count(distinct lower(trim(n ->> 'ten'))) from jsonb_array_elements(p_ds) n) <> jsonb_array_length(p_ds) then
    raise exception 'Tên nhãn bị trùng';
  end if;
  if exists (select 1 from jsonb_array_elements(p_ds) n where n ? 'id'
             and not exists (select 1 from public.module_nhan t where t.id::text = n ->> 'id' and t.module_id = p_module)) then
    raise exception 'Nhãn không thuộc module này';
  end if;
  delete from public.module_nhan where module_id = p_module
    and id::text not in (select n ->> 'id' from jsonb_array_elements(p_ds) n where n ? 'id');
  for v_n in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    if v_n ? 'id' then
      update public.module_nhan set ten = trim(v_n ->> 'ten'), mau = coalesce(v_n ->> 'mau', 'xam'), thu_tu = v_i where id = (v_n ->> 'id')::uuid;
    else
      insert into public.module_nhan (module_id, he_sinh_thai_id, ten, mau, thu_tu)
      values (p_module, v_hst, trim(v_n ->> 'ten'), coalesce(v_n ->> 'mau', 'xam'), v_i);
    end if;
  end loop;
end $$;

-- Nhãn của thẻ (thay cả danh sách).
create function public.dat_nhan_ban_ghi(p_id uuid, p_nhan uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if coalesce(array_length(p_nhan, 1), 0) > 20 then raise exception 'Tối đa 20 nhãn mỗi thẻ'; end if;
  if exists (select 1 from unnest(coalesce(p_nhan, '{}')) x
             where not exists (select 1 from public.module_nhan n where n.id = x and n.module_id = b.module_id)) then
    raise exception 'Nhãn không thuộc module này';
  end if;
  delete from public.ban_ghi_nhan where ban_ghi_id = p_id and nhan_id <> all (coalesce(p_nhan, '{}'));
  insert into public.ban_ghi_nhan select p_id, x from unnest(coalesce(p_nhan, '{}')) x on conflict do nothing;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'ban_ghi_nhan', p_id::text, 'UPDATE', jsonb_build_object('nhan', to_jsonb(coalesce(p_nhan, '{}'))), b.cong_ty_id, b.he_sinh_thai_id);
end $$;
revoke execute on function public.luu_module_nhan(uuid, jsonb), public.dat_nhan_ban_ghi(uuid, uuid[]) from public, anon;
grant execute on function public.luu_module_nhan(uuid, jsonb), public.dat_nhan_ban_ghi(uuid, uuid[]) to authenticated;

insert into public.schema_migrations (ten) values ('076_nhan_the');
commit;
