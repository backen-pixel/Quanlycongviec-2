-- 579: ISO-2 + PII-2 (T-447, báo cáo rà soát QLCV-2). Không sửa migration cũ; hàm giữ đúng chữ ký.
--   ISO-2  Hồ sơ riêng / người phụ thuộc / các cột hồ sơ của nhan_vien (họ tên, email, SĐT, ngày sinh, ngày vào, phép năm,
--          giới tính, email cá nhân, quốc tịch, dân tộc) dùng CHUNG một bản cho mọi công ty. Người kiêm nhiệm A+B: nhân sự A không còn
--          sửa được bản chung mà công ty B đang dùng (bảng lương B…). Ghi chỉ được khi người gọi có quyền ở MỌI công ty người đó
--          còn dòng thành viên hiệu lực (đang làm hoặc sắp vào, như cong_ty_xet_quyen_cua_nv của 048) hoặc là quản trị HST của người đó.
--          Áp cho ghi_rieng_tu, luu_nguoi_phu_thuoc, xoa_nguoi_phu_thuoc (thân hàm 050 + 1 khối kiểm) và UPDATE bảng nhan_vien
--          (gộp vào trigger chan_tu_sua của 050). Người tự sửa hồ sơ thường của chính mình giữ như cũ (luật 050 chặn tự sửa ngày vào /
--          phép năm vẫn giữ). Người ngoài phiên đăng nhập (service / hàm DEFINER không đổi cột hồ sơ) và an_danh_hoa (có khối kiểm riêng
--          ở 049) không bị trigger này xét.
--   PII-2  (ghi) người không được xem 5 cột đó không đè được chúng: trigger chan_tu_sua LẶNG LẼ giữ giá trị cũ bất kể gửi gì (không báo lỗi
--          theo giá trị, tránh oracle). (nhật ký) ghi_nhat_ky tách 5 khoá khỏi nhat_ky.truoc/sau của bảng nhan_vien sang bảng mới
--          nhat_ky_ca_nhan (chỉ quản trị HST đọc); nhat_ky giữ phần còn lại + tên cột cá nhân đã đổi. DỮ LIỆU CŨ: phần 6 của file chép 5 khoá
--          của mọi dòng nhat_ky bang = 'nhan_vien' sang nhat_ky_ca_nhan rồi gỡ khỏi nhat_ky — thao tác ĐỔI DỮ LIỆU NHẬT KÝ CŨ (giá trị được
--          chuyển, không mất). Chạy trên production: trình anh.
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
begin
  if old.id = public.toi()
     and (new.ngay_vao is distinct from old.ngay_vao or new.phep_nam_co_ban is distinct from old.phep_nam_co_ban)
     and not (old.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    raise exception 'Không tự sửa ngày vào / ngày phép của chính mình — nhờ người khác hoặc quản trị hệ sinh thái' using errcode = '42501';
  end if;
  -- 579 (PII-2): người KHÔNG được xem 5 cột cá nhân của người khác (không có xem_rieng_tu, không phải quản trị HST) thì không đổi được
  -- chúng. LẶNG LẼ giữ giá trị cũ bất kể gửi gì (không báo lỗi theo giá trị: báo lỗi sẽ thành "oracle" đoán giá trị thật). Chạy TRƯỚC khối
  -- ISO-2 để đoán sai không gây lỗi ISO-2 và đoán đúng / sai cho cùng một kết quả.
  if auth.uid() is not null
     and old.id is distinct from public.toi()
     and new.da_an_danh_luc is not distinct from old.da_an_danh_luc
     and (new.dan_toc is distinct from old.dan_toc or new.ngay_sinh is distinct from old.ngay_sinh
          or new.gioi_tinh is distinct from old.gioi_tinh or new.quoc_tich is distinct from old.quoc_tich
          or new.email_ca_nhan is distinct from old.email_ca_nhan)
     and not (public.co_quyen_tren_nv(old.id, 'nhan_vien.xem_rieng_tu') or public.la_quan_tri_hst_cua_nv(old.id)) then
    new.dan_toc := old.dan_toc; new.ngay_sinh := old.ngay_sinh; new.gioi_tinh := old.gioi_tinh;
    new.quoc_tich := old.quoc_tich; new.email_ca_nhan := old.email_ca_nhan;
  end if;
  -- 579 (ISO-2): người dùng đang đăng nhập đổi cột hồ sơ của NGƯỜI KHÁC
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
  return new;
end $$;

-- ═════════════ 3. ISO-2: hồ sơ riêng / người phụ thuộc (thân hàm 050 + khối đánh dấu 579) ═════════════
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
  -- 579 (ISO-2): người còn làm ở công ty khác mà người gọi không có quyền ở đó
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
  -- 579 (ISO-2): người còn làm ở công ty khác mà người gọi không có quyền ở đó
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
  -- 579 (ISO-2): người còn làm ở công ty khác mà người gọi không có quyền ở đó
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

-- ═════════════ 6. Nhật ký: 5 khoá cá nhân sang bảng riêng (PII-2) ═════════════
create table public.nhat_ky_ca_nhan (
  id bigint generated always as identity primary key,
  nhat_ky_id bigint not null,                 -- dòng nhat_ky tương ứng (bang = 'nhan_vien')
  nhan_vien_id uuid not null,
  he_sinh_thai_id uuid,
  luc timestamptz not null default now(),
  truoc jsonb,                                -- giá trị 5 khoá trước / sau (null khi INSERT / DELETE)
  sau jsonb
);
create index nhat_ky_ca_nhan_nv_idx on public.nhat_ky_ca_nhan (nhan_vien_id, luc);
create index nhat_ky_ca_nhan_nk_idx on public.nhat_ky_ca_nhan (nhat_ky_id);
alter table public.nhat_ky_ca_nhan enable row level security;
create policy doc on public.nhat_ky_ca_nhan for select to authenticated
  using (he_sinh_thai_id in (select public.hst_toi_quan_tri()));
revoke all on public.nhat_ky_ca_nhan from anon, authenticated;
grant select on public.nhat_ky_ca_nhan to authenticated;   -- không insert / update / delete: chỉ trigger ghi

-- ghi_nhat_ky: thân hàm 010 + nhánh bảng nhan_vien (đánh dấu 579)
create or replace function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
  -- 579 (PII-2, nhật ký)
  k_ca text[] := array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'];
  v_nk bigint; v_ca_moi jsonb; v_ca_cu jsonb; v_cot jsonb := '[]'::jsonb; v_ghi boolean := false;
begin
  -- 579: bảng nhan_vien — 5 khoá cá nhân KHÔNG vào nhat_ky.truoc/sau (người có nhat_ky.xem đọc được) mà sang nhat_ky_ca_nhan (chỉ quản trị HST);
  -- nhat_ky giữ phần còn lại và (khi UPDATE đổi chúng) khoá cot_doi_ca_nhan = tên các cột đã đổi.
  if tg_table_name = 'nhan_vien' then
    v_ca_moi := (select coalesce(jsonb_object_agg(k, v_moi -> k), '{}'::jsonb) from unnest(k_ca) k where v_moi ? k);
    v_ca_cu  := (select coalesce(jsonb_object_agg(k, v_cu -> k), '{}'::jsonb) from unnest(k_ca) k where v_cu ? k);
    if tg_op = 'UPDATE' then
      v_cot := (select coalesce(jsonb_agg(k), '[]'::jsonb) from unnest(k_ca) k where (v_moi -> k) is distinct from (v_cu -> k));
    end if;
    v_moi := v_moi - k_ca;
    v_cu := v_cu - k_ca;
    if jsonb_array_length(v_cot) > 0 then v_moi := v_moi || jsonb_build_object('cot_doi_ca_nhan', v_cot); end if;
    v_ghi := tg_op <> 'UPDATE' or jsonb_array_length(v_cot) > 0;
  end if;
  if tg_table_name in ('nhan_vien_rieng_tu', 'nguoi_phu_thuoc') then
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where k not in ('id', 'nhan_vien_id', 'he_sinh_thai_id', 'tao_luc')
        and (v_moi -> k) is distinct from coalesce(v_cu -> k, 'null'::jsonb)));
    v_cu := null;
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (
    auth.uid(), tg_table_name,
    coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id', (v_dong ->> 'vai_tro') || ':' || (v_dong ->> 'quyen'), v_dong ->> 'ma', ''),
    tg_op, v_cu, v_moi,
    case when tg_table_name = 'cong_ty' then (v_dong ->> 'id')::uuid else (v_dong ->> 'cong_ty_id')::uuid end,
    case when tg_table_name = 'nhan_vien' then (v_dong ->> 'id')::uuid else (v_dong ->> 'nhan_vien_id')::uuid end,
    coalesce((v_dong ->> 'he_sinh_thai_id')::uuid,
             (select c.he_sinh_thai_id from public.cong_ty c where c.id = (v_dong ->> 'cong_ty_id')::uuid)),
    nullif(current_setting('app.ly_do', true), '')
  ) returning id into v_nk;
  if v_ghi then
    insert into public.nhat_ky_ca_nhan (nhat_ky_id, nhan_vien_id, he_sinh_thai_id, truoc, sau)
    values (v_nk, (v_dong ->> 'id')::uuid, (v_dong ->> 'he_sinh_thai_id')::uuid, nullif(v_ca_cu, '{}'::jsonb), nullif(v_ca_moi, '{}'::jsonb));
  end if;
  return null;
end $$;

-- an_danh_hoa: thân hàm 049 + xoá nhat_ky_ca_nhan của người đó (đánh dấu 579)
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

  -- 579: bản chép 5 khoá cá nhân trong nhat_ky_ca_nhan cũng xoá luôn
  delete from public.nhat_ky_ca_nhan where nhan_vien_id = p_nv;

  -- dấu vết của chính việc ẩn danh (không chứa dữ liệu cá nhân)
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (auth.uid(), 'nhan_vien', p_nv::text, 'AN_DANH', p_nv, v.he_sinh_thai_id, p_ly_do);
  return v_auth; -- backend xoá tài khoản Supabase Auth này
end $$;

-- Dữ liệu CŨ: chép 5 khoá của mọi dòng nhat_ky bang = 'nhan_vien' sang nhat_ky_ca_nhan rồi gỡ khỏi nhat_ky.
-- ĐÂY LÀ THAO TÁC ĐỔI DỮ LIỆU NHẬT KÝ CŨ (giá trị được chuyển, không mất). Chạy lại được (dòng đã gỡ thì bỏ qua). Trả số dòng đã chuyển.
create function public.chuyen_nhat_ky_ca_nhan_cu() returns bigint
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
select public.chuyen_nhat_ky_ca_nhan_cu();

-- ═════════════ 5. Quyền thực thi ═════════════
revoke execute on function public.du_quyen_moi_cong_ty_cua_nv(uuid, text), public.chan_tu_sua_nhan_vien(), public.chuyen_nhat_ky_ca_nhan_cu() from public, anon, authenticated;
revoke execute on function public.xem_ho_so_ca_nhan(uuid) from public, anon;
grant execute on function public.xem_ho_so_ca_nhan(uuid) to authenticated;
-- ghi_rieng_tu, luu/xoa_nguoi_phu_thuoc, an_danh_hoa, ghi_nhat_ky: create or replace giữ nguyên quyền cũ

insert into public.schema_migrations (ten) values ('579_ho_so_kiem_nhiem_va_ca_nhan');
commit;
