-- 351: ISO-2 + PII-2 (T-447, báo cáo rà soát QLCV-2). Không sửa migration cũ; hàm giữ đúng chữ ký.
--   ISO-2  Hồ sơ riêng / người phụ thuộc / các cột hồ sơ của nhan_vien (họ tên, email, SĐT, ngày sinh, ngày vào, phép năm,
--          giới tính, email cá nhân, quốc tịch, dân tộc) dùng CHUNG một bản cho mọi công ty. Người kiêm nhiệm A+B: nhân sự A không còn
--          sửa được bản chung mà công ty B đang dùng (bảng lương B…). Ghi chỉ được khi người gọi có quyền ở MỌI công ty người đó
--          còn dòng thành viên hiệu lực (đang làm hoặc sắp vào, như cong_ty_xet_quyen_cua_nv của 048) hoặc là quản trị HST của người đó.
--          Áp cho ghi_rieng_tu, luu_nguoi_phu_thuoc, xoa_nguoi_phu_thuoc (thân hàm 050 + 1 khối kiểm) và UPDATE bảng nhan_vien
--          (gộp vào trigger chan_tu_sua của 050). Người tự sửa hồ sơ thường của chính mình giữ như cũ (luật 050 chặn tự sửa ngày vào /
--          phép năm vẫn giữ). Người ngoài phiên đăng nhập (service / hàm DEFINER không đổi cột hồ sơ) và an_danh_hoa (có khối kiểm riêng
--          ở 049) không bị trigger này xét.
--   PII-2  (ghi) người không được xem 5 cột đó không đè được chúng: null / rỗng → giữ giá trị cũ, giá trị khác → 42501 (trigger chan_tu_sua).
--   PII-2  dan_toc, ngay_sinh, gioi_tinh, quoc_tich, email_ca_nhan không còn đọc được qua SELECT bảng bởi authenticated (thu SELECT
--          cả bảng rồi cấp lại theo cột). Đọc qua hàm xem_ho_so_ca_nhan: chính mình / có nhan_vien.xem_rieng_tu / quản trị HST,
--          ghi nhật ký XEM (trừ tự xem mình). Ghi vẫn qua UPDATE như cũ. Cột mới thêm vào nhan_vien về sau KHÔNG tự được SELECT:
--          migration thêm cột phải grant select (column) tường minh.
begin;

-- ═════════════ 1. ISO-2: hàm kiểm "đủ quyền ở mọi công ty" (nội bộ) ═════════════
create function public.du_quyen_moi_cong_ty_cua_nv(p_nv uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.la_quan_tri_hst_cua_nv(p_nv)
      or (exists (select 1 from public.cong_ty_xet_quyen_cua_nv(p_nv))
          and not exists (select 1 from public.cong_ty_xet_quyen_cua_nv(p_nv) ct(cong_ty_id)
                          where not public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, p_quyen)))
$$;

-- ═════════════ 2. ISO-2: UPDATE nhan_vien (trigger chan_tu_sua của 050: giữ khối cũ, thêm khối ISO-2) ═════════════
create or replace function public.chan_tu_sua_nhan_vien() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_cam boolean := false;
begin
  if old.id = public.toi()
     and (new.ngay_vao is distinct from old.ngay_vao or new.phep_nam_co_ban is distinct from old.phep_nam_co_ban)
     and not (old.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    raise exception 'Không tự sửa ngày vào / ngày phép của chính mình — nhờ người khác hoặc quản trị hệ sinh thái' using errcode = '42501';
  end if;
  -- 351 (ISO-2): người dùng đang đăng nhập đổi cột hồ sơ của NGƯỜI KHÁC
  if auth.uid() is not null
     and old.id is distinct from public.toi()
     and new.da_an_danh_luc is not distinct from old.da_an_danh_luc
     and (new.ho_ten is distinct from old.ho_ten or new.email is distinct from old.email
          or new.so_dien_thoai is distinct from old.so_dien_thoai or new.ngay_sinh is distinct from old.ngay_sinh
          or new.ngay_vao is distinct from old.ngay_vao or new.phep_nam_co_ban is distinct from old.phep_nam_co_ban
          or new.gioi_tinh is distinct from old.gioi_tinh or new.email_ca_nhan is distinct from old.email_ca_nhan
          or new.quoc_tich is distinct from old.quoc_tich or new.dan_toc is distinct from old.dan_toc)
     and not public.du_quyen_moi_cong_ty_cua_nv(old.id, 'nhan_vien.sua') then
    raise exception 'Người này còn làm ở công ty khác mà bạn không có quyền — cần quản trị hệ sinh thái hoặc người có quyền ở mọi công ty' using errcode = '42501';
  end if;
  -- 351 (PII-2): người KHÔNG được xem 5 cột cá nhân của người khác (không có xem_rieng_tu, không phải quản trị HST) thì không đổi được chúng.
  -- Form sửa gửi null / rỗng (vì không thấy giá trị) → coi như không gửi, giữ giá trị cũ; gửi giá trị khác → 42501.
  if auth.uid() is not null
     and old.id is distinct from public.toi()
     and new.da_an_danh_luc is not distinct from old.da_an_danh_luc
     and (new.dan_toc is distinct from old.dan_toc or new.ngay_sinh is distinct from old.ngay_sinh
          or new.gioi_tinh is distinct from old.gioi_tinh or new.quoc_tich is distinct from old.quoc_tich
          or new.email_ca_nhan is distinct from old.email_ca_nhan)
     and not (public.co_quyen_tren_nv(old.id, 'nhan_vien.xem_rieng_tu') or public.la_quan_tri_hst_cua_nv(old.id)) then
    if new.dan_toc is distinct from old.dan_toc then
      if coalesce(trim(new.dan_toc), '') = '' then new.dan_toc := old.dan_toc; else v_cam := true; end if; end if;
    if new.quoc_tich is distinct from old.quoc_tich then
      if coalesce(trim(new.quoc_tich), '') = '' then new.quoc_tich := old.quoc_tich; else v_cam := true; end if; end if;
    if new.email_ca_nhan is distinct from old.email_ca_nhan then
      if coalesce(trim(new.email_ca_nhan), '') = '' then new.email_ca_nhan := old.email_ca_nhan; else v_cam := true; end if; end if;
    if new.ngay_sinh is distinct from old.ngay_sinh then
      if new.ngay_sinh is null then new.ngay_sinh := old.ngay_sinh; else v_cam := true; end if; end if;
    if new.gioi_tinh is distinct from old.gioi_tinh then
      if new.gioi_tinh is null then new.gioi_tinh := old.gioi_tinh; else v_cam := true; end if; end if;
    if v_cam then
      raise exception 'Không có quyền sửa thông tin cá nhân (dân tộc, ngày sinh…) của người này' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;

-- ═════════════ 3. ISO-2: hồ sơ riêng / người phụ thuộc (thân hàm 050 + khối đánh dấu 351) ═════════════
create or replace function public.ghi_rieng_tu(p_nv uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa thông tin riêng' using errcode = '42501';
  end if;
  -- 050: không tự sửa lương / mức đóng / hồ sơ riêng của chính mình
  if p_nv = public.toi() and not public.la_quan_tri_hst_cua_nv(p_nv) then
    raise exception 'Không tự sửa thông tin riêng của chính mình' using errcode = '42501';
  end if;
  -- 351 (ISO-2): người còn làm ở công ty khác mà người gọi không có quyền ở đó
  if not public.du_quyen_moi_cong_ty_cua_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Người này còn làm ở công ty khác mà bạn không có quyền — cần quản trị hệ sinh thái hoặc người có quyền ở mọi công ty' using errcode = '42501';
  end if;
  insert into public.nhan_vien_rieng_tu (nhan_vien_id) values (p_nv) on conflict do nothing;
  update public.nhan_vien_rieng_tu t set
    (luong, dia_chi, lien_he_khan_cap, cccd, ngay_cap_cccd, noi_cap_cccd, ma_so_thue, so_so_bhxh, muc_dong_bhxh,
     ngan_hang, so_tai_khoan, loai_hop_dong, so_hop_dong, ngay_ky_hop_dong, ngay_het_han_hop_dong,
     cach_tinh_thue, cam_ket_08, nam_uy_quyen_qtt, doan_vien_cong_doan, lao_dong_nuoc_ngoai)
  = (select r.luong, r.dia_chi, r.lien_he_khan_cap, r.cccd, r.ngay_cap_cccd, r.noi_cap_cccd, r.ma_so_thue, r.so_so_bhxh, r.muc_dong_bhxh,
            r.ngan_hang, r.so_tai_khoan, r.loai_hop_dong, r.so_hop_dong, r.ngay_ky_hop_dong, r.ngay_het_han_hop_dong,
            r.cach_tinh_thue, r.cam_ket_08, r.nam_uy_quyen_qtt, r.doan_vien_cong_doan, r.lao_dong_nuoc_ngoai
     from jsonb_populate_record(t, p_du_lieu) r)
  where t.nhan_vien_id = p_nv;
end $$;

-- luu_nguoi_phu_thuoc / xoa_nguoi_phu_thuoc: thân hàm 010 + khối chặn đánh dấu 050
create or replace function public.luu_nguoi_phu_thuoc(p_nv uuid, p_id uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare r public.nguoi_phu_thuoc; v_hst uuid; v_id uuid;
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa người phụ thuộc' using errcode = '42501';
  end if;
  if p_nv = public.toi() and not public.la_quan_tri_hst_cua_nv(p_nv) then   -- 050
    raise exception 'Không tự sửa người phụ thuộc của chính mình' using errcode = '42501';
  end if;
  -- 351 (ISO-2): người còn làm ở công ty khác mà người gọi không có quyền ở đó
  if not public.du_quyen_moi_cong_ty_cua_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Người này còn làm ở công ty khác mà bạn không có quyền — cần quản trị hệ sinh thái hoặc người có quyền ở mọi công ty' using errcode = '42501';
  end if;
  select he_sinh_thai_id into v_hst from public.nhan_vien where id = p_nv;
  r := jsonb_populate_record(null::public.nguoi_phu_thuoc, p_du_lieu);
  if r.giam_tru_tu is null then raise exception 'Cần tháng bắt đầu giảm trừ'; end if;
  -- giảm trừ tính theo tháng
  r.giam_tru_tu := date_trunc('month', r.giam_tru_tu)::date;
  r.giam_tru_den := (date_trunc('month', r.giam_tru_den) + interval '1 month - 1 day')::date;
  -- một người chỉ được tính giảm trừ cho MỘT người nộp thuế trong cùng thời gian (không nêu tên người kia)
  if r.so_dinh_danh is not null and exists (
    select 1 from public.nguoi_phu_thuoc x
    where x.he_sinh_thai_id = v_hst and x.so_dinh_danh = r.so_dinh_danh and x.id is distinct from p_id
      and daterange(x.giam_tru_tu, x.giam_tru_den, '[]') && daterange(r.giam_tru_tu, r.giam_tru_den, '[]')) then
    raise exception 'Người này đã được đăng ký giảm trừ (ở hồ sơ này hoặc của nhân viên khác) trong khoảng thời gian trùng';
  end if;

  if p_id is null then
    insert into public.nguoi_phu_thuoc (nhan_vien_id, he_sinh_thai_id, ho_ten, quan_he, ngay_sinh, so_dinh_danh,
      giam_tru_tu, giam_tru_den, da_dang_ky, ghi_chu)
    values (p_nv, v_hst, trim(r.ho_ten), r.quan_he, r.ngay_sinh, r.so_dinh_danh,
      r.giam_tru_tu, r.giam_tru_den, coalesce(r.da_dang_ky, false), r.ghi_chu)
    returning id into v_id;
  else
    update public.nguoi_phu_thuoc set ho_ten = trim(r.ho_ten), quan_he = r.quan_he, ngay_sinh = r.ngay_sinh,
      so_dinh_danh = r.so_dinh_danh, giam_tru_tu = r.giam_tru_tu, giam_tru_den = r.giam_tru_den,
      da_dang_ky = coalesce(r.da_dang_ky, false), ghi_chu = r.ghi_chu
    where id = p_id and nhan_vien_id = p_nv
    returning id into v_id;
    if v_id is null then raise exception 'Không tìm thấy người phụ thuộc'; end if;
  end if;
  return v_id;
end $$;

create or replace function public.xoa_nguoi_phu_thuoc(p_nv uuid, p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền sửa người phụ thuộc' using errcode = '42501';
  end if;
  if p_nv = public.toi() and not public.la_quan_tri_hst_cua_nv(p_nv) then   -- 050
    raise exception 'Không tự sửa người phụ thuộc của chính mình' using errcode = '42501';
  end if;
  -- 351 (ISO-2): người còn làm ở công ty khác mà người gọi không có quyền ở đó
  if not public.du_quyen_moi_cong_ty_cua_nv(p_nv, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Người này còn làm ở công ty khác mà bạn không có quyền — cần quản trị hệ sinh thái hoặc người có quyền ở mọi công ty' using errcode = '42501';
  end if;
  delete from public.nguoi_phu_thuoc where id = p_id and nhan_vien_id = p_nv;
  if not found then raise exception 'Không tìm thấy người phụ thuộc'; end if;
end $$;


-- ═════════════ 4. PII-2: thu SELECT cả bảng, cấp lại theo cột (trừ 5 cột nhạy cảm) ═════════════
revoke select on public.nhan_vien from authenticated;
do $$
declare v_cot text;
begin
  select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into v_cot
  from pg_attribute a
  where a.attrelid = 'public.nhan_vien'::regclass and a.attnum > 0 and not a.attisdropped
    and a.attname not in ('dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan');
  execute 'grant select (' || v_cot || ') on public.nhan_vien to authenticated';
end $$;

-- Đọc 5 cột đó: chính mình, hoặc có nhan_vien.xem_rieng_tu trên người này, hoặc quản trị HST của người này. Ghi nhật ký XEM.
create function public.xem_ho_so_ca_nhan(p_nv uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb;
begin
  if p_nv is distinct from public.toi()
     and not public.co_quyen_tren_nv(p_nv, 'nhan_vien.xem_rieng_tu')
     and not public.la_quan_tri_hst_cua_nv(p_nv) then
    raise exception 'Không có quyền xem thông tin cá nhân' using errcode = '42501';
  end if;
  select jsonb_build_object('ngay_sinh', n.ngay_sinh, 'gioi_tinh', n.gioi_tinh, 'quoc_tich', n.quoc_tich,
                            'dan_toc', n.dan_toc, 'email_ca_nhan', n.email_ca_nhan) into v
  from public.nhan_vien n where n.id = p_nv;
  if v is null then raise exception 'Không tìm thấy nhân viên' using errcode = 'P0002'; end if;
  if p_nv is distinct from public.toi() then
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, nhan_vien_id, he_sinh_thai_id)
    select auth.uid(), 'nhan_vien', p_nv::text, 'XEM',
           jsonb_build_object('cot', jsonb_build_array('ngay_sinh', 'gioi_tinh', 'quoc_tich', 'dan_toc', 'email_ca_nhan')),
           p_nv, n.he_sinh_thai_id
    from public.nhan_vien n where n.id = p_nv;
  end if;
  return v;
end $$;

-- ═════════════ 5. Quyền thực thi ═════════════
revoke execute on function public.du_quyen_moi_cong_ty_cua_nv(uuid, text), public.chan_tu_sua_nhan_vien() from public, anon, authenticated;
revoke execute on function public.xem_ho_so_ca_nhan(uuid) from public, anon;
grant execute on function public.xem_ho_so_ca_nhan(uuid) to authenticated;
-- ghi_rieng_tu, luu/xoa_nguoi_phu_thuoc: create or replace giữ nguyên quyền cũ (authenticated)

insert into public.schema_migrations (ten) values ('351_ho_so_kiem_nhiem_va_ca_nhan');
commit;
