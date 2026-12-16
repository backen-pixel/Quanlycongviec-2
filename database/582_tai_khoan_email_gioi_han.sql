-- 582 — Giới hạn đổi email hồ sơ khi email là tên đăng nhập (T-447 NODE-1).
-- Lỗ: người có quyền sửa hồ sơ (Nhân sự) đổi email của QUẢN TRỊ (chưa có tài khoản) → khi quản trị được cấp tài khoản,
-- Auth lấy luôn email đó (email_confirm: true) → Nhân sự chiếm được tài khoản. Cũng đổi email của người ĐÃ có tài khoản
-- làm email hồ sơ lệch email Auth.
-- Luật: đổi nhan_vien.email của người (a) đã có tài khoản (auth_user_id) hoặc (b) đang là quản trị công ty / quản trị HST
-- chỉ khi người gọi qua co_the_quan_ly_tai_khoan(id) hoặc là quản trị HST của người đó. Tự đổi email của chính mình khi đã
-- có tài khoản: chặn (email Auth không đổi theo). service_role (auth.uid() null) không bị chặn.
-- Trigger RIÊNG (không đụng chan_tu_sua_nhan_vien của 050/351).
begin;

create function public.chan_doi_email_dang_nhap() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or new.email is not distinct from old.email then
    return new;
  end if;
  -- sau soát vòng 1 (582-1): an_danh_hoa đặt email = null (nghĩa vụ NĐ 13/2023) — chỉ khi hàm đó đặt cờ phiên và email về null
  if new.email is null and coalesce(current_setting('app.dang_an_danh', true), '') = '1' then
    return new;
  end if;
  if old.auth_user_id is not null and old.id is not distinct from public.toi() then
    raise exception 'Không có quyền đổi email đăng nhập của người này' using errcode = '42501';
  end if;
  if (old.auth_user_id is not null
      or exists (select 1 from public.quan_tri_he_sinh_thai q where q.nhan_vien_id = old.id)
      or exists (select 1 from public.thanh_vien tv
                 where tv.nhan_vien_id = old.id and tv.vai_tro = 'quan_tri'
                   and (tv.den_ngay is null or tv.den_ngay >= current_date)))
     and not (public.co_the_quan_ly_tai_khoan(old.id) or public.la_quan_tri_hst_cua_nv(old.id)) then
    raise exception 'Không có quyền đổi email đăng nhập của người này' using errcode = '42501';
  end if;
  return new;
end $$;

create trigger chan_doi_email before update of email on public.nhan_vien
  for each row execute function public.chan_doi_email_dang_nhap();

revoke execute on function public.chan_doi_email_dang_nhap() from public, anon, authenticated;

-- 582-1: an_danh_hoa bản 579 + cờ phiên app.dang_an_danh quanh đúng câu update hồ sơ (mọi luật 049/351 giữ nguyên; quyền thực thi giữ như cũ)
create or replace function public.an_danh_hoa(p_nv uuid, p_ly_do text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v public.nhan_vien; v_auth uuid;
  -- khoá chứa dữ liệu định danh trong nhật ký cũ (truoc/sau của bảng nhan_vien, đăng nhập sai)
  k_ho_so text[] := array['ho_ten', 'email', 'so_dien_thoai', 'email_ca_nhan', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'dan_toc', 'auth_user_id'];
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.an_danh') then
    raise exception 'Không có quyền ẩn danh hoá hồ sơ này' using errcode = '42501';
  end if;
  -- ISO-1: người đích là quản trị HST → chỉ quản trị chính HST đó
  if exists (select 1 from public.quan_tri_he_sinh_thai q
             where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri())) then
    raise exception 'Không có quyền ẩn danh hoá hồ sơ này' using errcode = '42501';
  end if;
  -- ISO-1: không hoàn tác → quản trị HST của người đó, hoặc có quyền ẩn danh ở MỌI công ty người đó từng thuộc
  if not exists (select 1 from public.nhan_vien n where n.id = p_nv and n.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
     and exists (select 1 from (select distinct cong_ty_id from public.thanh_vien where nhan_vien_id = p_nv) ct
                 where not public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, 'nhan_vien.an_danh')) then
    raise exception 'Người này từng thuộc công ty mà bạn không có quyền — cần quản trị hệ sinh thái ẩn danh hoá' using errcode = '42501';
  end if;
  select * into v from public.nhan_vien where id = p_nv for update;
  if v.trang_thai <> 'nghi_viec' then raise exception 'Chỉ ẩn danh hoá được người đã nghỉ việc'; end if;
  if v.da_an_danh_luc is not null then raise exception 'Hồ sơ này đã được ẩn danh hoá'; end if;
  if coalesce(trim(p_ly_do), '') = '' then raise exception 'Cần ghi căn cứ ẩn danh hoá (ví dụ: đơn yêu cầu xoá dữ liệu ngày …)'; end if;
  v_auth := v.auth_user_id;

  -- 582: cờ phiên (chỉ trong giao dịch) cho trigger chan_doi_email: đặt email = null ở đây không bị chặn
  perform set_config('app.dang_an_danh', '1', true);
  update public.nhan_vien set
    ho_ten = 'Nhân viên đã ẩn danh ' || ma_nv, email = null, so_dien_thoai = null, email_ca_nhan = null,
    ngay_sinh = null, gioi_tinh = null, quoc_tich = null, dan_toc = null, auth_user_id = null,
    da_an_danh_luc = now()
  where id = p_nv;
  perform set_config('app.dang_an_danh', '', true);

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

  -- 579: bản chép 5 khoá cá nhân trong nhat_ky_ca_nhan cũng xoá luôn
  delete from public.nhat_ky_ca_nhan where nhan_vien_id = p_nv;

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'nhan_vien', p_nv::text, 'AN_DANH', p_nv, v.he_sinh_thai_id, p_ly_do);
  return v_auth; -- backend xoá tài khoản Supabase Auth này
end $$;

insert into public.schema_migrations (ten) values ('582_tai_khoan_email_gioi_han');

commit;
