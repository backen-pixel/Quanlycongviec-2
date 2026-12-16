-- Hoàn tác 587: nhật ký không xoá / sửa được.
--   THỨ TỰ LUI: lui 597 TRƯỚC (597_noi_pr22_nam_ham_rollback.sql trả gop_doi_tac về bản trước 597, không còn ghi dấu), RỒI mới lui 587 (file này).
--   Trong CÙNG giao dịch: (1) trả bốn hàm ngoại lệ của 587 (an_danh_hoa, an_danh_khach, chuyen_nhat_ky_ca_nhan_cu, chuyen_nhat_ky_ban_ghi_cu) và ghi_nk_tu_dong về ĐÚNG
--   bản trước 587 (không còn dùng bảng dấu), (2) bỏ trigger chặn + hàm chặn, (3) bỏ bảng dấu public._cho_sua_nhat_ky. Cột cong_ty_id của nhat_ky không đổi ở 587.
begin;

-- an_danh_hoa: bản trước 587 (582_tai_khoan_email_gioi_han.sql)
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

  -- 582: cờ phiên (chỉ trong giao dịch) cho trigger chan_doi_email: đặt email = null ở đây không bị chặn
  perform set_config('app.dang_an_danh', '1', true);
  update public.nhan_vien set
    ho_ten = 'Nhân viên đã ẩn danh ' || ma_nv, email = null, so_dien_thoai = null, email_ca_nhan = null,
    ngay_sinh = null, gioi_tinh = null, quoc_tich = null, dan_toc = null, auth_user_id = null,
    da_an_danh_luc = now()
  where id = p_nv;
  perform set_config('app.dang_an_danh', '', true);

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

  -- 579: bản chép 5 khoá cá nhân trong nhat_ky_ca_nhan cũng xoá luôn
  delete from public.nhat_ky_ca_nhan where nhan_vien_id = p_nv;

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'nhan_vien', p_nv::text, 'AN_DANH', p_nv, v.he_sinh_thai_id, p_ly_do);
  return v_auth; -- backend xoá tài khoản Supabase Auth này
end $$;

-- an_danh_khach: bản trước 587 (584_du_lieu_khach_nhat_ky_thong_bao.sql)
create or replace function public.an_danh_khach(p_doi_tac uuid, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  d public.doi_tac; v_ids uuid[]; v_the uuid[]; v_ly_do text := trim(coalesce(p_ly_do, ''));
  k_nd text[] := array['tieu_de', 'mo_ta'];
begin
  select * into d from public.doi_tac where id = p_doi_tac for update;
  -- không tồn tại và không đủ quyền cho CÙNG một lỗi (không dò được khách có thật hay không)
  if not found or d.he_sinh_thai_id not in (select public.hst_toi_quan_tri()) then
    raise exception 'Chỉ quản trị hệ sinh thái mới ẩn danh được khách' using errcode = '42501';
  end if;
  if length(v_ly_do) not between 5 and 500 then
    raise exception 'Cần ghi căn cứ ẩn danh khách, 5–500 ký tự (ví dụ: đơn yêu cầu xoá dữ liệu ngày …)';
  end if;
  if d.an_danh_luc is not null then raise exception 'Khách này đã được ẩn danh'; end if;

  -- (a) khách + mọi bản chép (nguon_doi_tac_id của 580, thẻ nối chuyen_cong_ty), cùng hệ sinh thái, theo cả hai chiều
  with recursive canh(a, b) as (
    select x.id, x.nguon_doi_tac_id from public.doi_tac x where x.nguon_doi_tac_id is not null
    union all select x.nguon_doi_tac_id, x.id from public.doi_tac x where x.nguon_doi_tac_id is not null
    union all select b1.doi_tac_id, b2.doi_tac_id from public.ban_ghi b1
      join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
      join public.ban_ghi b2 on b2.id = lk.dich_id
      where b1.doi_tac_id is not null and b2.doi_tac_id is not null
    union all select b2.doi_tac_id, b1.doi_tac_id from public.ban_ghi b1
      join public.ban_ghi_lien_ket lk on lk.nguon_id = b1.id and lk.canh_id = 'chuyen_cong_ty'
      join public.ban_ghi b2 on b2.id = lk.dich_id
      where b1.doi_tac_id is not null and b2.doi_tac_id is not null),
  tap(id) as (
    select d.id
    union
    select c.b from tap t join canh c on c.a = t.id)
  select array_agg(t.id) into v_ids from tap t join public.doi_tac x on x.id = t.id where x.he_sinh_thai_id = d.he_sinh_thai_id;

  -- căn cứ không được chứa tên / email / SĐT của khách gốc HOẶC bất kỳ bản chép nào (nhật ký lưu nguyên văn). SĐT so theo 9 số cuối sau khi bỏ
  -- mọi ký tự không phải số (0912 345 678, 0912.345.678, +84 912-345-678 đều trúng).
  if exists (select 1 from public.doi_tac x where x.id = any (v_ids) and (
       (length(trim(x.ten)) >= 2 and position(lower(trim(x.ten)) in lower(v_ly_do)) > 0)
       or (length(trim(coalesce(x.email, ''))) >= 3 and position(lower(trim(x.email)) in lower(v_ly_do)) > 0)
       or (length(regexp_replace(coalesce(x.sdt, ''), '[^0-9]', '', 'g')) >= 9
           and position(right(regexp_replace(x.sdt, '[^0-9]', '', 'g'), 9) in regexp_replace(v_ly_do, '[^0-9]', '', 'g')) > 0))) then
    raise exception 'Căn cứ không được chứa tên, email hoặc SĐT của khách (nhật ký sẽ lưu nguyên văn)';
  end if;

  -- (b) thẻ gắn các khách đó + thẻ nối với chúng qua quy trình (bàn giao chép nguyên tiêu đề, không chép doi_tac_id)
  with recursive the(id) as (
    select b.id from public.ban_ghi b where b.doi_tac_id = any (v_ids)
    union
    select bb.id from the t
      join public.ban_ghi_lien_ket lk on lk.nguon_id = t.id or lk.dich_id = t.id
      join public.ban_ghi bb on bb.id = case when lk.nguon_id = t.id then lk.dich_id else lk.nguon_id end
      where bb.doi_tac_id is null or bb.doi_tac_id = any (v_ids))
  select coalesce(array_agg(id), '{}') into v_the from the;

  -- tin vào thô của khách (payload chứa id người gửi, đôi khi cả tên / nội dung): xoá hẳn
  delete from public.tin_vao t using public.doi_tac_kenh k
  where k.doi_tac_id = any (v_ids) and t.kenh = k.kenh and t.tai_khoan = k.tai_khoan and length(k.ma) >= 6
    and (position(k.ma in t.du_lieu::text) > 0 or position(k.ma in t.ma_su_kien) > 0);

  -- nội dung tin nhắn: xoá (tin chờ gửi đi thì đánh dấu lỗi để thợ gửi không gửi tin rỗng)
  update public.kh_tin_nhan t set noi_dung = null, tep = '[]'::jsonb,
    trang_thai = case when t.trang_thai = 'dang_gui' then 'loi' else t.trang_thai end,
    loi = case when t.trang_thai = 'dang_gui' then 'Khách đã ẩn danh' else null end
  from public.kh_hoi_thoai h where h.id = t.hoi_thoai_id and h.doi_tac_id = any (v_ids);

  -- định danh trên kênh (PSID / Zalo ID) cũng là dữ liệu cá nhân: thay bằng mã vô nghĩa duy nhất (SAU bước xoá tin_vao ở trên, bước đó dùng ma cũ).
  -- Khách nhắn lại sẽ là khách MỚI (ghi_tin_khach tra theo ma), không nối vào hồ sơ đã ẩn danh; hộp thư không gửi ra được cho bản này.
  update public.doi_tac_kenh set ten_hien_thi = null, ma = 'an_danh:' || gen_random_uuid() where doi_tac_id = any (v_ids);

  update public.doi_tac set ten = 'Khách đã ẩn danh #' || left(replace(id::text, '-', ''), 8),
    sdt = null, email = null, dia_chi = null, ghi_chu = null, an_danh_luc = now(), cap_nhat_luc = now()
  where id = any (v_ids);

  -- thẻ: tiêu đề + mô tả. Trigger nhật ký sẽ ghi một dòng (chỉ tên cột) và bản giá trị cũ → xoá bản giá trị ngay dưới.
  perform set_config('app.ly_do', 'Ẩn danh khách', true);
  update public.ban_ghi set tieu_de = 'Khách đã ẩn danh #' || so, mo_ta = null where id = any (v_the);

  -- bình luận trên thẻ (nhân viên hay ghi tên / SĐT khách vào đây): giữ dòng thời gian, thay nội dung
  update public.ban_ghi_binh_luan set noi_dung = '(đã ẩn danh)' where ban_ghi_id = any (v_the);

  delete from public.nhat_ky_ban_ghi_noi_dung where ban_ghi_id = any (v_the) or doi_tac_id = any (v_ids);
  -- nhật ký cũ chưa được chuyển (nếu còn) cũng bỏ hai khoá nội dung
  update public.nhat_ky set truoc = truoc - k_nd, sau = sau - k_nd
  where bang = 'ban_ghi' and ban_ghi_id = any (select x::text from unnest(v_the) x) and (truoc ?| k_nd or sau ?| k_nd);

  update public.thong_bao tb set noi_dung = public.ma_ban_ghi(b) || ' (khách đã ẩn danh)'
  from public.ban_ghi b where tb.ban_ghi_id = b.id and b.id = any (v_the);

  update public.tu_dong_nhat_ky set chi_tiet = null
  where doi_tac_id = any (v_ids) or hoi_thoai_id in (select h.id from public.kh_hoi_thoai h where h.doi_tac_id = any (v_ids));

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'doi_tac', p_doi_tac::text, 'AN_DANH_KHACH',
          jsonb_build_object('so_khach', cardinality(v_ids), 'so_the', cardinality(v_the)), d.cong_ty_id, d.he_sinh_thai_id, v_ly_do);
end $$;

-- chuyen_nhat_ky_ca_nhan_cu: bản trước 587 (579_ho_so_kiem_nhiem_va_ca_nhan.sql)
create or replace function public.chuyen_nhat_ky_ca_nhan_cu() returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  k_ca text[] := array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'];
  v_n bigint;
begin
  insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, luc, truoc, sau)
  select n.id, n.nhan_vien_id,
         coalesce(n.he_sinh_thai_id, (select v.he_sinh_thai_id from public.nhan_vien v where v.id = n.nhan_vien_id)),
         n.luc,
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.truoc) e where e.key = any (k_ca)),
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.sau) e where e.key = any (k_ca))
  from public.nhat_ky n
  where n.bang = 'nhan_vien' and n.nhan_vien_id is not null and (n.truoc ?| k_ca or n.sau ?| k_ca);
  get diagnostics v_n = row_count;
  update public.nhat_ky set truoc = truoc - k_ca, sau = sau - k_ca
  where bang = 'nhan_vien' and (truoc ?| k_ca or sau ?| k_ca);
  return v_n;
end $$;

-- chuyen_nhat_ky_ban_ghi_cu: bản trước 587 (584_du_lieu_khach_nhat_ky_thong_bao.sql)
create or replace function public.chuyen_nhat_ky_ban_ghi_cu() returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  k_nd text[] := array['tieu_de', 'mo_ta'];
  k_uuid constant text := '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$';
  v_n bigint;
begin
  insert into public.nhat_ky_ban_ghi_noi_dung (nhat_ky_id, ban_ghi_id, doi_tac_id, luc, truoc, sau)
  select n.id, n.ban_ghi_id::uuid,
         case when coalesce(n.sau ->> 'doi_tac_id', n.truoc ->> 'doi_tac_id') ~ k_uuid
              then coalesce(n.sau ->> 'doi_tac_id', n.truoc ->> 'doi_tac_id')::uuid end,
         n.luc,
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.truoc) e where e.key = any (k_nd)),
         (select jsonb_object_agg(e.key, e.value) from jsonb_each(n.sau) e where e.key = any (k_nd))
  from public.nhat_ky n
  where n.bang = 'ban_ghi' and n.ban_ghi_id ~ k_uuid and (n.truoc ?| k_nd or n.sau ?| k_nd)
    and not exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c where c.nhat_ky_id = n.id);
  get diagnostics v_n = row_count;
  update public.nhat_ky n set
    sau = (coalesce(n.sau, '{}'::jsonb) - k_nd) || coalesce((
            select jsonb_build_object('cot_doi_noi_dung', jsonb_agg(k)) from unnest(k_nd) k
            where case when n.truoc is not null then (n.sau -> k) is distinct from (n.truoc -> k) else (n.sau ->> k) is not null end), '{}'::jsonb),
    truoc = n.truoc - k_nd
  where n.bang = 'ban_ghi' and (n.truoc ?| k_nd or n.sau ?| k_nd)
    and exists (select 1 from public.nhat_ky_ban_ghi_noi_dung c where c.nhat_ky_id = n.id);
  return v_n;
end $$;

-- ghi_nk_tu_dong: bản trước 587 (042_nhat_ky_che_khach.sql)
create or replace function public.ghi_nk_tu_dong(k public.ket_noi_kenh, p_hoi_thoai uuid, p_doi_tac uuid, p_viec text, p_kq text, p_chi_tiet text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet)
  values (k.he_sinh_thai_id, k.cong_ty_id, k.id, p_hoi_thoai, p_doi_tac, p_viec, p_kq,
          left(case when p_viec = 'tim_sdt' then public.che_sdt(p_chi_tiet) else p_chi_tiet end, 300));   -- không lưu số đầy đủ
  if random() < 0.01 then delete from public.tu_dong_nhat_ky where cong_ty_id = k.cong_ty_id and luc < now() - interval '30 days'; end if;
end $$;

drop trigger if exists bat_cong_ty on public.nhat_ky;
drop trigger if exists chan_sua_xoa on public.nhat_ky;
drop trigger if exists chan_rong on public.nhat_ky;
drop trigger if exists chan_sua_xoa on public.luong_nhat_ky;
drop trigger if exists chan_rong on public.luong_nhat_ky;
drop trigger if exists chan_sua_xoa on public.tu_dong_nhat_ky;
drop trigger if exists chan_rong on public.tu_dong_nhat_ky;
drop trigger if exists chan_sua_xoa on public.nhat_ky_tien;
drop trigger if exists chan_rong on public.nhat_ky_tien;
drop trigger if exists chan_sua_xoa on public.nhat_ky_ca_nhan;
drop trigger if exists chan_rong on public.nhat_ky_ca_nhan;
drop trigger if exists chan_sua_xoa on public.nhat_ky_ban_ghi_noi_dung;
drop trigger if exists chan_rong on public.nhat_ky_ban_ghi_noi_dung;
drop function if exists public.chan_sua_nhat_ky();
drop function if exists public.bat_cong_ty_nhat_ky();
drop table if exists public._cho_sua_nhat_ky;

delete from public.schema_migrations where ten = '587_nhat_ky_khong_xoa';
commit;
