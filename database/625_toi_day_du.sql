-- 625: TỐI ƯU GET /api/auth/toi — một hàm trả đủ "tôi là ai" trong MỘT lần gọi, thay cho 6 câu chạy thành 3 đợt nối tiếp.
--   Vì sao: mọi lần tải trang đều chờ /auth/toi. Đo 17/12 từ máy dev: mỗi lượt đi về tới Supabase tốn 200–480 ms dù chưa chạy câu nào
--   (kết nối mới: hơn 1 giây), nên 3 đợt nối tiếp là phần chậm chính. Một lần gọi = một lượt.
--   Hàm chạy bằng QUYỀN NGƯỜI GỌI (security invoker): RLS của nhan_vien, cong_ty, he_sinh_thai, thanh_vien áp y như khi backend đọc từng bảng;
--   hàm không nhận tham số, chỉ đọc theo auth.uid() nên không hỏi được về người khác. Các hàm quyền (tinh_trang_tai_khoan, quyen_cua_toi,
--   hst_toi_quan_tri) được GỌI, không sửa thân.
--   Tài khoản chưa có hồ sơ / bị khoá / nghỉ việc / phải đổi mật khẩu: trả RIÊNG tình trạng rồi dừng, không đọc gì thêm.
--   vai_tro: cùng kết quả với `v_nhan_vien where id = <tôi> and con_lam` (thân view ở 007) nhưng lọc thanh_vien theo người TRƯỚC khi DISTINCT ON —
--   view không đẩy được điều kiện id xuống dưới DISTINCT ON nên dựng cả danh sách nhân viên (dev: 98–190 ms so với dưới 1 ms).
--   Sửa thân v_nhan_vien (cách chọn dòng thành viên, con_lam) thì sửa cả đây; test 625 so hàm với view.
--   SIẾT / NỚI: không. Hoàn tác: 625_toi_day_du_rollback.sql (backend phải về bản đọc từng câu trước khi lui). Test: database/tests/625_toi_day_du.test.sql.
begin;

create function public.toi_day_du() returns json
language plpgsql stable set search_path = '' as $$
declare
  v_uid uuid := auth.uid();   -- biến, không gọi auth.uid() trong WHERE: để điều kiện lọc chạy trước RLS (dò chỉ mục thay vì xét RLS từng dòng)
  v_tt jsonb := public.tinh_trang_tai_khoan();
  v_nv json;
  v_id uuid;
begin
  if (v_tt ->> 'co_ho_so')::boolean is not true or (v_tt ->> 'bi_khoa')::boolean is not false
     or (v_tt ->> 'nghi_viec')::boolean is not false or (v_tt ->> 'phai_doi_mat_khau')::boolean is not false then
    return json_build_object('tinh_trang', v_tt);
  end if;

  select n.id, json_build_object('id', n.id, 'ma_nv', n.ma_nv, 'ho_ten', n.ho_ten, 'email', n.email, 'trang_thai', n.trang_thai, 'he_sinh_thai_id', n.he_sinh_thai_id)
    into v_id, v_nv
  from public.nhan_vien n
  where n.auth_user_id = v_uid and n.trang_thai <> 'nghi_viec' and n.tai_khoan_bi_khoa = false;

  return json_build_object(
    'tinh_trang', v_tt,
    'nhan_vien', v_nv,
    'cong_ty', coalesce((
      select json_agg(json_build_object('id', c.id, 'ma', c.ma, 'ten', c.ten, 'loai', c.loai, 'he_sinh_thai_id', c.he_sinh_thai_id,
        'he_sinh_thai', (select json_build_object('id', h.id, 'ma', h.ma, 'ten', h.ten, 'phan_he', h.phan_he)
                         from public.he_sinh_thai h where h.id = c.he_sinh_thai_id)) order by c.ten)
      from public.cong_ty c where c.dang_hoat_dong = true), '[]'::json),
    'quyen', coalesce((
      select json_object_agg(q.cong_ty_id, q.ds)
      from (select t.cong_ty_id, json_agg(t.quyen) as ds from public.quyen_cua_toi() t group by t.cong_ty_id) q), '{}'::json),
    'vai_tro', coalesce((
      select json_object_agg(x.cong_ty_id, x.vai_tro)
      from (select distinct on (tv.cong_ty_id) tv.cong_ty_id, tv.vai_tro, (tv.den_ngay is null or tv.den_ngay >= current_date) as con_lam
            from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
            where tv.nhan_vien_id = v_id
            order by tv.cong_ty_id, tv.tu_ngay desc) x
      where x.con_lam), '{}'::json),
    'quan_tri_he_sinh_thai', coalesce((select json_agg(h) from public.hst_toi_quan_tri() h), '[]'::json));
end $$;

revoke execute on function public.toi_day_du() from public, anon;
grant execute on function public.toi_day_du() to authenticated;

commit;
