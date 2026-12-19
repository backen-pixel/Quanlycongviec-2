-- 638: TỐI ƯU màn Nhân viên và cây tổ chức — hai hàm ĐỌC gộp, mỗi API còn một lần gọi thay vì 6–7 câu song song.
--   Vì sao: backend gọi Supabase qua HTTP; mỗi câu song song cần một kết nối riêng. Đo 17/12 từ máy dev: 1 yêu cầu trên kết nối nóng ~220 ms,
--   7 yêu cầu song song lúc kết nối nguội (sau vài giây không dùng) 1.100–1.330 ms — trong khi CSDL chỉ mất ~33 ms mỗi lần quét v_nhan_vien.
--   GET /api/nhan-vien bắn 7 câu (1 danh sách + 6 câu đếm = 8 lần quét), GET /api/to-chuc/cay bắn 7 câu.
--   Hai hàm là SECURITY INVOKER: chạy bằng quyền người gọi, RLS và quyền cột của từng bảng / view áp y như khi backend đọc thẳng.
--   Không đụng hàm quyền nào, không sửa 5 hàm chung.
--   SIẾT / NỚI: không (ai thấy gì vẫn thế). Hoàn tác: 638_doc_gop_nhan_vien_cay_rollback.sql (lui mã backend trước).
begin;

-- Sáu số của thẻ thống kê màn Nhân viên, đếm trong cả công ty bằng MỘT lần quét. p_dau_nam: ngày 01/01 năm nay do backend đưa (giữ cách tính cũ).
create function public.thong_ke_nhan_vien(p_cong_ty uuid, p_dau_nam date) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select jsonb_build_object(
    'chinh_thuc',     count(*) filter (where trang_thai = 'chinh_thuc'),
    'thu_viec',       count(*) filter (where trang_thai = 'thu_viec'),
    'nghi_viec',      count(*) filter (where trang_thai = 'nghi_viec'),
    'chua_tai_khoan', count(*) filter (where trang_thai <> 'nghi_viec' and not co_tai_khoan),
    'bi_khoa',        count(*) filter (where trang_thai <> 'nghi_viec' and tai_khoan_bi_khoa),
    'nghi_nam_nay',   count(*) filter (where trang_thai = 'nghi_viec' and ngay_nghi >= p_dau_nam))
  from public.v_nhan_vien where cong_ty_id = p_cong_ty
$$;

-- Cây tổ chức người gọi thấy được: đúng 7 danh sách (cột, điều kiện, thứ tự) mà GET /api/to-chuc/cay từng đọc riêng.
-- p_tran_nguoi: số người tối đa lấy về (backend xin trần + 1 để biết có bị cắt).
create function public.cay_to_chuc(p_tran_nguoi int) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select jsonb_build_object(
    'he_sinh_thai', (select coalesce(jsonb_agg(to_jsonb(x) order by x.ten), '[]')
      from (select id, ma, ten, quy_mo, nganh_nghe, phan_he from public.he_sinh_thai) x),
    'cong_ty', (select coalesce(jsonb_agg(to_jsonb(x) order by x.ten), '[]')
      from (select id, ma, ten, he_sinh_thai_id, dang_hoat_dong, ma_so_thue, dia_chi, so_dien_thoai, email, vung_luong, ty_le_tnld, ai_bat, ai_han_muc_thang
            from public.cong_ty) x),
    'phong_ban', (select coalesce(jsonb_agg(to_jsonb(x) order by x.ten), '[]')
      from (select id, ten, cong_ty_id, dang_hoat_dong from public.phong_ban) x),
    'khu_vuc', (select coalesce(jsonb_agg(to_jsonb(x) order by x.ten), '[]')
      from (select id, ma, ten, dia_chi, cong_ty_id, dang_hoat_dong, vung_luong from public.khu_vuc) x),
    'chuc_danh', (select coalesce(jsonb_agg(to_jsonb(x) order by x.thu_tu, x.ten), '[]')
      from (select id, ma, ten, nhom, thu_tu, cong_ty_id, dang_hoat_dong from public.chuc_danh) x),
    -- người đang làm mình xem được (RLS nhan_vien.doc) — web dựng sơ đồ quản lý
    'nguoi', (select coalesce(jsonb_agg(to_jsonb(x)), '[]')
      from (select id, ho_ten, cong_ty_id, phong_ban_id, khu_vuc_id, chuc_danh_id, vai_tro, quan_ly_id
            from public.v_nhan_vien where con_lam and trang_thai <> 'nghi_viec' limit p_tran_nguoi) x),
    -- quản lý HST: RLS chỉ cho quản trị HST (và chính người đó) thấy; tên để trống nếu không đọc được hồ sơ
    'quan_tri_hst', (select coalesce(jsonb_agg(to_jsonb(x)), '[]')
      from (select q.he_sinh_thai_id, q.nhan_vien_id, nv.ho_ten
            from public.quan_tri_he_sinh_thai q left join public.nhan_vien nv on nv.id = q.nhan_vien_id) x))
$$;

revoke execute on function public.thong_ke_nhan_vien(uuid, date), public.cay_to_chuc(int) from public, anon;
grant execute on function public.thong_ke_nhan_vien(uuid, date), public.cay_to_chuc(int) to authenticated;

insert into public.schema_migrations (ten) values ('638_doc_gop_nhan_vien_cay');

commit;
