-- 596 — Bảng luật có phiên bản + ngày hiệu lực + đọc thiếu luật thì chặn; chốt "ghi một lần" dùng chung; cột tu_hop có kiểm dạng.
-- Bước 1 — Móng — ADR-QLCV2-02 §5.1, K8; mặc định T-453b (đặc tả QLCV2-B1-luat-co-phien-ban.md, mục 11 thắng mọi chỗ khác).
--
-- Quyền đọc (thiết kế): KHÔNG bảng luật nào cấp SELECT cho authenticated; mọi đọc / ghi đi qua hàm DEFINER lấy người từ toi().
--   • luật đã phát hành: đọc qua luat_hieu_luc (quản trị HST, ủy quyền phát hành nhạy, quản lý / nhân sự của công ty đó) và,
--     trong miền, qua luat_doc / luat_bat_buoc (nội bộ, chỉ hàm DEFINER của miền gọi, miền tự kiểm quyền).
--   • bản nháp + lịch sử + giá trị: chỉ quản trị HST và người giữ ủy quyền phát hành nhạy (luat_khoa_doc, luat_ban_doc).
--   • nhân viên thường: không đọc trực tiếp (luat_kha_nang trả cờ false, không lỗi).
-- Mặc định kiến trúc (T-453b): hai tầng quyền (quản trị HST soạn / đề nghị / phát hành khoá thường; ủy quyền riêng luat_uy_quyen
--   phát hành khoá nhạy, người phát hành khác người đề nghị); khoá nhạy = anh_huong tien / kpi / quyen (chờ anh Hùng xác nhận);
--   lỗi theo 11.2 (55000 → 409, PT409 qua nem_lech_phien_ban, P0002 → 404, P0001 → 400); người gọi từ toi(), chủ hàm postgres.
-- Dùng lại khuôn K7 (595): toi_hoac_chan, yeu_cau_bat_dau / yeu_cau_xong, nem_lech_phien_ban, giu_version, nhat_ky.request_id.
-- KHÔNG chuyển tham số cũ (tham_so_bao_hiem, lịch...) sang bảng luật ở đây (bước 3 Nội quy). KHÔNG gieo khoá / giá trị luật thật.
begin;

-- ═════════════ 0. Khuôn K7: yeu_cau_ghi.cong_ty_id đã cho phép trống (K7b, luật cấp HST) — 596 không đụng cấu trúc ═════════════

-- ═════════════ 1. Cơ chế dùng chung: cột bất biến / ghi một lần / chỉ ghi thêm (T-453b 11.1) ═════════════
-- Hàm trigger → SECURITY INVOKER, chặn kể cả owner, không có cờ bỏ qua. Tên cột qua TG_ARGV.
create function public.chan_doi_bat_bien() returns trigger
language plpgsql set search_path = '' as $$
declare k text; v_moi jsonb := to_jsonb(new); v_cu jsonb := to_jsonb(old);
begin
  foreach k in array tg_argv loop
    if not (v_moi ? k) then raise exception 'Cột % không có trong bảng %', k, tg_table_name using errcode = 'XX000'; end if;
    if (v_moi -> k) is distinct from (v_cu -> k) then
      raise exception 'Cột % chỉ ghi một lần', k using errcode = '42501', hint = 'CHI_GHI_MOT_LAN';
    end if;
  end loop;
  return new;
end $$;

create function public.chan_doi_ghi_mot_lan() returns trigger
language plpgsql set search_path = '' as $$
declare k text; v_moi jsonb := to_jsonb(new); v_cu jsonb := to_jsonb(old);
begin
  foreach k in array tg_argv loop
    if not (v_moi ? k) then raise exception 'Cột % không có trong bảng %', k, tg_table_name using errcode = 'XX000'; end if;
    if (v_cu -> k) <> 'null'::jsonb and (v_moi -> k) is distinct from (v_cu -> k) then
      raise exception 'Cột % chỉ ghi một lần', k using errcode = '42501', hint = 'CHI_GHI_MOT_LAN';
    end if;
  end loop;
  return new;
end $$;

-- Bảng chỉ ghi thêm: chặn sửa / xoá / làm rỗng (gắn BEFORE UPDATE OR DELETE hoặc BEFORE TRUNCATE tuỳ bảng).
create function public.chan_chi_ghi_them() returns trigger
language plpgsql set search_path = '' as $$
begin
  raise exception 'Bảng % chỉ ghi thêm, không sửa / xoá', tg_table_name using errcode = '42501', hint = 'CHI_GHI_THEM';
end $$;

-- Ngày hôm nay theo giờ Việt Nam (không dùng current_date: UTC máy chủ lệch một ngày từ 00:00 đến 07:00 VN).
create function public.ngay_vn() returns date
language sql stable set search_path = '' as $$ select (pg_catalog.now() at time zone 'Asia/Ho_Chi_Minh')::date $$;

-- Khuôn K7: yeu_cau_ghi (danh sách cột đã khai ở 11.1)
create trigger bat_bien before update on public.yeu_cau_ghi for each row
  execute function public.chan_doi_bat_bien('nhan_vien_id', 'request_id', 'he_sinh_thai_id', 'cong_ty_id', 'ten_ham', 'bang_hash', 'tao_luc');
create trigger ghi_mot_lan before update on public.yeu_cau_ghi for each row
  execute function public.chan_doi_ghi_mot_lan('ket_qua', 'xong_luc');

-- ═════════════ 2. Kiểm dạng ═════════════
-- tu_hop: danh sách trắng khoá + kiểu (ADR K8; main2 audit__metadata_kiem). Null hợp lệ.
create function public.luat_tu_hop_hop_le(p jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare k text; v jsonb; w record;
begin
  if p is null then return true; end if;
  if jsonb_typeof(p) <> 'object' or octet_length(p::text) > 4096 then return false; end if;
  for k, v in select e.key, e.value from jsonb_each(p) e loop
    if k = 'phien_ban' then
      if jsonb_typeof(v) <> 'number' or v::text !~ '^[0-9]{1,6}$' then return false; end if;
    elsif k in ('phap', 'san_tinh', 'le', 'de_xuat_boi', 'phap_can_cu', 'le_can_cu') then
      if jsonb_typeof(v) <> 'string' or (v #>> '{}') !~ '^[a-z][a-z0-9_.:-]{0,59}$' then return false; end if;
    elsif k in ('ly_note_id', 'tinh_note_id') then
      if jsonb_typeof(v) <> 'string' or (v #>> '{}') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return false; end if;
    elsif k = 'rule_versions' then
      if jsonb_typeof(v) <> 'object' then return false; end if;
      for w in select e.key, e.value from jsonb_each(v) e loop
        if w.key !~ '^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$' or jsonb_typeof(w.value) <> 'number' or w.value::text !~ '^[0-9]{1,9}$' then return false; end if;
      end loop;
    else
      return false;
    end if;
  end loop;
  return true;
end $$;

-- Giá trị luật đúng kiểu của khoá (và trong min / max). Kiểu chưa có hàm kiểm → PT503 (không cho qua).
create function public.luat_gia_tri_hop_le(p_kieu text, g jsonb, p_min numeric, p_max numeric) returns boolean
language plpgsql immutable set search_path = '' as $$
declare n numeric; e jsonb; truoc numeric := -1; i int := 0; t text; ds text[] := '{}';
begin
  if g is null then return false; end if;
  case p_kieu
    when 'so_nguyen', 'ty_le_bps', 'tien_vnd' then
      if jsonb_typeof(g) <> 'number' or g::text !~ '^-?[0-9]{1,15}$' then return false; end if;
      n := g::text::numeric;
      if p_kieu = 'ty_le_bps' and (n < 0 or n > 10000) then return false; end if;
      if p_kieu = 'tien_vnd' and n < 0 then return false; end if;
      if (p_min is not null and n < p_min) or (p_max is not null and n > p_max) then return false; end if;
      return true;
    when 'bool' then
      return jsonb_typeof(g) = 'boolean';
    when 'ngay' then
      if jsonb_typeof(g) <> 'string' or (g #>> '{}') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then return false; end if;
      begin perform (g #>> '{}')::date; exception when others then return false; end;
      return true;
    when 'danh_sach_ma' then
      if jsonb_typeof(g) <> 'array' or jsonb_array_length(g) > 100 then return false; end if;
      for e in select x from jsonb_array_elements(g) x loop
        if jsonb_typeof(e) <> 'string' then return false; end if;
        t := e #>> '{}';
        if t !~ '^[a-z][a-z0-9_]{0,39}$' or t = any (ds) then return false; end if;
        ds := ds || t;
      end loop;
      return true;
    when 'bang_bac' then
      -- mảng 1..20 bậc {tu, ty_le_bps}: tu nguyên tăng dần, bậc đầu tu = 0; ty_le_bps 0..10000
      if jsonb_typeof(g) <> 'array' or jsonb_array_length(g) not between 1 and 20 then return false; end if;
      for e in select x from jsonb_array_elements(g) x loop
        i := i + 1;
        if jsonb_typeof(e) <> 'object' or exists (select 1 from jsonb_object_keys(e) k where k not in ('tu', 'ty_le_bps'))
           or jsonb_typeof(e -> 'tu') is distinct from 'number' or (e -> 'tu')::text !~ '^[0-9]{1,15}$'
           or jsonb_typeof(e -> 'ty_le_bps') is distinct from 'number' or (e -> 'ty_le_bps')::text !~ '^[0-9]{1,5}$' then return false; end if;
        n := (e ->> 'tu')::numeric;
        if (i = 1 and n <> 0) or n <= truoc or (e ->> 'ty_le_bps')::numeric > 10000 then return false; end if;
        truoc := n;
      end loop;
      return true;
    else
      raise exception 'Kiểu luật % chưa có hàm kiểm dạng', p_kieu using errcode = 'PT503', hint = 'LUAT_CHUA_CO_VALIDATOR';
  end case;
end $$;

-- ═════════════ 3. Bảng ═════════════
-- Danh mục khoá luật (TOÀN CỤC, ít đổi, đổi bằng migration). Không cấp quyền gì cho client.
create table public.luat_khoa (
  ma text primary key check (ma ~ '^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$' and length(ma) <= 80),
  kieu_gia_tri text not null check (kieu_gia_tri in ('so_nguyen', 'ty_le_bps', 'tien_vnd', 'ngay', 'danh_sach_ma', 'bang_bac', 'bool')),
  don_vi text check (length(don_vi) <= 40),
  mo_ta text check (length(mo_ta) <= 200),
  pham_vi_cho_phep text not null default 'ca_hai' check (pham_vi_cho_phep in ('he_sinh_thai', 'cong_ty', 'ca_hai')),
  anh_huong text not null check (anh_huong in ('tien', 'kpi', 'quyen', 'thuong')),   -- tien / kpi / quyen = nhạy (hai người)
  la_luat_cung boolean not null default false,                                       -- luật pháp định: chỉ đổi bằng migration
  gia_tri_min numeric, gia_tri_max numeric,
  check (gia_tri_min is null or gia_tri_max is null or gia_tri_min <= gia_tri_max)
);
create trigger bat_bien before update on public.luat_khoa for each row execute function public.chan_doi_bat_bien('ma', 'kieu_gia_tri');
create trigger chan_ca_nhan before insert or update on public.luat_khoa for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('mo_ta', 'don_vi');

-- Sổ luật: mỗi dòng một phiên bản. Bản đã phát hành không sửa / xoá (trigger luat_pb_bao_ve).
create table public.luat_phien_ban (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid,                                   -- null = luật cấp hệ sinh thái
  khoa text not null references public.luat_khoa(ma),
  so_phien_ban int not null check (so_phien_ban >= 1),
  gia_tri jsonb not null,
  hieu_luc_tu date not null,
  trang_thai text not null default 'nhap' check (trang_thai in ('nhap', 'da_phat_hanh', 'da_huy')),
  nguoi_soan uuid not null,
  nguoi_de_nghi uuid,                                -- khác null = đang chờ duyệt (rút đề nghị đặt lại null)
  nguoi_phat_hanh uuid,
  tao_luc timestamptz not null default now(),
  de_nghi_luc timestamptz,
  phat_hanh_luc timestamptz,
  thay_cho_id uuid references public.luat_phien_ban(id),
  tu_hop jsonb,
  version int not null default 1,                    -- khuôn K7 (giu_version)
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id),
  foreign key (nguoi_soan, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id),
  foreign key (nguoi_de_nghi, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id),
  foreign key (nguoi_phat_hanh, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id),
  check ((trang_thai = 'da_phat_hanh') = (nguoi_phat_hanh is not null and phat_hanh_luc is not null)),
  check (public.luat_tu_hop_hop_le(tu_hop))
);
create unique index luat_pb_so_hst_uq on public.luat_phien_ban (he_sinh_thai_id, khoa, so_phien_ban) where cong_ty_id is null;
create unique index luat_pb_so_ct_uq on public.luat_phien_ban (he_sinh_thai_id, cong_ty_id, khoa, so_phien_ban) where cong_ty_id is not null;
create unique index luat_pb_nhap_hst_uq on public.luat_phien_ban (he_sinh_thai_id, khoa) where cong_ty_id is null and trang_thai = 'nhap';
create unique index luat_pb_nhap_ct_uq on public.luat_phien_ban (he_sinh_thai_id, cong_ty_id, khoa) where cong_ty_id is not null and trang_thai = 'nhap';
create index luat_pb_doc_idx on public.luat_phien_ban (he_sinh_thai_id, khoa, cong_ty_id, hieu_luc_tu desc) where trang_thai = 'da_phat_hanh';

-- Ghi chú lý / tình của điểm chốt (chỉ ghi thêm; sổ luật chỉ giữ uuid, không giữ chữ tự do).
create table public.luat_ghi_chu (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid,
  loai text not null check (loai in ('ly', 'tinh')),
  noi_dung text not null check (length(noi_dung) between 1 and 300),
  tao_boi uuid not null,
  tao_luc timestamptz not null default now(),
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id),
  foreign key (tao_boi, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id)
);

-- Ủy quyền phát hành khoá nhạy (cấp bằng seed do người có thẩm quyền trình; không có cửa ghi).
create table public.luat_uy_quyen (
  id uuid primary key default gen_random_uuid(),
  nhan_vien_id uuid not null,
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid,                                   -- null = cả hệ sinh thái
  loai text not null default 'phat_hanh_nhay' check (loai in ('phat_hanh_nhay')),
  hieu_luc_tu date not null default (pg_catalog.now() at time zone 'Asia/Ho_Chi_Minh')::date,
  revoked_at timestamptz,
  tao_luc timestamptz not null default now(),
  foreign key (nhan_vien_id, he_sinh_thai_id) references public.nhan_vien(id, he_sinh_thai_id),
  foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty(id, he_sinh_thai_id)
);
create unique index luat_uq_hieu_luc_uq on public.luat_uy_quyen (he_sinh_thai_id, nhan_vien_id, loai, coalesce(cong_ty_id, '00000000-0000-0000-0000-000000000000'::uuid))
  where revoked_at is null;

alter table public.luat_khoa enable row level security;
alter table public.luat_phien_ban enable row level security;
alter table public.luat_ghi_chu enable row level security;
alter table public.luat_uy_quyen enable row level security;
revoke all on public.luat_khoa, public.luat_phien_ban, public.luat_ghi_chu, public.luat_uy_quyen from public, anon, authenticated;

-- Trigger luật
create function public.luat_pb_bao_ve() returns trigger
language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    if new.trang_thai <> 'nhap' then
      raise exception 'Bản luật mới phải bắt đầu ở trạng thái nháp' using errcode = '42501', hint = 'LUAT_BAN_DA_PHAT_HANH';
    end if;
    return new;
  elsif tg_op = 'DELETE' then
    raise exception 'Không xoá bản luật' using errcode = '42501', hint = 'LUAT_BAN_DA_PHAT_HANH';
  end if;
  if old.trang_thai = 'nhap' and new.trang_thai = 'nhap' then return new; end if;
  -- nháp → đã phát hành: chỉ trong luat_phat_hanh (cờ giao dịch = id bản này + người chạy = chủ hàm)
  if old.trang_thai = 'nhap' and new.trang_thai = 'da_phat_hanh'
     and pg_catalog.current_setting('app.luat_phat_hanh', true) is not distinct from old.id::text
     and current_user::text = (select pg_catalog.pg_get_userbyid(p.proowner) from pg_catalog.pg_proc p
                               where p.oid = 'public.luat_phat_hanh(uuid, uuid, integer, jsonb)'::pg_catalog.regprocedure) then
    return new;
  end if;
  raise exception 'Bản luật đã phát hành không được sửa — tạo phiên bản mới' using errcode = '42501', hint = 'LUAT_BAN_DA_PHAT_HANH';
end $$;
create trigger bao_ve before insert or update or delete on public.luat_phien_ban for each row execute function public.luat_pb_bao_ve();
create trigger chan_rong before truncate on public.luat_phien_ban for each statement execute function public.chan_chi_ghi_them();
create trigger bat_bien before update on public.luat_phien_ban for each row
  execute function public.chan_doi_bat_bien('id', 'he_sinh_thai_id', 'cong_ty_id', 'khoa', 'so_phien_ban', 'nguoi_soan', 'tao_luc');
create trigger ghi_mot_lan before update on public.luat_phien_ban for each row
  execute function public.chan_doi_ghi_mot_lan('nguoi_phat_hanh', 'phat_hanh_luc', 'tu_hop');
create trigger giu_version before update on public.luat_phien_ban for each row execute function public.giu_version();

create trigger chi_ghi_them before update or delete on public.luat_ghi_chu for each row execute function public.chan_chi_ghi_them();
create trigger chan_rong before truncate on public.luat_ghi_chu for each statement execute function public.chan_chi_ghi_them();
create trigger chan_ca_nhan before insert or update on public.luat_ghi_chu for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('noi_dung');

create trigger bat_bien before update on public.luat_uy_quyen for each row
  execute function public.chan_doi_bat_bien('id', 'nhan_vien_id', 'he_sinh_thai_id', 'cong_ty_id', 'loai', 'hieu_luc_tu');
create trigger ghi_mot_lan before update on public.luat_uy_quyen for each row execute function public.chan_doi_ghi_mot_lan('revoked_at');
create trigger khong_xoa before delete on public.luat_uy_quyen for each row execute function public.chan_chi_ghi_them();
create trigger nhat_ky_luat_uy_quyen after insert or update on public.luat_uy_quyen for each row execute function public.ghi_nhat_ky();

-- ═════════════ 4. Hàm nội bộ ═════════════
create function public.luat_la_nhay(p_khoa text) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare v text;
begin
  select anh_huong into v from public.luat_khoa where ma = p_khoa;
  if not found then raise exception 'Không tìm thấy khoá luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY'; end if;
  return v in ('tien', 'kpi', 'quyen');
end $$;

create function public.luat_co_uy_quyen(p_nv uuid, p_hst uuid, p_cong_ty uuid, p_loai text default 'phat_hanh_nhay') returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.luat_uy_quyen u join public.nhan_vien n on n.id = u.nhan_vien_id
    where u.nhan_vien_id = p_nv and u.he_sinh_thai_id = p_hst and u.loai = p_loai and u.revoked_at is null
      and u.hieu_luc_tu <= public.ngay_vn() and (u.cong_ty_id is null or u.cong_ty_id = p_cong_ty)
      and n.trang_thai <> 'nghi_viec')
$$;

-- Quyền luật của người đang gọi trong (HST, công ty): tập con của {doc, xem, soan, phat_hanh_thuong, phat_hanh_nhay}
create function public.luat_quyen_cua_toi(p_hst uuid, p_cong_ty uuid) returns text[]
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v text[] := '{}';
begin
  if v_toi is null or p_hst is null then return v; end if;
  if p_hst in (select public.hst_toi_quan_tri()) then v := v || array['doc', 'xem', 'soan', 'phat_hanh_thuong']; end if;
  if public.luat_co_uy_quyen(v_toi, p_hst, p_cong_ty, 'phat_hanh_nhay') then v := v || array['doc', 'xem', 'phat_hanh_nhay']; end if;
  if p_cong_ty is not null and exists (
       select 1 from public.thanh_vien tv join public.cong_ty c on c.id = tv.cong_ty_id
       where tv.nhan_vien_id = v_toi and tv.cong_ty_id = p_cong_ty and c.he_sinh_thai_id = p_hst
         and tv.vai_tro in ('quan_tri', 'nhan_su') and tv.tu_ngay <= public.ngay_vn() and (tv.den_ngay is null or tv.den_ngay >= public.ngay_vn())) then
    v := v || array['doc'];
  end if;
  return v;
end $$;

-- Đọc luật theo ngày (nội bộ): thiếu luật hiệu lực → CHẶN (55000), không trả null / 0 / mặc định.
-- Bản công ty thay toàn bộ bản HST; cùng phạm vi lấy số phiên bản lớn nhất có hiệu lực <= ngày. Ngày mặc định = hôm nay giờ VN.
create function public.luat_doc(p_khoa text, p_cong_ty uuid, p_ngay date default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ngay date := coalesce(p_ngay, public.ngay_vn()); v_gt jsonb; v_so int; v_ct uuid;
begin
  if p_cong_ty is not null then
    select p.gia_tri, p.so_phien_ban, p.cong_ty_id into v_gt, v_so, v_ct
    from public.luat_phien_ban p join public.cong_ty c on c.id = p_cong_ty and c.he_sinh_thai_id = p.he_sinh_thai_id
    where p.khoa = p_khoa and p.trang_thai = 'da_phat_hanh' and p.hieu_luc_tu <= v_ngay and (p.cong_ty_id = p_cong_ty or p.cong_ty_id is null)
    order by p.cong_ty_id nulls last, p.so_phien_ban desc limit 1;
  end if;
  if v_gt is null then
    raise exception 'Chưa có luật % hiệu lực ngày % cho công ty — nhờ quản trị phát hành luật', coalesce(p_khoa, '?'), to_char(v_ngay, 'DD/MM/YYYY')
      using errcode = '55000', hint = 'LUAT_CHUA_PHAT_HANH';
  end if;
  return jsonb_build_object('value', v_gt, 'version', v_so, 'nguon', case when v_ct is null then 'tenant' else 'cong_ty' end);
end $$;

create function public.luat_bat_buoc(p_khoa text, p_cong_ty uuid, p_ngay date default null) returns jsonb
language sql stable security definer set search_path = '' as $$ select public.luat_doc(p_khoa, p_cong_ty, p_ngay) -> 'value' $$;

-- ═════════════ 5. Cửa ghi ═════════════
-- Soạn / sửa nháp. Chỉ quản trị HST. p_id null = tạo nháp mới (số phiên bản = lớn nhất + 1); có p_id = sửa nháp (cần p_version).
create function public.luat_nhap(p_request_id uuid, p_hst uuid, p_cong_ty uuid, p_khoa text, p_gia_tri jsonb,
                                 p_hieu_luc_tu date default null, p_id uuid default null, p_version int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_toi uuid := public.toi_hoac_chan(); v_hl date := coalesce(p_hieu_luc_tu, public.ngay_vn());
  k public.luat_khoa; r public.luat_phien_ban; v_cu jsonb; v_so int; v_id uuid; v_truoc int; v_sau int;
begin
  if p_hst is null or p_khoa is null or p_gia_tri is null then
    raise exception 'Thiếu khoá luật hoặc giá trị' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  if not ('soan' = any (public.luat_quyen_cua_toi(p_hst, null))) then
    raise exception 'Bạn không có quyền soạn luật' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  if p_cong_ty is not null and not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id = p_hst) then
    raise exception 'Không tìm thấy công ty' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('luat:' || p_hst::text || ':' || coalesce(p_cong_ty::text, '-') || ':' || p_khoa, 0));
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'luat_nhap', p_cong_ty, jsonb_build_object(
    'hst', p_hst, 'khoa', p_khoa, 'gia_tri', p_gia_tri, 'hieu_luc_tu', p_hieu_luc_tu, 'id', p_id, 'version', p_version), p_hst);
  if v_cu is not null then return v_cu; end if;
  if p_id is not null then
    select * into r from public.luat_phien_ban where id = p_id and he_sinh_thai_id = p_hst and cong_ty_id is not distinct from p_cong_ty and khoa = p_khoa for update;
    if not found then raise exception 'Không tìm thấy bản luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY'; end if;
    if p_version is distinct from r.version then perform public.nem_lech_phien_ban(); end if;
  end if;
  select * into k from public.luat_khoa where ma = p_khoa;
  if not found then raise exception 'Không tìm thấy khoá luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY'; end if;
  if k.la_luat_cung then
    raise exception 'Luật pháp định chỉ đổi bằng migration' using errcode = '42501', hint = 'LUAT_CUNG_CHI_MIGRATION';
  end if;
  if (k.pham_vi_cho_phep = 'he_sinh_thai' and p_cong_ty is not null) or (k.pham_vi_cho_phep = 'cong_ty' and p_cong_ty is null) then
    raise exception 'Khoá luật này không áp cho phạm vi đã chọn' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  if not public.luat_gia_tri_hop_le(k.kieu_gia_tri, p_gia_tri, k.gia_tri_min, k.gia_tri_max) then
    raise exception 'Giá trị không đúng kiểu hoặc ngoài giới hạn của khoá luật' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  if p_id is null then
    if exists (select 1 from public.luat_phien_ban n where n.he_sinh_thai_id = p_hst and n.cong_ty_id is not distinct from p_cong_ty
               and n.khoa = p_khoa and n.trang_thai = 'nhap') then
      raise exception 'Khoá luật này đã có một bản nháp — sửa bản đó' using errcode = '55000', hint = 'LUAT_TRANG_THAI_SAI';
    end if;
    select coalesce(max(n.so_phien_ban), 0) + 1 into v_so from public.luat_phien_ban n
    where n.he_sinh_thai_id = p_hst and n.cong_ty_id is not distinct from p_cong_ty and n.khoa = p_khoa;
    insert into public.luat_phien_ban (he_sinh_thai_id, cong_ty_id, khoa, so_phien_ban, gia_tri, hieu_luc_tu, nguoi_soan)
    values (p_hst, p_cong_ty, p_khoa, v_so, p_gia_tri, v_hl, v_toi) returning id, version into v_id, v_sau;
  else
    if r.trang_thai <> 'nhap' then
      raise exception 'Bản luật không còn là nháp' using errcode = '55000', hint = 'LUAT_TRANG_THAI_SAI';
    end if;
    if r.nguoi_de_nghi is not null then
      raise exception 'Bản nháp đang chờ duyệt — rút đề nghị trước khi sửa' using errcode = '55000', hint = 'LUAT_DANG_CHO_DUYET';
    end if;
    v_id := r.id; v_so := r.so_phien_ban; v_truoc := r.version;
    update public.luat_phien_ban set gia_tri = p_gia_tri, hieu_luc_tu = coalesce(p_hieu_luc_tu, hieu_luc_tu), version = version + 1 where id = r.id returning version into v_sau;
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id, request_id, version_truoc, version_sau)
  values (auth.uid(), 'luat_phien_ban', v_id::text, case when p_id is null then 'NHAP_TAO' else 'NHAP_SUA' end,
          jsonb_build_object('khoa', p_khoa, 'so_phien_ban', v_so, 'trang_thai_sau', 'nhap'), p_cong_ty, p_hst, v_toi, p_request_id, v_truoc, v_sau);
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', v_id, 'version', v_sau, 'trang_thai', 'nhap'));
end $$;

-- Đề nghị phát hành (quản trị HST). Nháp đã đề nghị thì khoá sửa.
create function public.luat_de_nghi(p_request_id uuid, p_id uuid, p_version int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi_hoac_chan(); r public.luat_phien_ban; v_cu jsonb; v_sau int;
begin
  select * into r from public.luat_phien_ban where id = p_id for update;
  if not found or not ('xem' = any (public.luat_quyen_cua_toi(r.he_sinh_thai_id, r.cong_ty_id))) then
    raise exception 'Không tìm thấy bản luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY';
  end if;
  if not ('soan' = any (public.luat_quyen_cua_toi(r.he_sinh_thai_id, r.cong_ty_id))) then
    raise exception 'Bạn không có quyền đề nghị phát hành luật' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'luat_de_nghi', r.cong_ty_id, jsonb_build_object('id', p_id, 'version', p_version), r.he_sinh_thai_id);
  if v_cu is not null then return v_cu; end if;
  if p_version is distinct from r.version then perform public.nem_lech_phien_ban(); end if;
  if r.trang_thai <> 'nhap' then raise exception 'Bản luật không còn là nháp' using errcode = '55000', hint = 'LUAT_TRANG_THAI_SAI'; end if;
  if r.nguoi_de_nghi is not null then raise exception 'Bản nháp đã được đề nghị' using errcode = '55000', hint = 'LUAT_DANG_CHO_DUYET'; end if;
  update public.luat_phien_ban set nguoi_de_nghi = v_toi, de_nghi_luc = now(), version = version + 1 where id = r.id returning version into v_sau;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id, request_id, version_truoc, version_sau)
  values (auth.uid(), 'luat_phien_ban', r.id::text, 'DE_NGHI',
          jsonb_build_object('khoa', r.khoa, 'so_phien_ban', r.so_phien_ban, 'trang_thai_truoc', 'nhap', 'trang_thai_sau', 'nhap'),
          r.cong_ty_id, r.he_sinh_thai_id, v_toi, p_request_id, r.version, v_sau);
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', r.id, 'version', v_sau, 'trang_thai', 'nhap'));
end $$;

-- Rút đề nghị: chỉ người đã đề nghị.
create function public.luat_rut_de_nghi(p_request_id uuid, p_id uuid, p_version int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi_hoac_chan(); r public.luat_phien_ban; v_cu jsonb; v_sau int;
begin
  select * into r from public.luat_phien_ban where id = p_id for update;
  if not found or not ('xem' = any (public.luat_quyen_cua_toi(r.he_sinh_thai_id, r.cong_ty_id))) then
    raise exception 'Không tìm thấy bản luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY';
  end if;
  if r.nguoi_de_nghi is distinct from v_toi then
    raise exception 'Chỉ người đã đề nghị mới rút được' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'luat_rut_de_nghi', r.cong_ty_id, jsonb_build_object('id', p_id, 'version', p_version), r.he_sinh_thai_id);
  if v_cu is not null then return v_cu; end if;
  if p_version is distinct from r.version then perform public.nem_lech_phien_ban(); end if;
  if r.trang_thai <> 'nhap' then raise exception 'Bản luật không còn là nháp' using errcode = '55000', hint = 'LUAT_TRANG_THAI_SAI'; end if;
  update public.luat_phien_ban set nguoi_de_nghi = null, de_nghi_luc = null, version = version + 1 where id = r.id returning version into v_sau;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id, request_id, version_truoc, version_sau)
  values (auth.uid(), 'luat_phien_ban', r.id::text, 'RUT_DE_NGHI',
          jsonb_build_object('khoa', r.khoa, 'so_phien_ban', r.so_phien_ban, 'trang_thai_truoc', 'nhap', 'trang_thai_sau', 'nhap'),
          r.cong_ty_id, r.he_sinh_thai_id, v_toi, p_request_id, r.version, v_sau);
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', r.id, 'version', v_sau, 'trang_thai', 'nhap'));
end $$;

-- Phát hành. Khoá thường: quản trị HST. Khoá nhạy: người giữ ủy quyền, KHÁC người đề nghị, kèm điểm chốt tu_hop {ly, tinh, ...}.
create function public.luat_phat_hanh(p_request_id uuid, p_id uuid, p_version int, p_tu_hop jsonb default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_toi uuid := public.toi_hoac_chan(); r public.luat_phien_ban; k public.luat_khoa; v_cu jsonb; v_sau int; v_nhay boolean;
  v_q text[]; v_in jsonb := coalesce(p_tu_hop, '{}'::jsonb); v_ly text; v_tinh text; v_ly_id uuid; v_tinh_id uuid; v_tu jsonb := null; v_truoc uuid; x text;
begin
  -- khoá advisory theo (HST, công ty, khoá) trước khi khoá dòng: hai người phát hành cùng khoá chạy lần lượt
  select * into r from public.luat_phien_ban where id = p_id;
  if found then
    perform pg_advisory_xact_lock(hashtextextended('luat:' || r.he_sinh_thai_id::text || ':' || coalesce(r.cong_ty_id::text, '-') || ':' || r.khoa, 0));
    select * into r from public.luat_phien_ban where id = p_id for update;
  end if;
  if not found then raise exception 'Không tìm thấy bản luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY'; end if;
  v_q := public.luat_quyen_cua_toi(r.he_sinh_thai_id, r.cong_ty_id);
  if not ('xem' = any (v_q)) then raise exception 'Không tìm thấy bản luật' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY'; end if;
  select * into k from public.luat_khoa where ma = r.khoa;
  v_nhay := public.luat_la_nhay(r.khoa);   -- một nguồn sự thật cho khoá nhạy
  if not (case when v_nhay then 'phat_hanh_nhay' else 'phat_hanh_thuong' end = any (v_q)) then
    raise exception 'Bạn không có quyền phát hành luật này' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  v_cu := public.yeu_cau_bat_dau(p_request_id, 'luat_phat_hanh', r.cong_ty_id, jsonb_build_object('id', p_id, 'version', p_version, 'tu_hop', p_tu_hop), r.he_sinh_thai_id);
  if v_cu is not null then return v_cu; end if;
  if p_version is distinct from r.version then perform public.nem_lech_phien_ban(); end if;
  if r.trang_thai <> 'nhap' then raise exception 'Bản luật không còn là nháp' using errcode = '55000', hint = 'LUAT_TRANG_THAI_SAI'; end if;

  if v_nhay then
    if r.nguoi_de_nghi is null or r.nguoi_de_nghi = v_toi then
      raise exception 'Khoá luật nhạy cần một người đề nghị và một người khác phát hành' using errcode = '55000', hint = 'LUAT_CUNG_NGUOI';
    end if;
    if not exists (select 1 from public.quan_tri_he_sinh_thai q join public.nhan_vien n on n.id = q.nhan_vien_id
                   where q.nhan_vien_id = r.nguoi_de_nghi and q.he_sinh_thai_id = r.he_sinh_thai_id and n.trang_thai <> 'nghi_viec') then
      raise exception 'Người đề nghị không còn quyền — đề nghị lại' using errcode = '55000', hint = 'LUAT_DE_NGHI_MAT_QUYEN';
    end if;
  end if;
  if not public.luat_gia_tri_hop_le(k.kieu_gia_tri, r.gia_tri, k.gia_tri_min, k.gia_tri_max) then
    raise exception 'Giá trị không còn đúng kiểu của khoá luật' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  -- R5: không lùi so hôm nay (giờ VN), không lùi so bản đã phát hành cùng phạm vi + khoá
  if r.hieu_luc_tu < public.ngay_vn() or exists (
       select 1 from public.luat_phien_ban b where b.he_sinh_thai_id = r.he_sinh_thai_id and b.cong_ty_id is not distinct from r.cong_ty_id
         and b.khoa = r.khoa and b.trang_thai = 'da_phat_hanh' and (b.so_phien_ban >= r.so_phien_ban or b.hieu_luc_tu >= r.hieu_luc_tu)) then
    raise exception 'Ngày hiệu lực không được trước hôm nay hoặc trước / bằng bản đã phát hành' using errcode = 'P0001', hint = 'LUAT_HIEU_LUC_SAI';
  end if;

  if v_nhay then
    if jsonb_typeof(v_in) <> 'object' or exists (select 1 from jsonb_object_keys(v_in) a
                                                where a not in ('ly', 'tinh', 'phap', 'san_tinh', 'le', 'phap_can_cu', 'le_can_cu')) then
      raise exception 'Điểm chốt có khoá không được nhận' using errcode = 'P0001', hint = 'CHOT_THIEU_TU_HOP';
    end if;
    if jsonb_typeof(v_in -> 'ly') is distinct from 'string' or jsonb_typeof(v_in -> 'tinh') is distinct from 'string'
       or btrim(v_in ->> 'ly') = '' or btrim(v_in ->> 'tinh') = '' or length(v_in ->> 'ly') > 300 or length(v_in ->> 'tinh') > 300 then
      raise exception 'Điểm chốt phải có lý và tình (không trống, tối đa 300 ký tự)' using errcode = 'P0001', hint = 'CHOT_THIEU_TU_HOP';
    end if;
    v_ly := btrim(v_in ->> 'ly'); v_tinh := btrim(v_in ->> 'tinh');
    if cardinality(public.chua_du_lieu_ca_nhan(v_ly || ' | ' || v_tinh)) > 0 or (v_ly || ' ' || v_tinh) ~ '[0-9]{9,}' then
      raise exception 'Không ghi email, số điện thoại hay dãy số dài vào lý do' using errcode = 'P0001', hint = 'CO_PII_TRONG_O_CHU';
    end if;
    if (v_in ? 'phap' and v_in ->> 'phap' is distinct from 'dat') then
      raise exception 'Điểm chốt pháp phải là "dat"' using errcode = 'P0001', hint = 'CHOT_THIEU_TU_HOP';
    end if;
    foreach x in array array['san_tinh', 'le', 'phap_can_cu', 'le_can_cu'] loop
      if v_in ? x and (jsonb_typeof(v_in -> x) <> 'string' or (v_in ->> x) !~ '^[a-z][a-z0-9_.:-]{0,59}$') then
        raise exception 'Điểm chốt sai dạng' using errcode = 'P0001', hint = 'AUDIT_METADATA_KHONG_HOP_LE';
      end if;
    end loop;
    insert into public.luat_ghi_chu (he_sinh_thai_id, cong_ty_id, loai, noi_dung, tao_boi) values (r.he_sinh_thai_id, r.cong_ty_id, 'ly', v_ly, v_toi) returning id into v_ly_id;
    insert into public.luat_ghi_chu (he_sinh_thai_id, cong_ty_id, loai, noi_dung, tao_boi) values (r.he_sinh_thai_id, r.cong_ty_id, 'tinh', v_tinh, v_toi) returning id into v_tinh_id;
    v_tu := jsonb_build_object('phien_ban', 1, 'phap', 'dat', 'san_tinh', coalesce(v_in ->> 'san_tinh', 'dat'), 'le', coalesce(v_in ->> 'le', 'dung_luat'),
              'de_xuat_boi', 'nguoi', 'rule_versions', jsonb_build_object(r.khoa, r.so_phien_ban), 'ly_note_id', v_ly_id, 'tinh_note_id', v_tinh_id)
         || case when v_in ? 'phap_can_cu' then jsonb_build_object('phap_can_cu', v_in -> 'phap_can_cu') else '{}'::jsonb end
         || case when v_in ? 'le_can_cu' then jsonb_build_object('le_can_cu', v_in -> 'le_can_cu') else '{}'::jsonb end;
    if not public.luat_tu_hop_hop_le(v_tu) then
      raise exception 'Điểm chốt sai dạng' using errcode = 'P0001', hint = 'AUDIT_METADATA_KHONG_HOP_LE';
    end if;
  elsif p_tu_hop is not null and p_tu_hop <> '{}'::jsonb then
    raise exception 'Khoá luật thường không có điểm chốt' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;

  select b.id into v_truoc from public.luat_phien_ban b
  where b.he_sinh_thai_id = r.he_sinh_thai_id and b.cong_ty_id is not distinct from r.cong_ty_id and b.khoa = r.khoa and b.trang_thai = 'da_phat_hanh'
  order by b.so_phien_ban desc limit 1;
  perform set_config('app.luat_phat_hanh', r.id::text, true);
  update public.luat_phien_ban set trang_thai = 'da_phat_hanh', nguoi_phat_hanh = v_toi, phat_hanh_luc = now(), tu_hop = v_tu,
    thay_cho_id = v_truoc, version = version + 1 where id = r.id returning version into v_sau;
  perform set_config('app.luat_phat_hanh', '', true);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id, request_id, version_truoc, version_sau)
  values (auth.uid(), 'luat_phien_ban', r.id::text, 'PHAT_HANH',
          jsonb_build_object('khoa', r.khoa, 'so_phien_ban', r.so_phien_ban, 'trang_thai_truoc', 'nhap', 'trang_thai_sau', 'da_phat_hanh'),
          r.cong_ty_id, r.he_sinh_thai_id, v_toi, p_request_id, r.version, v_sau);
  return public.yeu_cau_xong(p_request_id, jsonb_build_object('id', r.id, 'version', v_sau, 'trang_thai', 'da_phat_hanh'));
end $$;

-- ═════════════ 6. Cửa đọc (phân trang, có trần; chỉ đọc) ═════════════
-- Luật hiệu lực tại ngày X cho người dùng (có kiểm quyền). Thiếu luật → 55000 như luat_doc.
create function public.luat_hieu_luc(p_khoa text, p_cong_ty uuid, p_ngay date default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_hst uuid;
begin
  perform public.toi_hoac_chan();
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  if v_hst is null or not ('doc' = any (public.luat_quyen_cua_toi(v_hst, p_cong_ty))) then
    raise exception 'Không tìm thấy công ty' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY';
  end if;
  return public.luat_doc(p_khoa, p_cong_ty, p_ngay);
end $$;

-- Khả năng của tôi: người đủ quyền nhận cờ true; người không đủ nhận false, không lỗi.
create function public.luat_kha_nang() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi_hoac_chan(); v_qt uuid[]; v_uq uuid[];
begin
  v_qt := array(select public.hst_toi_quan_tri());
  v_uq := array(select u.he_sinh_thai_id from public.luat_uy_quyen u
                where u.nhan_vien_id = v_toi and u.loai = 'phat_hanh_nhay' and u.revoked_at is null and u.hieu_luc_tu <= public.ngay_vn());
  return jsonb_build_object('xem', cardinality(v_qt) + cardinality(v_uq) > 0, 'soan', cardinality(v_qt) > 0,
    'phat_hanh_thuong', cardinality(v_qt) > 0, 'phat_hanh_nhay_cam', cardinality(v_uq) > 0,
    'he_sinh_thai_soan', to_jsonb(v_qt), 'he_sinh_thai_phat_hanh_nhay', to_jsonb(v_uq));
end $$;

-- Danh sách khoá của một phạm vi (HST hoặc công ty): luật đang hiệu lực + bản nháp. Mặc định 25, tối đa 100, con trỏ next = after.
create function public.luat_khoa_doc(p_hst uuid, p_cong_ty uuid default null, p_mien text default null, p_loc text default null,
                                     p_ngay date default null, p_gioi_han int default null, p_after text default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi_hoac_chan(); v_n int := coalesce(p_gioi_han, 25); v_ngay date := coalesce(p_ngay, public.ngay_vn()); v jsonb;
begin
  if not ('xem' = any (public.luat_quyen_cua_toi(p_hst, p_cong_ty))) then
    raise exception 'Bạn không có quyền xem sổ luật' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  if p_cong_ty is not null and not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id = p_hst) then
    raise exception 'Không tìm thấy công ty' using errcode = 'P0002', hint = 'LUAT_KHONG_TIM_THAY';
  end if;
  if v_n < 1 or v_n > 100 or p_loc not in ('co_nhap', 'cho_duyet') then
    raise exception 'Tham số trang hoặc bộ lọc không hợp lệ' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  select coalesce(jsonb_agg(to_jsonb(d) order by d.ma), '[]') into v from (
    select * from (
      select k.ma, k.kieu_gia_tri, k.anh_huong, k.la_luat_cung,
        (select jsonb_build_object('so_phien_ban', h.so_phien_ban, 'hieu_luc_tu', h.hieu_luc_tu, 'gia_tri', h.gia_tri)
           from public.luat_phien_ban h where h.he_sinh_thai_id = p_hst and h.cong_ty_id is not distinct from p_cong_ty and h.khoa = k.ma
            and h.trang_thai = 'da_phat_hanh' and h.hieu_luc_tu <= v_ngay order by h.so_phien_ban desc limit 1) as hieu_luc,
        (select jsonb_build_object('id', n.id, 'so_phien_ban', n.so_phien_ban, 'version', n.version, 'hieu_luc_tu', n.hieu_luc_tu,
                                   'cho_duyet', n.nguoi_de_nghi is not null, 'toi_de_nghi', n.nguoi_de_nghi = v_toi)
           from public.luat_phien_ban n where n.he_sinh_thai_id = p_hst and n.cong_ty_id is not distinct from p_cong_ty and n.khoa = k.ma
            and n.trang_thai = 'nhap') as nhap
      from public.luat_khoa k
      where (p_mien is null or split_part(k.ma, '.', 1) = p_mien) and (p_after is null or k.ma > p_after)) x
    where p_loc is null or (p_loc = 'co_nhap' and x.nhap is not null) or (p_loc = 'cho_duyet' and (x.nhap ->> 'cho_duyet')::boolean)
    order by x.ma limit v_n + 1) d;
  if jsonb_array_length(v) > v_n then
    v := v - v_n;
    return jsonb_build_object('du_lieu', v, 'con_nua', true, 'next', jsonb_build_object('after', v -> (v_n - 1) -> 'ma'));
  end if;
  return jsonb_build_object('du_lieu', v, 'con_nua', false, 'next', null);
end $$;

-- Lịch sử phiên bản của một khoá + phạm vi (nháp và đã phát hành). Không lộ tên / mã người.
create function public.luat_ban_doc(p_hst uuid, p_cong_ty uuid, p_khoa text, p_gioi_han int default null, p_offset int default 0) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_n int := coalesce(p_gioi_han, 25); v_o int := coalesce(p_offset, 0); v jsonb;
begin
  perform public.toi_hoac_chan();
  if not ('xem' = any (public.luat_quyen_cua_toi(p_hst, p_cong_ty))) then
    raise exception 'Bạn không có quyền xem sổ luật' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  if v_n < 1 or v_n > 100 or v_o < 0 or v_o > 100000 then
    raise exception 'Tham số trang không hợp lệ' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  select coalesce(jsonb_agg(to_jsonb(d) order by d.so_phien_ban desc), '[]') into v from (
    select b.id, b.so_phien_ban, b.version, b.trang_thai, b.hieu_luc_tu, b.nguoi_de_nghi is not null as cho_duyet, b.phat_hanh_luc, b.gia_tri
    from public.luat_phien_ban b where b.he_sinh_thai_id = p_hst and b.cong_ty_id is not distinct from p_cong_ty and b.khoa = p_khoa
    order by b.so_phien_ban desc offset v_o limit v_n + 1) d;
  if jsonb_array_length(v) > v_n then
    return jsonb_build_object('du_lieu', v - v_n, 'con_nua', true, 'next', jsonb_build_object('offset', v_o + v_n));
  end if;
  return jsonb_build_object('du_lieu', v, 'con_nua', false, 'next', null);
end $$;

-- Thiếu luật: các cặp (khoá, công ty đang hoạt động) chưa có luật hiệu lực tại ngày X, trừ khoá luật cứng và miền kpi. Chỉ cấp HST.
create function public.luat_thieu_doc(p_hst uuid, p_ngay date default null, p_gioi_han int default null,
                                      p_after_ma text default null, p_after_cong_ty uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_n int := coalesce(p_gioi_han, 25); v_ngay date := coalesce(p_ngay, public.ngay_vn()); v jsonb; v_tong int;
begin
  perform public.toi_hoac_chan();
  if not ('xem' = any (public.luat_quyen_cua_toi(p_hst, null))) then
    raise exception 'Bạn không có quyền xem sổ luật' using errcode = '42501', hint = 'LUAT_KHONG_QUYEN';
  end if;
  if v_n < 1 or v_n > 100 then
    raise exception 'Tham số trang không hợp lệ' using errcode = 'P0001', hint = 'LUAT_DAU_VAO_SAI';
  end if;
  select count(*) into v_tong from public.luat_khoa k join public.cong_ty c on c.he_sinh_thai_id = p_hst and c.dang_hoat_dong
  where not k.la_luat_cung and split_part(k.ma, '.', 1) <> 'kpi' and not exists (
    select 1 from public.luat_phien_ban b where b.he_sinh_thai_id = p_hst and b.khoa = k.ma and b.trang_thai = 'da_phat_hanh'
      and b.hieu_luc_tu <= v_ngay and (b.cong_ty_id = c.id or b.cong_ty_id is null));
  select coalesce(jsonb_agg(jsonb_build_object('khoa', d.ma, 'cong_ty_id', d.cid) order by d.ma, d.cid), '[]') into v from (
    select k.ma, c.id as cid from public.luat_khoa k join public.cong_ty c on c.he_sinh_thai_id = p_hst and c.dang_hoat_dong
    where not k.la_luat_cung and split_part(k.ma, '.', 1) <> 'kpi'
      and (p_after_ma is null or (k.ma, c.id) > (p_after_ma, coalesce(p_after_cong_ty, '00000000-0000-0000-0000-000000000000'::uuid)))
      and not exists (select 1 from public.luat_phien_ban b where b.he_sinh_thai_id = p_hst and b.khoa = k.ma and b.trang_thai = 'da_phat_hanh'
                        and b.hieu_luc_tu <= v_ngay and (b.cong_ty_id = c.id or b.cong_ty_id is null))
    order by k.ma, c.id limit v_n + 1) d;
  if jsonb_array_length(v) > v_n then
    v := v - v_n;
    return jsonb_build_object('tong', v_tong, 'du_lieu', v, 'con_nua', true,
      'next', jsonb_build_object('after_ma', v -> (v_n - 1) ->> 'khoa', 'after_cong_ty', v -> (v_n - 1) ->> 'cong_ty_id'));
  end if;
  return jsonb_build_object('tong', v_tong, 'du_lieu', v, 'con_nua', false, 'next', null);
end $$;

-- ═════════════ 7. Quyền thực thi ═════════════
-- nội bộ: client không gọi trực tiếp (kể cả hàm trigger)
revoke execute on function public.chan_doi_bat_bien(), public.chan_doi_ghi_mot_lan(), public.chan_chi_ghi_them(), public.luat_pb_bao_ve(),
  public.ngay_vn(), public.luat_tu_hop_hop_le(jsonb), public.luat_gia_tri_hop_le(text, jsonb, numeric, numeric),
  public.luat_la_nhay(text), public.luat_co_uy_quyen(uuid, uuid, uuid, text), public.luat_quyen_cua_toi(uuid, uuid),
  public.luat_doc(text, uuid, date), public.luat_bat_buoc(text, uuid, date) from public, anon, authenticated;
-- cửa: người dùng gọi bằng token (toi())
revoke execute on function public.luat_nhap(uuid, uuid, uuid, text, jsonb, date, uuid, int), public.luat_de_nghi(uuid, uuid, int),
  public.luat_rut_de_nghi(uuid, uuid, int), public.luat_phat_hanh(uuid, uuid, int, jsonb), public.luat_hieu_luc(text, uuid, date),
  public.luat_kha_nang(), public.luat_khoa_doc(uuid, uuid, text, text, date, int, text), public.luat_ban_doc(uuid, uuid, text, int, int),
  public.luat_thieu_doc(uuid, date, int, text, uuid) from public, anon;
grant execute on function public.luat_nhap(uuid, uuid, uuid, text, jsonb, date, uuid, int), public.luat_de_nghi(uuid, uuid, int),
  public.luat_rut_de_nghi(uuid, uuid, int), public.luat_phat_hanh(uuid, uuid, int, jsonb), public.luat_hieu_luc(text, uuid, date),
  public.luat_kha_nang(), public.luat_khoa_doc(uuid, uuid, text, text, date, int, text), public.luat_ban_doc(uuid, uuid, text, int, int),
  public.luat_thieu_doc(uuid, date, int, text, uuid) to authenticated;

insert into public.schema_migrations (ten) values ('596_luat_co_phien_ban');
commit;
