-- 030: KẾT NỐI KÊNH (Facebook trước, Zalo sau), HÀNG ĐỢI TIN VÀO, HỘI THOẠI KHÁCH (docs/11)
--   ket_noi_kenh      một Page / OA nối vào một công ty, thẻ mới rơi vào module (mặc định Marketing). Trạng thái token do thợ kiểm hằng ngày.
--   ket_noi_bi_mat    token ĐÃ MÃ HOÁ (backend mã hoá bằng khoá trong env): không policy, không grant — chỉ service_role đọc.
--   ket_noi_tam       danh sách Trang vừa lấy qua "Kết nối bằng Facebook", chờ người dùng chọn (15 phút, token đã mã hoá).
--   tin_vao           hàng đợi vào: webhook ghi thô (khoá theo id sự kiện, không trùng) rồi trả 200; thợ nhặt, xử lý, thử lại ≤ 3 lần.
--   kh_hoi_thoai      một khách × một kết nối. kh_tin_nhan: tin hai chiều, mỗi tin nhớ thẻ lúc nhận (ban_ghi_id).
--   Quyền: ket_noi_kenh.quan_ly (mặc định Quản lý công ty) hoặc quản trị HST quản lý kết nối. Xem tin = xem được thẻ của tin đó.
--   Một Trang chỉ thuộc một công ty: công ty khác phải gỡ trước (anh chọn mặc định F3, 18/11/2026).
--   Phần nền tảng (đọc JSON Facebook / Zalo, gọi Graph) nằm ở backend; DB chỉ nhận dạng chung qua ghi_tin_khach().
begin;

insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu) values
  ('ket_noi_kenh.quan_ly', 'Marketing', 'Quản lý kết nối kênh', 'Kết nối / gỡ Trang Facebook, Zalo OA vào module Marketing của công ty', 80);
insert into public.vai_tro_quyen_mau (vai_tro, quyen) values ('quan_tri', 'ket_noi_kenh.quan_ly');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen)
  select v.he_sinh_thai_id, v.ma, 'ket_noi_kenh.quan_ly' from public.vai_tro v where v.ma = 'quan_tri'
  on conflict do nothing;

create function public.quan_ly_ket_noi(p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$ select public.co_quyen(p_cong_ty, 'ket_noi_kenh.quan_ly') $$;

create table public.ket_noi_kenh (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  kenh text not null check (kenh in ('facebook', 'zalo')),
  tai_khoan text not null check (tai_khoan ~ '^[0-9A-Za-z_]{1,64}$'),   -- id Page / OA
  ten text not null check (length(trim(ten)) between 1 and 200),
  module_id uuid not null,                                            -- thẻ mới từ kênh này rơi vào module nào
  dang_bat boolean not null default true,
  trang_thai text not null default 'tot' check (trang_thai in ('tot', 'can_ket_noi_lai', 'da_go')),
  loi_token text check (length(loi_token) <= 500),
  quyen text[] not null default '{}',                                 -- quyền thật token đang có (debug_token)
  het_han timestamptz,                                                -- null = không hết hạn
  kiem_luc timestamptz,
  tao_boi uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now(),
  unique (kenh, tai_khoan),                                           -- một Page chỉ nối vào một công ty
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id)
);
create table public.ket_noi_bi_mat (
  ket_noi_id uuid primary key references public.ket_noi_kenh(id) on delete cascade,
  token text not null check (token ~ '^v1:' and length(token) <= 4000),  -- chỉ nhận chuỗi đã mã hoá
  cap_nhat_luc timestamptz not null default now()
);
create table public.ket_noi_tam (
  id uuid primary key default gen_random_uuid(),
  cong_ty_id uuid not null references public.cong_ty(id),
  nguoi uuid not null,                                                -- auth.uid() người bấm kết nối
  kenh text not null check (kenh in ('facebook', 'zalo')),
  trang jsonb not null check (jsonb_typeof(trang) = 'array'),         -- [{ id, ten, tasks, token(mã hoá) }]
  het_han timestamptz not null default now() + interval '15 minutes'
);

create table public.tin_vao (
  id bigint generated always as identity primary key,
  kenh text not null check (kenh in ('facebook', 'zalo')),
  tai_khoan text not null,
  ma_su_kien text not null check (length(ma_su_kien) between 1 and 200),
  du_lieu jsonb not null check (octet_length(du_lieu::text) <= 65536),
  trang_thai text not null default 'cho' check (trang_thai in ('cho', 'dang_chay', 'xong', 'loi')),
  so_lan_thu int not null default 0,
  loi text,
  chay_luc timestamptz not null default now(),
  tao_luc timestamptz not null default now(),
  unique (kenh, ma_su_kien)
);
create index tin_vao_cho_idx on public.tin_vao (chay_luc) where trang_thai in ('cho', 'dang_chay');

create table public.kh_hoi_thoai (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null,
  ket_noi_id uuid not null references public.ket_noi_kenh(id),
  doi_tac_id uuid not null,
  ban_ghi_id uuid references public.ban_ghi(id) on delete set null,  -- thẻ đang mở của khách
  tin_cuoi_khach timestamptz,                                         -- khung trả lời của nền tảng tính từ đây
  tin_cuoi_luc timestamptz,
  tao_luc timestamptz not null default now(),
  unique (ket_noi_id, doi_tac_id),
  foreign key (doi_tac_id, cong_ty_id) references public.doi_tac(id, cong_ty_id)
);
create index kh_hoi_thoai_ban_ghi_idx on public.kh_hoi_thoai (ban_ghi_id);

create table public.kh_tin_nhan (
  id uuid primary key default gen_random_uuid(),
  hoi_thoai_id uuid not null references public.kh_hoi_thoai(id) on delete cascade,
  ban_ghi_id uuid references public.ban_ghi(id) on delete set null,   -- thẻ lúc nhận tin: quyết định ai xem được
  chieu text not null check (chieu in ('vao', 'ra')),
  ma_tin text not null check (length(ma_tin) between 1 and 200),
  noi_dung text check (length(noi_dung) <= 5000),
  tep jsonb not null default '[]' check (jsonb_typeof(tep) = 'array'),
  nguoi_gui uuid references public.nhan_vien(id),                     -- chiều ra từ QLCV2; null = gửi từ app của nền tảng
  luc timestamptz not null,
  tao_luc timestamptz not null default now(),
  unique (hoi_thoai_id, ma_tin)
);
create index kh_tin_nhan_ban_ghi_idx on public.kh_tin_nhan (ban_ghi_id, luc);

create trigger nhat_ky_ket_noi_kenh after insert or update or delete on public.ket_noi_kenh for each row execute function public.ghi_nhat_ky();

-- ═════════════ Quản lý kết nối (ket_noi_kenh.quan_ly / quản trị HST) ═════════════
-- p_id null = tạo (bắt buộc có token). Trang đã nối với CÔNG TY NÀY (kể cả đã gỡ) → nối lại dòng cũ; với công ty khác → chặn.
-- p_token null khi sửa = giữ token cũ. p_token là chuỗi đã mã hoá. Token không bao giờ đọc ra được qua hàm này.
-- CHỈ service_role (backend) gọi: backend đã kiểm token đúng của Trang (Graph) trước khi ghi — người dùng gọi thẳng PostgREST
-- sẽ bỏ qua bước đó và nhận vơ ID Trang của người khác. p_nguoi = auth user id đã xác thực của người bấm; quyền kiểm theo người đó.
create function public.luu_ket_noi_kenh(p_nguoi uuid, p_cong_ty uuid, p_id uuid, p_kenh text, p_tai_khoan text, p_ten text, p_module uuid,
                                        p_dang_bat boolean, p_token text, p_quyen text[] default '{}', p_het_han timestamptz default null)
returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.cong_ty; v_id uuid := p_id; v_cu public.ket_noi_kenh;
begin
  -- chạy kiểm quyền / tao_boi như chính người bấm (chỉ trong giao dịch này): dùng lại nguyên co_quyen(), không viết bản thứ hai
  perform set_config('request.jwt.claim.sub', coalesce(p_nguoi::text, ''), true),
          set_config('request.jwt.claims', jsonb_build_object('sub', p_nguoi, 'role', 'authenticated')::text, true);
  select * into c from public.cong_ty where id = p_cong_ty;
  if not found then raise exception 'Không có công ty này'; end if;
  if p_nguoi is null or not public.quan_ly_ket_noi(p_cong_ty) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  if not exists (select 1 from public.cong_ty_module where cong_ty_id = p_cong_ty and module_id = p_module) then
    raise exception 'Công ty này chưa dùng module đã chọn';
  end if;
  if v_id is null then
    if p_token is null then raise exception 'Cần token để kết nối'; end if;
    select * into v_cu from public.ket_noi_kenh where kenh = p_kenh and tai_khoan = trim(p_tai_khoan);
    if found and v_cu.cong_ty_id <> p_cong_ty then
      -- shortcut: Trang đã gỡ ở công ty khác vẫn chặn (lịch sử khách / hội thoại thuộc công ty cũ); chuyển Trang làm tay khi có ca thật
      raise exception '%', case when v_cu.trang_thai = 'da_go'
        then 'Trang này từng nối với một công ty khác — cần quản trị hệ thống chuyển (giữ lịch sử khách của công ty cũ)'
        else 'Trang này đang nối với một công ty khác — bên đó phải gỡ kết nối trước' end using errcode = '42501';
    end if;
    v_id := v_cu.id;
  end if;
  if v_id is null then
    insert into public.ket_noi_kenh (he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, dang_bat, tao_boi)
    values (c.he_sinh_thai_id, p_cong_ty, p_kenh, trim(p_tai_khoan), p_ten, p_module, coalesce(p_dang_bat, true), public.toi())
    returning id into v_id;
  else
    update public.ket_noi_kenh set ten = p_ten, module_id = p_module, cap_nhat_luc = now(),
      dang_bat = case when p_id is null then true else coalesce(p_dang_bat, dang_bat) end   -- nối lại thì bật
    where id = v_id and cong_ty_id = p_cong_ty;
    if not found then raise exception 'Không có kết nối này'; end if;
  end if;
  if p_token is not null then
    insert into public.ket_noi_bi_mat (ket_noi_id, token) values (v_id, p_token)
    on conflict (ket_noi_id) do update set token = excluded.token, cap_nhat_luc = now();
    update public.ket_noi_kenh set trang_thai = 'tot', loi_token = null, quyen = coalesce(p_quyen, '{}'), het_han = p_het_han, kiem_luc = now()
    where id = v_id;
  elsif (select trang_thai from public.ket_noi_kenh where id = v_id) = 'da_go' then
    raise exception 'Kết nối đã gỡ — kết nối lại để có token mới';
  end if;
  return v_id;
end $$;

-- Gỡ: xoá token, tắt nhận tin. Lịch sử khách / hội thoại giữ nguyên. (Backend huỷ đăng ký webhook của Trang trước khi gọi.)
create function public.go_ket_noi_kenh(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_ct uuid;
begin
  select cong_ty_id into v_ct from public.ket_noi_kenh where id = p_id;
  if v_ct is null or not public.quan_ly_ket_noi(v_ct) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  delete from public.ket_noi_bi_mat where ket_noi_id = p_id;
  update public.ket_noi_kenh set dang_bat = false, trang_thai = 'da_go', cap_nhat_luc = now() where id = p_id;
end $$;

-- ═════════════ "Kết nối bằng Facebook": danh sách Trang chờ chọn ═════════════
-- Backend ghi (callback OAuth không có phiên người dùng → service_role); người bấm đọc lại danh sách KHÔNG có token.
create function public.ket_noi_tam_ghi(p_cong_ty uuid, p_nguoi uuid, p_kenh text, p_trang jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  delete from public.ket_noi_tam where het_han < now();
  insert into public.ket_noi_tam (cong_ty_id, nguoi, kenh, trang) values (p_cong_ty, p_nguoi, p_kenh, p_trang) returning id into v_id;
  return v_id;
end $$;
create function public.ket_noi_tam_doc(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t public.ket_noi_tam;
begin
  select * into t from public.ket_noi_tam where id = p_id and nguoi = auth.uid() and het_han > now();
  if not found then raise exception 'Phiên kết nối đã hết hạn — bấm "Kết nối bằng Facebook" lại'; end if;
  if not public.quan_ly_ket_noi(t.cong_ty_id) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  return jsonb_build_object('cong_ty_id', t.cong_ty_id, 'kenh', t.kenh, 'trang', (
    select coalesce(jsonb_agg(jsonb_build_object('id', x ->> 'id', 'ten', x ->> 'ten', 'tasks', x -> 'tasks',
             'da_noi', case when k.id is null or k.trang_thai = 'da_go' and k.cong_ty_id = t.cong_ty_id then null
                            when k.cong_ty_id = t.cong_ty_id then 'cong_ty_nay' else 'cong_ty_khac' end)), '[]')
    from jsonb_array_elements(t.trang) x left join public.ket_noi_kenh k on k.kenh = t.kenh and k.tai_khoan = x ->> 'id'));
end $$;
-- Chỉ service_role: đọc đủ (có token mã hoá) để backend lưu kết nối; xoá sau khi dùng.
create function public.ket_noi_tam_lay(p_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select to_jsonb(t) from public.ket_noi_tam t where t.id = p_id and t.het_han > now()
$$;
create function public.ket_noi_tam_xoa(p_id uuid) returns void
language sql security definer set search_path = '' as $$ delete from public.ket_noi_tam where id = p_id $$;

-- ═════════════ Kiểm token hằng ngày (thợ, chỉ service_role) ═════════════
create function public.ket_noi_can_kiem(p_toi_da int default 50) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'kenh', k.kenh, 'tai_khoan', k.tai_khoan, 'token', b.token)), '[]')
  from (select * from public.ket_noi_kenh where dang_bat and trang_thai <> 'da_go'
          and (kiem_luc is null or kiem_luc < now() - interval '20 hours') order by kiem_luc nulls first limit least(coalesce(p_toi_da, 50), 200)) k
  join public.ket_noi_bi_mat b on b.ket_noi_id = k.id
$$;
-- Token vừa hỏng → báo người đã kết nối (một lần, lúc chuyển trạng thái).
create function public.ket_noi_ghi_kiem(p_id uuid, p_hop_le boolean, p_loi text, p_quyen text[], p_het_han timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh;
begin
  select * into k from public.ket_noi_kenh where id = p_id for update;
  if not found or k.trang_thai = 'da_go' then return; end if;
  update public.ket_noi_kenh set kiem_luc = now(),
    trang_thai = case when p_hop_le then 'tot' else 'can_ket_noi_lai' end,
    loi_token = case when p_hop_le then null else left(p_loi, 500) end,
    quyen = case when p_hop_le then coalesce(p_quyen, quyen) else quyen end,
    het_han = case when p_hop_le then p_het_han else het_han end
  where id = p_id;
  if not p_hop_le and k.trang_thai = 'tot' and k.tao_boi is not null then
    perform public.gui_thong_bao(k.he_sinh_thai_id, k.tao_boi,
      'Kết nối ' || initcap(k.kenh) || ' "' || k.ten || '" cần kết nối lại: ' || coalesce(left(p_loi, 200), 'token không còn dùng được'), null);
  end if;
end $$;

-- ═════════════ Hàng đợi vào (chỉ service_role) ═════════════
-- Webhook gọi: trả false nếu Page / OA chưa nối hoặc đang tắt (bỏ, không lưu).
create function public.nhan_tin_vao(p_kenh text, p_tai_khoan text, p_ma_su_kien text, p_du_lieu jsonb) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.ket_noi_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and dang_bat) then return false; end if;
  insert into public.tin_vao (kenh, tai_khoan, ma_su_kien, du_lieu) values (p_kenh, p_tai_khoan, p_ma_su_kien, p_du_lieu)
  on conflict (kenh, ma_su_kien) do nothing;
  return true;
end $$;

-- Thợ nhặt việc đến hạn (khoá dòng, nhiều bản API chạy cùng lúc vẫn mỗi việc một bản). Treo quá 10 phút thì nhặt lại.
create function public.tin_vao_nhat(p_toi_da int default 50) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare ra jsonb := '[]'; j public.tin_vao;
begin
  -- dọn: dữ liệu thô (nội dung tin, id khách) đã xử lý xong giữ 30 ngày để tra lỗi, rồi xoá
  delete from public.tin_vao where id in (select id from public.tin_vao where trang_thai = 'xong' and tao_luc < now() - interval '30 days' limit 1000);
  for j in select * from public.tin_vao where trang_thai in ('cho', 'dang_chay') and chay_luc <= now()
           order by chay_luc limit least(coalesce(p_toi_da, 50), 200) for update skip locked loop
    update public.tin_vao set trang_thai = 'dang_chay', so_lan_thu = so_lan_thu + 1, chay_luc = now() + interval '10 minutes' where id = j.id;
    ra := ra || jsonb_build_object('id', j.id, 'kenh', j.kenh, 'tai_khoan', j.tai_khoan, 'du_lieu', j.du_lieu, 'lan', j.so_lan_thu + 1);
  end loop;
  return ra;
end $$;

-- Báo kết quả: lỗi thì hẹn lại (1, 4 phút…), quá 3 lần ghi lỗi hẳn.
create function public.tin_vao_xong(p_id bigint, p_loi text default null) returns void
language sql security definer set search_path = '' as $$
  update public.tin_vao set
    trang_thai = case when p_loi is null then 'xong' when so_lan_thu >= 3 then 'loi' else 'cho' end,
    loi = left(p_loi, 1000),
    chay_luc = case when p_loi is null or so_lan_thu >= 3 then chay_luc else now() + make_interval(mins => so_lan_thu * so_lan_thu) end
  where id = p_id;
$$;

-- Ghi một tin (vào: từ khách; ra: Page tự trả lời trong app của nền tảng). Tìm / tạo khách, hội thoại; khách nhắn mà chưa có
-- thẻ đang mở thì tạo thẻ mới ở bước bắt đầu của module kết nối. Trả { hoi_thoai_id, ban_ghi_id, the_moi, tin_moi }.
create function public.ghi_tin_khach(p_kenh text, p_tai_khoan text, p_ma_khach text, p_ten_khach text, p_chieu text,
                                     p_ma_tin text, p_noi_dung text, p_tep jsonb, p_luc timestamptz) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare k public.ket_noi_kenh; h public.kh_hoi_thoai; v_dt uuid; v_bg uuid; v_the_moi boolean := false; v_tin uuid;
        v_buoc uuid; v_ten text; v_nv uuid;
begin
  select * into k from public.ket_noi_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and dang_bat;
  if not found then raise exception 'Chưa kết nối % %', p_kenh, p_tai_khoan; end if;
  if p_chieu not in ('vao', 'ra') then raise exception 'Chiều tin không hợp lệ'; end if;

  select doi_tac_id into v_dt from public.doi_tac_kenh where kenh = p_kenh and tai_khoan = p_tai_khoan and ma = p_ma_khach;
  if v_dt is null then
    v_ten := coalesce(nullif(trim(p_ten_khach), ''), 'Khách ' || initcap(p_kenh) || ' …' || right(p_ma_khach, 4));
    insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, ten, nguon) values (k.he_sinh_thai_id, k.cong_ty_id, left(v_ten, 200), p_kenh)
    returning id into v_dt;
    insert into public.doi_tac_kenh (doi_tac_id, kenh, tai_khoan, ma, ten_hien_thi) values (v_dt, p_kenh, p_tai_khoan, p_ma_khach, left(p_ten_khach, 200));
  end if;

  insert into public.kh_hoi_thoai (he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id) values (k.he_sinh_thai_id, k.cong_ty_id, k.id, v_dt)
  on conflict (ket_noi_id, doi_tac_id) do nothing;
  select * into h from public.kh_hoi_thoai where ket_noi_id = k.id and doi_tac_id = v_dt for update;

  v_bg := h.ban_ghi_id;
  -- thẻ cũ đã kết thúc: khách nhắn → mở thẻ mới; Page trả lời → vẫn ghi vào thẻ cũ (để còn người xem được)
  if v_bg is not null and p_chieu = 'vao' and exists (select 1 from public.ban_ghi where id = v_bg and ket_thuc_luc is not null) then v_bg := null; end if;
  if v_bg is null and p_chieu = 'vao' then
    select b.id into v_buoc from public.module m join public.module_buoc b on b.module_id = m.id
    where m.id = k.module_id and m.dang_hoat_dong and b.dang_hoat_dong and b.loai = 'bat_dau' order by b.thu_tu limit 1;
    if v_buoc is null then raise exception 'Module nhận thẻ của kết nối "%" đã ngừng dùng', k.ten; end if;
    perform pg_advisory_xact_lock(hashtext(k.cong_ty_id::text || k.module_id::text));   -- cùng khoá với tao_ban_ghi
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, doi_tac_id)
    values (k.he_sinh_thai_id, k.cong_ty_id, k.module_id, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = k.cong_ty_id and module_id = k.module_id), 0) + 1,
            left((select ten from public.doi_tac where id = v_dt) || ' — ' || coalesce(nullif(trim(p_noi_dung), ''), '(tệp / ảnh)'), 300), v_dt)
    returning id into v_bg;
    update public.kh_hoi_thoai set ban_ghi_id = v_bg where id = h.id;
    v_the_moi := true;
  end if;

  insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, tep, luc)
  values (h.id, v_bg, p_chieu, p_ma_tin, left(p_noi_dung, 5000), coalesce(p_tep, '[]'), coalesce(p_luc, now()))
  on conflict (hoi_thoai_id, ma_tin) do nothing
  returning id into v_tin;
  if v_tin is not null then
    update public.kh_hoi_thoai set tin_cuoi_luc = greatest(tin_cuoi_luc, coalesce(p_luc, now())),
      tin_cuoi_khach = case when p_chieu = 'vao' then greatest(tin_cuoi_khach, coalesce(p_luc, now())) else tin_cuoi_khach end
    where id = h.id;
    if v_bg is not null then
      update public.ban_ghi set cap_nhat_luc = now() where id = v_bg returning phu_trach_id into v_nv;
      if p_chieu = 'vao' and v_nv is not null and not v_the_moi then
        perform public.gui_thong_bao(k.he_sinh_thai_id, v_nv, 'Tin nhắn mới: ' || left(coalesce(p_noi_dung, '(tệp / ảnh)'), 200), v_bg);
      end if;
    end if;
  end if;
  return jsonb_build_object('hoi_thoai_id', h.id, 'ban_ghi_id', v_bg, 'the_moi', v_the_moi, 'tin_moi', v_tin is not null);
end $$;

-- Tin lỗi hẳn (quá 3 lần) của các kết nối một công ty — quản trị HST xem ở trang Cấu hình công ty, và cho chạy lại.
create function public.tin_vao_loi(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.quan_ly_ket_noi(p_cong_ty) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  return (select jsonb_build_object('so', count(*), 'loi_cuoi', (array_agg(v.loi order by v.tao_luc desc))[1], 'luc', max(v.tao_luc))
          from public.tin_vao v join public.ket_noi_kenh k on k.kenh = v.kenh and k.tai_khoan = v.tai_khoan
          where k.cong_ty_id = p_cong_ty and v.trang_thai = 'loi');
end $$;
create function public.tin_vao_chay_lai(p_cong_ty uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  if not public.quan_ly_ket_noi(p_cong_ty) then raise exception 'Cần quyền "Quản lý kết nối kênh"' using errcode = '42501'; end if;
  update public.tin_vao v set trang_thai = 'cho', so_lan_thu = 0, chay_luc = now(), loi = null
  from public.ket_noi_kenh k where k.kenh = v.kenh and k.tai_khoan = v.tai_khoan and k.cong_ty_id = p_cong_ty and v.trang_thai = 'loi';
  get diagnostics n = row_count;
  return n;
end $$;

-- Token (đã mã hoá) cho backend: gửi tin, huỷ đăng ký webhook khi gỡ (chỉ service_role). Gửi tin phải tự kiểm dang_bat.
create function public.lay_token_kenh(p_kenh text, p_tai_khoan text) returns text
language sql stable security definer set search_path = '' as $$
  select b.token from public.ket_noi_kenh k join public.ket_noi_bi_mat b on b.ket_noi_id = k.id
  where k.kenh = p_kenh and k.tai_khoan = p_tai_khoan
$$;

-- Hội thoại của một thẻ: các tin mà người hỏi xem được (theo thẻ của từng tin), cũ → mới, tối đa 500.
create function public.hoi_thoai_cua_the(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(x order by x ->> 'luc'), '[]') from (
    select jsonb_build_object('id', t.id, 'chieu', t.chieu, 'noi_dung', t.noi_dung, 'tep', t.tep, 'luc', t.luc,
             'nguoi_gui', (select ho_ten from public.nhan_vien where id = t.nguoi_gui), 'kenh', k.kenh, 'trang', k.ten) x
    from public.kh_hoi_thoai h join public.kh_tin_nhan t on t.hoi_thoai_id = h.id join public.ket_noi_kenh k on k.id = h.ket_noi_id
    -- tin của chính thẻ (kể cả khi thẻ đã gỡ / đổi khách) + tin của khách hiện tại ở các thẻ khác mình xem được
    where t.ban_ghi_id = p_ban_ghi
       or (h.doi_tac_id = (select doi_tac_id from public.ban_ghi where id = p_ban_ghi) and public.co_quyen_ban_ghi(t.ban_ghi_id, 'xem'))
    order by t.luc desc limit 500) s);
end $$;

-- ═════════════ RLS, quyền gọi ═════════════
alter table public.ket_noi_kenh enable row level security;
alter table public.ket_noi_bi_mat enable row level security;   -- không policy
alter table public.tin_vao enable row level security;          -- không policy
alter table public.kh_hoi_thoai enable row level security;
alter table public.kh_tin_nhan enable row level security;
create policy doc on public.ket_noi_kenh for select to authenticated using (public.quan_ly_ket_noi(cong_ty_id));
create policy doc on public.kh_hoi_thoai for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
create policy doc on public.kh_tin_nhan for select to authenticated using (public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
alter table public.ket_noi_tam enable row level security;      -- không policy
revoke all on public.ket_noi_kenh, public.ket_noi_bi_mat, public.ket_noi_tam, public.tin_vao, public.kh_hoi_thoai, public.kh_tin_nhan
  from anon, authenticated;
grant select on public.ket_noi_kenh, public.kh_hoi_thoai, public.kh_tin_nhan to authenticated;

revoke execute on function public.luu_ket_noi_kenh(uuid, uuid, uuid, text, text, text, uuid, boolean, text, text[], timestamptz),
  public.go_ket_noi_kenh(uuid), public.ket_noi_tam_ghi(uuid, uuid, text, jsonb), public.ket_noi_tam_doc(uuid),
  public.ket_noi_tam_lay(uuid), public.ket_noi_tam_xoa(uuid), public.ket_noi_can_kiem(int),
  public.ket_noi_ghi_kiem(uuid, boolean, text, text[], timestamptz),
  public.nhan_tin_vao(text, text, text, jsonb), public.tin_vao_nhat(int), public.tin_vao_xong(bigint, text),
  public.ghi_tin_khach(text, text, text, text, text, text, text, jsonb, timestamptz), public.lay_token_kenh(text, text),
  public.hoi_thoai_cua_the(uuid), public.tin_vao_loi(uuid), public.tin_vao_chay_lai(uuid) from public, anon, authenticated;
grant execute on function public.quan_ly_ket_noi(uuid),
  public.go_ket_noi_kenh(uuid), public.ket_noi_tam_doc(uuid), public.hoi_thoai_cua_the(uuid),
  public.tin_vao_loi(uuid), public.tin_vao_chay_lai(uuid) to authenticated;
-- ghi token: chỉ backend (đã kiểm token đúng Trang). Người dùng gọi thẳng PostgREST → không có quyền.
grant execute on function public.luu_ket_noi_kenh(uuid, uuid, uuid, text, text, text, uuid, boolean, text, text[], timestamptz),
  public.nhan_tin_vao(text, text, text, jsonb), public.tin_vao_nhat(int), public.tin_vao_xong(bigint, text),
  public.ghi_tin_khach(text, text, text, text, text, text, text, jsonb, timestamptz), public.lay_token_kenh(text, text),
  public.ket_noi_tam_ghi(uuid, uuid, text, jsonb), public.ket_noi_tam_lay(uuid), public.ket_noi_tam_xoa(uuid),
  public.ket_noi_can_kiem(int), public.ket_noi_ghi_kiem(uuid, boolean, text, text[], timestamptz) to service_role;

commit;
