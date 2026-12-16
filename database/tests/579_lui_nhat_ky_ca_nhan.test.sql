-- PR #26 Codex v1 (NÊN SỬA 4): quy trình LUI 351 (phần nhật ký cá nhân + ẩn danh) chạy được và đưa DB về trạng thái trước 351:
-- an_danh_hoa bản 049, không còn helper chuyen_nhat_ky_ca_nhan_cu() (áp lại 351 không đụng hàm đã có), không còn bảng nhat_ky_ca_nhan. ROLLBACK.
begin;

-- ═══ bắt đầu khối LUI (giống hệt hướng dẫn lui trong thân PR) ═══
-- B1. Hoàn trả 5 khoá nhật ký cá nhân vào nhat_ky trước khi bỏ bảng
update public.nhat_ky n set truoc = coalesce(n.truoc, '{}'::jsonb) || coalesce(c.truoc, '{}'::jsonb), sau = coalesce(n.sau, '{}'::jsonb) || coalesce(c.sau, '{}'::jsonb)
from public.nhat_ky_ca_nhan c where c.nhat_ky_id = n.id;

-- B2. Khôi phục an_danh_hoa bản 049 (không còn xoá nhat_ky_ca_nhan)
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

-- B3. Dọn helper rồi mới bỏ bảng
drop function if exists public.chuyen_nhat_ky_ca_nhan_cu();
drop table if exists public.nhat_ky_ca_nhan;
-- ═══ hết khối LUI ═══

do $$ begin
  assert to_regproc('public.chuyen_nhat_ky_ca_nhan_cu') is null, 'helper chuyển nhật ký phải bị gỡ';
  assert to_regclass('public.nhat_ky_ca_nhan') is null, 'bảng nhat_ky_ca_nhan phải bị gỡ';
  assert pg_get_functiondef('public.an_danh_hoa(uuid, text)'::regprocedure) not like '%nhat_ky_ca_nhan%', 'an_danh_hoa phải về bản 049';
  assert has_function_privilege('authenticated', 'public.an_danh_hoa(uuid, text)', 'execute'), 'quyền thực thi an_danh_hoa giữ nguyên';
end $$;
rollback;
