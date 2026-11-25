-- 086: CHỨNG TỪ BÁN HÀNG gắn thẻ (docs/14 #8) — báo giá (nhiều phiên bản) → đơn hàng → hoá đơn; đợt thanh toán, khoản thu, công nợ.
--   Bản gọn của quotations / orders / invoices / *_items / payment_records / crm_payment_stages của QLCV1 (bỏ MISA, email hoá đơn,
--   đơn mua hàng, nhập Excel báo giá).
--   · Một bảng chung_tu cho cả ba loại (cùng hình dạng, docs/09). Dòng của chứng từ là BẢN CHỤP: báo giá chụp dòng hàng của thẻ lúc tạo;
--     đơn chụp từ báo giá; hoá đơn chụp từ đơn. Muốn đổi báo giá → sửa dòng hàng thẻ rồi tạo phiên bản mới (cùng số, phiên bản +1).
--   · Số: BG-00001 v1 / DH-00001 / HD-00001, đếm riêng mỗi loại trong một công ty.
--   · Trạng thái: báo giá nhap → da_gui → chap_nhan | tu_choi; đơn moi → dang_lam → hoan_thanh | huy;
--     hoá đơn chua_thu → thu_mot_phan → da_thu tự tính theo khoản thu, huy khi chưa thu đồng nào.
--   · Đợt thanh toán (Cọc 1, Cọc 2, còn lại…) đặt trên thẻ; khoản thu ghi vào một hoá đơn (chọn đợt nếu có); công nợ = tổng hoá đơn − đã thu.
--   Quyền (tiền là dữ liệu nhạy cảm — mọi bảng KHÔNG policy, chỉ qua hàm, đọc ghi nhật ký XEM):
--     đọc: "xem_nhay_cam" của thẻ · báo giá, đợt thanh toán: thêm "sua" · đơn, hoá đơn, khoản thu: thêm "chot".
--   Cần 085. Hoàn tác: 086_chung_tu_ban_hang_rollback.sql.
begin;

create table public.chung_tu (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null,
  cong_ty_id uuid not null references public.cong_ty(id),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  loai text not null check (loai in ('bao_gia', 'don_hang', 'hoa_don')),
  so int not null,
  phien_ban int not null default 1,
  goc_id uuid references public.chung_tu(id),
  trang_thai text not null,
  ngay date not null default (now() at time zone 'Asia/Ho_Chi_Minh')::date,
  han date,                                   -- báo giá: hiệu lực đến · hoá đơn: hạn thanh toán
  ghi_chu text check (length(ghi_chu) <= 2000),
  tong_truoc_thue numeric(16, 0) not null default 0,
  tien_thue numeric(16, 0) not null default 0,
  tong_tien numeric(16, 0) not null default 0,
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now(),
  cap_nhat_luc timestamptz not null default now(),
  unique (cong_ty_id, loai, so, phien_ban),
  check (case loai when 'bao_gia' then trang_thai in ('nhap', 'da_gui', 'chap_nhan', 'tu_choi')
                   when 'don_hang' then trang_thai in ('moi', 'dang_lam', 'hoan_thanh', 'huy')
                   else trang_thai in ('chua_thu', 'thu_mot_phan', 'da_thu', 'huy') end)
);
create index chung_tu_the_idx on public.chung_tu (ban_ghi_id);
create index chung_tu_ds_idx on public.chung_tu (cong_ty_id, loai, ngay desc);
create index chung_tu_goc_idx on public.chung_tu (goc_id) where goc_id is not null;

create table public.chung_tu_dong (
  id uuid primary key default gen_random_uuid(),
  chung_tu_id uuid not null references public.chung_tu(id) on delete cascade,
  thu_tu int not null,
  hang_hoa_id uuid references public.hang_hoa(id),
  ten text not null,
  don_vi text not null,
  so_luong numeric(14, 3) not null,
  don_gia numeric(15, 0) not null,
  chiet_khau numeric(5, 2) not null,
  thue numeric(5, 2) not null,
  thanh_tien numeric(16, 0) generated always as (round(so_luong * don_gia * (100 - chiet_khau) / 100)) stored,
  tien_thue numeric(16, 0) generated always as (round(round(so_luong * don_gia * (100 - chiet_khau) / 100) * thue / 100)) stored
);
create index chung_tu_dong_idx on public.chung_tu_dong (chung_tu_id, thu_tu);

create table public.ban_ghi_dot_tt (
  id uuid primary key default gen_random_uuid(),
  ban_ghi_id uuid not null references public.ban_ghi(id) on delete cascade,
  thu_tu int not null,
  ten text not null check (length(trim(ten)) between 1 and 100),
  so_tien numeric(16, 0) not null check (so_tien > 0),
  han date
);
create index ban_ghi_dot_tt_idx on public.ban_ghi_dot_tt (ban_ghi_id, thu_tu);

create table public.khoan_thu (
  id uuid primary key default gen_random_uuid(),
  chung_tu_id uuid not null references public.chung_tu(id) on delete cascade,
  dot_id uuid references public.ban_ghi_dot_tt(id) on delete set null,
  so_tien numeric(16, 0) not null check (so_tien > 0),
  ngay date not null,
  hinh_thuc text not null default 'chuyen_khoan' check (hinh_thuc in ('tien_mat', 'chuyen_khoan', 'khac')),
  ghi_chu text check (length(ghi_chu) <= 1000),
  nguoi_tao uuid references public.nhan_vien(id),
  tao_luc timestamptz not null default now()
);
create index khoan_thu_ct_idx on public.khoan_thu (chung_tu_id);
create index khoan_thu_dot_idx on public.khoan_thu (dot_id) where dot_id is not null;

alter table public.chung_tu enable row level security;
alter table public.chung_tu_dong enable row level security;
alter table public.ban_ghi_dot_tt enable row level security;
alter table public.khoan_thu enable row level security;
revoke all on public.chung_tu, public.chung_tu_dong, public.ban_ghi_dot_tt, public.khoan_thu from anon, authenticated;


-- ═════════════ Hàm nội bộ ═════════════
create function public.ma_chung_tu(p_loai text, p_so int, p_phien_ban int) returns text
language sql immutable set search_path = '' as $$
  select case p_loai when 'bao_gia' then 'BG' when 'don_hang' then 'DH' else 'HD' end || '-' || lpad(p_so::text, 5, '0')
    || case when p_loai = 'bao_gia' then ' v' || p_phien_ban else '' end
$$;

-- Thẻ của chứng từ + kiểm quyền: luôn cần xem_nhay_cam, thêm p_them (sua / chot) nếu có.
create function public.kiem_quyen_tien(p_ban_ghi uuid, p_them text) returns public.ban_ghi
language plpgsql stable security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_ban_ghi;
  if not found or not public.co_quyen_ban_ghi(p_ban_ghi, 'xem_nhay_cam') then
    raise exception 'Cần quyền "Xem giá trị tiền" của thẻ này' using errcode = '42501';
  end if;
  if p_them = 'sua' and not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then
    raise exception 'Cần quyền sửa thẻ này' using errcode = '42501';
  end if;
  if p_them = 'chot' and not public.co_quyen_ban_ghi(p_ban_ghi, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để lập đơn hàng, hoá đơn, ghi khoản thu' using errcode = '42501';
  end if;
  return b;
end $$;

-- Tạo chứng từ + chụp dòng (từ thẻ khi p_goc null, từ chứng từ gốc khi có) + tính tổng. Trả id.
create function public.tao_chung_tu(b public.ban_ghi, p_loai text, p_goc uuid, p_han date, p_ghi_chu text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_so int; v_pb int := 1;
begin
  perform pg_advisory_xact_lock(hashtext('chung_tu:' || b.cong_ty_id::text || p_loai));
  if p_loai = 'bao_gia' then
    select so, max(phien_ban) + 1 into v_so, v_pb from public.chung_tu
      where ban_ghi_id = b.id and loai = 'bao_gia' group by so order by so limit 1;
  end if;
  if v_so is null then
    v_so := coalesce((select max(so) from public.chung_tu where cong_ty_id = b.cong_ty_id and loai = p_loai), 0) + 1;
    v_pb := 1;
  end if;
  insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, phien_ban, goc_id, trang_thai, han, ghi_chu, nguoi_tao)
  values (b.he_sinh_thai_id, b.cong_ty_id, b.id, p_loai, v_so, v_pb, p_goc,
          case p_loai when 'bao_gia' then 'nhap' when 'don_hang' then 'moi' else 'chua_thu' end,
          p_han, nullif(trim(p_ghi_chu), ''), public.toi())
  returning id into v_id;
  if p_goc is null then
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue from public.ban_ghi_dong where ban_ghi_id = b.id;
  else
    insert into public.chung_tu_dong (chung_tu_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue)
    select v_id, thu_tu, hang_hoa_id, ten, don_vi, so_luong, don_gia, chiet_khau, thue from public.chung_tu_dong where chung_tu_id = p_goc;
  end if;
  if not found then raise exception 'Thẻ chưa có dòng hàng — thêm dòng hàng trước khi lập báo giá'; end if;
  update public.chung_tu c set tong_truoc_thue = t.a, tien_thue = t.b, tong_tien = t.a + t.b
  from (select sum(thanh_tien) a, sum(tien_thue) b from public.chung_tu_dong where chung_tu_id = v_id) t where c.id = v_id;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', v_id::text, 'INSERT', jsonb_build_object('loai', p_loai, 'ma', public.ma_chung_tu(p_loai, v_so, v_pb), 'the', b.id),
          b.cong_ty_id, b.he_sinh_thai_id);
  return v_id;
end $$;

-- Hoá đơn: trạng thái theo số đã thu (giữ "huy").
create function public.cap_nhat_tt_hoa_don(p_id uuid) returns void
language sql security definer set search_path = '' as $$
  update public.chung_tu c set cap_nhat_luc = now(), trang_thai = case
      when t.thu >= c.tong_tien then 'da_thu' when t.thu > 0 then 'thu_mot_phan' else 'chua_thu' end
  from (select coalesce(sum(so_tien), 0) thu from public.khoan_thu where chung_tu_id = p_id) t
  where c.id = p_id and c.trang_thai <> 'huy'
$$;


-- ═════════════ Ghi ═════════════
-- Báo giá mới từ dòng hàng hiện tại của thẻ (thẻ đã có báo giá → cùng số, phiên bản kế tiếp).
create function public.tao_bao_gia(p_ban_ghi uuid, p_han date default null, p_ghi_chu text default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  return public.tao_chung_tu(b, 'bao_gia', null, p_han, p_ghi_chu);
end $$;

-- Báo giá → đơn hàng (báo giá thành "chấp nhận"); đơn → hoá đơn. Mỗi chứng từ chỉ sinh một chứng từ kế tiếp còn hiệu lực.
create function public.chuyen_chung_tu(p_id uuid, p_han date default null) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; b public.ban_ghi; v_loai text;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.loai = 'hoa_don' then raise exception 'Hoá đơn là chứng từ cuối'; end if;
  if c.trang_thai in ('tu_choi', 'huy') then raise exception 'Chứng từ đã từ chối / huỷ, không chuyển tiếp được'; end if;
  v_loai := case c.loai when 'bao_gia' then 'don_hang' else 'hoa_don' end;
  if exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Chứng từ này đã có % — huỷ cái đó trước nếu muốn lập lại', case v_loai when 'don_hang' then 'đơn hàng' else 'hoá đơn' end;
  end if;
  if c.loai = 'bao_gia' then
    update public.chung_tu set trang_thai = 'chap_nhan', cap_nhat_luc = now() where id = p_id;
  end if;
  return public.tao_chung_tu(b, v_loai, p_id, p_han, c.ghi_chu);
end $$;

-- Đổi trạng thái tay. Hoá đơn chỉ đổi được sang "huy" (khi chưa thu đồng nào); còn lại tự tính.
create function public.doi_trang_thai_chung_tu(p_id uuid, p_trang_thai text) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select * into c from public.chung_tu where id = p_id for update;
  if not found then raise exception 'Không có chứng từ này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, case c.loai when 'bao_gia' then 'sua' else 'chot' end);
  if c.loai = 'hoa_don' then
    if p_trang_thai <> 'huy' then raise exception 'Trạng thái hoá đơn tự tính theo khoản thu'; end if;
    if exists (select 1 from public.khoan_thu where chung_tu_id = p_id) then raise exception 'Hoá đơn đã có khoản thu — xoá khoản thu trước khi huỷ'; end if;
  end if;
  if c.loai = 'don_hang' and p_trang_thai = 'huy' and exists (select 1 from public.chung_tu where goc_id = p_id and trang_thai <> 'huy') then
    raise exception 'Đơn đã có hoá đơn — huỷ hoá đơn trước';
  end if;
  begin
    update public.chung_tu set trang_thai = p_trang_thai, cap_nhat_luc = now() where id = p_id;
  exception when check_violation then raise exception 'Trạng thái không hợp lệ cho loại chứng từ này'; end;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'UPDATE', jsonb_build_object('trang_thai', c.trang_thai), jsonb_build_object('trang_thai', p_trang_thai),
          c.cong_ty_id, c.he_sinh_thai_id);
end $$;

-- Đợt thanh toán của thẻ (thay cả danh sách; phần tử có id = sửa đợt đó, không id = thêm; đợt vắng mặt bị xoá, khoản thu giữ lại).
create function public.luu_dot_tt(p_ban_ghi uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; v jsonb; v_i int := 0; v_giu uuid[] := '{}'; v_id uuid;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, 'sua');
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' or jsonb_array_length(p_ds) > 20 then raise exception 'Tối đa 20 đợt thanh toán'; end if;
  for v in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    begin
      if nullif(v ->> 'id', '') is not null then
        update public.ban_ghi_dot_tt set thu_tu = v_i, ten = trim(v ->> 'ten'), so_tien = (v ->> 'so_tien')::numeric, han = (v ->> 'han')::date
          where id = (v ->> 'id')::uuid and ban_ghi_id = p_ban_ghi returning id into v_id;
        if v_id is null then raise exception 'Đợt % không thuộc thẻ này', v_i; end if;
      else
        insert into public.ban_ghi_dot_tt (ban_ghi_id, thu_tu, ten, so_tien, han)
        values (p_ban_ghi, v_i, trim(v ->> 'ten'), (v ->> 'so_tien')::numeric, (v ->> 'han')::date) returning id into v_id;
      end if;
    exception when check_violation or not_null_violation or invalid_text_representation or invalid_datetime_format or numeric_value_out_of_range then
      raise exception 'Đợt %: cần tên và số tiền > 0', v_i;
    end;
    v_giu := v_giu || v_id; v_id := null;
  end loop;
  delete from public.ban_ghi_dot_tt where ban_ghi_id = p_ban_ghi and id <> all (v_giu);
end $$;

-- Ghi một khoản thu vào hoá đơn. {so_tien, ngay?, hinh_thuc?, dot_id?, ghi_chu?}. Không thu quá số còn nợ.
create function public.ghi_khoan_thu(p_hoa_don uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; v_tien numeric; v_con numeric; v_dot uuid; v_id uuid;
begin
  select * into c from public.chung_tu where id = p_hoa_don and loai = 'hoa_don' for update;
  if not found then raise exception 'Không có hoá đơn này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  if c.trang_thai = 'huy' then raise exception 'Hoá đơn đã huỷ'; end if;
  v_tien := (p_du_lieu ->> 'so_tien')::numeric;
  if v_tien is null or v_tien <= 0 then raise exception 'Số tiền thu phải lớn hơn 0'; end if;
  v_con := c.tong_tien - coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_hoa_don), 0);
  if v_tien > v_con then raise exception 'Thu vượt số còn nợ của hoá đơn (còn % đ)', to_char(v_con, 'FM999G999G999G999'); end if;
  v_dot := nullif(p_du_lieu ->> 'dot_id', '')::uuid;
  if v_dot is not null and not exists (select 1 from public.ban_ghi_dot_tt where id = v_dot and ban_ghi_id = c.ban_ghi_id) then
    raise exception 'Đợt thanh toán không thuộc thẻ này';
  end if;
  begin
    insert into public.khoan_thu (chung_tu_id, dot_id, so_tien, ngay, hinh_thuc, ghi_chu, nguoi_tao)
    values (p_hoa_don, v_dot, v_tien, coalesce((p_du_lieu ->> 'ngay')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date),
            coalesce(p_du_lieu ->> 'hinh_thuc', 'chuyen_khoan'), nullif(trim(p_du_lieu ->> 'ghi_chu'), ''), public.toi())
    returning id into v_id;
  exception when check_violation or invalid_datetime_format then raise exception 'Khoản thu không hợp lệ (ngày, hình thức)'; end;
  perform public.cap_nhat_tt_hoa_don(p_hoa_don);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', v_id::text, 'INSERT', jsonb_build_object('hoa_don', p_hoa_don), c.cong_ty_id, c.he_sinh_thai_id);
  return v_id;
end $$;

create function public.xoa_khoan_thu(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu;
begin
  select ct.* into c from public.khoan_thu k join public.chung_tu ct on ct.id = k.chung_tu_id where k.id = p_id;
  if not found then raise exception 'Không có khoản thu này'; end if;
  perform public.kiem_quyen_tien(c.ban_ghi_id, 'chot');
  delete from public.khoan_thu where id = p_id;
  perform public.cap_nhat_tt_hoa_don(c.id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'khoan_thu', p_id::text, 'DELETE', jsonb_build_object('hoa_don', c.id), c.cong_ty_id, c.he_sinh_thai_id);
end $$;


-- ═════════════ Đọc ═════════════
-- Chứng từ, đợt thanh toán, khoản thu, công nợ của một thẻ.
create function public.ds_chung_tu_ban_ghi(p_ban_ghi uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  b := public.kiem_quyen_tien(p_ban_ghi, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', 'the:' || p_ban_ghi, 'XEM', b.cong_ty_id, b.he_sinh_thai_id);
  return (with ct as (
      select c.*, public.ma_chung_tu(c.loai, c.so, c.phien_ban) ma,
        coalesce((select sum(k.so_tien) from public.khoan_thu k where k.chung_tu_id = c.id), 0) da_thu
      from public.chung_tu c where c.ban_ghi_id = p_ban_ghi)
    select jsonb_build_object(
      'chung_tu', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'loai', loai, 'ma', ma, 'phien_ban', phien_ban, 'goc_id', goc_id,
          'trang_thai', trang_thai, 'ngay', ngay, 'han', han, 'tong_tien', tong_tien, 'da_thu', da_thu,
          'con_no', case when loai = 'hoa_don' and trang_thai <> 'huy' then tong_tien - da_thu end,
          'co_tiep', exists (select 1 from public.chung_tu x where x.goc_id = ct.id and x.trang_thai <> 'huy'))
          order by loai, so, phien_ban desc) from ct), '[]'),
      'dot', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ten', d.ten, 'so_tien', d.so_tien, 'han', d.han,
          'da_thu', coalesce((select sum(k.so_tien) from public.khoan_thu k where k.dot_id = d.id), 0)) order by d.thu_tu)
          from public.ban_ghi_dot_tt d where d.ban_ghi_id = p_ban_ghi), '[]'),
      'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'hoa_don_id', k.chung_tu_id, 'hoa_don', ct.ma, 'dot', d.ten, 'so_tien', k.so_tien,
          'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu, 'nguoi', nv.ho_ten) order by k.ngay desc, k.tao_luc desc)
          from public.khoan_thu k join ct on ct.id = k.chung_tu_id left join public.ban_ghi_dot_tt d on d.id = k.dot_id
          left join public.nhan_vien nv on nv.id = k.nguoi_tao), '[]'),
      'tong_hoa_don', coalesce((select sum(tong_tien) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'da_thu', coalesce((select sum(da_thu) from ct where loai = 'hoa_don' and trang_thai <> 'huy'), 0),
      'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(p_ban_ghi, 'sua'), 'chot', public.co_quyen_ban_ghi(p_ban_ghi, 'chot'))));
end $$;

-- Một chứng từ đủ để in: công ty, khách, thẻ, dòng, khoản thu (hoá đơn).
create function public.chi_tiet_chung_tu(p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c public.chung_tu; b public.ban_ghi;
begin
  select * into c from public.chung_tu where id = p_id;
  if not found then raise exception 'Không có chứng từ này'; end if;
  b := public.kiem_quyen_tien(c.ban_ghi_id, null);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
  values (auth.uid(), 'chung_tu', p_id::text, 'XEM', c.cong_ty_id, c.he_sinh_thai_id);
  return to_jsonb(c) || jsonb_build_object(
    'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban),
    'goc', (select jsonb_build_object('id', g.id, 'loai', g.loai, 'ma', public.ma_chung_tu(g.loai, g.so, g.phien_ban)) from public.chung_tu g where g.id = c.goc_id),
    'tiep', (select jsonb_agg(jsonb_build_object('id', x.id, 'loai', x.loai, 'ma', public.ma_chung_tu(x.loai, x.so, x.phien_ban), 'trang_thai', x.trang_thai))
             from public.chung_tu x where x.goc_id = c.id),
    'nguoi_tao_ten', (select ho_ten from public.nhan_vien where id = c.nguoi_tao),
    'cong_ty', (select jsonb_build_object('ten', ct.ten, 'ma_so_thue', ct.ma_so_thue, 'dia_chi', ct.dia_chi, 'so_dien_thoai', ct.so_dien_thoai, 'email', ct.email)
                from public.cong_ty ct where ct.id = c.cong_ty_id),
    'khach', (select jsonb_build_object('ten', d.ten, 'sdt', d.sdt, 'email', d.email, 'dia_chi', d.dia_chi) from public.doi_tac d where d.id = b.doi_tac_id),
    'the', jsonb_build_object('id', b.id, 'so', b.so, 'tieu_de', b.tieu_de, 'phu_trach', (select ho_ten from public.nhan_vien where id = b.phu_trach_id),
             'module', (select ma from public.module where id = b.module_id)),
    'dong', coalesce((select jsonb_agg(jsonb_build_object('ten', d.ten, 'don_vi', d.don_vi, 'so_luong', d.so_luong, 'don_gia', d.don_gia,
             'chiet_khau', d.chiet_khau, 'thue', d.thue, 'thanh_tien', d.thanh_tien, 'tien_thue', d.tien_thue, 'ma', h.ma) order by d.thu_tu)
             from public.chung_tu_dong d left join public.hang_hoa h on h.id = d.hang_hoa_id where d.chung_tu_id = p_id), '[]'),
    'thu', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'so_tien', k.so_tien, 'ngay', k.ngay, 'hinh_thuc', k.hinh_thuc, 'ghi_chu', k.ghi_chu)
             order by k.ngay, k.tao_luc) from public.khoan_thu k where k.chung_tu_id = p_id), '[]'),
    'da_thu', coalesce((select sum(so_tien) from public.khoan_thu where chung_tu_id = p_id), 0),
    'quyen', jsonb_build_object('sua', public.co_quyen_ban_ghi(b.id, 'sua'), 'chot', public.co_quyen_ban_ghi(b.id, 'chot')));
end $$;

-- Danh sách chứng từ một loại trong công ty — chỉ thẻ mình được xem tiền. p_loc: {trang_thai?, tu?, den?, tim?, con_no?: true}.
-- Có dòng trả về → ghi MỘT dòng nhật ký XEM.
create function public.ds_chung_tu(p_cong_ty uuid, p_loai text, p_loc jsonb default '{}') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; v_tim text := lower(nullif(trim(p_loc ->> 'tim'), ''));
begin
  if p_loai not in ('bao_gia', 'don_hang', 'hoa_don') then raise exception 'Loại chứng từ không hợp lệ'; end if;
  select coalesce(jsonb_agg(x order by x ->> 'ngay' desc, x ->> 'ma' desc), '[]') into v from (
    select jsonb_build_object('id', c.id, 'ma', public.ma_chung_tu(c.loai, c.so, c.phien_ban), 'trang_thai', c.trang_thai, 'ngay', c.ngay, 'han', c.han,
        'tong_tien', c.tong_tien, 'da_thu', t.thu, 'con_no', case when c.loai = 'hoa_don' and c.trang_thai <> 'huy' then c.tong_tien - t.thu end,
        'ban_ghi_id', b.id, 'the_so', b.so, 'tieu_de', b.tieu_de, 'module', m.ma, 'khach', d.ten, 'phu_trach', nv.ho_ten) x
    from public.chung_tu c
    join public.ban_ghi b on b.id = c.ban_ghi_id
    join public.module m on m.id = b.module_id
    left join public.doi_tac d on d.id = b.doi_tac_id
    left join public.nhan_vien nv on nv.id = b.phu_trach_id
    cross join lateral (select coalesce(sum(k.so_tien), 0) thu from public.khoan_thu k where k.chung_tu_id = c.id) t
    where c.cong_ty_id = p_cong_ty and c.loai = p_loai
      and (nullif(p_loc ->> 'trang_thai', '') is null or c.trang_thai = p_loc ->> 'trang_thai')
      and (nullif(p_loc ->> 'tu', '') is null or c.ngay >= (p_loc ->> 'tu')::date)
      and (nullif(p_loc ->> 'den', '') is null or c.ngay <= (p_loc ->> 'den')::date)
      and (coalesce((p_loc ->> 'con_no')::boolean, false) = false or (c.trang_thai <> 'huy' and c.tong_tien > t.thu))
      and (v_tim is null or lower(public.ma_chung_tu(c.loai, c.so, c.phien_ban)) like '%' || v_tim || '%'
           or lower(b.tieu_de) like '%' || v_tim || '%' or lower(coalesce(d.ten, '')) like '%' || v_tim || '%')
      and public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.xem_nhay_cam', b.id, b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
    order by c.ngay desc limit 1000) s;
  if jsonb_array_length(v) > 0 then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, he_sinh_thai_id)
    select auth.uid(), 'chung_tu', 'ds:' || p_loai, 'XEM', p_cong_ty, c.he_sinh_thai_id from public.cong_ty c where c.id = p_cong_ty;
  end if;
  return v;
end $$;

revoke execute on function public.kiem_quyen_tien(uuid, text), public.tao_chung_tu(public.ban_ghi, text, uuid, date, text),
  public.cap_nhat_tt_hoa_don(uuid) from public, anon, authenticated;
revoke execute on function public.tao_bao_gia(uuid, date, text), public.chuyen_chung_tu(uuid, date), public.doi_trang_thai_chung_tu(uuid, text),
  public.luu_dot_tt(uuid, jsonb), public.ghi_khoan_thu(uuid, jsonb), public.xoa_khoan_thu(uuid),
  public.ds_chung_tu_ban_ghi(uuid), public.chi_tiet_chung_tu(uuid), public.ds_chung_tu(uuid, text, jsonb) from public, anon;
grant execute on function public.tao_bao_gia(uuid, date, text), public.chuyen_chung_tu(uuid, date), public.doi_trang_thai_chung_tu(uuid, text),
  public.luu_dot_tt(uuid, jsonb), public.ghi_khoan_thu(uuid, jsonb), public.xoa_khoan_thu(uuid),
  public.ds_chung_tu_ban_ghi(uuid), public.chi_tiet_chung_tu(uuid), public.ds_chung_tu(uuid, text, jsonb) to authenticated;

insert into public.schema_migrations (ten) values ('086_chung_tu_ban_hang');

commit;
