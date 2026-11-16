-- 007 — P0 an toàn / pháp lý
--   1. Bắt đổi mật khẩu sau mật khẩu tạm — chặn ở DB: toi() = null khi phai_doi_mat_khau → RLS chặn mọi dữ liệu.
--   2. Ghi đăng nhập sai / đăng xuất / đổi mật khẩu vào nhật ký (đăng nhập sai: chỉ service_role ghi được).
--   3. Ẩn danh hoá người đã nghỉ theo NĐ 13/2023: xoá dữ liệu định danh, lọc cả nhật ký cũ;
--      GIỮ mã NV, lịch sử công tác, lương, loại hợp đồng (luật kế toán / lao động buộc lưu sổ — hết danh tính
--      thì không còn là dữ liệu cá nhân).

begin;

alter table public.nhan_vien
  add column phai_doi_mat_khau boolean not null default false,
  add column da_an_danh_luc timestamptz;

-- Đang dùng mật khẩu tạm → chưa có danh tính trong hệ thống.
create or replace function public.toi() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.nhan_vien
  where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec' and not tai_khoan_bi_khoa and not phai_doi_mat_khau
$$;

-- Tình trạng tài khoản của người đang đăng nhập — đọc được cả khi toi() đang null (để biết vì sao).
create function public.tinh_trang_tai_khoan() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select jsonb_build_object('co_ho_so', true, 'ho_ten', ho_ten, 'email', email,
      'phai_doi_mat_khau', phai_doi_mat_khau, 'bi_khoa', tai_khoan_bi_khoa, 'nghi_viec', trang_thai = 'nghi_viec')
    from public.nhan_vien where auth_user_id = auth.uid()), jsonb_build_object('co_ho_so', false))
$$;

-- Sau khi người dùng tự đặt mật khẩu mới (backend đã đổi ở Supabase Auth): bỏ cờ + ghi nhật ký.
create function public.da_doi_mat_khau() returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.nhan_vien set phai_doi_mat_khau = false where auth_user_id = auth.uid();
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'tai_khoan', id::text, 'DOI_MAT_KHAU', id, he_sinh_thai_id
  from public.nhan_vien where auth_user_id = auth.uid();
end $$;

create function public.ghi_dang_xuat() returns void
language sql security definer set search_path = '' as $$
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'tai_khoan', id::text, 'DANG_XUAT', id, he_sinh_thai_id
  from public.nhan_vien where auth_user_id = auth.uid();
$$;

-- Đăng nhập sai: gắn vào nhân viên có email đó (nếu có) để quản trị HST của họ thấy.
-- CHỈ service_role gọi (backend) — nếu mở cho anon, ai cũng bơm được nhật ký giả về một email.
create function public.ghi_dang_nhap_sai(p_email text, p_ip text, p_thiet_bi text, p_ly_do text) returns void
language sql security definer set search_path = '' as $$
  insert into public.nhat_ky (bang, ban_ghi_id, hanh_dong, sau, nhan_vien_id, he_sinh_thai_id)
  select 'tai_khoan', left(lower(p_email), 200), 'DANG_NHAP_SAI',
         jsonb_build_object('email', left(lower(p_email), 200), 'ip', left(p_ip, 64), 'thiet_bi', left(p_thiet_bi, 200), 'ly_do', left(p_ly_do, 100)),
         nv.id, nv.he_sinh_thai_id
  from (select 1) x
  left join public.nhan_vien nv on lower(nv.email) = lower(p_email) and nv.da_an_danh_luc is null
$$;

-- ═════════════ Ẩn danh hoá ═════════════
insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu) values
  ('nhan_vien.an_danh', 'Hồ sơ nhân sự', 'Ẩn danh hoá người đã nghỉ', 'Xoá vĩnh viễn dữ liệu định danh theo yêu cầu (NĐ 13/2023) — không hoàn tác', 35);
insert into public.vai_tro_quyen_mau (vai_tro, quyen) values ('quan_tri', 'nhan_vien.an_danh');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen)
  select he_sinh_thai_id, 'quan_tri', 'nhan_vien.an_danh' from public.vai_tro where ma = 'quan_tri'
  on conflict do nothing;

create function public.an_danh_hoa(p_nv uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v public.nhan_vien; v_auth uuid;
  -- khoá chứa dữ liệu định danh trong nhật ký cũ (truoc/sau của bảng nhan_vien, đăng nhập sai)
  k_ho_so text[] := array['ho_ten', 'email', 'so_dien_thoai', 'email_ca_nhan', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'dan_toc', 'auth_user_id'];
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.an_danh') then
    raise exception 'Không có quyền ẩn danh hoá hồ sơ này' using errcode = '42501';
  end if;
  select * into v from public.nhan_vien where id = p_nv for update;
  if v.trang_thai <> 'nghi_viec' then raise exception 'Chỉ ẩn danh hoá được người đã nghỉ việc'; end if;
  if v.da_an_danh_luc is not null then raise exception 'Hồ sơ này đã được ẩn danh hoá'; end if;
  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi căn cứ ẩn danh hoá (ví dụ: đơn yêu cầu xoá dữ liệu ngày …)'; end if;
  v_auth := v.auth_user_id;

  update public.nhan_vien set
    ho_ten = 'Nhân viên đã ẩn danh ' || ma_nv, email = null, so_dien_thoai = null, email_ca_nhan = null,
    ngay_sinh = null, gioi_tinh = null, quoc_tich = null, dan_toc = null, auth_user_id = null,
    da_an_danh_luc = now()
  where id = p_nv;

  -- giữ lương / loại hợp đồng / BHXH (số tiền) để đối chiếu sổ sách; xoá mọi thứ trỏ về một con người cụ thể
  update public.nhan_vien_rieng_tu set
    cccd = null, ngay_cap_cccd = null, noi_cap_cccd = null, ma_so_thue = null, so_so_bhxh = null,
    ngan_hang = null, so_tai_khoan = null, dia_chi = null, lien_he_khan_cap = null
  where nhan_vien_id = p_nv;

  -- lọc nhật ký cũ (ngoại lệ hợp pháp duy nhất cho "nhật ký không sửa"): bỏ các khoá định danh
  update public.nhat_ky set truoc = truoc - k_ho_so, sau = sau - k_ho_so
  where nhan_vien_id = p_nv and bang = 'nhan_vien';
  update public.nhat_ky set ban_ghi_id = p_nv::text, sau = sau - array['email', 'ip', 'thiet_bi']
  where nhan_vien_id = p_nv and hanh_dong in ('DANG_NHAP_SAI', 'DANG_NHAP');

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'nhan_vien', p_nv::text, 'AN_DANH', p_nv, v.he_sinh_thai_id, p_ly_do);
  return v_auth; -- backend xoá tài khoản Supabase Auth này
end $$;

-- view: thêm cờ ẩn danh để danh sách / hồ sơ hiện đúng
create or replace view public.v_nhan_vien with (security_invoker = true) as
select distinct on (tv.nhan_vien_id, tv.cong_ty_id)
  nv.id, nv.ma_nv, nv.ho_ten, nv.email, nv.so_dien_thoai, nv.trang_thai, nv.ngay_vao, nv.ngay_nghi,
  tv.he_sinh_thai_id, tv.cong_ty_id,
  tv.phong_ban_id, pb.ten as phong_ban,
  tv.khu_vuc_id,   kv.ten as khu_vuc,
  tv.chuc_danh_id, cd.ten as chuc_danh,
  tv.vai_tro, tv.tu_ngay, tv.den_ngay,
  (tv.den_ngay is null or tv.den_ngay >= current_date) as con_lam,
  tv.quan_ly_id, ql.ho_ten as quan_ly,
  (nv.auth_user_id is not null) as co_tai_khoan,
  nv.tai_khoan_bi_khoa,
  (nv.da_an_danh_luc is not null) as da_an_danh
from public.thanh_vien tv
join public.nhan_vien nv on nv.id = tv.nhan_vien_id
left join public.phong_ban pb on pb.id = tv.phong_ban_id
left join public.khu_vuc kv on kv.id = tv.khu_vuc_id
left join public.chuc_danh cd on cd.id = tv.chuc_danh_id
left join public.nhan_vien ql on ql.id = tv.quan_ly_id
order by tv.nhan_vien_id, tv.cong_ty_id, tv.tu_ngay desc;

grant execute on function public.tinh_trang_tai_khoan(), public.da_doi_mat_khau(), public.ghi_dang_xuat(),
  public.an_danh_hoa(uuid, text) to authenticated;
revoke execute on function public.ghi_dang_nhap_sai(text, text, text, text) from public, anon, authenticated;
grant execute on function public.ghi_dang_nhap_sai(text, text, text, text) to service_role;

insert into public.schema_migrations (ten) values ('007_mat_khau_dang_nhap_an_danh');

commit;
