-- 025: LUỒNG ĐỢT 1 — nền chạy nền + nút mới (docs/08).
--   • Nhật ký chạy (luong_nhat_ky): mỗi nút luồng đi qua ghi một dòng — xem được trong chi tiết việc và trong canvas.
--   • Hàng đợi (luong_viec): việc không làm ngay trong lần kéo thẻ — nút Chờ (hẹn giờ) và email. Backend gọi
--     luong_chay_den_han() mỗi ~15 giây bằng khoá service: việc "chờ" chạy tiếp ngay trong DB, việc "email" trả về cho backend gửi
--     rồi báo lại bằng luong_xong_email() (lỗi thì thử lại 3 lần). Zalo / Facebook / AI (đợt sau) dùng cùng hàng đợi này.
--   • Điều kiện (nâng cấp Rẽ nhánh): nhiều điều kiện VÀ / HOẶC mỗi nhánh, thêm trường (giai đoạn, phụ trách, công ty…),
--     phép so (rỗng, không chứa, còn dưới N ngày tới hạn, quá hạn). Nhánh kiểu cũ {truong, phep, gia_tri} vẫn chạy.
--   • Nút Chờ: đợi N phút / giờ / ngày, hoặc tới N ngày trước hạn chót (8:00 giờ VN); mặc định bỏ nếu việc đã kết thúc.
--   • Nút Cập nhật việc: đổi ưu tiên, đặt hạn chót = hôm nay + N ngày, giao lại cho vai trò (người ít việc nhất).
--   • Thông báo: thêm tuỳ chọn gửi kèm email (qua hàng đợi).
begin;

-- ═════════════ 1. Dữ liệu ═════════════
create table public.luong_nhat_ky (
  id bigint generated always as identity primary key,
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  luong_phien_ban_id uuid not null references public.luong_phien_ban(id),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  nut_id text not null,
  loai_nut text not null,
  ket_qua text not null check (ket_qua in ('xong', 'cho', 'loi', 'bo_qua')),
  chi_tiet text,
  luc timestamptz not null default now()
);
create index luong_nhat_ky_ban_ghi_idx on public.luong_nhat_ky (ban_ghi_id, luc desc);
create index luong_nhat_ky_phien_ban_idx on public.luong_nhat_ky (luong_phien_ban_id, luc desc);

create table public.luong_viec (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  luong_phien_ban_id uuid not null references public.luong_phien_ban(id),
  nut_id text not null,
  loai text not null check (loai in ('cho', 'email')),
  du_lieu jsonb not null default '{}',
  chay_luc timestamptz not null default now(),
  trang_thai text not null default 'cho' check (trang_thai in ('cho', 'dang_chay', 'xong', 'loi', 'huy')),
  so_lan_thu int not null default 0,
  loi text,
  tao_luc timestamptz not null default now(),
  xong_luc timestamptz
);
create index luong_viec_den_han_idx on public.luong_viec (chay_luc) where trang_thai in ('cho', 'dang_chay');
-- một bản ghi chỉ có một lượt chờ đang treo ở mỗi nút Chờ (kéo thẻ qua lại không hẹn trùng)
create unique index luong_viec_cho_uq on public.luong_viec (ban_ghi_id, luong_phien_ban_id, nut_id) where loai = 'cho' and trang_thai = 'cho';

-- ═════════════ 2. Hàm phụ ═════════════
create function public.luong_ghi(p_bg uuid, p_pb uuid, p_nut jsonb, p_kq text, p_ct text) returns void
language sql security definer set search_path = '' as $$
  insert into public.luong_nhat_ky (he_sinh_thai_id, luong_phien_ban_id, ban_ghi_id, nut_id, loai_nut, ket_qua, chi_tiet)
  select b.he_sinh_thai_id, p_pb, b.id, p_nut ->> 'id', p_nut ->> 'loai', p_kq, left(p_ct, 500)
  from public.ban_ghi b where b.id = p_bg
$$;

-- Giá trị một trường của bản ghi dưới dạng chữ (để so trong nút Điều kiện).
create function public.luong_truong(b public.ban_ghi, p_truong text) returns text
language sql stable security definer set search_path = '' as $$
  select case p_truong
    when 'tieu_de' then b.tieu_de when 'mo_ta' then b.mo_ta when 'uu_tien' then b.uu_tien
    when 'so' then b.so::text when 'han_chot' then b.han_chot::text
    when 'gia_tri' then (select gia_tri::text from public.ban_ghi_nhay_cam where ban_ghi_id = b.id)
    when 'phong_ban' then (select ten from public.phong_ban where id = b.phong_ban_id)
    when 'khu_vuc' then (select ten from public.khu_vuc where id = b.khu_vuc_id)
    when 'giai_doan' then (select ten from public.module_buoc where id = b.buoc_id)
    when 'phu_trach' then (select ho_ten from public.nhan_vien where id = b.phu_trach_id)
    when 'nguoi_tao' then (select ho_ten from public.nhan_vien where id = b.nguoi_tao)
    when 'cong_ty' then (select ten from public.cong_ty where id = b.cong_ty_id)
  end
$$;

-- So một giá trị. Số so theo số, ngày (YYYY-MM-DD hoặc dd/mm/yyyy) so theo ngày, còn lại so chữ không phân biệt hoa thường.
create function public.luong_khop(p_gt text, p_phep text, p_gia_tri text) returns boolean
language plpgsql stable set search_path = '' as $$
declare a text := lower(trim(coalesce(p_gt, ''))); v text := lower(trim(coalesce(p_gia_tri, ''))); d1 date; d2 date;
begin
  if p_phep = 'trong' then return a = ''; end if;
  if p_phep = 'khong_trong' then return a <> ''; end if;
  if p_phep in ('con_duoi_ngay', 'qua_han') then
    if a !~ '^\d{4}-\d{2}-\d{2}$' then return false; end if;
    if p_phep = 'qua_han' then return a::date < (now() at time zone 'Asia/Ho_Chi_Minh')::date; end if;
    return v ~ '^\d+$' and a::date - (now() at time zone 'Asia/Ho_Chi_Minh')::date <= v::int;
  end if;
  if p_phep in ('>', '<') then
    if a ~ '^-?\d+(\.\d+)?$' and v ~ '^-?\d+(\.\d+)?$' then
      return case p_phep when '>' then a::numeric > v::numeric else a::numeric < v::numeric end;
    end if;
    if a ~ '^\d{4}-\d{2}-\d{2}$' and (v ~ '^\d{4}-\d{2}-\d{2}$' or v ~ '^\d{2}/\d{2}/\d{4}$') then
      d1 := a::date; d2 := case when v ~ '/' then to_date(v, 'DD/MM/YYYY') else v::date end;
      return case p_phep when '>' then d1 > d2 else d1 < d2 end;
    end if;
    return false;
  end if;
  return case p_phep
    when '=' then a = v
    when '!=' then a <> v
    when 'chua' then position(v in a) > 0
    when 'khong_chua' then position(v in a) = 0
    else false end;
end $$;

-- Một nhánh khớp chưa: kiểu mới {ket_hop: va|hoac, dieu_kien: [...]}, kiểu cũ {truong, phep, gia_tri}.
create function public.luong_nhanh_khop(b public.ban_ghi, p_nhanh jsonb) returns boolean
language sql stable security definer set search_path = '' as $$
  select case
    when jsonb_typeof(p_nhanh -> 'dieu_kien') = 'array' and jsonb_array_length(p_nhanh -> 'dieu_kien') > 0 then
      case when p_nhanh ->> 'ket_hop' = 'hoac'
        then bool_or(public.luong_khop(public.luong_truong(b, d ->> 'truong'), d ->> 'phep', d ->> 'gia_tri'))
        else bool_and(public.luong_khop(public.luong_truong(b, d ->> 'truong'), d ->> 'phep', d ->> 'gia_tri')) end
    else public.luong_khop(public.luong_truong(b, p_nhanh ->> 'truong'), p_nhanh ->> 'phep', p_nhanh ->> 'gia_tri')
  end
  from (select 1) _ left join lateral jsonb_array_elements(case when jsonb_typeof(p_nhanh -> 'dieu_kien') = 'array'
                                                          then p_nhanh -> 'dieu_kien' else '[]' end) d on true
$$;

-- Người có vai trò ở công ty, ít việc đang mở nhất trong module (giao việc đều tay).
create function public.luong_nguoi_it_viec(p_cong_ty uuid, p_vai_tro text, p_module uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select x from public.nguoi_theo_vai(p_cong_ty, p_vai_tro) x
  order by (select count(*) from public.ban_ghi o where o.phu_trach_id = x and o.module_id = p_module
              and o.cong_ty_id = p_cong_ty and o.ket_thuc_luc is null), x
  limit 1
$$;

-- ═════════════ 3. Bộ chạy (thay bản 023: thêm nút Chờ, Cập nhật việc, điều kiện mới, email, nhật ký) ═════════════
create or replace function public.luong_den(p_bg uuid, p_pb uuid, p_canh jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare
  b public.ban_ghi; v_dt jsonb; n jsonb; ch jsonb := coalesce(p_canh -> 'cau_hinh', '{}'); nch jsonb;
  v_sau int := coalesce(nullif(current_setting('app.luong_sau', true), ''), '0')::int;
  v_ct uuid; m public.module; v_buoc uuid; v_pt uuid; tv public.thanh_vien; v_id uuid; v_giao text;
  v_nhanh jsonb; v_cong text; v_nd text; v_ds uuid[]; v_luc timestamptz; v_so int; v_doi text[] := '{}';
  v_uu text; v_han date;
begin
  if v_sau >= 50 then raise exception 'Quy trình lặp quá nhiều bước trong một lần chuyển — kiểm tra lại các đường nối vòng'; end if;
  perform set_config('app.luong_sau', (v_sau + 1)::text, true);
  select * into b from public.ban_ghi where id = p_bg;
  select do_thi into v_dt from public.luong_phien_ban where id = p_pb;
  select x into n from jsonb_array_elements(v_dt -> 'nut') x where x ->> 'id' = p_canh ->> 'den';
  if n is null then return; end if;
  nch := coalesce(n -> 'cau_hinh', '{}');

  if n ->> 'loai' = 'module' then
    if exists (select 1 from public.ban_ghi_lien_ket where nguon_id = b.id and canh_id = p_canh ->> 'id') then
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã bàn giao ở lần trước — không tạo trùng');
      return;
    end if;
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
    v_giao := coalesce(ch ->> 'giao_cho', 'nguoi_phu_trach_nguon');
    v_pt := case when v_giao like 'vai_tro:%' then public.luong_nguoi_it_viec(v_ct, substr(v_giao, 9), m.id) else b.phu_trach_id end;
    select * into tv from public.thanh_vien where nhan_vien_id = v_pt and cong_ty_id = v_ct
      and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date) order by tu_ngay desc limit 1;
    if not found then v_pt := null; end if; -- người nhận không làm ở công ty đích → để "chưa giao"
    perform pg_advisory_xact_lock(hashtext(v_ct::text || m.id::text));
    insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                                han_chot, uu_tien, nguoi_tao, luong_phien_ban_id, luong_nut)
    values (b.he_sinh_thai_id, v_ct, m.id, v_buoc,
            coalesce((select max(so) from public.ban_ghi where cong_ty_id = v_ct and module_id = m.id), 0) + 1,
            b.tieu_de, b.mo_ta, v_pt, tv.phong_ban_id, tv.khu_vuc_id, b.han_chot, b.uu_tien, coalesce(public.toi(), b.nguoi_tao), p_pb, n ->> 'id')
    returning id, so into v_id, v_so;
    insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem)
    values (b.id, v_id, p_canh ->> 'id', p_pb, coalesce(nullif(ch ->> 'nguon_duoc_xem', ''), 'tom_tat'));
    perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt,
      'Bạn được giao ' || public.nhan_ban_ghi((select x from public.ban_ghi x where x.id = v_id)) || ' — bàn giao từ ' || public.nhan_ban_ghi(b), v_id);
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Bàn giao sang ' || m.ten || ' #' || v_so || ', giao '
      || coalesce((select ho_ten from public.nhan_vien where id = v_pt), 'chưa có người'));

  elsif n ->> 'loai' = 'duyet' then
    insert into public.luong_cho_duyet (he_sinh_thai_id, cong_ty_id, ban_ghi_id, luong_phien_ban_id, nut_id, vai_tro)
    values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_pb, n ->> 'id', nch ->> 'vai_tro')
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) do nothing
    returning id into v_id;
    if v_id is not null then
      perform public.gui_thong_bao(b.he_sinh_thai_id, x, 'Cần bạn duyệt: ' || public.nhan_ban_ghi(b), b.id)
      from public.nguoi_theo_vai(b.cong_ty_id, nch ->> 'vai_tro') x;
      perform public.luong_ghi(b.id, p_pb, n, 'cho', 'Chờ '
        || coalesce((select ten from public.vai_tro v where v.he_sinh_thai_id = b.he_sinh_thai_id and v.ma = nch ->> 'vai_tro'), nch ->> 'vai_tro') || ' duyệt');
    else
      perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Đã có yêu cầu duyệt từ trước');
    end if;

  elsif n ->> 'loai' = 'thong_bao' then
    v_nd := coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — ' || public.nhan_ban_ghi(b);
    v_ds := case when nch ->> 'gui_cho' like 'vai_tro:%'
                 then array(select public.nguoi_theo_vai(b.cong_ty_id, substr(nch ->> 'gui_cho', 9)))
                 else array_remove(array[b.phu_trach_id], null) end;
    perform public.gui_thong_bao(b.he_sinh_thai_id, x, v_nd, b.id) from unnest(v_ds) x;
    if coalesce((nch ->> 'kenh_email')::boolean, false) and cardinality(v_ds) > 0 then
      insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu)
      -- email ra hộp thư ngoài chỉ mang mã việc, không tiêu đề: người nhận theo vai trò chưa chắc có quyền xem việc (mở link phải đăng nhập)
      values (b.he_sinh_thai_id, b.id, p_pb, n ->> 'id', 'email', jsonb_build_object('nguoi', to_jsonb(v_ds), 'noi_dung',
        coalesce(nullif(trim(nch ->> 'noi_dung'), ''), 'Cập nhật quy trình') || ' — ['
        || (select md.ten from public.module md where md.id = b.module_id) || ' #' || b.so || ']'));
    end if;
    perform public.luong_ghi(b.id, p_pb, n, 'xong', 'Báo ' || cardinality(v_ds) || ' người'
      || case when coalesce((nch ->> 'kenh_email')::boolean, false) and cardinality(v_ds) > 0 then ' (kèm email, đang gửi)' else '' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');

  elsif n ->> 'loai' = 're_nhanh' then
    v_cong := 'con_lai';
    for v_nhanh in select x from jsonb_array_elements(coalesce(nch -> 'nhanh', '[]')) x loop
      if public.luong_nhanh_khop(b, v_nhanh) then v_cong := v_nhanh ->> 'id'; exit; end if;
    end loop;
    perform public.luong_ghi(b.id, p_pb, n, 'xong', case when v_cong = 'con_lai' then 'Không khớp điều kiện nào → Còn lại'
      else 'Khớp nhánh ' || (select o from jsonb_array_elements(nch -> 'nhanh') with ordinality e(x, o) where x ->> 'id' = v_cong) end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', v_cong);

  elsif n ->> 'loai' = 'cho' then
    if nch ->> 'kieu' = 'truoc_han' then
      if b.han_chot is null then
        perform public.luong_ghi(b.id, p_pb, n, 'bo_qua', 'Việc chưa có hạn chót — không hẹn được');
        return;
      end if;
      v_luc := ((b.han_chot - coalesce((nch ->> 'so')::int, 1)) + time '08:00') at time zone 'Asia/Ho_Chi_Minh';
    else
      v_luc := now() + make_interval(mins => coalesce((nch ->> 'so')::int, 1)
        * case nch ->> 'don_vi' when 'phut' then 1 when 'gio' then 60 else 1440 end);
    end if;
    insert into public.luong_viec (he_sinh_thai_id, ban_ghi_id, luong_phien_ban_id, nut_id, loai, du_lieu, chay_luc)
    values (b.he_sinh_thai_id, b.id, p_pb, n ->> 'id', 'cho',
            jsonb_build_object('bo_neu_ket_thuc', coalesce((nch ->> 'bo_neu_ket_thuc')::boolean, true)), greatest(v_luc, now()))
    on conflict (ban_ghi_id, luong_phien_ban_id, nut_id) where loai = 'cho' and trang_thai = 'cho' do nothing
    returning id into v_id;
    perform public.luong_ghi(b.id, p_pb, n, case when v_id is null then 'bo_qua' else 'cho' end,
      case when v_id is null then 'Đang chờ từ lần trước' else 'Chờ tới ' || to_char(greatest(v_luc, now()) at time zone 'Asia/Ho_Chi_Minh', 'HH24:MI DD/MM/YYYY') end);

  elsif n ->> 'loai' = 'cap_nhat' then
    v_uu := nullif(nch ->> 'uu_tien', '');
    v_han := case when nch ->> 'han_chot_sau' ~ '^\d+$' then (now() at time zone 'Asia/Ho_Chi_Minh')::date + (nch ->> 'han_chot_sau')::int end;
    v_pt := case when nch ->> 'giao_cho' like 'vai_tro:%' then public.luong_nguoi_it_viec(b.cong_ty_id, substr(nch ->> 'giao_cho', 9), b.module_id) end;
    if v_uu in ('thap', 'thuong', 'cao') and v_uu is distinct from b.uu_tien then v_doi := v_doi || ('ưu tiên ' || v_uu); else v_uu := null; end if;
    if v_han is not null and v_han is distinct from b.han_chot then v_doi := v_doi || ('hạn ' || to_char(v_han, 'DD/MM/YYYY')); else v_han := null; end if;
    if v_pt is not null and v_pt is distinct from b.phu_trach_id then
      v_doi := v_doi || ('giao ' || (select ho_ten from public.nhan_vien where id = v_pt));
    else v_pt := null; end if;
    if cardinality(v_doi) > 0 then
      update public.ban_ghi set uu_tien = coalesce(v_uu, uu_tien), han_chot = coalesce(v_han, han_chot),
        phu_trach_id = coalesce(v_pt, phu_trach_id), cap_nhat_luc = now()
      where id = b.id;
      if v_pt is not null then
        perform public.gui_thong_bao(b.he_sinh_thai_id, v_pt, 'Bạn được giao ' || public.nhan_ban_ghi(b) || ' (quy trình tự giao)', b.id);
      end if;
    end if;
    perform public.luong_ghi(b.id, p_pb, n, case when cardinality(v_doi) > 0 then 'xong' else 'bo_qua' end,
      case when cardinality(v_doi) > 0 then 'Đổi ' || array_to_string(v_doi, ', ')
           else 'Không có gì cần đổi (giá trị đã đúng, hoặc không ai giữ vai trò cần giao)' end);
    perform public.luong_di_tiep(b.id, p_pb, n ->> 'id', 'ra');
  end if;
end $$;

-- ═════════════ 4. Hàng đợi — chỉ backend (khoá service) gọi ═════════════
-- Lấy việc đến hạn: "chờ" chạy tiếp luồng ngay tại đây; "email" khoá lại 10 phút và trả cho backend gửi.
-- Việc đang chạy quá 10 phút (backend chết giữa chừng) được nhặt lại; quá 3 lần thì thành lỗi.
create function public.luong_chay_den_han(p_toi_da int default 50) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare j public.luong_viec; b public.ban_ghi; n jsonb; ra jsonb := '[]'; v_den jsonb;
begin
  for j in select * from public.luong_viec where trang_thai in ('cho', 'dang_chay') and chay_luc <= now()
           order by chay_luc limit greatest(least(p_toi_da, 200), 1) for update skip locked loop
    select * into b from public.ban_ghi where id = j.ban_ghi_id;
    select x into n from public.luong_phien_ban p, jsonb_array_elements(p.do_thi -> 'nut') x where p.id = j.luong_phien_ban_id and x ->> 'id' = j.nut_id;
    n := coalesce(n, jsonb_build_object('id', j.nut_id, 'loai', j.loai));
    if j.so_lan_thu >= 3 then
      update public.luong_viec set trang_thai = 'loi', xong_luc = now(), loi = coalesce(loi, 'Quá 3 lần thử') where id = j.id;
      perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'loi', 'Bỏ sau 3 lần thử: ' || coalesce(j.loi, 'không rõ lỗi'));
      continue;
    end if;
    if j.loai = 'cho' then
      if b.ket_thuc_luc is not null and coalesce((j.du_lieu ->> 'bo_neu_ket_thuc')::boolean, true) then
        update public.luong_viec set trang_thai = 'huy', xong_luc = now() where id = j.id;
        perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'bo_qua', 'Việc đã kết thúc — không chạy tiếp');
        continue;
      end if;
      begin
        update public.luong_viec set trang_thai = 'xong', xong_luc = now(), so_lan_thu = so_lan_thu + 1 where id = j.id;
        perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'xong', 'Hết thời gian chờ — chạy tiếp');
        perform set_config('app.luong_sau', '0', true);
        perform public.luong_di_tiep(j.ban_ghi_id, j.luong_phien_ban_id, j.nut_id, 'ra');
      exception when others then
        update public.luong_viec set trang_thai = 'loi', xong_luc = now(), loi = left(sqlerrm, 500) where id = j.id;
        perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'loi', sqlerrm);
      end;
    else
      select coalesce(jsonb_agg(jsonb_build_object('email', nv.email, 'ho_ten', nv.ho_ten)), '[]') into v_den
      from public.nhan_vien nv where nv.id in (select (jsonb_array_elements_text(j.du_lieu -> 'nguoi'))::uuid)
        and nv.trang_thai <> 'nghi_viec' and nv.email is not null;
      if jsonb_array_length(v_den) = 0 then
        update public.luong_viec set trang_thai = 'xong', xong_luc = now() where id = j.id;
        perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'bo_qua', 'Người nhận chưa có email — không gửi');
        continue;
      end if;
      update public.luong_viec set trang_thai = 'dang_chay', so_lan_thu = so_lan_thu + 1, chay_luc = now() + interval '10 minutes' where id = j.id;
      ra := ra || jsonb_build_object('id', j.id, 'loai', 'email', 'den', v_den, 'noi_dung', j.du_lieu ->> 'noi_dung', 'ban_ghi_id', b.id,
        'duong_dan', '/m/' || (select ma from public.module where id = b.module_id) || '?mo=' || b.id);
    end if;
  end loop;
  return ra;
end $$;

-- Backend báo kết quả gửi email: thành công → xong; lỗi → thử lại sau 5 / 10 phút, lần 3 thì lỗi hẳn.
create function public.luong_xong_email(p_id uuid, p_loi text default null, p_so_gui int default null) returns void
language plpgsql security definer set search_path = '' as $$
declare j public.luong_viec; n jsonb;
begin
  select * into j from public.luong_viec where id = p_id and trang_thai = 'dang_chay' for update;
  if not found then return; end if;
  select x into n from public.luong_phien_ban p, jsonb_array_elements(p.do_thi -> 'nut') x where p.id = j.luong_phien_ban_id and x ->> 'id' = j.nut_id;
  n := coalesce(n, jsonb_build_object('id', j.nut_id, 'loai', 'thong_bao'));
  if p_loi is null then
    update public.luong_viec set trang_thai = 'xong', xong_luc = now(), loi = null where id = p_id;
    perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'xong', 'Đã gửi email cho ' || coalesce(p_so_gui, 0) || ' người');
  elsif j.so_lan_thu >= 3 then
    update public.luong_viec set trang_thai = 'loi', xong_luc = now(), loi = left(p_loi, 500) where id = p_id;
    perform public.luong_ghi(j.ban_ghi_id, j.luong_phien_ban_id, n, 'loi', 'Gửi email lỗi (đã thử 3 lần): ' || p_loi);
  else
    update public.luong_viec set trang_thai = 'cho', loi = left(p_loi, 500), chay_luc = now() + make_interval(mins => 5 * j.so_lan_thu) where id = p_id;
  end if;
end $$;

-- ═════════════ 5. Kiểm tra đồ thị (thay bản 009: thêm Chờ, Cập nhật việc, điều kiện mới) ═════════════
create or replace function public.kiem_tra_luong(p_hst uuid, p_do_thi jsonb) returns table (nut_id text, loi text)
language sql stable set search_path = '' as $$
  with nut as (
    select n ->> 'id' id, n ->> 'loai' loai, n ->> 'module_id' module_id, coalesce(n -> 'cau_hinh', '{}') cau_hinh
    from jsonb_array_elements(coalesce(p_do_thi -> 'nut', '[]')) n
  ), canh as (
    select c ->> 'tu' tu, c ->> 'tu_cong' tu_cong, c ->> 'den' den from jsonb_array_elements(coalesce(p_do_thi -> 'canh', '[]')) c
  ), chay as (select * from nut where loai <> 'ghi_chu'),
  nhanh as (select nut.id nut_id, b from nut, jsonb_array_elements(coalesce(nut.cau_hinh -> 'nhanh', '[]')) b where nut.loai = 're_nhanh'),
  dk as (select nut_id, case when jsonb_typeof(b -> 'dieu_kien') = 'array' then d else b end d
         from nhanh left join lateral jsonb_array_elements(case when jsonb_typeof(b -> 'dieu_kien') = 'array' then b -> 'dieu_kien' else '[]' end) d on true)
  select null, 'Quy trình cần ít nhất một module' where not exists (select 1 from nut where loai = 'module')
  union all
  select id, 'Loại nút không hợp lệ' from nut where loai not in ('module', 're_nhanh', 'duyet', 'thong_bao', 'ghi_chu', 'cho', 'cap_nhat')
  union all
  select id, 'Chưa chọn module hoặc module đã ngừng' from nut
  where loai = 'module' and not exists (select 1 from public.module m where m.id::text = nut.module_id
                                        and m.he_sinh_thai_id = p_hst and m.dang_hoat_dong)
  union all
  select c.tu, 'Có đường nối tới nút không tồn tại' from canh c
  where not exists (select 1 from chay where id = c.tu) or not exists (select 1 from chay where id = c.den)
  union all
  select c.tu, 'Nút không được nối vào chính nó' from canh c where c.tu = c.den
  union all
  select c.tu, 'Đường nối phải đi ra từ một giai đoạn đang dùng của module' from canh c join nut on nut.id = c.tu
  where nut.loai = 'module' and not exists (select 1 from public.module_buoc b where b.id::text = c.tu_cong
                                            and b.module_id::text = nut.module_id and b.dang_hoat_dong)
  union all
  select c.tu, 'Cổng ra không hợp lệ' from canh c join nut on nut.id = c.tu
  where (nut.loai = 'duyet' and c.tu_cong not in ('dong_y', 'tu_choi'))
     or (nut.loai in ('thong_bao', 'cho', 'cap_nhat') and c.tu_cong <> 'ra')
     or (nut.loai = 're_nhanh' and c.tu_cong <> 'con_lai' and not exists (
           select 1 from jsonb_array_elements(coalesce(nut.cau_hinh -> 'nhanh', '[]')) b where b ->> 'id' = c.tu_cong))
  union all
  select id, 'Nút cần có đường vào' from chay where loai <> 'module' and not exists (select 1 from canh where den = chay.id)
  union all
  select id, 'Nút cần có đường ra' from chay where loai in ('re_nhanh', 'cho') and not exists (select 1 from canh where tu = chay.id)
  union all
  select id, 'Nút duyệt cần nhánh "Đồng ý"' from chay
  where loai = 'duyet' and not exists (select 1 from canh where tu = chay.id and tu_cong = 'dong_y')
  union all
  select id, 'Chưa chọn vai trò duyệt' from chay
  where loai = 'duyet' and not exists (select 1 from public.vai_tro v where v.he_sinh_thai_id = p_hst and v.ma = chay.cau_hinh ->> 'vai_tro')
  union all
  select distinct nut_id, 'Điều kiện chưa chọn trường hoặc phép so' from dk
  where d is null or coalesce(d ->> 'truong', '') not in ('tieu_de', 'mo_ta', 'uu_tien', 'so', 'han_chot', 'gia_tri', 'phong_ban', 'khu_vuc',
                                                         'giai_doan', 'phu_trach', 'nguoi_tao', 'cong_ty')
     or coalesce(d ->> 'phep', '') not in ('=', '!=', '>', '<', 'chua', 'khong_chua', 'trong', 'khong_trong', 'con_duoi_ngay', 'qua_han')
  union all
  select id, 'Thời gian chờ phải là số nguyên từ 1 tới 365' from chay
  where loai = 'cho' and not (coalesce(cau_hinh ->> 'so', '') ~ '^\d{1,3}$' and (cau_hinh ->> 'so')::int between 1 and 365)
  union all
  select id, 'Chưa chọn cần đổi gì' from chay
  where loai = 'cap_nhat' and coalesce(cau_hinh ->> 'uu_tien', '') = '' and coalesce(cau_hinh ->> 'han_chot_sau', '') = ''
    and coalesce(cau_hinh ->> 'giao_cho', '') = ''
  union all
  select id, 'Số ngày hạn chót phải là số nguyên từ 0 tới 365' from chay
  where loai = 'cap_nhat' and coalesce(cau_hinh ->> 'han_chot_sau', '') <> ''
    and not ((cau_hinh ->> 'han_chot_sau') ~ '^\d{1,3}$' and (cau_hinh ->> 'han_chot_sau')::int <= 365)
  union all
  select id, 'Vai trò giao việc không tồn tại' from chay
  where loai = 'cap_nhat' and cau_hinh ->> 'giao_cho' like 'vai_tro:%'
    and not exists (select 1 from public.vai_tro v where v.he_sinh_thai_id = p_hst and v.ma = substr(chay.cau_hinh ->> 'giao_cho', 9))
  union all
  select id, 'Module chưa nối với bước nào khác' from chay
  where loai = 'module' and (select count(*) from chay) > 1
    and not exists (select 1 from canh where tu = chay.id or den = chay.id)
$$;

-- ═════════════ 6. RLS, quyền gọi ═════════════
alter table public.luong_nhat_ky enable row level security;
alter table public.luong_viec enable row level security;
-- nhật ký chạy: ai xem được việc thì xem được; quản lý HST xem mọi lần chạy trong hệ sinh thái (canvas)
create policy doc on public.luong_nhat_ky for select to authenticated
  using (he_sinh_thai_id in (select public.hst_toi_quan_tri()) or public.co_quyen_ban_ghi(ban_ghi_id, 'xem'));
revoke all on public.luong_nhat_ky, public.luong_viec from anon, authenticated;
grant select on public.luong_nhat_ky to authenticated;
-- luong_viec: không mở cho người dùng (chứa danh sách người nhận email); chỉ hàm security definer + service_role

revoke execute on function public.luong_ghi(uuid, uuid, jsonb, text, text), public.luong_truong(public.ban_ghi, text),
  public.luong_khop(text, text, text), public.luong_nhanh_khop(public.ban_ghi, jsonb), public.luong_nguoi_it_viec(uuid, text, uuid),
  public.luong_chay_den_han(int), public.luong_xong_email(uuid, text, int) from public, anon, authenticated;
grant execute on function public.luong_chay_den_han(int), public.luong_xong_email(uuid, text, int) to service_role;

commit;
