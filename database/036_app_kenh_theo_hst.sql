-- 036: KHOÁ APP META THEO HỆ SINH THÁI (Marketing › Mạng xã hội › Cài đặt › Cấu hình app)
--   Mỗi HST tự khai app Meta của mình: App ID, App Secret (mã hoá AES-256-GCM ở backend bằng KHOA_TOKEN_KENH, "v1:…"),
--   Verify token (DB tự sinh), Login Config ID. Không khai thì backend dùng biến môi trường (FB_APP_ID…) như cũ.
--   Người dùng KHÔNG đọc thẳng bảng: quản trị HST xem qua app_kenh_xem (không có App Secret); lưu qua backend (service_role)
--   vì backend phải mã hoá khoá trước — DB vẫn kiểm quyền theo người bấm (giống luu_ket_noi_kenh 030).
--   Webhook (backend) chỉ nhận sự kiện của Trang khi chữ ký khớp khoá CỦA HST SỞ HỮU TRANG (hoặc khoá chung trên máy chủ):
--   quản trị HST A biết khoá của A cũng không giả được tin cho Trang của HST B.
begin;

create table public.app_kenh (
  he_sinh_thai_id uuid not null references public.he_sinh_thai(id) on delete cascade,
  kenh text not null check (kenh in ('facebook')),
  app_id text not null check (app_id ~ '^[0-9]{5,30}$'),
  bi_mat text not null check (bi_mat ~ '^v1:'),
  verify_token text not null check (verify_token ~ '^[a-f0-9]{32,64}$'),
  login_config_id text check (login_config_id ~ '^[0-9]{5,30}$'),
  cap_nhat_boi uuid references public.nhan_vien(id) on delete set null,
  cap_nhat_luc timestamptz not null default now(),
  primary key (he_sinh_thai_id, kenh)
);
alter table public.app_kenh enable row level security;   -- không có policy: chỉ đi qua hàm
revoke all on public.app_kenh from anon, authenticated;

-- Quản trị HST xem cấu hình (không bao giờ trả App Secret). Chưa khai → null.
create function public.app_kenh_xem(p_hst uuid, p_kenh text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_hst is null or p_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Cần quyền quản trị hệ sinh thái' using errcode = '42501';
  end if;
  return (select jsonb_build_object('app_id', a.app_id, 'co_bi_mat', true, 'verify_token', a.verify_token,
                                    'login_config_id', a.login_config_id, 'cap_nhat_luc', a.cap_nhat_luc)
          from public.app_kenh a where a.he_sinh_thai_id = p_hst and a.kenh = p_kenh);
end $$;

-- Lưu (chỉ service_role: backend mã hoá App Secret trước). p_bi_mat null = giữ khoá cũ (đổi App ID / Config ID).
create function public.app_kenh_luu(p_nguoi uuid, p_hst uuid, p_kenh text, p_app_id text, p_bi_mat text, p_login_config_id text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  -- kiểm quyền như chính người bấm (chỉ trong giao dịch này)
  perform set_config('request.jwt.claim.sub', coalesce(p_nguoi::text, ''), true),
          set_config('request.jwt.claims', jsonb_build_object('sub', p_nguoi, 'role', 'authenticated')::text, true);
  if p_nguoi is null or p_hst is null or p_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Cần quyền quản trị hệ sinh thái' using errcode = '42501';
  end if;
  -- đã có → sửa (bí mật null = giữ, verify token giữ nguyên); chưa có → tạo (bắt buộc bí mật, sinh verify token)
  update public.app_kenh set app_id = p_app_id, bi_mat = coalesce(p_bi_mat, bi_mat), login_config_id = nullif(trim(p_login_config_id), ''),
         cap_nhat_boi = public.toi(), cap_nhat_luc = now()
  where he_sinh_thai_id = p_hst and kenh = p_kenh;
  if found then return; end if;
  if p_bi_mat is null then raise exception 'Nhập App Secret'; end if;
  insert into public.app_kenh (he_sinh_thai_id, kenh, app_id, bi_mat, verify_token, login_config_id, cap_nhat_boi)
  values (p_hst, p_kenh, p_app_id, p_bi_mat, replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''),
          nullif(trim(p_login_config_id), ''), public.toi());
end $$;

-- Xoá cấu hình (quay về biến môi trường của máy chủ)
create function public.app_kenh_xoa(p_hst uuid, p_kenh text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if p_hst is null or p_hst not in (select public.hst_toi_quan_tri()) then
    raise exception 'Cần quyền quản trị hệ sinh thái' using errcode = '42501';
  end if;
  delete from public.app_kenh where he_sinh_thai_id = p_hst and kenh = p_kenh;
end $$;

-- Backend (service_role) đọc đủ để kiểm chữ ký webhook / đăng nhập Facebook / kiểm token
create function public.app_kenh_tat_ca(p_kenh text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('he_sinh_thai_id', he_sinh_thai_id, 'app_id', app_id, 'bi_mat', bi_mat,
                                               'verify_token', verify_token, 'login_config_id', login_config_id)), '[]')
  from public.app_kenh where kenh = p_kenh
$$;

revoke execute on function public.app_kenh_xem(uuid, text), public.app_kenh_luu(uuid, uuid, text, text, text, text),
  public.app_kenh_xoa(uuid, text), public.app_kenh_tat_ca(text) from public, anon;
grant execute on function public.app_kenh_xem(uuid, text), public.app_kenh_xoa(uuid, text) to authenticated;
revoke execute on function public.app_kenh_luu(uuid, uuid, text, text, text, text), public.app_kenh_tat_ca(text) from authenticated;
grant execute on function public.app_kenh_luu(uuid, uuid, text, text, text, text), public.app_kenh_tat_ca(text) to service_role;

commit;
