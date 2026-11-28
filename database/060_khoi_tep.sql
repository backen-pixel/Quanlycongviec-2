-- 060: KHỐI TỆP gắn thẻ (docs/10, docs/14 #1) — dùng chung mọi module, bật bằng module.chuc_nang.tep (061).
--   · Kho "ban_ghi" riêng tư, đường "<ban_ghi_id>/<ngẫu nhiên>/<tên>". Đọc tệp = xem được thẻ; tải lên / xoá = sửa được thẻ.
--   · Trình duyệt tải lên kho trước, rồi them_tep_ban_ghi ghi dòng — kích thước / loại lấy từ kho, không tin dữ liệu gửi lên.
--   · Xoá: xoa_tep_ban_ghi bỏ dòng và trả đường; API xoá đối tượng trong kho bằng token người dùng (policy chỉ cho xoá
--     đối tượng không còn dòng nào trỏ tới).
--   shortcut: tải lên kho xong mà ghi dòng lỗi thì đối tượng mồ côi nằm lại kho — dọn định kỳ khi kho lớn.
--   Hoàn tác: 060_khoi_tep_rollback.sql.
begin;

create table public.ban_ghi_tep (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  duong text not null unique,
  ten text not null check (length(trim(ten)) between 1 and 200),
  loai text not null,
  co bigint not null,
  ghi_chu text check (length(ghi_chu) <= 1000),
  tao_boi uuid references public.nhan_vien(id) on delete set null,
  tao_luc timestamptz not null default now()
);
create index ban_ghi_tep_idx on public.ban_ghi_tep (ban_ghi_id, tao_luc desc);

alter table public.ban_ghi_tep enable row level security;
create policy doc on public.ban_ghi_tep for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.ban_ghi_tep from anon, authenticated;
grant select on public.ban_ghi_tep to authenticated;


-- ═════════════ Kho ═════════════
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('ban_ghi', 'ban_ghi', false, 20971520, array[
  'image/*', 'video/mp4', 'video/quicktime', 'audio/*', 'application/pdf', 'text/plain', 'text/csv',
  'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'application/vnd.ms-powerpoint', 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/zip', 'application/x-zip-compressed', 'application/vnd.rar', 'application/x-rar-compressed',
  'application/acad', 'image/vnd.dwg', 'application/octet-stream'])
on conflict (id) do nothing;

-- Thẻ của một đường trong kho; thư mục đầu không phải uuid → null (co_quyen_ban_ghi(null) = false).
create function public.the_cua_tep(p_duong text) returns uuid
language sql immutable set search_path = '' as $$
  select case when x ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then x::uuid end
  from (select (storage.foldername(p_duong))[1] x) s
$$;
create function public.tep_ban_ghi_con_dung(p_duong text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.ban_ghi_tep where duong = p_duong)
$$;

create policy qlcv_ban_ghi_tep_doc on storage.objects for select to authenticated
  using (bucket_id = 'ban_ghi' and public.co_quyen_ban_ghi(public.the_cua_tep(name), 'xem'));
create policy qlcv_ban_ghi_tep_tai on storage.objects for insert to authenticated
  with check (bucket_id = 'ban_ghi' and public.co_quyen_ban_ghi(public.the_cua_tep(name), 'sua'));
create policy qlcv_ban_ghi_tep_xoa on storage.objects for delete to authenticated
  using (bucket_id = 'ban_ghi' and not public.tep_ban_ghi_con_dung(name) and public.co_quyen_ban_ghi(public.the_cua_tep(name), 'sua'));


-- ═════════════ Hàm ═════════════
create function public.ds_tep_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi where t.ban_ghi_id = p_ban_ghi);
end $$;

create function public.them_tep_ban_ghi(p_ban_ghi uuid, p_duong text, p_ten text, p_ghi_chu text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare o record; v uuid;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  -- tệp phải nằm trong thư mục của thẻ, do chính mình tải lên
  select name, metadata into o from storage.objects
  where bucket_id = 'ban_ghi' and name = p_duong and public.the_cua_tep(name) = p_ban_ghi
    and (owner = auth.uid() or owner_id = auth.uid()::text);
  if not found then raise exception 'Tệp không hợp lệ'; end if;
  if (select count(*) from public.ban_ghi_tep where ban_ghi_id = p_ban_ghi) >= 200 then raise exception 'Mỗi thẻ tối đa 200 tệp'; end if;
  insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, ghi_chu, tao_boi)
  values (p_ban_ghi, o.name, left(coalesce(nullif(trim(p_ten), ''), storage.filename(o.name)), 200),
    coalesce(o.metadata ->> 'mimetype', 'application/octet-stream'), coalesce((o.metadata ->> 'size')::bigint, 0),
    nullif(trim(left(p_ghi_chu, 1000)), ''), public.toi())
  returning id into v;
  return v;
end $$;

-- Trả đường trong kho để API xoá đối tượng.
create function public.xoa_tep_ban_ghi(p_id uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare t public.ban_ghi_tep;
begin
  select * into t from public.ban_ghi_tep where id = p_id;
  if not found or not public.co_quyen_ban_ghi(t.ban_ghi_id, 'sua') then raise exception 'Không có quyền xoá tệp này' using errcode = '42501'; end if;
  delete from public.ban_ghi_tep where id = p_id;
  return t.duong;
end $$;

revoke execute on function public.the_cua_tep(text), public.tep_ban_ghi_con_dung(text), public.ds_tep_ban_ghi(uuid),
  public.them_tep_ban_ghi(uuid, text, text, text), public.xoa_tep_ban_ghi(uuid) from public, anon;
grant execute on function public.the_cua_tep(text), public.tep_ban_ghi_con_dung(text), public.ds_tep_ban_ghi(uuid),
  public.them_tep_ban_ghi(uuid, text, text, text), public.xoa_tep_ban_ghi(uuid) to authenticated;

insert into public.schema_migrations (ten) values ('060_khoi_tep');
commit;
