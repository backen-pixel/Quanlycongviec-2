-- 591 — Khoá / mở khoá tài khoản cần HAI NGƯỜI: một người đề nghị, NGƯỜI KHÁC duyệt.
-- Bước 1 — Móng — ADR-QLCV2-02 §5.1, K12 (T-454; T-452 NG-13, phần hai người).
--
-- Trước: dat_khoa_tai_khoan (005) cho MỘT người có quyền quản lý tài khoản khoá / mở ngay. Nay:
--   1. Bảng de_nghi_khoa_tai_khoan (cho / da_duyet / tu_choi / da_huy), mỗi tài khoản đích tối đa MỘT đề nghị 'cho'.
--   2. de_nghi_khoa_tai_khoan(nv, khoa, ly_do): đòi co_the_quan_ly_tai_khoan(nv), có lý do 5–500 ký tự.
--   3. duyet_khoa_tai_khoan(de_nghi, dong_y): người duyệt KHÁC người đề nghị, KHÁC người đích, và cũng qua co_the_quan_ly_tai_khoan.
--      Đồng ý → đặt tai_khoan_bi_khoa cùng giao dịch (như dat_khoa_tai_khoan làm). Nhật ký: trigger ghi_nhat_ky trên bảng đề nghị
--      + dòng UPDATE nhan_vien kèm ly_do.
--   4. huy_de_nghi_khoa_tai_khoan: chính người đề nghị rút lại.
--   5. NGOẠI LỆ KHẨN CẤP (mặc định, chờ anh Hùng): quản trị HST của người đích được KHOÁ NGAY một mình (tài khoản bị chiếm…),
--      bắt buộc lý do 10–500 ký tự, không khoá chính mình, KHÔNG nhắm vào quản trị HST (đi đường hai người), tự huỷ đề nghị 'cho' của cùng đích, nhật ký riêng hanh_dong = 'KHOA_KHAN'. MỞ khoá không có ngoại lệ: luôn hai người.
--   6. dat_khoa_tai_khoan (005) giữ nguyên thân hàm nhưng THU EXECUTE của authenticated: client không khoá một mình bằng đường cũ nữa
--      (service_role vẫn gọi được). Backend POST /api/nhan-vien/:id/khoa chuyển sang tạo đề nghị.
-- Hàm vẫn DEFINER + search_path rỗng. Không sửa 001–588.
begin;

-- ═════════════ 1. Bảng đề nghị ═════════════
create table public.de_nghi_khoa_tai_khoan (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null references public.he_sinh_thai (id),
  cong_ty_id uuid references public.cong_ty (id),                 -- một công ty hiện tại của người đích (để lọc / nhật ký); có thể trống
  nhan_vien_id uuid not null references public.nhan_vien (id),    -- tài khoản đích
  khoa boolean not null,                                          -- true = khoá, false = mở khoá
  ly_do text not null check (length(trim(ly_do)) between 5 and 500),
  nguoi_de_nghi uuid not null references public.nhan_vien (id),
  de_nghi_luc timestamptz not null default now(),
  trang_thai text not null default 'cho' check (trang_thai in ('cho', 'da_duyet', 'tu_choi', 'da_huy')),
  nguoi_duyet uuid references public.nhan_vien (id),              -- người duyệt / từ chối; với 'da_huy' là người rút
  duyet_luc timestamptz,
  check ((trang_thai = 'cho') = (duyet_luc is null and nguoi_duyet is null))
);
-- khoá ngoại ghép (như 002 / 589): công ty và nhân viên đích phải CÙNG hệ sinh thái với dòng đề nghị. cong_ty_id trống → không kiểm (MATCH SIMPLE).
alter table public.de_nghi_khoa_tai_khoan
  add constraint de_nghi_khoa_cong_ty_cung_hst foreign key (cong_ty_id, he_sinh_thai_id) references public.cong_ty (id, he_sinh_thai_id),
  add constraint de_nghi_khoa_nv_cung_hst foreign key (nhan_vien_id, he_sinh_thai_id) references public.nhan_vien (id, he_sinh_thai_id);
create unique index de_nghi_khoa_mot_cho_idx on public.de_nghi_khoa_tai_khoan (nhan_vien_id) where trang_thai = 'cho';
create index de_nghi_khoa_hst_idx on public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, trang_thai);

alter table public.de_nghi_khoa_tai_khoan enable row level security;
revoke all on public.de_nghi_khoa_tai_khoan from anon, authenticated;
grant select on public.de_nghi_khoa_tai_khoan to authenticated;
-- chỉ người quản lý được tài khoản đích xem; không grant ghi trực tiếp (ghi qua hàm bên dưới)
create policy doc on public.de_nghi_khoa_tai_khoan for select to authenticated
  using (public.co_the_quan_ly_tai_khoan(nhan_vien_id));

create trigger nhat_ky_de_nghi_khoa after insert or update on public.de_nghi_khoa_tai_khoan
  for each row execute function public.ghi_nhat_ky();

-- ═════════════ 2. Đề nghị ═════════════
create function public.de_nghi_khoa_tai_khoan(p_nv uuid, p_khoa boolean, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_ly text := trim(coalesce(p_ly_do, '')); n public.nhan_vien; v_id uuid;
begin
  if v_toi is null or p_nv is null or p_khoa is null or not coalesce(public.co_the_quan_ly_tai_khoan(p_nv), false) then
    raise exception 'Không có quyền đề nghị khoá / mở khoá tài khoản này' using errcode = '42501';
  end if;
  if length(v_ly) not between 5 and 500 then raise exception 'Cần ghi lý do đề nghị, 5–500 ký tự'; end if;
  select * into n from public.nhan_vien where id = p_nv for update;
  if n.tai_khoan_bi_khoa = p_khoa then
    raise exception 'Tài khoản này đã ở trạng thái % rồi', case when p_khoa then 'khoá' else 'mở' end;
  end if;
  if exists (select 1 from public.de_nghi_khoa_tai_khoan where nhan_vien_id = p_nv and trang_thai = 'cho') then
    raise exception 'Đã có đề nghị đang chờ duyệt cho tài khoản này';
  end if;
  insert into public.de_nghi_khoa_tai_khoan (he_sinh_thai_id, cong_ty_id, nhan_vien_id, khoa, ly_do, nguoi_de_nghi)
  values (n.he_sinh_thai_id,
          (select tv.cong_ty_id from public.thanh_vien tv
           where tv.nhan_vien_id = p_nv and (tv.den_ngay is null or tv.den_ngay >= current_date)
           order by tv.tu_ngay desc nulls last limit 1),
          p_nv, p_khoa, v_ly, v_toi)
  returning id into v_id;
  return v_id;
end $$;

-- ═════════════ 3. Duyệt / từ chối ═════════════
create function public.duyet_khoa_tai_khoan(p_de_nghi uuid, p_dong_y boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); d public.de_nghi_khoa_tai_khoan;
begin
  if p_dong_y is null then raise exception 'Cần chọn đồng ý hoặc từ chối'; end if;
  select * into d from public.de_nghi_khoa_tai_khoan where id = p_de_nghi for update;
  if v_toi is null or not found then
    raise exception 'Không có quyền duyệt đề nghị này' using errcode = '42501';
  end if;
  if d.nguoi_de_nghi = v_toi then
    raise exception 'Không tự duyệt đề nghị khoá của chính mình' using errcode = '42501';
  end if;
  if d.nhan_vien_id = v_toi then
    raise exception 'Không tự duyệt đề nghị về tài khoản của chính mình' using errcode = '42501';
  end if;
  if not coalesce(public.co_the_quan_ly_tai_khoan(d.nhan_vien_id), false) then
    raise exception 'Không có quyền duyệt đề nghị này' using errcode = '42501';
  end if;
  if d.trang_thai <> 'cho' then raise exception 'Đề nghị này đã được xử lý'; end if;

  update public.de_nghi_khoa_tai_khoan
  set trang_thai = case when p_dong_y then 'da_duyet' else 'tu_choi' end, nguoi_duyet = v_toi, duyet_luc = now()
  where id = d.id;
  if p_dong_y then
    perform set_config('app.ly_do', left((case when d.khoa then 'Khoá' else 'Mở khoá' end) || ' tài khoản (đã duyệt hai người): ' || d.ly_do, 500), true);
    update public.nhan_vien set tai_khoan_bi_khoa = d.khoa where id = d.nhan_vien_id;
    perform set_config('app.ly_do', '', true);
  end if;
  return jsonb_build_object('nhan_vien_id', d.nhan_vien_id, 'khoa', d.khoa,
                            'trang_thai', case when p_dong_y then 'da_duyet' else 'tu_choi' end);
end $$;

-- ═════════════ 4. Người đề nghị rút lại ═════════════
create function public.huy_de_nghi_khoa_tai_khoan(p_de_nghi uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); d public.de_nghi_khoa_tai_khoan;
begin
  select * into d from public.de_nghi_khoa_tai_khoan where id = p_de_nghi for update;
  if v_toi is null or not found or d.nguoi_de_nghi <> v_toi then
    raise exception 'Chỉ người đã đề nghị mới rút lại được' using errcode = '42501';
  end if;
  if d.trang_thai <> 'cho' then raise exception 'Đề nghị này đã được xử lý'; end if;
  update public.de_nghi_khoa_tai_khoan set trang_thai = 'da_huy', nguoi_duyet = v_toi, duyet_luc = now() where id = d.id;
end $$;

-- ═════════════ 5. Khoá khẩn cấp (chỉ quản trị HST, chỉ KHOÁ) ═════════════
create function public.khoa_khan_tai_khoan(p_nv uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_ly text := trim(coalesce(p_ly_do, '')); n public.nhan_vien;
begin
  if v_toi is null or p_nv is null or p_nv = v_toi or not coalesce(public.la_quan_tri_hst_cua_nv(p_nv), false) then
    raise exception 'Chỉ quản trị hệ sinh thái mới khoá khẩn cấp được, và không khoá chính mình' using errcode = '42501';
  end if;
  if length(v_ly) not between 10 and 500 then raise exception 'Cần ghi lý do khoá khẩn cấp, 10–500 ký tự'; end if;
  -- đích là quản trị HST (của HST này hay HST khác) → không khoá khẩn: HST chỉ có 2 quản trị thì người bị khoá không duyệt mở được → khoá vĩnh viễn
  if exists (select 1 from public.quan_tri_he_sinh_thai q where q.nhan_vien_id = p_nv) then
    raise exception 'Không khoá khẩn quản trị hệ sinh thái — dùng đề nghị hai người' using errcode = '42501';
  end if;
  select * into n from public.nhan_vien where id = p_nv for update;
  if n.tai_khoan_bi_khoa then raise exception 'Tài khoản này đã bị khoá rồi'; end if;
  -- đề nghị đang chờ của cùng đích hết ý nghĩa → tự huỷ (đề nghị MỞ khoá tạo lại bình thường sau đó)
  perform set_config('app.ly_do', 'đã khoá khẩn', true);
  update public.de_nghi_khoa_tai_khoan set trang_thai = 'da_huy', nguoi_duyet = v_toi, duyet_luc = now()
  where nhan_vien_id = p_nv and trang_thai = 'cho';
  perform set_config('app.ly_do', left('Khoá khẩn cấp: ' || v_ly, 500), true);
  update public.nhan_vien set tai_khoan_bi_khoa = true where id = p_nv;
  perform set_config('app.ly_do', '', true);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'nhan_vien', p_nv::text, 'KHOA_KHAN', jsonb_build_object('tai_khoan_bi_khoa', true), p_nv, n.he_sinh_thai_id, v_ly);
end $$;

-- ═════════════ 6. Quyền gọi ═════════════
revoke execute on function public.de_nghi_khoa_tai_khoan(uuid, boolean, text), public.duyet_khoa_tai_khoan(uuid, boolean),
  public.huy_de_nghi_khoa_tai_khoan(uuid), public.khoa_khan_tai_khoan(uuid, text) from public, anon;
grant execute on function public.de_nghi_khoa_tai_khoan(uuid, boolean, text), public.duyet_khoa_tai_khoan(uuid, boolean),
  public.huy_de_nghi_khoa_tai_khoan(uuid), public.khoa_khan_tai_khoan(uuid, text) to authenticated;
-- đường khoá một mình của 005: không còn cho client
revoke execute on function public.dat_khoa_tai_khoan(uuid, boolean) from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('591_khoa_tai_khoan_hai_nguoi');
commit;
