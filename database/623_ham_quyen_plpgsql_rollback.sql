-- Hoàn tác 623: trả ba hàm lõi về ngôn ngữ sql (thân 007, 002, 282). Không mất dữ liệu, không đổi quyền.
begin;

create or replace function public.toi() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.nhan_vien
  where auth_user_id = auth.uid() and trang_thai <> 'nghi_viec' and not tai_khoan_bi_khoa and not phai_doi_mat_khau
$$;

create or replace function public.hst_toi_quan_tri() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select he_sinh_thai_id from public.quan_tri_he_sinh_thai where nhan_vien_id = public.toi()
$$;

create or replace function public.pham_vi_ban_ghi(p_cong_ty uuid, p_quyen text, p_ban_ghi uuid, p_phu_trach uuid, p_phong_ban uuid, p_khu_vuc uuid) returns boolean
language sql stable security definer set search_path = '' as $$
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
$$;

commit;
