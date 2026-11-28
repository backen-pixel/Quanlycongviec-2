-- 049: SỬA SAU RÀ SOÁT T-447 (2 mục CHẶN + nhóm DEF-4). Không sửa migration cũ.
--   ISO-1  cho_nghi_viec(p_nv, p_ngay, p_cong_ty): chỉ đóng vị trí ở công ty mà người gọi có nhan_vien.sua trên người đó
--          (p_cong_ty null = mọi công ty người đó còn vị trí VÀ người gọi có quyền — giữ tương thích với web chưa gửi công ty);
--          chỉ đặt nhan_vien.trang_thai = 'nghi_viec' khi người đó không còn vị trí nào ở công ty nào; người đích là quản trị HST
--          → chỉ quản trị của chính HST đó; người đích là quản trị công ty → người gọi phải có to_chuc.sua ở công ty đó
--          (như co_the_quan_ly_tai_khoan, 005); không tự cho mình nghỉ. Ngày nghỉ: không sau hôm nay (trước đây "nghỉ việc"
--          đặt ngay dù ngày nghỉ còn xa), không rơi vào tháng đã chốt lương; chỉ đóng vị trí đã bắt đầu, vị trí sắp bắt đầu ở
--          cùng công ty → báo lỗi rõ thay vì lỗi check 23514; khoá hàng nhan_vien trước khi đọc "còn vị trí nào".
--          an_danh_hoa (không hoàn tác): ngoài quyền cũ, người gọi phải là quản trị HST của người đó, hoặc có nhan_vien.an_danh ở
--          MỌI công ty người đó từng thuộc; người đích là quản trị HST → chỉ quản trị chính HST đó.
--   DEF-1  chep_vai_tro_mau (nạp lại toàn bộ quyền mẫu cho một HST) là hàm nội bộ: thu EXECUTE khỏi public / anon / authenticated.
--   DEF-4  Mọi hàm SECURITY DEFINER trong public: thu EXECUTE khỏi public và anon (trừ hook kiem_token_ung_dung, 026, chạy cho mọi
--          role). Hàm nội bộ (chep_vai_tro_mau, kiem_quan_tri_hst, cong_ty_xet_quyen_cua_nv) và hàm trigger: thu cả authenticated
--          (trigger chạy không cần EXECUTE). Hàm còn lại mà authenticated đang gọi được (kể cả nhờ PUBLIC): cấp lại tường minh cho
--          authenticated → client đăng nhập không mất gì, anon mất hết. service_role giữ nguyên.
begin;

-- ═════════════ ISO-1 ═════════════
drop function public.cho_nghi_viec(uuid, date);
create function public.cho_nghi_viec(p_nv uuid, p_ngay date default (now() at time zone 'Asia/Ho_Chi_Minh')::date,
                                      p_cong_ty uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
-- "hôm nay" theo giờ Việt Nam (như bcn_hom_nay, 027): máy chủ CSDL chạy UTC, web gửi ngày theo giờ trình duyệt VN (soát V1)
declare v_ct uuid[]; c uuid; v_hom_nay constant date := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
begin
  if not public.co_quyen_tren_nv(p_nv, 'nhan_vien.sua') then
    raise exception 'Không có quyền' using errcode = '42501';
  end if;
  if p_nv = public.toi() then
    raise exception 'Không tự cho mình nghỉ việc' using errcode = '42501';
  end if;
  if exists (select 1 from public.quan_tri_he_sinh_thai q
             where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri())) then
    raise exception 'Chỉ quản trị hệ sinh thái mới cho quản trị hệ sinh thái nghỉ việc' using errcode = '42501';
  end if;

  -- khoá hồ sơ: chuyen_cong_tac / cho_nghi_viec chạy song song trên cùng người không đọc lệch "còn vị trí nào" (soát N4)
  perform 1 from public.nhan_vien where id = p_nv for update;
  -- ngày nghỉ tương lai: trước đây trạng thái "nghỉ việc" (mất danh tính) đặt NGAY dù ngày nghỉ còn xa → nay từ chối (soát N2)
  if p_ngay is null or p_ngay > v_hom_nay then
    raise exception 'Ngày nghỉ không được sau hôm nay — cho nghỉ vào đúng ngày đó';
  end if;

  -- vị trí đang làm vào ngày nghỉ = đã bắt đầu (tu_ngay <= p_ngay) và chưa kết thúc trước ngày nghỉ
  if p_cong_ty is not null then
    v_ct := array[p_cong_ty];
  else
    select coalesce(array_agg(distinct tv.cong_ty_id), '{}') into v_ct
    from public.thanh_vien tv
    where tv.nhan_vien_id = p_nv and tv.tu_ngay <= p_ngay and (tv.den_ngay is null or tv.den_ngay > p_ngay)
      and public.co_quyen_tren_nv_tai(p_nv, tv.cong_ty_id, 'nhan_vien.sua');
    if cardinality(v_ct) = 0 then
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and tu_ngay <= p_ngay
                     and (den_ngay is null or den_ngay > p_ngay)) then
        raise exception 'Người này không còn vị trí đang làm nào để cho nghỉ';
      end if;
      raise exception 'Không có quyền ở công ty người này đang làm' using errcode = '42501';
    end if;
  end if;

  foreach c in array v_ct loop
    if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = c)
       or not public.co_quyen_tren_nv_tai(p_nv, c, 'nhan_vien.sua') then
      raise exception 'Không có quyền ở công ty này' using errcode = '42501';
    end if;
    if exists (select 1 from public.thanh_vien
               where nhan_vien_id = p_nv and cong_ty_id = c and vai_tro = 'quan_tri'
                 and (den_ngay is null or den_ngay >= v_hom_nay))
       and not public.co_quyen(c, 'to_chuc.sua') then
      raise exception 'Không có quyền cho quản trị công ty nghỉ việc' using errcode = '42501';
    end if;
    if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = c
                   and tu_ngay <= p_ngay and (den_ngay is null or den_ngay > p_ngay)) then
      raise exception 'Người này không có vị trí đang làm ở công ty này vào ngày nghỉ';
    end if;
    -- vị trí sắp bắt đầu ở cùng công ty: đặt den_ngay = ngày nghỉ sẽ phạm check (den_ngay >= tu_ngay) → báo rõ (soát N1)
    if exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = c and tu_ngay > p_ngay) then
      raise exception 'Người này còn vị trí sắp bắt đầu ở công ty này — sửa vị trí đó trước khi cho nghỉ';
    end if;
    if public.thang_da_chot(c, p_ngay, greatest(p_ngay, v_hom_nay)) then
      raise exception 'Đã chốt lương tháng của ngày nghỉ — chọn ngày sau kỳ đã chốt hoặc nhờ quản trị HST mở chốt';
    end if;
  end loop;

  update public.thanh_vien set den_ngay = p_ngay
  where nhan_vien_id = p_nv and cong_ty_id = any (v_ct) and tu_ngay <= p_ngay and (den_ngay is null or den_ngay > p_ngay);
  -- hết vị trí ở mọi công ty mới là nghỉ việc (mất danh tính, toi() null)
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and (den_ngay is null or den_ngay > p_ngay)) then
    update public.nhan_vien set trang_thai = 'nghi_viec', ngay_nghi = p_ngay where id = p_nv;
  end if;
end $$;

-- an_danh_hoa: thân hàm 007 + 2 khối kiểm quyền mới (đánh dấu ISO-1)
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

grant execute on function public.cho_nghi_viec(uuid, date, uuid), public.an_danh_hoa(uuid, text) to authenticated;

-- ═════════════ DEF-1 + DEF-4 ═════════════
do $$
declare
  r record;
  v_noi_bo regprocedure[] := array['public.chep_vai_tro_mau(uuid)'::regprocedure, 'public.kiem_quan_tri_hst(uuid)'::regprocedure,
                                    'public.cong_ty_xet_quyen_cua_nv(uuid)'::regprocedure];
begin
  for r in
    select p.oid::regprocedure as ham, p.prorettype = 'trigger'::regtype as la_trigger,
           has_function_privilege('authenticated', p.oid, 'execute') as auth_dang_goi
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prosecdef and p.prokind = 'f' and p.proname <> 'kiem_token_ung_dung'
  loop
    execute format('revoke execute on function %s from public, anon', r.ham);
    if r.la_trigger or r.ham = any (v_noi_bo) then
      execute format('revoke execute on function %s from authenticated', r.ham);
    elsif r.auth_dang_goi then
      execute format('grant execute on function %s to authenticated', r.ham);
    end if;
  end loop;
end $$;

insert into public.schema_migrations (ten) values ('049_thu_quyen_definer_cho_nghi_viec');
commit;
