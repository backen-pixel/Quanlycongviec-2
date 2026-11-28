-- 264: ERP ĐỢT 3 — THU MUA + KHO (docs/18 §4 Đợt 3).
--   Bảng riêng (không dùng doi_tac / chung_tu như kế hoạch): doi_tac đang được nhiều hàm khách hàng đọc không lọc loại → NCC sẽ lẫn vào
--   danh sách khách; chung_tu bắt buộc gắn một thẻ CRM và quyền theo thẻ, còn đơn mua gom vật tư nhiều thẻ, quyền theo công ty.
--   · nha_cung_cap: NCC của công ty (thu_mua.xem đọc, thu_mua.tao ghi).
--   · yeu_cau_vat_tu: vật tư cần mua cho thẻ Sản xuất (quyền sửa thẻ tạo / huỷ). cho_mua → da_dat (đơn mua gửi) → da_ve (nhận đủ) | huy.
--     Người có quyền thu_mua.tao của công ty được báo khi có yêu cầu; người tạo yêu cầu được báo khi đặt mua / hàng về.
--   · don_mua + don_mua_dong: số DM-00001 theo công ty; nhap → da_gui (thu_mua.duyet) → ncc_xac_nhan → ve_mot_phan → da_ve | huy (duyệt + lý do,
--     chưa nhận gì). Giá đơn mua chỉ trả cho người có thu_mua.xem (thủ kho thấy số lượng để nhận hàng).
--   · kho + kho_phat_sinh: sổ GHI THÊM, KHÔNG SỬA (trigger chặn update / delete): nhập (nhận hàng đơn mua), xuất (cho thẻ Sản xuất), điều chỉnh
--     (kiểm kê). Tồn = cộng sổ. Giá xuất / điều chỉnh = bình quân gia quyền di động tại thời điểm ghi (docs/09 Q3 mặc định). Không cho tồn âm.
--   · Quyền mới (theo công ty): thu_mua.xem / .tao / .duyet, kho.xem / .nhap_xuat / .kiem_ke. Vai trò mẫu Mua hàng, Thủ kho; Quản lý công ty có đủ;
--     Quản đốc xưởng xem tồn kho.
--   · ds_ban_ghi: cho_vat_tu cho thẻ Sản xuất. tra_ton_kho / tra_vat_tu_cho cho công cụ AI / MCP.
--   Mọi bảng KHÔNG policy (RLS bật), chỉ qua hàm. Hoàn tác: 264_thu_mua_kho_rollback.sql.
begin;

-- ═════════════ Bảng ═════════════
create table public.nha_cung_cap (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  ten text not null check (length(trim(ten)) between 1 and 200),
  sdt text check (sdt ~ '^\+?[0-9]{8,15}$'),
  email text check (length(email) <= 200),
  ma_so_thue text check (ma_so_thue ~ '^([0-9]{10}(-[0-9]{3})?|[0-9]{12})$'),
  dia_chi text check (length(dia_chi) <= 500),
  ghi_chu text check (length(ghi_chu) <= 2000),
  dang_dung boolean not null default true,
  tao_boi uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now()
);
create index nha_cung_cap_cong_ty_idx on public.nha_cung_cap (cong_ty_id, ten);

create table public.kho (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  ten text not null check (length(trim(ten)) between 1 and 120),
  dia_chi text check (length(dia_chi) <= 500),
  dang_dung boolean not null default true,
  tao_luc timestamptz not null default now()
);

create table public.don_mua (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  so int not null,
  ncc_id uuid references public.nha_cung_cap(id),
  kho_id uuid references public.kho(id),
  trang_thai text not null default 'nhap' check (trang_thai in ('nhap', 'da_gui', 'ncc_xac_nhan', 've_mot_phan', 'da_ve', 'huy')),
  ngay date not null default (now() at time zone 'Asia/Ho_Chi_Minh')::date,
  ngay_hen_giao date,
  ghi_chu text check (length(ghi_chu) <= 2000),
  ly_do_huy text check (length(ly_do_huy) <= 500),
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now(),
  unique (cong_ty_id, so)
);

create table public.yeu_cau_vat_tu (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  hang_hoa_id uuid references public.hang_hoa(id),
  ten text not null check (length(trim(ten)) between 1 and 300),
  don_vi text check (length(don_vi) <= 30),
  so_luong numeric not null check (so_luong > 0 and so_luong < 1e9),
  can_ngay date,
  ghi_chu text check (length(ghi_chu) <= 1000),
  trang_thai text not null default 'cho_mua' check (trang_thai in ('cho_mua', 'da_dat', 'da_ve', 'huy')),
  ly_do_huy text check (length(ly_do_huy) <= 500),
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now()
);
create index yeu_cau_vat_tu_the_idx on public.yeu_cau_vat_tu (ban_ghi_id);
create index yeu_cau_vat_tu_cho_idx on public.yeu_cau_vat_tu (cong_ty_id) where trang_thai in ('cho_mua', 'da_dat');

create table public.don_mua_dong (
  id uuid primary key default gen_random_uuid(),
  don_mua_id uuid not null references public.don_mua(id) on delete cascade,
  thu_tu int not null,
  hang_hoa_id uuid references public.hang_hoa(id),
  ten text not null check (length(trim(ten)) between 1 and 300),
  don_vi text check (length(don_vi) <= 30),
  so_luong numeric not null check (so_luong > 0 and so_luong < 1e9),
  don_gia numeric not null default 0 check (don_gia >= 0 and don_gia < 1e13),
  da_nhan numeric not null default 0 check (da_nhan >= 0 and da_nhan <= so_luong),
  yeu_cau_id uuid references public.yeu_cau_vat_tu(id)
);
create index don_mua_dong_don_idx on public.don_mua_dong (don_mua_id);
create index don_mua_dong_yeu_cau_idx on public.don_mua_dong (yeu_cau_id) where yeu_cau_id is not null;

create table public.kho_phat_sinh (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id),
  cong_ty_id uuid not null references public.cong_ty(id),
  kho_id uuid not null references public.kho(id),
  hang_hoa_id uuid not null references public.hang_hoa(id),
  loai text not null check (loai in ('nhap', 'xuat', 'dieu_chinh')),
  -- nhập / xuất: số dương; điều chỉnh: có dấu (thực tế − sổ)
  so_luong numeric not null check (so_luong <> 0 and abs(so_luong) < 1e9 and (loai = 'dieu_chinh' or so_luong > 0)),
  don_gia numeric not null default 0 check (don_gia >= 0),
  ban_ghi_id uuid references public.ban_ghi(id),
  don_mua_dong_id uuid references public.don_mua_dong(id),
  ghi_chu text check (length(ghi_chu) <= 500),
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default clock_timestamp()   -- nhiều dòng một lần ghi vẫn giữ thứ tự trong sổ
);
create index kho_phat_sinh_ton_idx on public.kho_phat_sinh (kho_id, hang_hoa_id);
create index kho_phat_sinh_the_idx on public.kho_phat_sinh (ban_ghi_id) where ban_ghi_id is not null;

-- sổ kho ghi thêm, không sửa: sai thì ghi dòng điều chỉnh
create function public.chan_sua_so_kho() returns trigger language plpgsql set search_path to '' as $function$
begin raise exception 'Sổ kho chỉ ghi thêm — sai thì ghi phiếu điều chỉnh'; end $function$;
create trigger chan_sua_so_kho before update or delete on public.kho_phat_sinh for each row execute function public.chan_sua_so_kho();

alter table public.nha_cung_cap enable row level security;
alter table public.kho enable row level security;
alter table public.don_mua enable row level security;
alter table public.don_mua_dong enable row level security;
alter table public.yeu_cau_vat_tu enable row level security;
alter table public.kho_phat_sinh enable row level security;
revoke all on public.nha_cung_cap, public.kho, public.don_mua, public.don_mua_dong, public.yeu_cau_vat_tu, public.kho_phat_sinh from anon, authenticated;

-- ═════════════ Quyền + vai trò ═════════════
insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu, ap_pham_vi, module) values
  ('thu_mua.xem', 'Thu mua – Kho', 'Xem thu mua', 'Xem yêu cầu vật tư, đơn mua (kèm giá), nhà cung cấp', 300, false, null),
  ('thu_mua.tao', 'Thu mua – Kho', 'Lập đơn mua', 'Thêm nhà cung cấp, lập / sửa đơn mua nháp, ghi NCC xác nhận', 301, false, null),
  ('thu_mua.duyet', 'Thu mua – Kho', 'Duyệt đơn mua', 'Gửi đơn mua cho NCC, huỷ đơn mua', 302, false, null),
  ('kho.xem', 'Thu mua – Kho', 'Xem kho', 'Xem tồn kho, sổ kho, đơn mua chờ nhận (không giá)', 310, false, null),
  ('kho.nhap_xuat', 'Thu mua – Kho', 'Nhập / xuất kho', 'Nhận hàng đơn mua vào kho, xuất vật tư cho thẻ Sản xuất', 311, false, null),
  ('kho.kiem_ke', 'Thu mua – Kho', 'Kiểm kê / quản lý kho', 'Thêm kho, ghi phiếu điều chỉnh kiểm kê', 312, false, null);

insert into public.vai_tro_mau (ma, ten, mo_ta, thu_tu) values
  ('mua_hang', 'Mua hàng', 'Thu mua: xử lý yêu cầu vật tư, nhà cung cấp, lập / gửi đơn mua; xem tồn kho. Không thấy CRM.', 64),
  ('thu_kho', 'Thủ kho', 'Kho: nhận hàng đơn mua, xuất vật tư cho xưởng, kiểm kê. Không thấy giá mua, không thấy CRM.', 65)
on conflict (ma) do nothing;
create temp table q264 (vai_tro text, quyen text, pham_vi text) on commit drop;
insert into q264
select v.ma, q.quyen, q.pham_vi from (values ('mua_hang'), ('thu_kho')) v(ma)
cross join public.vai_tro_quyen_mau q
where q.vai_tro = 'nhan_vien' and q.quyen not in (select ma from public.quyen where module in ('crm', 'marketing', 'san_xuat', 'ldvc'));
insert into q264 select 'mua_hang', x, 'cong_ty' from unnest(array['thu_mua.xem', 'thu_mua.tao', 'thu_mua.duyet', 'kho.xem']) x;
insert into q264 select 'thu_kho', x, 'cong_ty' from unnest(array['kho.xem', 'kho.nhap_xuat', 'kho.kiem_ke']) x;
insert into q264 select 'quan_tri', x, 'cong_ty' from unnest(array['thu_mua.xem', 'thu_mua.tao', 'thu_mua.duyet', 'kho.xem', 'kho.nhap_xuat', 'kho.kiem_ke']) x;
insert into q264 values ('quan_doc_xuong', 'kho.xem', 'cong_ty');
insert into public.vai_tro_quyen_mau (vai_tro, quyen, pham_vi) select vai_tro, quyen, pham_vi from q264 on conflict do nothing;
insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu)
select h.id, m.ma, m.ten, m.mo_ta, true, m.thu_tu from public.he_sinh_thai h cross join public.vai_tro_mau m
where m.ma in ('mua_hang', 'thu_kho') on conflict do nothing;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
select v.he_sinh_thai_id, q.vai_tro, q.quyen, q.pham_vi from q264 q join public.vai_tro v on v.ma = q.vai_tro on conflict do nothing;

-- ═════════════ Hàm phụ ═════════════
create function public.kiem_quyen_ct(p_cong_ty uuid, p_quyen text, p_bao text) returns void
language plpgsql stable security definer set search_path to '' as $function$
begin
  if p_cong_ty is null or not public.co_quyen(p_cong_ty, p_quyen) then raise exception '%', p_bao using errcode = '42501'; end if;
end $function$;
-- người đang làm ở công ty có quyền (để gửi thông báo)
create function public.nguoi_co_quyen(p_cong_ty uuid, p_quyen text) returns setof uuid
language sql stable security definer set search_path to '' as $function$
  select distinct tv.nhan_vien_id from public.thanh_vien tv
  where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date)
    and public.pham_vi_hieu_luc(tv.he_sinh_thai_id, tv.vai_tro, tv.nhan_vien_id, tv.cong_ty_id, p_quyen) is not null
$function$;
-- hàng hoá dùng được ở công ty (hàng của công ty hoặc hàng chung HST)
create function public.hang_cua_ct(p_hang uuid, p_cong_ty uuid) returns boolean
language sql stable security definer set search_path to '' as $function$
  select exists (select 1 from public.hang_hoa h join public.cong_ty c on c.id = p_cong_ty
                 where h.id = p_hang and h.he_sinh_thai_id = c.he_sinh_thai_id and (h.cong_ty_id is null or h.cong_ty_id = p_cong_ty))
$function$;
-- tồn + giá trị tồn của một mặt hàng ở một kho (bình quân di động: xuất / điều chỉnh ghi theo giá bình quân lúc ghi)
create function public.ton_mot(p_kho uuid, p_hang uuid, out so_luong numeric, out gia_tri numeric)
language sql stable security definer set search_path to '' as $function$
  select coalesce(sum(case loai when 'xuat' then -k.so_luong else k.so_luong end), 0),
         coalesce(sum(case loai when 'xuat' then -k.so_luong else k.so_luong end * k.don_gia), 0)
  from public.kho_phat_sinh k where k.kho_id = p_kho and k.hang_hoa_id = p_hang
$function$;
create function public.ma_don_mua(p_so int) returns text language sql immutable as $$ select 'DM-' || lpad(p_so::text, 5, '0') $$;

-- ═════════════ Nhà cung cấp, kho ═════════════
create function public.ds_ncc(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.xem', 'Cần quyền xem thu mua');
  return (select coalesce(jsonb_agg(to_jsonb(n) - 'he_sinh_thai_id' - 'cong_ty_id' order by n.dang_dung desc, n.ten), '[]') from public.nha_cung_cap n where n.cong_ty_id = p_cong_ty);
end $function$;
create function public.luu_ncc(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_id uuid;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.tao', 'Cần quyền lập đơn mua để sửa nhà cung cấp');
  if p_id is null then
    insert into public.nha_cung_cap (he_sinh_thai_id, cong_ty_id, ten, sdt, email, ma_so_thue, dia_chi, ghi_chu, tao_boi)
    select c.he_sinh_thai_id, p_cong_ty, trim(p_du_lieu ->> 'ten'), nullif(p_du_lieu ->> 'sdt', ''), nullif(p_du_lieu ->> 'email', ''),
           nullif(p_du_lieu ->> 'ma_so_thue', ''), nullif(p_du_lieu ->> 'dia_chi', ''), nullif(p_du_lieu ->> 'ghi_chu', ''), public.toi()
    from public.cong_ty c where c.id = p_cong_ty returning id into v_id;
  else
    update public.nha_cung_cap set ten = coalesce(trim(p_du_lieu ->> 'ten'), ten),
      sdt = case when p_du_lieu ? 'sdt' then nullif(p_du_lieu ->> 'sdt', '') else sdt end,
      email = case when p_du_lieu ? 'email' then nullif(p_du_lieu ->> 'email', '') else email end,
      ma_so_thue = case when p_du_lieu ? 'ma_so_thue' then nullif(p_du_lieu ->> 'ma_so_thue', '') else ma_so_thue end,
      dia_chi = case when p_du_lieu ? 'dia_chi' then nullif(p_du_lieu ->> 'dia_chi', '') else dia_chi end,
      ghi_chu = case when p_du_lieu ? 'ghi_chu' then nullif(p_du_lieu ->> 'ghi_chu', '') else ghi_chu end,
      dang_dung = coalesce((p_du_lieu ->> 'dang_dung')::boolean, dang_dung)
    where id = p_id and cong_ty_id = p_cong_ty returning id into v_id;
    if v_id is null then raise exception 'Không có nhà cung cấp này'; end if;
  end if;
  return v_id;
end $function$;

create function public.ds_kho(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  if not (public.co_quyen(p_cong_ty, 'kho.xem') or public.co_quyen(p_cong_ty, 'thu_mua.xem')) then
    raise exception 'Cần quyền xem kho' using errcode = '42501';
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'ten', k.ten, 'dia_chi', k.dia_chi, 'dang_dung', k.dang_dung) order by k.dang_dung desc, k.ten), '[]')
          from public.kho k where k.cong_ty_id = p_cong_ty);
end $function$;
create function public.luu_kho(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare v_id uuid;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'kho.kiem_ke', 'Cần quyền kiểm kê / quản lý kho');
  if p_id is null then
    insert into public.kho (he_sinh_thai_id, cong_ty_id, ten, dia_chi) select c.he_sinh_thai_id, p_cong_ty, trim(p_du_lieu ->> 'ten'), nullif(p_du_lieu ->> 'dia_chi', '')
    from public.cong_ty c where c.id = p_cong_ty returning id into v_id;
  else
    update public.kho set ten = coalesce(trim(p_du_lieu ->> 'ten'), ten),
      dia_chi = case when p_du_lieu ? 'dia_chi' then nullif(p_du_lieu ->> 'dia_chi', '') else dia_chi end,
      dang_dung = coalesce((p_du_lieu ->> 'dang_dung')::boolean, dang_dung)
    where id = p_id and cong_ty_id = p_cong_ty returning id into v_id;
    if v_id is null then raise exception 'Không có kho này'; end if;
  end if;
  return v_id;
end $function$;

-- ═════════════ Yêu cầu vật tư (từ thẻ Sản xuất) ═════════════
create function public.tao_yeu_cau_vat_tu(p_ban_ghi uuid, p_ds jsonb) returns int
language plpgsql security definer set search_path to '' as $function$
declare b public.ban_ghi; v jsonb; n int := 0; h public.hang_hoa; nv uuid;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Cần quyền sửa thẻ để yêu cầu vật tư' using errcode = '42501'; end if;
  if (select ma from public.module where id = b.module_id) <> 'san_xuat' then raise exception 'Yêu cầu vật tư từ thẻ Sản xuất'; end if;
  if b.ket_thuc_luc is not null then raise exception 'Thẻ đã kết thúc'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) not between 1 and 50 then raise exception 'Cần 1–50 dòng vật tư'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    h := null;
    if nullif(v ->> 'hang_hoa_id', '') is not null then
      if not public.hang_cua_ct((v ->> 'hang_hoa_id')::uuid, b.cong_ty_id) then raise exception 'Hàng hoá không thuộc công ty này'; end if;
      select * into h from public.hang_hoa where id = (v ->> 'hang_hoa_id')::uuid;
    end if;
    insert into public.yeu_cau_vat_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, hang_hoa_id, ten, don_vi, so_luong, can_ngay, ghi_chu, nguoi_tao)
    values (b.he_sinh_thai_id, b.cong_ty_id, p_ban_ghi, h.id, coalesce(nullif(trim(v ->> 'ten'), ''), h.ten), coalesce(nullif(v ->> 'don_vi', ''), h.don_vi),
            (v ->> 'so_luong')::numeric, nullif(v ->> 'can_ngay', '')::date, nullif(trim(v ->> 'ghi_chu'), ''), public.toi());
    n := n + 1;
  end loop;
  for nv in select public.nguoi_co_quyen(b.cong_ty_id, 'thu_mua.tao') loop
    continue when nv = public.toi();
    perform public.gui_thong_bao(b.he_sinh_thai_id, nv, n || ' vật tư cần mua cho ' || public.nhan_ban_ghi(b), p_ban_ghi);
  end loop;
  return n;
end $function$;

create function public.ds_yeu_cau_vat_tu(p_ban_ghi uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem thẻ này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'don_vi', y.don_vi, 'so_luong', y.so_luong, 'can_ngay', y.can_ngay,
      'ghi_chu', y.ghi_chu, 'trang_thai', y.trang_thai, 'ly_do_huy', y.ly_do_huy, 'tao_luc', y.tao_luc, 'nguoi_tao', nv.ho_ten,
      'don_mua', (select public.ma_don_mua(d.so) from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' limit 1))
    order by y.tao_luc), '[]')
    from public.yeu_cau_vat_tu y left join public.nhan_vien nv on nv.id = y.nguoi_tao where y.ban_ghi_id = p_ban_ghi);
end $function$;

create function public.huy_yeu_cau_vat_tu(p_id uuid, p_ly_do text) returns void
language plpgsql security definer set search_path to '' as $function$
declare y public.yeu_cau_vat_tu;
begin
  select * into y from public.yeu_cau_vat_tu where id = p_id for update;
  if not found or not (public.co_quyen_ban_ghi(y.ban_ghi_id, 'sua') or public.co_quyen(y.cong_ty_id, 'thu_mua.tao')) then
    raise exception 'Không có quyền huỷ yêu cầu này' using errcode = '42501';
  end if;
  if y.trang_thai <> 'cho_mua' then raise exception 'Chỉ huỷ được yêu cầu đang chờ mua'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
  if exists (select 1 from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = p_id and d.trang_thai = 'nhap') then
    raise exception 'Yêu cầu đang nằm trong đơn mua nháp — bỏ dòng khỏi đơn trước';
  end if;
  update public.yeu_cau_vat_tu set trang_thai = 'huy', ly_do_huy = left(trim(p_ly_do), 500), cap_nhat_luc = now() where id = p_id;
end $function$;

create function public.ds_yeu_cau_cho_mua(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.xem', 'Cần quyền xem thu mua');
  return (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'hang_hoa_id', y.hang_hoa_id, 'ten', y.ten, 'don_vi', y.don_vi, 'so_luong', y.so_luong,
      'can_ngay', y.can_ngay, 'ghi_chu', y.ghi_chu, 'nguoi_tao', nv.ho_ten, 'tao_luc', y.tao_luc, 'the_id', b.id, 'the_so', b.so, 'the', b.tieu_de, 'ngay_lap', b.ngay_lap,
      'trong_nhap', exists (select 1 from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.yeu_cau_id = y.id and d.trang_thai = 'nhap'))
    order by coalesce(y.can_ngay, b.ngay_lap), y.tao_luc), '[]')
    from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id left join public.nhan_vien nv on nv.id = y.nguoi_tao
    where y.cong_ty_id = p_cong_ty and y.trang_thai = 'cho_mua' and b.da_xoa_luc is null);
end $function$;

-- ═════════════ Đơn mua ═════════════
create function public.luu_don_mua(p_cong_ty uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; v jsonb; i int := 0; v_ncc uuid; v_kho uuid; y public.yeu_cau_vat_tu;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'thu_mua.tao', 'Cần quyền lập đơn mua');
  if p_du_lieu is null or jsonb_typeof(p_du_lieu) <> 'object' or jsonb_typeof(p_du_lieu -> 'dong') <> 'array' then raise exception 'Dữ liệu đơn mua không hợp lệ'; end if;
  if jsonb_array_length(p_du_lieu -> 'dong') not between 1 and 200 then raise exception 'Đơn mua cần 1–200 dòng'; end if;
  v_ncc := nullif(p_du_lieu ->> 'ncc_id', '')::uuid;
  v_kho := nullif(p_du_lieu ->> 'kho_id', '')::uuid;
  if v_ncc is not null and not exists (select 1 from public.nha_cung_cap where id = v_ncc and cong_ty_id = p_cong_ty) then raise exception 'Nhà cung cấp không thuộc công ty'; end if;
  if v_kho is not null and not exists (select 1 from public.kho where id = v_kho and cong_ty_id = p_cong_ty) then raise exception 'Kho không thuộc công ty'; end if;
  if p_id is null then
    perform pg_advisory_xact_lock(hashtext('don_mua' || p_cong_ty::text));
    insert into public.don_mua (he_sinh_thai_id, cong_ty_id, so, ncc_id, kho_id, ngay_hen_giao, ghi_chu, nguoi_tao)
    select c.he_sinh_thai_id, p_cong_ty, coalesce((select max(so) from public.don_mua where cong_ty_id = p_cong_ty), 0) + 1, v_ncc, v_kho,
           nullif(p_du_lieu ->> 'ngay_hen_giao', '')::date, nullif(trim(p_du_lieu ->> 'ghi_chu'), ''), public.toi()
    from public.cong_ty c where c.id = p_cong_ty returning * into d;
  else
    select * into d from public.don_mua where id = p_id and cong_ty_id = p_cong_ty for update;
    if not found then raise exception 'Không có đơn mua này'; end if;
    if d.trang_thai <> 'nhap' then raise exception 'Chỉ sửa được đơn mua nháp'; end if;
    update public.don_mua set ncc_id = v_ncc, kho_id = v_kho, ngay_hen_giao = nullif(p_du_lieu ->> 'ngay_hen_giao', '')::date,
      ghi_chu = nullif(trim(p_du_lieu ->> 'ghi_chu'), ''), cap_nhat_luc = now() where id = d.id;
    delete from public.don_mua_dong where don_mua_id = d.id;
  end if;
  for v in select * from jsonb_array_elements(p_du_lieu -> 'dong') loop
    i := i + 1;
    if nullif(v ->> 'hang_hoa_id', '') is not null and not public.hang_cua_ct((v ->> 'hang_hoa_id')::uuid, p_cong_ty) then raise exception 'Hàng hoá không thuộc công ty này'; end if;
    if nullif(v ->> 'yeu_cau_id', '') is not null then
      select * into y from public.yeu_cau_vat_tu where id = (v ->> 'yeu_cau_id')::uuid;
      if not found or y.cong_ty_id <> p_cong_ty or y.trang_thai <> 'cho_mua' then raise exception 'Yêu cầu vật tư "%" không còn chờ mua', coalesce(y.ten, '?'); end if;
      if exists (select 1 from public.don_mua_dong l join public.don_mua x on x.id = l.don_mua_id where l.yeu_cau_id = y.id and x.trang_thai <> 'huy') then
        raise exception 'Yêu cầu vật tư "%" đã nằm trong đơn mua khác', y.ten;
      end if;
    end if;
    insert into public.don_mua_dong (don_mua_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, yeu_cau_id)
    values (d.id, i, nullif(v ->> 'hang_hoa_id', '')::uuid, trim(v ->> 'ten'), nullif(v ->> 'don_vi', ''), (v ->> 'so_luong')::numeric,
            coalesce((v ->> 'don_gia')::numeric, 0), nullif(v ->> 'yeu_cau_id', '')::uuid);
  end loop;
  return d.id;
end $function$;

create function public.chi_tiet_don_mua(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare d public.don_mua; v_gia boolean;
begin
  select * into d from public.don_mua where id = p_id;
  if not found or not (public.co_quyen(d.cong_ty_id, 'thu_mua.xem') or public.co_quyen(d.cong_ty_id, 'kho.xem')) then
    raise exception 'Không có quyền xem đơn mua này' using errcode = '42501';
  end if;
  v_gia := public.co_quyen(d.cong_ty_id, 'thu_mua.xem');
  return jsonb_build_object('id', d.id, 'so', d.so, 'ma', public.ma_don_mua(d.so), 'trang_thai', d.trang_thai, 'ngay', d.ngay, 'ngay_hen_giao', d.ngay_hen_giao,
    'ghi_chu', d.ghi_chu, 'ly_do_huy', d.ly_do_huy, 'ncc_id', d.ncc_id, 'kho_id', d.kho_id, 'xem_gia', v_gia,
    'ncc', (select jsonb_build_object('ten', n.ten, 'sdt', n.sdt, 'email', n.email, 'ma_so_thue', n.ma_so_thue, 'dia_chi', n.dia_chi) from public.nha_cung_cap n where n.id = d.ncc_id),
    'kho', (select ten from public.kho where id = d.kho_id), 'nguoi_tao', (select ho_ten from public.nhan_vien where id = d.nguoi_tao),
    'cong_ty', (select ten from public.cong_ty where id = d.cong_ty_id),
    'tong', case when v_gia then (select coalesce(sum(so_luong * don_gia), 0) from public.don_mua_dong where don_mua_id = d.id) end,
    'dong', (select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'hang_hoa_id', l.hang_hoa_id, 'ma', h.ma, 'ten', l.ten, 'don_vi', l.don_vi, 'so_luong', l.so_luong,
        'da_nhan', l.da_nhan, 'yeu_cau_id', l.yeu_cau_id, 'the', (select '#' || b.so || ' ' || b.tieu_de from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id where y.id = l.yeu_cau_id))
        || case when v_gia then jsonb_build_object('don_gia', l.don_gia) else '{}' end order by l.thu_tu), '[]')
      from public.don_mua_dong l left join public.hang_hoa h on h.id = l.hang_hoa_id where l.don_mua_id = d.id));
end $function$;

create function public.ds_don_mua(p_cong_ty uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v_gia boolean;
begin
  if not (public.co_quyen(p_cong_ty, 'thu_mua.xem') or public.co_quyen(p_cong_ty, 'kho.xem')) then raise exception 'Cần quyền xem thu mua hoặc kho' using errcode = '42501'; end if;
  v_gia := public.co_quyen(p_cong_ty, 'thu_mua.xem');
  return (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'ma', public.ma_don_mua(d.so), 'trang_thai', d.trang_thai, 'ngay', d.ngay, 'ngay_hen_giao', d.ngay_hen_giao,
      'ncc', n.ten, 'kho', k.ten, 'so_dong', (select count(*) from public.don_mua_dong where don_mua_id = d.id),
      'tong', case when v_gia then (select coalesce(sum(so_luong * don_gia), 0) from public.don_mua_dong where don_mua_id = d.id) end)
    order by d.so desc), '[]')
    from public.don_mua d left join public.nha_cung_cap n on n.id = d.ncc_id left join public.kho k on k.id = d.kho_id
    -- thủ kho (chỉ kho.xem) thấy đơn đã gửi trở đi — đơn nháp là việc của mua hàng
    where d.cong_ty_id = p_cong_ty and (v_gia or d.trang_thai not in ('nhap')));
end $function$;

create function public.doi_trang_thai_don_mua(p_id uuid, p_trang_thai text, p_ly_do text default null) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; nv uuid;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  if p_trang_thai = 'da_gui' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để gửi');
    if d.trang_thai <> 'nhap' then raise exception 'Chỉ gửi được đơn nháp'; end if;
    if d.ncc_id is null then raise exception 'Chọn nhà cung cấp trước khi gửi'; end if;
    update public.yeu_cau_vat_tu set trang_thai = 'da_dat', cap_nhat_luc = now()
    where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and trang_thai = 'cho_mua';
    for nv in select distinct y.nguoi_tao from public.yeu_cau_vat_tu y join public.don_mua_dong l on l.yeu_cau_id = y.id where l.don_mua_id = d.id loop
      perform public.gui_thong_bao(d.he_sinh_thai_id, nv, 'Vật tư bạn yêu cầu đã đặt mua — đơn ' || public.ma_don_mua(d.so)
        || coalesce(', hẹn giao ' || to_char(d.ngay_hen_giao, 'DD/MM/YYYY'), ''), null);
    end loop;
  elsif p_trang_thai = 'ncc_xac_nhan' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.tao', 'Cần quyền lập đơn mua');
    if d.trang_thai <> 'da_gui' then raise exception 'Chỉ ghi NCC xác nhận cho đơn đã gửi'; end if;
  elsif p_trang_thai = 'huy' then
    perform public.kiem_quyen_ct(d.cong_ty_id, 'thu_mua.duyet', 'Cần quyền duyệt đơn mua để huỷ');
    if d.trang_thai not in ('nhap', 'da_gui', 'ncc_xac_nhan') then raise exception 'Đơn đã nhận hàng không huỷ được'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ'; end if;
    update public.yeu_cau_vat_tu set trang_thai = 'cho_mua', cap_nhat_luc = now()
    where id in (select yeu_cau_id from public.don_mua_dong where don_mua_id = d.id) and trang_thai = 'da_dat';
    update public.don_mua set ly_do_huy = left(trim(p_ly_do), 500) where id = d.id;
  else
    raise exception 'Trạng thái không hợp lệ';
  end if;
  update public.don_mua set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = d.id;
end $function$;

-- ═════════════ Kho: nhận hàng, xuất, kiểm kê, tồn, sổ ═════════════
-- p_ds = [{ dong_id, so_luong }]. Dòng có hàng hoá → ghi nhập kho (giá = giá đơn mua); dòng mua ngoài danh mục chỉ cộng "đã nhận".
create function public.nhan_hang_don_mua(p_id uuid, p_kho uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path to '' as $function$
declare d public.don_mua; v jsonb; l public.don_mua_dong; nv uuid; v_sl numeric;
begin
  select * into d from public.don_mua where id = p_id for update;
  if not found then raise exception 'Không có đơn mua này'; end if;
  perform public.kiem_quyen_ct(d.cong_ty_id, 'kho.nhap_xuat', 'Cần quyền nhập / xuất kho để nhận hàng');
  if d.trang_thai not in ('da_gui', 'ncc_xac_nhan', 've_mot_phan') then raise exception 'Đơn chưa gửi hoặc đã nhận đủ / huỷ'; end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) = 0 then raise exception 'Chọn dòng nhận hàng'; end if;
  if p_kho is not null and not exists (select 1 from public.kho where id = p_kho and cong_ty_id = d.cong_ty_id and dang_dung) then raise exception 'Kho không hợp lệ'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_sl := (v ->> 'so_luong')::numeric;
    continue when coalesce(v_sl, 0) = 0;
    select * into l from public.don_mua_dong where id = (v ->> 'dong_id')::uuid and don_mua_id = d.id for update;
    if not found then raise exception 'Dòng không thuộc đơn này'; end if;
    if v_sl < 0 or l.da_nhan + v_sl > l.so_luong then raise exception 'Nhận quá số lượng đặt ở dòng "%"', l.ten; end if;
    if l.hang_hoa_id is not null then
      if coalesce(p_kho, d.kho_id) is null then raise exception 'Chọn kho nhận hàng'; end if;
      insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, don_mua_dong_id, ghi_chu, nguoi_tao)
      values (d.he_sinh_thai_id, d.cong_ty_id, coalesce(p_kho, d.kho_id), l.hang_hoa_id, 'nhap', v_sl, l.don_gia, l.id, 'Nhận hàng ' || public.ma_don_mua(d.so), public.toi());
    end if;
    update public.don_mua_dong set da_nhan = da_nhan + v_sl where id = l.id;
    if l.da_nhan + v_sl = l.so_luong and l.yeu_cau_id is not null then
      update public.yeu_cau_vat_tu set trang_thai = 'da_ve', cap_nhat_luc = now() where id = l.yeu_cau_id returning nguoi_tao into nv;
      perform public.gui_thong_bao(d.he_sinh_thai_id, nv, 'Vật tư "' || l.ten || '" đã về (đơn ' || public.ma_don_mua(d.so) || ')',
        (select ban_ghi_id from public.yeu_cau_vat_tu where id = l.yeu_cau_id));
    end if;
  end loop;
  update public.don_mua set trang_thai = case when not exists (select 1 from public.don_mua_dong where don_mua_id = d.id and da_nhan < so_luong) then 'da_ve' else 've_mot_phan' end,
    kho_id = coalesce(p_kho, kho_id), cap_nhat_luc = now() where id = d.id;
end $function$;

-- p_ds = [{ hang_hoa_id, so_luong }]; p_ban_ghi: thẻ Sản xuất cùng công ty nhận vật tư (tuỳ chọn). Không cho xuất quá tồn.
create function public.xuat_kho(p_kho uuid, p_ds jsonb, p_ban_ghi uuid, p_ghi_chu text) returns void
language plpgsql security definer set search_path to '' as $function$
declare k public.kho; v jsonb; t record; v_sl numeric; v_hang uuid;
begin
  select * into k from public.kho where id = p_kho;
  if not found then raise exception 'Không có kho này'; end if;
  perform public.kiem_quyen_ct(k.cong_ty_id, 'kho.nhap_xuat', 'Cần quyền nhập / xuất kho');
  if p_ban_ghi is not null and not exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id
      where b.id = p_ban_ghi and b.cong_ty_id = k.cong_ty_id and m.ma = 'san_xuat' and b.da_xoa_luc is null) then
    raise exception 'Thẻ Sản xuất không thuộc công ty của kho';
  end if;
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) not between 1 and 100 then raise exception 'Cần 1–100 dòng xuất'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_hang := (v ->> 'hang_hoa_id')::uuid; v_sl := (v ->> 'so_luong')::numeric;
    if coalesce(v_sl, 0) <= 0 then raise exception 'Số lượng xuất phải > 0'; end if;
    perform pg_advisory_xact_lock(hashtext(p_kho::text || v_hang::text));
    select * into t from public.ton_mot(p_kho, v_hang);
    if t.so_luong < v_sl then
      raise exception 'Không đủ tồn "%": còn %', (select ten from public.hang_hoa where id = v_hang), trim(to_char(t.so_luong, 'FM999999990.###'));
    end if;
    insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, ban_ghi_id, ghi_chu, nguoi_tao)
    values (k.he_sinh_thai_id, k.cong_ty_id, p_kho, v_hang, 'xuat', v_sl, case when t.so_luong > 0 then round(t.gia_tri / t.so_luong, 4) else 0 end,
            p_ban_ghi, nullif(left(trim(p_ghi_chu), 500), ''), public.toi());
  end loop;
end $function$;

create function public.kiem_ke_kho(p_kho uuid, p_hang uuid, p_thuc_te numeric, p_ly_do text) returns void
language plpgsql security definer set search_path to '' as $function$
declare k public.kho; t record;
begin
  select * into k from public.kho where id = p_kho;
  if not found then raise exception 'Không có kho này'; end if;
  perform public.kiem_quyen_ct(k.cong_ty_id, 'kho.kiem_ke', 'Cần quyền kiểm kê kho');
  if p_thuc_te is null or p_thuc_te < 0 then raise exception 'Số thực tế không hợp lệ'; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do điều chỉnh'; end if;
  if not public.hang_cua_ct(p_hang, k.cong_ty_id) then raise exception 'Hàng hoá không thuộc công ty này'; end if;
  perform pg_advisory_xact_lock(hashtext(p_kho::text || p_hang::text));
  select * into t from public.ton_mot(p_kho, p_hang);
  if p_thuc_te = t.so_luong then raise exception 'Số thực tế khớp sổ — không cần điều chỉnh'; end if;
  insert into public.kho_phat_sinh (he_sinh_thai_id, cong_ty_id, kho_id, hang_hoa_id, loai, so_luong, don_gia, ghi_chu, nguoi_tao)
  values (k.he_sinh_thai_id, k.cong_ty_id, p_kho, p_hang, 'dieu_chinh', p_thuc_te - t.so_luong,
          case when t.so_luong > 0 then round(t.gia_tri / t.so_luong, 4)
               else coalesce((select gia_von from public.hang_hoa where id = p_hang), 0) end,
          'Kiểm kê: ' || left(trim(p_ly_do), 480), public.toi());
end $function$;

create function public.ton_kho(p_cong_ty uuid, p_kho uuid default null) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v_gia boolean;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'kho.xem', 'Cần quyền xem kho');
  v_gia := public.co_quyen(p_cong_ty, 'thu_mua.xem');
  return (select coalesce(jsonb_agg(jsonb_build_object('kho_id', x.kho_id, 'kho', x.kho, 'hang_hoa_id', x.hang_hoa_id, 'ma', x.ma, 'ten', x.ten, 'don_vi', x.don_vi, 'so_luong', x.sl)
      || case when v_gia then jsonb_build_object('gia_tri', round(x.gt), 'don_gia_bq', case when x.sl > 0 then round(x.gt / x.sl) end) else '{}' end
      order by x.ten, x.kho), '[]')
    from (select k.kho_id, kh.ten kho, k.hang_hoa_id, h.ma, h.ten, h.don_vi,
                 sum(case k.loai when 'xuat' then -k.so_luong else k.so_luong end) sl,
                 sum(case k.loai when 'xuat' then -k.so_luong else k.so_luong end * k.don_gia) gt
          from public.kho_phat_sinh k join public.kho kh on kh.id = k.kho_id join public.hang_hoa h on h.id = k.hang_hoa_id
          where k.cong_ty_id = p_cong_ty and (p_kho is null or k.kho_id = p_kho)
          group by 1, 2, 3, 4, 5, 6 having sum(case k.loai when 'xuat' then -k.so_luong else k.so_luong end) <> 0) x);
end $function$;

create function public.so_kho(p_cong_ty uuid, p_kho uuid default null, p_hang uuid default null) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v_gia boolean;
begin
  perform public.kiem_quyen_ct(p_cong_ty, 'kho.xem', 'Cần quyền xem kho');
  v_gia := public.co_quyen(p_cong_ty, 'thu_mua.xem');
  return (select coalesce(jsonb_agg(j order by luc desc), '[]') from (
    select k.tao_luc luc, jsonb_build_object('id', k.id, 'luc', k.tao_luc, 'loai', k.loai, 'kho', kh.ten, 'hang', h.ten, 'ma', h.ma, 'don_vi', h.don_vi,
      'so_luong', k.so_luong, 'ghi_chu', k.ghi_chu, 'nguoi', nv.ho_ten,
      'the', (select '#' || b.so || ' ' || b.tieu_de from public.ban_ghi b where b.id = k.ban_ghi_id),
      'don_mua', (select public.ma_don_mua(d.so) from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id where l.id = k.don_mua_dong_id))
      || case when v_gia then jsonb_build_object('don_gia', k.don_gia) else '{}' end j
    from public.kho_phat_sinh k join public.kho kh on kh.id = k.kho_id join public.hang_hoa h on h.id = k.hang_hoa_id left join public.nhan_vien nv on nv.id = k.nguoi_tao
    where k.cong_ty_id = p_cong_ty and (p_kho is null or k.kho_id = p_kho) and (p_hang is null or k.hang_hoa_id = p_hang)
    order by k.tao_luc desc limit 300) x);
end $function$;

-- ═════════════ Đọc cho AI / MCP ═════════════
-- Tồn kho mọi công ty người hỏi có kho.xem (không giá — AI không đọc tiền). Lọc từ khoá ở công cụ.
create function public.tra_ton_kho() returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(jsonb_build_object('cong_ty', c.ten, 'kho', kh.ten, 'ma', h.ma, 'hang', h.ten, 'don_vi', h.don_vi, 'ton', x.sl) order by h.ten), '[]')
  from (select k.cong_ty_id, k.kho_id, k.hang_hoa_id, sum(case k.loai when 'xuat' then -k.so_luong else k.so_luong end) sl
        from public.kho_phat_sinh k
        where k.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                               union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
          and public.co_quyen(k.cong_ty_id, 'kho.xem')
        group by 1, 2, 3) x
  join public.cong_ty c on c.id = x.cong_ty_id join public.kho kh on kh.id = x.kho_id join public.hang_hoa h on h.id = x.hang_hoa_id
$function$;
-- Vật tư chưa về (chờ mua / đã đặt): người xem được thẻ Sản xuất hoặc có thu_mua.xem ở công ty đó.
create function public.tra_vat_tu_cho() returns jsonb
language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(jsonb_build_object('vat_tu', y.ten, 'so_luong', y.so_luong, 'don_vi', y.don_vi, 'can_ngay', y.can_ngay, 'trang_thai', y.trang_thai,
      'the_so', b.so, 'the', b.tieu_de, 'the_id', b.id, 'cong_ty', c.ten, 'ngay_lap', b.ngay_lap,
      'don_mua', (select public.ma_don_mua(d.so) || coalesce(' (hẹn ' || to_char(d.ngay_hen_giao, 'DD/MM') || ')', '') from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id
                  where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' limit 1))
    order by coalesce(y.can_ngay, b.ngay_lap)), '[]')
  from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id join public.cong_ty c on c.id = y.cong_ty_id
  where y.trang_thai in ('cho_mua', 'da_dat') and b.da_xoa_luc is null
    and y.cong_ty_id in (select t.cong_ty_id from public.thanh_vien t where t.nhan_vien_id = public.toi()
                         union select c2.id from public.cong_ty c2 where c2.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
    and (public.co_quyen(y.cong_ty_id, 'thu_mua.xem') or public.co_quyen_ban_ghi(b.id, 'xem'))
$function$;

revoke execute on function public.kiem_quyen_ct(uuid, text, text), public.nguoi_co_quyen(uuid, text), public.hang_cua_ct(uuid, uuid),
  public.ton_mot(uuid, uuid), public.chan_sua_so_kho() from public, anon, authenticated;
revoke execute on function public.ds_ncc(uuid), public.luu_ncc(uuid, uuid, jsonb), public.ds_kho(uuid), public.luu_kho(uuid, uuid, jsonb),
  public.tao_yeu_cau_vat_tu(uuid, jsonb), public.ds_yeu_cau_vat_tu(uuid), public.huy_yeu_cau_vat_tu(uuid, text), public.ds_yeu_cau_cho_mua(uuid),
  public.luu_don_mua(uuid, uuid, jsonb), public.chi_tiet_don_mua(uuid), public.ds_don_mua(uuid), public.doi_trang_thai_don_mua(uuid, text, text),
  public.nhan_hang_don_mua(uuid, uuid, jsonb), public.xuat_kho(uuid, jsonb, uuid, text), public.kiem_ke_kho(uuid, uuid, numeric, text),
  public.ton_kho(uuid, uuid), public.so_kho(uuid, uuid, uuid), public.tra_ton_kho(), public.tra_vat_tu_cho() from public, anon;
grant execute on function public.ds_ncc(uuid), public.luu_ncc(uuid, uuid, jsonb), public.ds_kho(uuid), public.luu_kho(uuid, uuid, jsonb),
  public.tao_yeu_cau_vat_tu(uuid, jsonb), public.ds_yeu_cau_vat_tu(uuid), public.huy_yeu_cau_vat_tu(uuid, text), public.ds_yeu_cau_cho_mua(uuid),
  public.luu_don_mua(uuid, uuid, jsonb), public.chi_tiet_don_mua(uuid), public.ds_don_mua(uuid), public.doi_trang_thai_don_mua(uuid, text, text),
  public.nhan_hang_don_mua(uuid, uuid, jsonb), public.xuat_kho(uuid, jsonb, uuid, text), public.kiem_ke_kho(uuid, uuid, numeric, text),
  public.ton_kho(uuid, uuid), public.so_kho(uuid, uuid, uuid), public.tra_ton_kho(), public.tra_vat_tu_cho() to authenticated;

CREATE OR REPLACE FUNCTION public.ds_ban_ghi(p_cong_ty uuid, p_module uuid, p_chi_mo boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_ma text; v_co_tien boolean; v_an int;
  v_dau_thang timestamptz := date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh') at time zone 'Asia/Ho_Chi_Minh';
begin
  select ma into v_ma from public.module where id = p_module;
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'buoc_id', b.buoc_id, 'phu_trach_id', b.phu_trach_id,
      'phu_trach', nv.ho_ten, 'han_chot', b.han_chot, 'han_gio', to_char(b.han_gio, 'HH24:MI'), 'uu_tien', b.uu_tien, 'phong_ban_id', b.phong_ban_id, 'khu_vuc_id', b.khu_vuc_id,
      'tao_luc', b.tao_luc, 'cap_nhat_luc', b.cap_nhat_luc, 'ket_thuc_luc', b.ket_thuc_luc,
      'so_binh_luan', (select count(*) from public.ban_ghi_binh_luan x where x.ban_ghi_id = b.id),
      'kenh', kh.kenh, 'tin_chua_doc', kh.chua_doc, 'trang', kh.trang, 'tin_cuoi_khach', kh.tin_cuoi, 'nguon', d.nguon, 'khach_ten', d.ten, 'khach_sdt', case when v_ma = 'san_xuat' then null else d.sdt end, 'dia_chi', d.dia_chi,
      'ly_do_ket_thuc', b.ly_do_ket_thuc, 'truong', b.truong, 'nhan', (select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'ten', n.ten, 'mau', n.mau) order by n.thu_tu), '[]')
        from public.ban_ghi_nhan bn join public.module_nhan n on n.id = bn.nhan_id where bn.ban_ghi_id = b.id),
      'gia_tri', case when t.duoc then nc.gia_tri end, 'xem_tien', t.duoc,
      'ghim', g.ban_ghi_id is not null, 'vao_buoc_luc', vb.luc,
      -- 260: ngày lắp, tiếp nhận; thẻ Sản xuất: [việc xong, tổng việc] cho % tiến độ, tu_crm = sinh từ deal (chưa tiếp nhận thì nổi bật)
      'ngay_lap', b.ngay_lap, 'ngay_giao', b.ngay_giao, 'tiep_nhan_luc', b.tiep_nhan_luc,   -- 262: ngày giao (Lắp đặt)
      -- 264: số yêu cầu vật tư chưa về (chờ mua / đã đặt) — Tổng quan xưởng đếm "chờ vật tư"
      'cho_vat_tu', case when v_ma = 'san_xuat' then (select count(*) from public.yeu_cau_vat_tu y where y.ban_ghi_id = b.id and y.trang_thai in ('cho_mua', 'da_dat')) end,
      'viec', case when v_ma in ('san_xuat', 'ldvc') then (select jsonb_build_array(count(*) filter (where x.xong_luc is not null), count(*)) from public.ban_ghi_viec x where x.ban_ghi_id = b.id) end,
      -- 262: tu_crm = thẻ nhận bàn giao từ khâu trước (Sản xuất ← deal, Lắp đặt ← Sản xuất) — chưa tiếp nhận thì nổi bật
      'tu_crm', case when v_ma in ('san_xuat', 'ldvc') then exists (select 1 from public.ban_ghi_lien_ket lk where lk.dich_id = b.id) end) order by g.ban_ghi_id is not null desc, g.luc desc, b.cap_nhat_luc desc), '[]'),
    coalesce(bool_or(t.duoc and nc.gia_tri is not null), false)
  into v, v_co_tien
  from public.ban_ghi b
  left join public.nhan_vien nv on nv.id = b.phu_trach_id
  left join public.doi_tac d on d.id = b.doi_tac_id
  left join public.ban_ghi_nhay_cam nc on nc.ban_ghi_id = b.id
  left join public.ban_ghi_ghim g on g.ban_ghi_id = b.id and g.nhan_vien_id = public.toi()
  cross join lateral (select coalesce((select max(k.luc) from public.nhat_ky k
    where k.ban_ghi_id = b.id::text and k.bang = 'ban_ghi' and (k.truoc ->> 'buoc_id') is distinct from (k.sau ->> 'buoc_id')), b.tao_luc) as luc) vb
  cross join lateral (select public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id) as duoc) t
  cross join lateral (
    select coalesce(jsonb_agg(distinct k.kenh), '[]') as kenh,
           coalesce(jsonb_agg(distinct k.ten), '[]') as trang,
           max(h.tin_cuoi_khach) as tin_cuoi,
           least(coalesce(sum(case when h.tin_cuoi_khach > coalesce(h.doc_luc, '-infinity') then
             (select count(*) from (select 1 from public.kh_tin_nhan m
                where m.hoi_thoai_id = h.id and m.chieu = 'vao' and m.luc > coalesce(h.doc_luc, '-infinity') limit 99) z)
           else 0 end), 0), 99) as chua_doc
    from public.kh_hoi_thoai h join public.ket_noi_kenh k on k.id = h.ket_noi_id
    where h.ban_ghi_id = b.id) kh
  where b.cong_ty_id = p_cong_ty and b.module_id = p_module
    and (not p_chi_mo or public.giu_khi_chi_mo(b, v_dau_thang))
    and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
  if v_co_tien then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'ban_ghi_nhay_cam', 'module:' || v_ma, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  if p_chi_mo then
    select count(*) into v_an from public.ban_ghi b
    where b.cong_ty_id = p_cong_ty and b.module_id = p_module and not public.giu_khi_chi_mo(b, v_dau_thang)
      and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id);
    return jsonb_build_object('ds', v, 'so_an', v_an);
  end if;
  return v;
end $function$;

commit;
