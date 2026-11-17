-- 018: CHAT — đủ tính năng như QLCV cũ (trừ gọi thoại / video):
--   tệp & ảnh (Supabase Storage, bucket riêng tư "chat", chỉ thành viên đọc / tải lên), trả lời trích dẫn, cảm xúc, thu hồi,
--   @nhắc tên, ghim tin, chuyển tiếp, quản lý thành viên nhóm (thêm / bỏ / rời / đổi tên, tin hệ thống), tìm trong cuộc trò chuyện.
--   Mọi thay đổi phát sự kiện realtime tới kênh riêng "nv:<id>" của từng thành viên.
begin;

-- ═════════════ 1. Bảng ═════════════
alter table public.tin_nhan drop constraint tin_nhan_noi_dung_check;
alter table public.tin_nhan
  alter column noi_dung drop not null,
  add column loai text not null default 'thuong' check (loai in ('thuong', 'he_thong')),
  add column tra_loi_id uuid references public.tin_nhan(id) on delete set null,
  add column tep jsonb not null default '[]' check (jsonb_typeof(tep) = 'array' and jsonb_array_length(tep) <= 10),
  add column nhac_ten uuid[] not null default '{}',
  add column chuyen_tiep boolean not null default false,
  add column thu_hoi_luc timestamptz,
  add constraint tin_nhan_noi_dung_check check (noi_dung is null or length(trim(noi_dung)) between 1 and 4000),
  add constraint tin_nhan_co_noi_dung check (thu_hoi_luc is not null or noi_dung is not null or jsonb_array_length(tep) > 0);
create index tin_nhan_tra_loi_idx on public.tin_nhan (tra_loi_id) where tra_loi_id is not null;

create table public.tin_nhan_cam_xuc (
  tin_id uuid not null references public.tin_nhan(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id),
  cam_xuc text not null check (cam_xuc in ('👍', '❤️', '😂', '😮', '😢', '🙏')),
  luc timestamptz not null default now(),
  primary key (tin_id, nhan_vien_id)
);
create index tin_nhan_cam_xuc_nv_idx on public.tin_nhan_cam_xuc (nhan_vien_id);

create table public.hoi_thoai_ghim (
  hoi_thoai_id uuid not null references public.hoi_thoai(id) on delete cascade,
  tin_id uuid not null references public.tin_nhan(id) on delete cascade,
  ghim_boi uuid not null references public.nhan_vien(id),
  luc timestamptz not null default now(),
  primary key (hoi_thoai_id, tin_id)
);
create index hoi_thoai_ghim_tin_idx on public.hoi_thoai_ghim (tin_id);
create index hoi_thoai_ghim_nguoi_idx on public.hoi_thoai_ghim (ghim_boi);

alter table public.tin_nhan_cam_xuc enable row level security;
alter table public.hoi_thoai_ghim enable row level security;
create policy doc on public.tin_nhan_cam_xuc for select to authenticated
  using (public.la_thanh_vien_hoi_thoai((select hoi_thoai_id from public.tin_nhan where id = tin_id)));
create policy doc on public.hoi_thoai_ghim for select to authenticated using (public.la_thanh_vien_hoi_thoai(hoi_thoai_id));
revoke all on public.tin_nhan_cam_xuc, public.hoi_thoai_ghim from anon, authenticated;
grant select on public.tin_nhan_cam_xuc, public.hoi_thoai_ghim to authenticated;


-- ═════════════ 2. Kho tệp: "chat/<hoi_thoai_id>/<ngẫu nhiên>/<tên tệp>" ═════════════
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat', 'chat', false, 20971520, array[
  'image/*', 'video/mp4', 'video/quicktime', 'audio/*', 'application/pdf', 'text/plain', 'text/csv',
  'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'application/vnd.ms-powerpoint', 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/zip', 'application/x-zip-compressed', 'application/vnd.rar', 'application/x-rar-compressed',
  'application/acad', 'image/vnd.dwg', 'application/octet-stream'])
on conflict (id) do nothing;

create policy qlcv_chat_tep_doc on storage.objects for select to authenticated
  using (bucket_id = 'chat' and public.duoc_vao_kenh('hoi_thoai:' || (storage.foldername(name))[1]));
create policy qlcv_chat_tep_tai on storage.objects for insert to authenticated
  with check (bucket_id = 'chat' and public.duoc_vao_kenh('hoi_thoai:' || (storage.foldername(name))[1]));


-- ═════════════ 3. Hàm nội bộ ═════════════
-- Một tin dạng JSON đầy đủ (người gửi, trích dẫn, cảm xúc) — dùng chung cho danh sách, gửi, sự kiện realtime.
create function public.tin_json(p_tin uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select to_jsonb(t) || jsonb_build_object(
    'ten_nguoi_gui', n.ho_ten,
    'tra_loi', (select jsonb_build_object('id', r.id, 'ten_nguoi_gui', rn.ho_ten, 'thu_hoi', r.thu_hoi_luc is not null,
                  'noi_dung', left(coalesce(r.noi_dung, case when jsonb_array_length(r.tep) > 0 then '📎 ' || (r.tep -> 0 ->> 'ten') end, ''), 160))
                from public.tin_nhan r join public.nhan_vien rn on rn.id = r.nguoi_gui where r.id = t.tra_loi_id),
    'cam_xuc', (select coalesce(jsonb_agg(jsonb_build_object('nv', c.nhan_vien_id, 'ten', cn.ho_ten, 'cx', c.cam_xuc) order by c.luc), '[]')
                from public.tin_nhan_cam_xuc c join public.nhan_vien cn on cn.id = c.nhan_vien_id where c.tin_id = t.id))
  from public.tin_nhan t join public.nhan_vien n on n.id = t.nguoi_gui where t.id = p_tin
$$;

create function public.phat_hoi_thoai(p_ht uuid, p_su_kien text, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_nv uuid;
begin
  for v_nv in select public.thanh_vien_hoi_thoai(p_ht) loop
    perform realtime.send(p_du_lieu, p_su_kien, 'nv:' || v_nv, true);
  end loop;
end $$;

-- Ghi tin (thường hoặc hệ thống), cập nhật xem trước, phát sự kiện. Không kiểm quyền — hàm gọi đã kiểm.
create function public.ghi_tin(p_ht uuid, p_loai text, p_noi_dung text, p_tra_loi uuid, p_tep jsonb, p_nhac uuid[], p_chuyen_tiep boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); t public.tin_nhan; v_tin jsonb;
begin
  insert into public.tin_nhan (hoi_thoai_id, nguoi_gui, loai, noi_dung, tra_loi_id, tep, nhac_ten, chuyen_tiep)
  values (p_ht, v_toi, p_loai, p_noi_dung, p_tra_loi, coalesce(p_tep, '[]'), coalesce(p_nhac, '{}'), coalesce(p_chuyen_tiep, false))
  returning * into t;
  update public.hoi_thoai set tin_cuoi_luc = t.tao_luc, tin_cuoi_nguoi = v_toi,
    tin_cuoi = left(coalesce(t.noi_dung, case when jsonb_array_length(t.tep) > 0 then
                 case when (t.tep -> 0 ->> 'loai') like 'image/%' then '🖼 Ảnh' else '📎 ' || (t.tep -> 0 ->> 'ten') end end), 200)
  where id = p_ht;
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id, doc_den_luc) values (p_ht, v_toi, t.tao_luc)
  on conflict (hoi_thoai_id, nhan_vien_id) do update set doc_den_luc = excluded.doc_den_luc;
  v_tin := public.tin_json(t.id);
  perform public.phat_hoi_thoai(p_ht, 'tin_moi', jsonb_build_object('tin', v_tin));
  return v_tin;
end $$;

create function public.kiem_thanh_vien(p_ht uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if public.toi() is null or not public.la_thanh_vien_hoi_thoai(p_ht) then
    raise exception 'Bạn không ở trong cuộc trò chuyện này' using errcode = '42501';
  end if;
end $$;


-- ═════════════ 4. Gửi tin (thay bản 017) ═════════════
drop function public.gui_tin_nhan(uuid, text);
create function public.gui_tin_nhan(p_id uuid, p_noi_dung text, p_tra_loi uuid default null, p_tep jsonb default '[]',
  p_nhac uuid[] default '{}', p_chuyen_tiep boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_nd text := nullif(trim(coalesce(p_noi_dung, '')), ''); v_tep jsonb := '[]'; v_muc jsonb; o record; v_nhac uuid[];
begin
  perform public.kiem_thanh_vien(p_id);
  if p_tra_loi is not null and not exists (select 1 from public.tin_nhan where id = p_tra_loi and hoi_thoai_id = p_id) then
    raise exception 'Tin được trả lời không thuộc cuộc trò chuyện này';
  end if;
  if jsonb_typeof(coalesce(p_tep, '[]')) <> 'array' or jsonb_array_length(coalesce(p_tep, '[]')) > 10 then raise exception 'Tối đa 10 tệp mỗi tin'; end if;
  -- tệp phải nằm trong thư mục của cuộc trò chuyện, do chính mình tải lên; kích thước / loại lấy từ kho, không tin dữ liệu gửi lên
  for v_muc in select * from jsonb_array_elements(coalesce(p_tep, '[]')) loop
    select name, metadata into o from storage.objects
    where bucket_id = 'chat' and name = v_muc ->> 'duong' and (storage.foldername(name))[1] = p_id::text
      and (owner = auth.uid() or owner_id = auth.uid()::text);
    if not found then raise exception 'Tệp đính kèm không hợp lệ'; end if;
    v_tep := v_tep || jsonb_build_object('duong', o.name, 'ten', left(coalesce(v_muc ->> 'ten', storage.filename(o.name)), 200),
      'loai', coalesce(o.metadata ->> 'mimetype', 'application/octet-stream'), 'co', coalesce((o.metadata ->> 'size')::bigint, 0));
  end loop;
  if v_nd is null and jsonb_array_length(v_tep) = 0 then raise exception 'Nhập tin nhắn hoặc chọn tệp'; end if;
  select coalesce(array_agg(x), '{}') into v_nhac from unnest(coalesce(p_nhac, '{}')) x
  where x in (select public.thanh_vien_hoi_thoai(p_id)) and x <> public.toi();
  return public.ghi_tin(p_id, 'thuong', v_nd, p_tra_loi, v_tep, v_nhac, p_chuyen_tiep);
end $$;

-- Danh sách tin (thay bản 017: thêm trích dẫn, cảm xúc, tệp, thu hồi)
create or replace function public.tin_nhan_hoi_thoai(p_id uuid, p_truoc timestamptz default null, p_so int default 40) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.kiem_thanh_vien(p_id);
  return (select coalesce(jsonb_agg(public.tin_json(x.id) order by x.tao_luc desc), '[]') from (
    select id, tao_luc from public.tin_nhan where hoi_thoai_id = p_id and (p_truoc is null or tao_luc < p_truoc)
    order by tao_luc desc limit least(greatest(p_so, 1), 100)) x);
end $$;


-- ═════════════ 5. Cảm xúc, thu hồi, ghim, tìm ═════════════
create function public.tha_cam_xuc(p_tin uuid, p_cam_xuc text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare t public.tin_nhan; v jsonb;
begin
  select * into t from public.tin_nhan where id = p_tin;
  if not found then raise exception 'Không tìm thấy tin nhắn'; end if;
  perform public.kiem_thanh_vien(t.hoi_thoai_id);
  if t.thu_hoi_luc is not null or t.loai = 'he_thong' then raise exception 'Không thả cảm xúc cho tin này'; end if;
  if p_cam_xuc is null or exists (select 1 from public.tin_nhan_cam_xuc where tin_id = p_tin and nhan_vien_id = public.toi() and cam_xuc = p_cam_xuc) then
    delete from public.tin_nhan_cam_xuc where tin_id = p_tin and nhan_vien_id = public.toi();      -- bấm lại = bỏ
  else
    insert into public.tin_nhan_cam_xuc (tin_id, nhan_vien_id, cam_xuc) values (p_tin, public.toi(), p_cam_xuc)
    on conflict (tin_id, nhan_vien_id) do update set cam_xuc = excluded.cam_xuc, luc = now();
  end if;
  v := public.tin_json(p_tin);
  perform public.phat_hoi_thoai(t.hoi_thoai_id, 'cap_nhat_tin', jsonb_build_object('tin', v));
  return v;
end $$;

-- Thu hồi: chỉ người gửi; xoá hẳn nội dung + danh sách tệp khỏi tin (tệp trong kho vẫn chỉ thành viên đọc được).
create function public.thu_hoi_tin(p_tin uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare t public.tin_nhan; v jsonb;
begin
  select * into t from public.tin_nhan where id = p_tin;
  if not found or t.nguoi_gui is distinct from public.toi() or t.loai <> 'thuong' then
    raise exception 'Chỉ người gửi mới thu hồi được tin của mình' using errcode = '42501';
  end if;
  if t.thu_hoi_luc is null then
    update public.tin_nhan set noi_dung = null, tep = '[]', nhac_ten = '{}', thu_hoi_luc = now() where id = p_tin;
    delete from public.tin_nhan_cam_xuc where tin_id = p_tin;
    delete from public.hoi_thoai_ghim where tin_id = p_tin;
    update public.hoi_thoai set tin_cuoi = 'Tin nhắn đã được thu hồi' where id = t.hoi_thoai_id and tin_cuoi_luc = t.tao_luc;
  end if;
  v := public.tin_json(p_tin);
  perform public.phat_hoi_thoai(t.hoi_thoai_id, 'cap_nhat_tin', jsonb_build_object('tin', v));
  return v;
end $$;

create function public.ghim_tin(p_tin uuid, p_ghim boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare t public.tin_nhan;
begin
  select * into t from public.tin_nhan where id = p_tin;
  if not found then raise exception 'Không tìm thấy tin nhắn'; end if;
  perform public.kiem_thanh_vien(t.hoi_thoai_id);
  if p_ghim then
    if t.thu_hoi_luc is not null or t.loai = 'he_thong' then raise exception 'Không ghim được tin này'; end if;
    if (select count(*) from public.hoi_thoai_ghim where hoi_thoai_id = t.hoi_thoai_id) >= 5 then raise exception 'Tối đa 5 tin ghim — bỏ ghim bớt trước'; end if;
    insert into public.hoi_thoai_ghim (hoi_thoai_id, tin_id, ghim_boi) values (t.hoi_thoai_id, p_tin, public.toi()) on conflict do nothing;
  else
    delete from public.hoi_thoai_ghim where hoi_thoai_id = t.hoi_thoai_id and tin_id = p_tin;
  end if;
  perform public.phat_hoi_thoai(t.hoi_thoai_id, 'hoi_thoai', jsonb_build_object('hoi_thoai_id', t.hoi_thoai_id));
end $$;

create function public.tim_tin_nhan(p_id uuid, p_tu_khoa text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_q text := trim(coalesce(p_tu_khoa, ''));
begin
  perform public.kiem_thanh_vien(p_id);
  if length(v_q) < 2 then return '[]'; end if;
  v_q := replace(replace(replace(v_q, '\', '\\'), '%', '\%'), '_', '\_');
  return (select coalesce(jsonb_agg(public.tin_json(x.id) order by x.tao_luc desc), '[]') from (
    select id, tao_luc from public.tin_nhan where hoi_thoai_id = p_id and loai = 'thuong' and thu_hoi_luc is null
      and (noi_dung ilike '%' || v_q || '%' or exists (select 1 from jsonb_array_elements(tep) e where e ->> 'ten' ilike '%' || v_q || '%'))
    order by tao_luc desc limit 30) x);
end $$;


-- ═════════════ 6. Thông tin & quản lý nhóm ═════════════
create function public.thong_tin_hoi_thoai(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare h public.hoi_thoai;
begin
  perform public.kiem_thanh_vien(p_id);
  select * into h from public.hoi_thoai where id = p_id;
  return jsonb_build_object('id', h.id, 'loai', h.loai, 'ten', h.ten,
    'toi_la_truong', exists (select 1 from public.hoi_thoai_thanh_vien where hoi_thoai_id = p_id and nhan_vien_id = public.toi() and vai = 'truong'),
    'thanh_vien', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ho_ten', n.ho_ten, 'ma_nv', n.ma_nv,
        'vai', (select vai from public.hoi_thoai_thanh_vien m where m.hoi_thoai_id = p_id and m.nhan_vien_id = n.id)) order by n.ho_ten), '[]')
      from public.nhan_vien n where n.id in (select public.thanh_vien_hoi_thoai(p_id))),
    'ghim', (select coalesce(jsonb_agg(public.tin_json(g.tin_id) order by g.luc desc), '[]') from public.hoi_thoai_ghim g where g.hoi_thoai_id = p_id));
end $$;

create function public.kiem_nhom(p_id uuid) returns public.hoi_thoai
language plpgsql stable security definer set search_path = '' as $$
declare h public.hoi_thoai;
begin
  perform public.kiem_thanh_vien(p_id);
  select * into h from public.hoi_thoai where id = p_id;
  if h.loai <> 'nhom' then raise exception 'Chỉ chỉnh được thành viên của nhóm tự lập'; end if;
  return h;
end $$;

-- Thành viên nào cũng thêm được người (người mình xem được hồ sơ, cùng HST).
create function public.them_vao_nhom(p_id uuid, p_nv uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare h public.hoi_thoai; v_ten text;
begin
  h := public.kiem_nhom(p_id);
  if coalesce(array_length(p_nv, 1), 0) = 0 then raise exception 'Chọn người để thêm'; end if;
  if exists (select 1 from unnest(p_nv) x where not exists (select 1 from public.nhan_vien n where n.id = x and n.he_sinh_thai_id = h.he_sinh_thai_id and n.da_an_danh_luc is null)
             or not public.co_quyen_tren_nv(x, 'nhan_vien.xem')) then
    raise exception 'Có người không thêm được vào nhóm' using errcode = '42501';
  end if;
  select string_agg(n.ho_ten, ', ' order by n.ho_ten) into v_ten from public.nhan_vien n
  where n.id = any (p_nv) and not exists (select 1 from public.hoi_thoai_thanh_vien m where m.hoi_thoai_id = p_id and m.nhan_vien_id = n.id);
  if v_ten is null then return; end if;
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id) select p_id, x from unnest(p_nv) x on conflict do nothing;
  perform public.ghi_tin(p_id, 'he_thong', (select ho_ten from public.nhan_vien where id = public.toi()) || ' đã thêm ' || v_ten, null, '[]', '{}', false);
  perform public.phat_hoi_thoai(p_id, 'hoi_thoai', jsonb_build_object('hoi_thoai_id', p_id));
end $$;

-- Rời nhóm (p_nv = mình) hoặc trưởng nhóm mời người khác ra. Trưởng rời thì chuyển trưởng cho người vào sớm nhất.
create function public.bo_khoi_nhom(p_id uuid, p_nv uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare h public.hoi_thoai; v_toi uuid := public.toi(); v_ten text; v_ten_toi text;
begin
  h := public.kiem_nhom(p_id);
  if p_nv is distinct from v_toi and not exists (select 1 from public.hoi_thoai_thanh_vien where hoi_thoai_id = p_id and nhan_vien_id = v_toi and vai = 'truong') then
    raise exception 'Chỉ trưởng nhóm mới mời người khác ra khỏi nhóm' using errcode = '42501';
  end if;
  if not exists (select 1 from public.hoi_thoai_thanh_vien where hoi_thoai_id = p_id and nhan_vien_id = p_nv) then return; end if;
  select ho_ten into v_ten from public.nhan_vien where id = p_nv;
  select ho_ten into v_ten_toi from public.nhan_vien where id = v_toi;
  perform public.ghi_tin(p_id, 'he_thong', case when p_nv = v_toi then v_ten || ' đã rời nhóm' else v_ten_toi || ' đã mời ' || v_ten || ' ra khỏi nhóm' end,
    null, '[]', '{}', false);
  delete from public.hoi_thoai_thanh_vien where hoi_thoai_id = p_id and nhan_vien_id = p_nv;
  if not exists (select 1 from public.hoi_thoai_thanh_vien where hoi_thoai_id = p_id and vai = 'truong') then
    update public.hoi_thoai_thanh_vien set vai = 'truong'
    where hoi_thoai_id = p_id and nhan_vien_id = (select nhan_vien_id from public.hoi_thoai_thanh_vien where hoi_thoai_id = p_id order by tham_gia_luc limit 1);
  end if;
  perform realtime.send(jsonb_build_object('hoi_thoai_id', p_id), 'roi_nhom', 'nv:' || p_nv, true);
  perform public.phat_hoi_thoai(p_id, 'hoi_thoai', jsonb_build_object('hoi_thoai_id', p_id));
end $$;

create function public.doi_ten_nhom(p_id uuid, p_ten text) returns void
language plpgsql security definer set search_path = '' as $$
declare h public.hoi_thoai;
begin
  h := public.kiem_nhom(p_id);
  if length(trim(coalesce(p_ten, ''))) not between 1 and 120 then raise exception 'Tên nhóm 1–120 ký tự'; end if;
  if trim(p_ten) = h.ten then return; end if;
  update public.hoi_thoai set ten = trim(p_ten) where id = p_id;
  perform public.ghi_tin(p_id, 'he_thong', (select ho_ten from public.nhan_vien where id = public.toi()) || ' đã đổi tên nhóm thành "' || trim(p_ten) || '"',
    null, '[]', '{}', false);
  perform public.phat_hoi_thoai(p_id, 'hoi_thoai', jsonb_build_object('hoi_thoai_id', p_id));
end $$;


-- ═════════════ 7. Quyền gọi hàm ═════════════
revoke execute on function public.tin_json(uuid), public.phat_hoi_thoai(uuid, text, jsonb),
  public.ghi_tin(uuid, text, text, uuid, jsonb, uuid[], boolean), public.kiem_thanh_vien(uuid), public.kiem_nhom(uuid)
  from public, anon, authenticated;
revoke execute on function public.gui_tin_nhan(uuid, text, uuid, jsonb, uuid[], boolean), public.tha_cam_xuc(uuid, text), public.thu_hoi_tin(uuid),
  public.ghim_tin(uuid, boolean), public.tim_tin_nhan(uuid, text), public.thong_tin_hoi_thoai(uuid), public.them_vao_nhom(uuid, uuid[]),
  public.bo_khoi_nhom(uuid, uuid), public.doi_ten_nhom(uuid, text) from public, anon;
grant execute on function public.gui_tin_nhan(uuid, text, uuid, jsonb, uuid[], boolean), public.tha_cam_xuc(uuid, text), public.thu_hoi_tin(uuid),
  public.ghim_tin(uuid, boolean), public.tim_tin_nhan(uuid, text), public.thong_tin_hoi_thoai(uuid), public.them_vao_nhom(uuid, uuid[]),
  public.bo_khoi_nhom(uuid, uuid), public.doi_ten_nhom(uuid, text) to authenticated;

insert into public.schema_migrations (ten) values ('018_chat_day_du');
commit;
