-- 023: CHẠY LUỒNG (docs/04 Q6b) — luồng đã phát hành tự bàn giao giữa các module.
--   Khi một bản ghi VÀO một giai đoạn (tạo mới hoặc chuyển bước) mà phiên bản luồng có đường ra từ giai đoạn đó:
--     • tới nút module  → tạo bản ghi ở giai đoạn bắt đầu của module đích, liên kết hai chiều, báo người được giao
--     • tới nút duyệt   → mở yêu cầu duyệt cho vai trò đã chọn; Đồng ý / Từ chối chạy tiếp theo đúng cổng
--     • tới nút thông báo → gửi thông báo (chuông, realtime) rồi đi tiếp cổng "ra"
--     • tới nút rẽ nhánh → so điều kiện trên trường của bản ghi, đi nhánh khớp đầu tiên, không khớp → "còn lại"
--   Bản ghi gắn với một phiên bản luồng + một nút (bản đầu tiên có đường ra từ giai đoạn của nó) và chạy hết đời theo bản đó.
--   Mỗi (bản ghi nguồn, đường nối) chỉ bàn giao một lần: kéo qua kéo lại không sinh bản ghi trùng.
--   Bàn giao là việc của hệ thống: người kéo không cần quyền tạo ở module đích; bên nhận thấy theo vai của họ,
--   bên giao chỉ thấy tóm tắt (giai đoạn, ngày hẹn) qua liên kết — không bao giờ thấy tiền của bên kia.
begin;

-- ═════════════ 1. Dữ liệu ═════════════
alter table public.ban_ghi add column luong_phien_ban_id uuid references public.luong_phien_ban(id),
                           add column luong_nut text;

create table public.ban_ghi_lien_ket (
  nguon_id uuid not null references public.ban_ghi(id) on delete cascade,
  dich_id uuid not null references public.ban_ghi(id) on delete cascade,
  canh_id text not null,
  luong_phien_ban_id uuid not null references public.luong_phien_ban(id),
  nguon_duoc_xem text not null default 'tom_tat' check (nguon_duoc_xem in ('tom_tat', 'khong')),
  tao_luc timestamptz not null default now(),
  primary key (nguon_id, canh_id)
);
create index ban_ghi_lien_ket_dich_idx on public.ban_ghi_lien_ket (dich_id);

create table public.luong_cho_duyet (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  luong_phien_ban_id uuid not null references public.luong_phien_ban(id),
  nut_id text not null,
  vai_tro text not null,
  trang_thai text not null default 'cho' check (trang_thai in ('cho', 'dong_y', 'tu_choi')),
  nguoi_duyet uuid references public.nhan_vien(id),
  ly_do text,
  tao_luc timestamptz not null default now(),
  duyet_luc timestamptz,
  unique (ban_ghi_id, luong_phien_ban_id, nut_id)
);
create index luong_cho_duyet_cho_idx on public.luong_cho_duyet (cong_ty_id, vai_tro) where trang_thai = 'cho';
create trigger nhat_ky_luong_cho_duyet after insert or update on public.luong_cho_duyet for each row execute function public.ghi_nhat_ky();

create table public.thong_bao (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  nhan_vien_id uuid not null references public.nhan_vien(id),
  noi_dung text not null,
  ban_ghi_id uuid references public.ban_ghi(id) on delete cascade,
  da_doc_luc timestamptz,
  tao_luc timestamptz not null default now()
);
create index thong_bao_nguoi_idx on public.thong_bao (nhan_vien_id, tao_luc desc);

-- ═════════════ 2. Bộ chạy ═════════════
-- Gửi thông báo cho một người (bỏ qua người đã nghỉ / null) và đẩy realtime tới kênh riêng của họ.
create function public.gui_thong_bao(p_hst uuid, p_nv uuid, p_noi_dung text, p_ban_ghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if p_nv is null then return; end if;
  insert into public.thong_bao (he_sinh_thai_id, nhan_vien_id, noi_dung, ban_ghi_id) values (p_hst, p_nv, left(p_noi_dung, 500), p_ban_ghi)
  returning id into v_id;
  begin
    perform realtime.send(jsonb_build_object('id', v_id, 'noi_dung', left(p_noi_dung, 500), 'ban_ghi_id', p_ban_ghi), 'thong_bao', 'nv:' || p_nv, true);
  exception when others then null; -- realtime lỗi không được chặn bàn giao
  end;
end $$;

-- Người đang làm ở công ty với một vai trò (để giao việc / gửi thông báo / duyệt).
create function public.nguoi_theo_vai(p_cong_ty uuid, p_vai_tro text) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select distinct tv.nhan_vien_id from public.thanh_vien tv join public.nhan_vien nv on nv.id = tv.nhan_vien_id
  where tv.cong_ty_id = p_cong_ty and tv.vai_tro = p_vai_tro and nv.trang_thai <> 'nghi_viec'
    and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
$$;

create function public.nhan_ban_ghi(b public.ban_ghi) returns text
language sql stable security definer set search_path = '' as $$
  select '[' || m.ten || ' #' || b.so || '] ' || b.tieu_de from public.module m where m.id = b.module_id
$$;

-- Đi theo mọi đường ra từ (nút, cổng) của phiên bản luồng.
create function public.luong_di_tiep(p_bg uuid, p_pb uuid, p_nut text, p_cong text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_dt jsonb; v_canh jsonb;
begin
  select do_thi into v_dt from public.luong_phien_ban where id = p_pb;
  for v_canh in select c from jsonb_array_elements(coalesce(v_dt -> 'canh', '[]')) c
                where c ->> 'tu' = p_nut and c ->> 'tu_cong' = p_cong loop
    perform public.luong_den(p_bg, p_pb, v_canh);
  end loop;
end $$;

-- Xử lý một đường nối: đích là module / duyệt / thông báo / rẽ nhánh.
create function public.luong_den(p_bg uuid, p_pb uuid, p_canh jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare
  b public.ban_ghi; v_dt jsonb; n jsonb; ch jsonb := coalesce(p_canh -> 'cau_hinh', '{}'); nch jsonb;
  v_sau int := coalesce(nullif(current_setting('app.luong_sau', true), ''), '0')::int;
  v_ct uuid; m public.module; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao text; v_vai text;
  v_nhanh jsonb; v_cong text; v_gt text; v_khop boolean; v_nd text;
begin
  if v_sau >= 50 then raise exception 'Quy trình lặp quá nhiều bước trong một lần chuyển — kiểm tra lại các đường nối vòng'; end if;
  perform set_config('app.luong_sau', (v_sau + 1)::text, true);
  select * into b from public.ban_ghi where id = p_bg;
  select do_thi into v_dt from public.luong_phien_ban where id = p_pb;
  select x into n from jsonb_array_elements(v_dt -> 'nut') x where x ->> 'id' = p_canh ->> 'den';
  if n is null then return; end if;
  nch := coalesce(n -> 'cau_hinh', '{}');

  if n ->> 'loai' = 'module' then
    if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = b.id and canh_id = p_canh ->> 'id') then return; end if;
    v_ct := case when ch ->> 'cong_ty_dich' ~ '^[0-9a-f-]{36}$' then (ch ->> 'cong_ty_dich')::uuid else b.cong_ty_id end;
    -- shortcut: "người bàn giao chọn lúc chuyển" chưa có màn chọn → tạm giao cùng công ty; làm khi có nhu cầu bàn giao liên công ty
    if not exists (select 1 from public.cong_ty where id = v_ct and he_sinh_thai_id = b.he_sinh_thai_id) then
      raise exception 'Quy trình bàn giao sang công ty không thuộc hệ sinh thái';
    end if;
    select * into m from public.module where id = (n ->> 'module_id')::uuid and he_sinh_thai_id = b.he_sinh_thai_id and dang_hoat_dong;
    if not found then raise exception 'Quy trình trỏ tới module đã ngừng — sửa và phát hành lại quy trình'; end if;
    if not exists (select 1 from public.cong_ty_module where cong_ty_id = v_ct and module_id = m.id) then
      raise exception 'Quy trình bàn giao sang "%" nhưng công ty % chưa dùng module này', m.ten, (select ten from public.cong_ty where id = v_ct);
    end if;
    select id into v_buoc from public.module_buoc where module_id = m.id and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
    -- người nhận
    v_giao := coalesce(ch ->> 'giao_cho', 'nguoi_phu_trach_nguon');
    if v_giao like 'vai_tro:%' then
      v_vai := substr(v_giao, 9);
      select x into v_pt from public.nguoi_theo_vai(v_ct, v_vai) x
      order by (select count(*) from public.ban_ghi o where o.phu_trach_id = x and o.module_id = m.id and o.cong_ty_id = v_ct and o.ket_thuc_luc is null), x
      limit 1; -- ít việc đang mở nhất
    else
      v_pt := b.phu_trach_id;
    end if;
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if not found then v_pt := null; end if; -- người nhận không làm ở công ty đích → để "chưa giao"
    perform pg_advisory_xact_lock(hashtext(v_ct::text || m.id::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, luong_phien_ban_id, luong_nut)
    values (b.he_sinh_thai_id, v_ct, m.id, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = m.id), 0) + 1,
            b.tieu_de, b.mo_ta, v_pt, tv.phong_ban_id, tv.khu_vuc_id, b.han_chot, b.uu_tien, coalesce(public.toi(), b.nguoi_tao), p_pb, n ->> 'id')
    returning id into v_id;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
    values (b.id, v_id, p_canh ->> 'id', p_pb, coalesce(nullif(ch ->> 'nguon_duoc_xem', ''), 'tom_tat'));
    perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
      'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.nhan_ban_ghi(b), v_id);

  elsif n ->> 'loai' = 'duyet' then
    insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_pb, n ->> 'id', nch ->> 'vai_tro')
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) do nothing
    returning id into v_id;
    if v_id is not null then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Cần bạn duyệt: ' || public.nhan_ban_ghi(b), b.id)
      from public.nguoi_theo_vai(b.cong_ty_id, nch ->> 'vai_tro') x;
    end if;

  elsif n ->> 'loai' = 'thong_bao' then
    v_nd := coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — ' || public.nhan_ban_ghi(b);
    if nch ->> 'gui_cho' like 'vai_tro:%' then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x, v_nd, b.id) from public.nguoi_theo_vai(b.cong_ty_id, substr(nch ->> 'gui_cho', 9)) x;
    else
      perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id, v_nd, b.id);
    end if;
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');

  elsif n ->> 'loai' = 're_nhanh' then
    v_cong := 'con_lai';
    for v_nhanh in select x from jsonb_array_elements(coalesce(nch -> 'nhanh', '[]')) x loop
      v_gt := case v_nhanh ->> 'truong'
        when 'tieu_de' then b.tieu_de when 'mo_ta' then b.mo_ta when 'uu_tien' then b.uu_tien
        when 'so' then b.so::text when 'han_chot' then b.han_chot::text
        when 'gia_tri' then (select gia_tri::text from public.ban_ghi_nhay_cam where ban_ghi_id = b.id)
        when 'phong_ban' then (select ten from public.phong_ban where id = b.phong_ban_id)
        when 'khu_vuc' then (select ten from public.khu_vuc where id = b.khu_vuc_id) end;
      v_khop := case v_nhanh ->> 'phep'
        when '=' then lower(coalesce(v_gt, '')) = lower(coalesce(v_nhanh ->> 'gia_tri', ''))
        when '!=' then lower(coalesce(v_gt, '')) <> lower(coalesce(v_nhanh ->> 'gia_tri', ''))
        when 'chua' then position(lower(coalesce(v_nhanh ->> 'gia_tri', '')) in lower(coalesce(v_gt, ''))) > 0
        when '>' then v_gt ~ '^-?[0-9.]+$' and (v_nhanh ->> 'gia_tri') ~ '^-?[0-9.]+$' and v_gt::numeric > (v_nhanh ->> 'gia_tri')::numeric
        when '<' then v_gt ~ '^-?[0-9.]+$' and (v_nhanh ->> 'gia_tri') ~ '^-?[0-9.]+$' and v_gt::numeric < (v_nhanh ->> 'gia_tri')::numeric
        else false end;
      if v_khop then v_cong := v_nhanh ->> 'id'; exit; end if;
    end loop;
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', v_cong);
  end if;
end $$;

-- Trigger: bản ghi vào giai đoạn mới → tìm phiên bản luồng (đã gắn, hoặc bản phát hành mới nhất có đường ra từ giai đoạn này).
create function public.luong_khi_vao_buoc() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_pb uuid := new.luong_phien_ban_id; v_nut text := new.luong_nut;
begin
  if v_pb is null then
    select pb.id, n ->> 'id' into v_pb, v_nut
    from public.luong l
    join lateral (select * from public.luong_phien_ban p where p.luong_id = l.id order by p.so desc limit 1) pb on true
    cross join lateral jsonb_array_elements(pb.do_thi -> 'nut') n
    where l.he_sinh_thai_id = new.he_sinh_thai_id and l.dang_hoat_dong
      and n ->> 'loai' = 'module' and n ->> 'module_id' = new.module_id::text
      and exists (select 1 from jsonb_array_elements(pb.do_thi -> 'canh') c where c ->> 'tu' = n ->> 'id' and c ->> 'tu_cong' = new.buoc_id::text)
    order by l.tao_luc, n ->> 'id'
    limit 1;
    if v_pb is null then return null; end if;
    update public.ban_ghi set luong_phien_ban_id = v_pb, luong_nut = v_nut where id = new.id;
  end if;
  perform public.luong_di_tiep(new.id, v_pb, v_nut, new.buoc_id::text);
  return null;
end $$;
create trigger luong_khi_vao_buoc after insert or update of buoc_id on public.ban_ghi
  for each row when (new.buoc_id is not null) execute function public.luong_khi_vao_buoc();

-- ═════════════ 3. Duyệt ═════════════
create function public.co_the_duyet(p_cong_ty uuid, p_vai_tro text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      or public.toi() in (select public.nguoi_theo_vai(p_cong_ty, p_vai_tro))
$$;

create function public.duyet_luong(p_id uuid, p_dong_y boolean, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.luong_cho_duyet; b public.ban_ghi;
begin
  select * into r from public.luong_cho_duyet where id = p_id for update;
  if not found or not public.co_the_duyet(r.cong_ty_id, r.vai_tro) then
    raise exception 'Không có quyền duyệt yêu cầu này' using errcode = '42501';
  end if;
  if r.trang_thai <> 'cho' then raise exception 'Yêu cầu này đã được xử lý'; end if;
  if not p_dong_y and length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do từ chối'; end if;
  update public.luong_cho_duyet set trang_thai = case when p_dong_y then 'dong_y' else 'tu_choi' end,
    nguoi_duyet = public.toi(), ly_do = nullif(trim(coalesce(p_ly_do, '')), ''), duyet_luc = now()
  where id = p_id;
  select * into b from public.ban_ghi where id = r.ban_ghi_id;
  perform public.gui_thong_bao(b.he_sinh_thai_id, b.phu_trach_id,
    case when p_dong_y then 'Đã duyệt: ' else 'Bị từ chối (' || trim(p_ly_do) || '): ' end || public.nhan_ban_ghi(b), b.id);
  perform public.luong_di_tiep(r.ban_ghi_id, r.luong_phien_ban_id, r.nut_id, case when p_dong_y then 'dong_y' else 'tu_choi' end);
end $$;

-- Yêu cầu đang chờ mà tôi duyệt được (tóm tắt, không có tiền).
create function public.ds_cho_duyet() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'tao_luc', r.tao_luc, 'ban_ghi_id', b.id, 'so', b.so, 'tieu_de', b.tieu_de,
           'module', m.ten, 'module_ma', m.ma, 'cong_ty', c.ten, 'cong_ty_id', c.id, 'buoc', mb.ten,
           'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
           'vai_tro', (select ten from public.vai_tro v where v.he_sinh_thai_id = r.he_sinh_thai_id and v.ma = r.vai_tro))
         order by r.tao_luc), '[]')
  from public.luong_cho_duyet r
  join public.ban_ghi b on b.id = r.ban_ghi_id join public.module m on m.id = b.module_id
  join public.cong_ty c on c.id = r.cong_ty_id join public.module_buoc mb on mb.id = b.buoc_id
  where r.trang_thai = 'cho' and public.co_the_duyet(r.cong_ty_id, r.vai_tro)
$$;

-- ═════════════ 4. Thông báo của tôi ═════════════
create function public.danh_dau_thong_bao(p_id uuid default null) returns void
language sql security definer set search_path = '' as $$
  update public.thong_bao set da_doc_luc = now()
  where nhan_vien_id = public.toi() and da_doc_luc is null and (p_id is null or id = p_id)
$$;

-- ═════════════ 5. Chi tiết bản ghi: thêm liên kết luồng, ẩn lần gắn luồng khỏi dòng thời gian ═════════════
create or replace function public.chi_tiet_ban_ghi(p_id uuid) returns jsonb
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
    -- luồng: bên đích của tôi (tóm tắt nếu được phép) và bên nguồn đã giao cho tôi; không có tiền
    'lien_ket', (select coalesce(jsonb_agg(x order by x ->> 'tao_luc'), '[]') from (
        select jsonb_build_object('chieu', 'di', 'tao_luc', lk.tao_luc, 'id', d.id, 'so', d.so, 'tieu_de', d.tieu_de,
                 'module', md.ten, 'module_ma', md.ma, 'cong_ty', cd.ten, 'buoc', bd.ten, 'buoc_loai', bd.loai, 'han_chot', d.han_chot,
                 'phu_trach', (select ho_ten from public.nhan_vien where id = d.phu_trach_id),
                 'mo_duoc', public.co_quyen_ban_ghi(d.id, 'xem')) x
        from public.ban_ghi_lien_ket lk join public.ban_ghi d on d.id = lk.dich_id join public.module md on md.id = d.module_id
        join public.cong_ty cd on cd.id = d.cong_ty_id join public.module_buoc bd on bd.id = d.buoc_id
        where lk.nguon_id = p_id and (lk.nguon_duoc_xem = 'tom_tat' or public.co_quyen_ban_ghi(d.id, 'xem'))
        union all
        select jsonb_build_object('chieu', 've', 'tao_luc', lk.tao_luc, 'id', s.id, 'so', s.so, 'tieu_de', s.tieu_de,
                 'module', ms.ten, 'module_ma', ms.ma, 'cong_ty', cs.ten, 'buoc', bs.ten, 'buoc_loai', bs.loai,
                 'mo_duoc', public.co_quyen_ban_ghi(s.id, 'xem'))
        from public.ban_ghi_lien_ket lk join public.ban_ghi s on s.id = lk.nguon_id join public.module ms on ms.id = s.module_id
        join public.cong_ty cs on cs.id = s.cong_ty_id join public.module_buoc bs on bs.id = s.buoc_id
        where lk.dich_id = p_id) t(x)),
    'cho_duyet', (select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'trang_thai', r.trang_thai, 'ly_do', r.ly_do, 'tao_luc', r.tao_luc,
                    'duyet_luc', r.duyet_luc, 'nguoi_duyet', (select ho_ten from public.nhan_vien where id = r.nguoi_duyet),
                    'vai_tro', (select ten from public.vai_tro v where v.he_sinh_thai_id = r.he_sinh_thai_id and v.ma = r.vai_tro),
                    'duyet_duoc', r.trang_thai = 'cho' and public.co_the_duyet(r.cong_ty_id, r.vai_tro)) order by r.tao_luc), '[]')
                  from public.luong_cho_duyet r where r.ban_ghi_id = p_id),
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
                  where c not in ('cap_nhat_luc', 'buoc_id', 'ket_thuc_luc', 'luong_phien_ban_id', 'luong_nut')
                    and (k.sau -> c) is distinct from (k.truoc -> c)) end)
        from public.nhat_ky k left join public.nhan_vien nv on nv.auth_user_id = k.nguoi
        where k.ban_ghi_id = p_id::text and k.bang in ('ban_ghi', 'ban_ghi_nhay_cam', 'ban_ghi_nguoi') and k.hanh_dong <> 'XEM'
          -- lần hệ thống gắn bản ghi vào luồng không phải thao tác của người dùng
          and not (k.bang = 'ban_ghi' and k.hanh_dong = 'UPDATE'
                   and (k.sau - 'luong_phien_ban_id' - 'luong_nut') = (k.truoc - 'luong_phien_ban_id' - 'luong_nut'))
      ) t(x)));
end $$;

-- ═════════════ 6. RLS, quyền gọi ═════════════
alter table public.ban_ghi_lien_ket enable row level security;
alter table public.luong_cho_duyet enable row level security;
alter table public.thong_bao enable row level security;
create policy doc on public.ban_ghi_lien_ket for select to authenticated
  using (public.co_quyen_ban_ghi(nguon_id, 'xem') or public.co_quyen_ban_ghi(dich_id, 'xem'));
create policy doc on public.luong_cho_duyet for select to authenticated
  using (public.co_the_duyet(cong_ty_id, vai_tro) or public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
create policy doc on public.thong_bao for select to authenticated using (nhan_vien_id = (select public.toi()));
revoke all on public.ban_ghi_lien_ket, public.luong_cho_duyet, public.thong_bao from anon, authenticated;
grant select on public.ban_ghi_lien_ket, public.luong_cho_duyet, public.thong_bao to authenticated;

revoke execute on function public.gui_thong_bao(uuid, uuid, text, uuid), public.nguoi_theo_vai(uuid, text), public.nhan_ban_ghi(public.ban_ghi),
  public.luong_di_tiep(uuid, uuid, text, text), public.luong_den(uuid, uuid, jsonb), public.luong_khi_vao_buoc()
  from public, anon, authenticated;
revoke execute on function public.co_the_duyet(uuid, text), public.duyet_luong(uuid, boolean, text), public.ds_cho_duyet(),
  public.danh_dau_thong_bao(uuid) from public, anon;
grant execute on function public.co_the_duyet(uuid, text), public.duyet_luong(uuid, boolean, text), public.ds_cho_duyet(),
  public.danh_dau_thong_bao(uuid) to authenticated;

commit;
