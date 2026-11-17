-- 017: CHAT REALTIME — giai đoạn 1 (1-1, nhóm, phòng ban; tin chữ; chưa đọc; đang gõ; online).
-- Thiết kế (khác bản QLCV cũ dùng Socket.IO + 3 hệ chat song song + RLS mở):
--   • MỘT bảng hội thoại cho mọi loại; quyền thành viên kiểm trong DB (la_thanh_vien_hoi_thoai), kể cả trên kênh realtime.
--   • truc_tiep / nhom: theo hệ sinh thái (người ở hai công ty cùng HST nhắn được cho nhau); thành viên lưu trong hoi_thoai_thanh_vien.
--   • phong_ban: thành viên = người ĐANG thuộc phòng ban (tính động từ thanh_vien) → chuyển phòng là hết đọc; dòng thành viên chỉ để nhớ "đã đọc đến".
--   • Gửi tin chỉ qua gui_tin_nhan(); DB phát sự kiện tới kênh riêng "nv:<id>" của từng thành viên (Supabase Realtime, private channel).
--   • Quản trị HST KHÔNG đọc được chat của người khác.
begin;

create table public.hoi_thoai (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid references public.cong_ty(id),            -- chỉ hội thoại phòng ban
  loai text not null check (loai in ('truc_tiep', 'nhom', 'phong_ban')),
  ten text check (length(trim(ten)) between 1 and 120),
  khoa_cap text,                                              -- truc_tiep: "<nv nhỏ>:<nv lớn>"
  phong_ban_id uuid,
  tao_boi uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  tin_cuoi text,                                              -- xem trước (≤ 200 ký tự)
  tin_cuoi_luc timestamptz,
  tin_cuoi_nguoi uuid references public.nhan_vien(id),
  check ((loai = 'truc_tiep') = (khoa_cap is not null)),
  check ((loai = 'phong_ban') = (phong_ban_id is not null and cong_ty_id is not null)),
  check (loai <> 'nhom' or ten is not null),
  foreign key (phong_ban_id, cong_ty_id) references public.phong_ban(id, cong_ty_id)
);
create unique index hoi_thoai_cap_uq on public.hoi_thoai (he_sinh_thai_id, khoa_cap) where khoa_cap is not null;
create unique index hoi_thoai_phong_ban_uq on public.hoi_thoai (phong_ban_id) where phong_ban_id is not null;

create table public.hoi_thoai_thanh_vien (
  hoi_thoai_id uuid not null references public.hoi_thoai(id) on delete cascade,
  nhan_vien_id uuid not null references public.nhan_vien(id),
  vai text not null default 'thanh_vien' check (vai in ('truong', 'thanh_vien')),
  doc_den_luc timestamptz,
  tham_gia_luc timestamptz not null default now(),
  primary key (hoi_thoai_id, nhan_vien_id)
);
create index hoi_thoai_thanh_vien_nv_idx on public.hoi_thoai_thanh_vien (nhan_vien_id);

create table public.tin_nhan (
  id uuid primary key default gen_random_uuid(),
  hoi_thoai_id uuid not null references public.hoi_thoai(id) on delete cascade,
  nguoi_gui uuid not null references public.nhan_vien(id),
  noi_dung text not null check (length(trim(noi_dung)) between 1 and 4000),
  tao_luc timestamptz not null default now()
);
create index tin_nhan_ht_idx on public.tin_nhan (hoi_thoai_id, tao_luc desc);
create index tin_nhan_nguoi_idx on public.tin_nhan (nguoi_gui);


-- ═════════════ Quyền ═════════════
create function public.la_thanh_vien_hoi_thoai(p_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.hoi_thoai h
    where h.id = p_id and (
      (h.loai in ('truc_tiep', 'nhom') and exists (
         select 1 from public.hoi_thoai_thanh_vien m where m.hoi_thoai_id = h.id and m.nhan_vien_id = public.toi()))
      or (h.loai = 'phong_ban' and exists (
         select 1 from public.thanh_vien tv where tv.nhan_vien_id = public.toi() and tv.phong_ban_id = h.phong_ban_id
           and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)))))
$$;

-- Thành viên hiện tại (để phát sự kiện).
create function public.thanh_vien_hoi_thoai(p_id uuid) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.nhan_vien_id from public.hoi_thoai h join public.hoi_thoai_thanh_vien m on m.hoi_thoai_id = h.id
  where h.id = p_id and h.loai in ('truc_tiep', 'nhom')
  union
  select tv.nhan_vien_id from public.hoi_thoai h join public.thanh_vien tv on tv.phong_ban_id = h.phong_ban_id
  where h.id = p_id and h.loai = 'phong_ban' and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
$$;

-- Kênh realtime riêng tư: nv:<id> (của mình), hoi_thoai:<id> (đang gõ — thành viên), hst:<id> (online — người trong HST).
create function public.duoc_vao_kenh(p_topic text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare v_loai text := split_part(p_topic, ':', 1); v_id uuid;
begin
  begin v_id := split_part(p_topic, ':', 2)::uuid; exception when others then return false; end;
  return case v_loai
    when 'nv' then v_id = public.toi()
    when 'hoi_thoai' then public.la_thanh_vien_hoi_thoai(v_id)
    when 'hst' then exists (select 1 from public.nhan_vien where id = public.toi() and he_sinh_thai_id = v_id)
    else false end;
end $$;

-- Xét theo cột topic của chính dòng tin (Realtime chèn dòng thử rồi đọc lại khi duyệt quyền vào kênh).
create policy qlcv_chat_doc on realtime.messages for select to authenticated
  using (extension in ('broadcast', 'presence') and public.duoc_vao_kenh(topic));
create policy qlcv_chat_gui on realtime.messages for insert to authenticated
  with check (extension in ('broadcast', 'presence') and public.duoc_vao_kenh(topic)
              and split_part(topic, ':', 1) in ('hoi_thoai', 'hst'));   -- client không tự phát vào kênh nv:

alter table public.hoi_thoai enable row level security;
alter table public.hoi_thoai_thanh_vien enable row level security;
alter table public.tin_nhan enable row level security;
create policy doc on public.hoi_thoai for select to authenticated using (public.la_thanh_vien_hoi_thoai(id));
create policy doc on public.hoi_thoai_thanh_vien for select to authenticated using (public.la_thanh_vien_hoi_thoai(hoi_thoai_id));
create policy doc on public.tin_nhan for select to authenticated using (public.la_thanh_vien_hoi_thoai(hoi_thoai_id));
revoke all on public.hoi_thoai, public.hoi_thoai_thanh_vien, public.tin_nhan from anon, authenticated;
grant select on public.hoi_thoai, public.hoi_thoai_thanh_vien, public.tin_nhan to authenticated;


-- ═════════════ Mở / tạo hội thoại ═════════════
-- Nhắn 1-1 với người mình xem được hồ sơ, cùng hệ sinh thái. Có rồi thì trả lại hội thoại cũ.
create function public.mo_chat_truc_tiep(p_nv uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_hst uuid; v_khoa text; v_id uuid;
begin
  if v_toi is null or p_nv is null or p_nv = v_toi then raise exception 'Chọn người để nhắn'; end if;
  select he_sinh_thai_id into v_hst from public.nhan_vien where id = v_toi;
  if not exists (select 1 from public.nhan_vien where id = p_nv and he_sinh_thai_id = v_hst and da_an_danh_luc is null)
     or not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem') then
    raise exception 'Không nhắn được cho người này' using errcode = '42501';
  end if;
  v_khoa := least(v_toi::text, p_nv::text) || ':' || greatest(v_toi::text, p_nv::text);
  select id into v_id from public.hoi_thoai where he_sinh_thai_id = v_hst and khoa_cap = v_khoa;
  if v_id is null then
    insert into public.hoi_thoai (he_sinh_thai_id, loai, khoa_cap, tao_boi) values (v_hst, 'truc_tiep', v_khoa, v_toi)
    on conflict do nothing returning id into v_id;
    if v_id is null then select id into v_id from public.hoi_thoai where he_sinh_thai_id = v_hst and khoa_cap = v_khoa; end if;
    insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id) values (v_id, v_toi), (v_id, p_nv) on conflict do nothing;
  end if;
  return v_id;
end $$;

create function public.tao_nhom_chat(p_ten text, p_thanh_vien uuid[]) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_hst uuid; v_id uuid;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if length(trim(coalesce(p_ten, ''))) = 0 then raise exception 'Đặt tên nhóm'; end if;
  if coalesce(array_length(p_thanh_vien, 1), 0) not between 1 and 200 then raise exception 'Nhóm cần 1–200 người (ngoài bạn)'; end if;
  select he_sinh_thai_id into v_hst from public.nhan_vien where id = v_toi;
  if exists (select 1 from unnest(p_thanh_vien) x where x <> v_toi and (
       not exists (select 1 from public.nhan_vien n where n.id = x and n.he_sinh_thai_id = v_hst and n.da_an_danh_luc is null)
       or not public.co_quyen_tren_nv(x, 'nhan_vien.xem'))) then
    raise exception 'Có người không thêm được vào nhóm' using errcode = '42501';
  end if;
  insert into public.hoi_thoai (he_sinh_thai_id, loai, ten, tao_boi) values (v_hst, 'nhom', trim(p_ten), v_toi) returning id into v_id;
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id, vai) values (v_id, v_toi, 'truong');
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id) select distinct v_id, x from unnest(p_thanh_vien) x where x <> v_toi;
  return v_id;
end $$;


-- ═════════════ Gửi / đọc ═════════════
create function public.gui_tin_nhan(p_id uuid, p_noi_dung text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); t public.tin_nhan; v_tin jsonb; v_nv uuid;
begin
  if v_toi is null or not public.la_thanh_vien_hoi_thoai(p_id) then raise exception 'Bạn không ở trong cuộc trò chuyện này' using errcode = '42501'; end if;
  insert into public.tin_nhan (hoi_thoai_id, nguoi_gui, noi_dung) values (p_id, v_toi, trim(p_noi_dung)) returning * into t;
  update public.hoi_thoai set tin_cuoi = left(t.noi_dung, 200), tin_cuoi_luc = t.tao_luc, tin_cuoi_nguoi = v_toi where id = p_id;
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id, doc_den_luc) values (p_id, v_toi, t.tao_luc)
  on conflict (hoi_thoai_id, nhan_vien_id) do update set doc_den_luc = excluded.doc_den_luc;
  v_tin := to_jsonb(t) || jsonb_build_object('ten_nguoi_gui', (select ho_ten from public.nhan_vien where id = v_toi));
  for v_nv in select public.thanh_vien_hoi_thoai(p_id) loop
    perform realtime.send(jsonb_build_object('tin', v_tin), 'tin_moi', 'nv:' || v_nv, true);
  end loop;
  return v_tin;
end $$;

-- Tin nhắn mới nhất trước; p_truoc = tải tin cũ hơn mốc này.
create function public.tin_nhan_hoi_thoai(p_id uuid, p_truoc timestamptz default null, p_so int default 40) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.la_thanh_vien_hoi_thoai(p_id) then raise exception 'Bạn không ở trong cuộc trò chuyện này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(to_jsonb(x) order by x.tao_luc desc), '[]') from (
    select t.*, n.ho_ten as ten_nguoi_gui from public.tin_nhan t join public.nhan_vien n on n.id = t.nguoi_gui
    where t.hoi_thoai_id = p_id and (p_truoc is null or t.tao_luc < p_truoc)
    order by t.tao_luc desc limit least(greatest(p_so, 1), 100)) x);
end $$;

create function public.danh_dau_da_doc(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_luc timestamptz := now(); v_nv uuid; v_loai text;
begin
  if v_toi is null or not public.la_thanh_vien_hoi_thoai(p_id) then raise exception 'Bạn không ở trong cuộc trò chuyện này' using errcode = '42501'; end if;
  insert into public.hoi_thoai_thanh_vien (hoi_thoai_id, nhan_vien_id, doc_den_luc) values (p_id, v_toi, v_luc)
  on conflict (hoi_thoai_id, nhan_vien_id) do update set doc_den_luc = excluded.doc_den_luc;
  -- 1-1: báo "đã xem" cho người kia; mọi loại: báo các tab khác của chính mình
  select loai into v_loai from public.hoi_thoai where id = p_id;
  for v_nv in select public.thanh_vien_hoi_thoai(p_id) loop
    if v_nv = v_toi or v_loai = 'truc_tiep' then
      perform realtime.send(jsonb_build_object('hoi_thoai_id', p_id, 'nv', v_toi, 'luc', v_luc), 'da_doc', 'nv:' || v_nv, true);
    end if;
  end loop;
end $$;

-- Danh sách hội thoại của tôi (tự tạo hội thoại cho các phòng ban mình đang thuộc).
create function public.ds_hoi_thoai() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  insert into public.hoi_thoai (he_sinh_thai_id, cong_ty_id, loai, phong_ban_id)
  select distinct c.he_sinh_thai_id, tv.cong_ty_id, 'phong_ban', tv.phong_ban_id
  from public.thanh_vien tv join public.cong_ty c on c.id = tv.cong_ty_id
  where tv.nhan_vien_id = v_toi and tv.phong_ban_id is not null and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
  on conflict do nothing;

  return (select coalesce(jsonb_agg(x order by (x ->> 'sap_xep') desc), '[]') from (
    select jsonb_build_object(
      'id', h.id, 'loai', h.loai,
      'ten', case h.loai when 'truc_tiep' then dp.ho_ten when 'phong_ban' then pb.ten else h.ten end,
      'phu', case h.loai when 'phong_ban' then ct.ten when 'nhom' then (select count(*) from public.hoi_thoai_thanh_vien m where m.hoi_thoai_id = h.id) || ' thành viên' end,
      'doi_phuong_id', dp.id,
      'tin_cuoi', h.tin_cuoi, 'tin_cuoi_luc', h.tin_cuoi_luc, 'tin_cuoi_cua_toi', h.tin_cuoi_nguoi = v_toi,
      'doc_den_luc', toi_m.doc_den_luc, 'doi_phuong_doc_luc', dp_m.doc_den_luc,
      'chua_doc', (select count(*) from (select 1 from public.tin_nhan t where t.hoi_thoai_id = h.id and t.nguoi_gui <> v_toi
                     and (toi_m.doc_den_luc is null or t.tao_luc > toi_m.doc_den_luc) limit 100) c),
      'sap_xep', coalesce(h.tin_cuoi_luc, h.tao_luc)) x
    from public.hoi_thoai h
    left join public.hoi_thoai_thanh_vien toi_m on toi_m.hoi_thoai_id = h.id and toi_m.nhan_vien_id = v_toi
    left join public.hoi_thoai_thanh_vien dp_m on h.loai = 'truc_tiep' and dp_m.hoi_thoai_id = h.id and dp_m.nhan_vien_id <> v_toi
    left join public.nhan_vien dp on dp.id = dp_m.nhan_vien_id
    left join public.phong_ban pb on pb.id = h.phong_ban_id
    left join public.cong_ty ct on ct.id = h.cong_ty_id
    where public.la_thanh_vien_hoi_thoai(h.id)
      and (h.loai <> 'truc_tiep' or h.tin_cuoi_luc is not null or h.tao_boi = v_toi)   -- 1-1 chưa ai nhắn: chỉ người mở thấy
  ) t(x));
end $$;

revoke execute on function public.la_thanh_vien_hoi_thoai(uuid), public.thanh_vien_hoi_thoai(uuid), public.duoc_vao_kenh(text),
  public.mo_chat_truc_tiep(uuid), public.tao_nhom_chat(text, uuid[]), public.gui_tin_nhan(uuid, text),
  public.tin_nhan_hoi_thoai(uuid, timestamptz, int), public.danh_dau_da_doc(uuid), public.ds_hoi_thoai() from public, anon;
revoke execute on function public.thanh_vien_hoi_thoai(uuid) from authenticated;
grant execute on function public.la_thanh_vien_hoi_thoai(uuid), public.duoc_vao_kenh(text),
  public.mo_chat_truc_tiep(uuid), public.tao_nhom_chat(text, uuid[]), public.gui_tin_nhan(uuid, text),
  public.tin_nhan_hoi_thoai(uuid, timestamptz, int), public.danh_dau_da_doc(uuid), public.ds_hoi_thoai() to authenticated;

insert into public.schema_migrations (ten) values ('017_chat');
commit;
