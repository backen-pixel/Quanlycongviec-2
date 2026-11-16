-- 005 — Canh quản lý tài khoản đăng nhập (cấp, đặt lại mật khẩu, khoá).
-- Lỗ cần chặn: người có quyền 'nhan_vien.tai_khoan' (vai Nhân sự) đặt lại mật khẩu của QUẢN TRỊ rồi đăng nhập thay
-- → leo thang quyền. Luật: chỉ quản lý được tài khoản của người KHÔNG cao quyền hơn mình, và không tự khoá mình.

begin;

create function public.co_the_quan_ly_tai_khoan(p_nv uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_nv is distinct from public.toi()
    and public.co_quyen_tren_nv(p_nv, 'nhan_vien.tai_khoan')
    -- người đích là quản trị HST → chỉ quản trị của chính HST đó
    and not exists (
      select 1 from public.quan_tri_he_sinh_thai q
      where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri()))
    -- người đích là quản trị công ty → mình phải có to_chuc.sua ở công ty đó
    and not exists (
      select 1 from public.thanh_vien tv
      where tv.nhan_vien_id = p_nv and tv.vai_tro = 'quan_tri'
        and (tv.den_ngay is null or tv.den_ngay >= current_date)
        and not public.co_quyen(tv.cong_ty_id, 'to_chuc.sua'))
$$;

create function public.dat_khoa_tai_khoan(p_nv uuid, p_khoa boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_the_quan_ly_tai_khoan(p_nv) then
    raise exception 'Không có quyền khoá / mở khoá tài khoản này' using errcode = '42501';
  end if;
  update public.nhan_vien set tai_khoan_bi_khoa = p_khoa where id = p_nv;
end $$;

grant execute on function public.co_the_quan_ly_tai_khoan(uuid), public.dat_khoa_tai_khoan(uuid, boolean) to authenticated;

insert into public.schema_migrations (ten) values ('005_canh_tai_khoan');

commit;
