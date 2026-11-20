-- 354 — Giới hạn đổi email hồ sơ khi email là tên đăng nhập (T-447 NODE-1).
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

insert into public.schema_migrations (ten) values ('354_tai_khoan_email_gioi_han');

commit;
