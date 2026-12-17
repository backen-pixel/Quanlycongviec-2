-- 623: TỐI ƯU kiểm quyền — đổi NGÔN NGỮ ba hàm lõi từ sql sang plpgsql, THÂN GIỮ NGUYÊN. Không đổi kết quả, không đổi quyền, không sửa 5 hàm chung.
--   Vì sao: Postgres 17 dựng lại kế hoạch của một hàm SQL (security definer nên không gộp được vào câu gọi) ở MỖI lần nó được gọi từ bên trong
--   một hàm khác. co_quyen_ban_ghi → pham_vi_ban_ghi → toi / hst_toi_quan_tri chạy theo TỪNG thẻ trong mọi danh sách, nên phần lớn thời gian
--   của các màn danh sách là dựng kế hoạch. Hàm plpgsql giữ kế hoạch theo phiên.
--   Đo trên dev 17/12 (568 thẻ CRM, hàm tạm trong giao dịch rồi huỷ, kết quả trùng nhau): co_quyen_ban_ghi vai quản trị 1.558 → 138 ms,
--   vai nhân viên 2.093 → 215 ms (số này gồm cả pham_vi_hieu_luc; file này chưa đổi hàm đó nên vai nhân viên sẽ ít hơn); tom_tat_the 3.322 → 802 ms.
--   KHÔNG đổi pham_vi_hieu_luc (thân 588 của đội AI; CSDL dev chưa có 588) và co_quyen_ban_ghi (không cần: hàm bên trong hết bị dựng lại).
--   toi: "select … into" lấy dòng đầu như hàm SQL (auth_user_id duy nhất nên nhiều nhất một dòng).
--   SIẾT / NỚI: không. Hoàn tác: 623_ham_quyen_plpgsql_rollback.sql (thân 007, 002, 282 bằng sql).
begin;

create or replace function public.toi() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare v uuid;
begin
  select id into v from public.nhan_vien
  where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec' and not tai_khoan_bi_khoa and not phai_doi_mat_khau;
  return v;
end $$;

create or replace function public.hst_toi_quan_tri() returns setof uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  return query select he_sinh_thai_id from public.quan_tri_he_sinh_thai where nhan_vien_id = public.toi();
end $$;

create or replace function public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  return (
  -- 244: thẻ đã xoá (da_xoa_luc) ngoài phạm vi của MỌI người, kể cả quản trị: ẩn khỏi danh sách, tìm, báo cáo, Kanban, khối con.
  --      Quản trị xem qua the_da_xoa, khôi phục qua khoi_phuc_the. p_ban_ghi null (thẻ đang tạo) không bị ảnh hưởng.
  select not exists (select 1 from public.ban_ghi x where x.id = p_ban_ghi and x.da_xoa_luc is not null) and (exists (
    select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    cross join lateral (select public.pham_vi_hieu_luc(toi.he_sinh_thai_id, toi.vai_tro, toi.nhan_vien_id, toi.cong_ty_id, p_quyen) pv) h
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and h.pv is not null
      and (p_phu_trach = toi.nhan_vien_id or case h.pv
        when 'cong_ty'   then true
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id and (toi.phong_ban_id is null or p_phong_ban = toi.phong_ban_id)
        when 'tham_gia'  then exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = toi.nhan_vien_id)
                           or exists (select 1 from public.thanh_vien d
                                      where d.nhan_vien_id = p_phu_trach and d.cong_ty_id = p_cong_ty and d.quan_ly_id = toi.nhan_vien_id
                                        and d.tu_ngay <= current_date and (d.den_ngay is null or d.den_ngay >= current_date))
        else false end)
  )
  -- 282: thành viên CHÉO công ty (dòng ban_ghi_nguoi.cheo do quản trị HST thêm) của thẻ CRM / Sản xuất — quyền theo vai trên thẻ:
  --      Xem / Giám sát → xem; Tham gia / Chịu trách nhiệm → xem + sửa. CASE: dò khoá chính trước, chỉ gọi hàm khi có dòng cheo.
  or (p_quyen ~ '^(crm|san_xuat)\.(xem|sua)$'
      and case when exists (select 1 from public.ban_ghi_nguoi n where n.ban_ghi_id = p_ban_ghi and n.nhan_vien_id = public.toi() and n.cheo)
        then exists (
          select 1 from public.ban_ghi x join public.module m on m.id = x.module_id
          cross join lateral (select public.vai_thanh_vien_cheo(x.id, public.toi()) vai) c
          where x.id = p_ban_ghi and x.cong_ty_id = p_cong_ty and c.vai is not null
            and (p_quyen = m.ma || '.xem' or (p_quyen = m.ma || '.sua' and c.vai in ('tham_gia', 'chiu_trach_nhiem'))))
        else false end)
  )
  );
end $$;

commit;
