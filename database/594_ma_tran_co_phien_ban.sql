-- 594 (T-454 K4 — Bước 1 — Móng — ADR-QLCV2-02 §5.1, K4; T-451 T3-03; cơ chế T-452 NG-02): ma trận quyền CÓ PHIÊN BẢN + LÝ DO khi đổi.
--   Trước: dat_quyen_vai_tro / dat_quyen_rieng xoá rồi ghi đè, không còn dấu vết phiên bản cũ.
--   Nay: bảng ma_tran_phien_ban (chỉ ghi thêm — như luật "nhật ký không xoá" của 587): mỗi lần ma trận ĐỔI THẬT của một hệ sinh thái
--   ghi một dòng (số phiên bản tăng dần theo HST, lý do bắt buộc ≥ 5 ký tự, người đổi, lúc đổi, ảnh chụp SAU khi đổi gồm
--   vai_tro + vai_tro_quyen + quyen_rieng của HST). Phiên bản trước còn nguyên. Không khoá ngoại tới he_sinh_thai: xoá HST không kéo theo xoá lịch sử.
--   Hàm đổi ma trận nhận thêm p_ly_do text (default null để gọi cũ còn chạy; nhưng đổi thật mà thiếu lý do → lỗi 22023, hoàn tác cả giao dịch):
--     luu_vai_tro, dat_quyen_vai_tro, xoa_vai_tro, dat_quyen_rieng (đổi chữ ký: drop + create). chep_vai_tro_mau (nạp vai trò mẫu khi tạo HST)
--     giữ chữ ký, tự ghi phiên bản "Khởi tạo từ vai trò mẫu". Ghi lệnh SQL thẳng vào bảng (không qua hàm) không có phiên bản — chỉ service / chủ CSDL làm được.
--   Hàm đọc: lich_su_ma_tran(p_hst, trang, so_dong), xem_ma_tran_phien_ban(p_id) — chỉ quản trị HST.
--   Tất cả DEFINER + search_path rỗng; EXECUTE: hàm người dùng → authenticated, hàm nội bộ (chup / ghi) → không ai.
--   Không sửa 001–588; hàm lấy từ bản sau cùng: luu_vai_tro, xoa_vai_tro (004), dat_quyen_vai_tro (008), dat_quyen_rieng (022), chep_vai_tro_mau (588).
begin;

-- ═════════════ 1. Bảng phiên bản (chỉ ghi thêm) ═════════════
create table public.ma_tran_phien_ban (
  id uuid primary key default gen_random_uuid(),
  he_sinh_thai_id uuid not null,
  so_phien_ban int not null check (so_phien_ban >= 1),
  ly_do text not null check (length(trim(ly_do)) >= 5),
  nguoi uuid,                         -- nhan_vien.id của người đổi; null = hệ thống (tạo HST, lệnh SQL)
  luc timestamptz not null default now(),
  anh_chup jsonb not null,
  unique (he_sinh_thai_id, so_phien_ban)
);

create function public.chan_sua_ma_tran_phien_ban() returns trigger
language plpgsql set search_path = '' as $$
begin
  raise exception 'Phiên bản ma trận quyền không được sửa / xoá' using errcode = '42501';
end $$;
revoke execute on function public.chan_sua_ma_tran_phien_ban() from public, anon, authenticated;
create trigger chan_sua_xoa before update or delete on public.ma_tran_phien_ban for each row execute function public.chan_sua_ma_tran_phien_ban();
-- ly_do là ô tự do quản trị HST gõ và nằm vĩnh viễn trong bảng không xoá được → qua bộ chặn dữ liệu cá nhân của 592 (sau soát vòng 1, K4-2)
create trigger chan_ca_nhan before insert on public.ma_tran_phien_ban for each row execute function public.chan_du_lieu_ca_nhan_o_tu_do('ly_do');
create trigger chan_rong before truncate on public.ma_tran_phien_ban for each statement execute function public.chan_sua_ma_tran_phien_ban();

alter table public.ma_tran_phien_ban enable row level security;
create policy doc on public.ma_tran_phien_ban for select to authenticated using (he_sinh_thai_id in (select public.hst_toi_quan_tri()));
revoke all on public.ma_tran_phien_ban from anon, authenticated;
grant select on public.ma_tran_phien_ban to authenticated;

-- ═════════════ 2. Hàm nội bộ: chụp ma trận + ghi phiên bản ═════════════
create function public.chup_ma_tran(p_hst uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'vai_tro', coalesce((select jsonb_agg(jsonb_build_object('ma', v.ma, 'ten', v.ten, 'mo_ta', v.mo_ta, 'he_thong', v.he_thong,
                                                             'thu_tu', v.thu_tu, 'toan_quyen', v.toan_quyen) order by v.ma)
                         from public.vai_tro v where v.he_sinh_thai_id = p_hst), '[]'::jsonb),
    'vai_tro_quyen', coalesce((select jsonb_agg(jsonb_build_object('vai_tro', q.vai_tro, 'quyen', q.quyen, 'pham_vi', q.pham_vi) order by q.vai_tro, q.quyen)
                               from public.vai_tro_quyen q where q.he_sinh_thai_id = p_hst), '[]'::jsonb),
    'quyen_rieng', coalesce((select jsonb_agg(jsonb_build_object('nhan_vien_id', r.nhan_vien_id, 'cong_ty_id', r.cong_ty_id,
                                                                 'quyen', r.quyen, 'pham_vi', r.pham_vi) order by r.nhan_vien_id, r.cong_ty_id, r.quyen)
                             from public.quyen_rieng r where r.he_sinh_thai_id = p_hst), '[]'::jsonb));
$$;

-- So ảnh chụp TRƯỚC với ảnh chụp bây giờ: không đổi gì → không ghi; đổi thật → bắt lý do rồi ghi phiên bản mới (cùng giao dịch).
-- p_truoc = null: coi là "chưa có gì" (dùng cho khởi tạo HST).
create function public.ghi_ma_tran_phien_ban(p_hst uuid, p_truoc jsonb, p_ly_do text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_sau jsonb := public.chup_ma_tran(p_hst);
begin
  if p_truoc is not null and p_truoc = v_sau then return; end if;
  if length(trim(coalesce(p_ly_do, ''))) < 5 then
    raise exception 'Đổi ma trận quyền phải ghi lý do (từ 5 ký tự)' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtext('ma_tran_phien_ban:' || p_hst::text));   -- hai người đổi cùng lúc không trùng số phiên bản
  insert into public.ma_tran_phien_ban (he_sinh_thai_id, so_phien_ban, ly_do, nguoi, anh_chup)
  values (p_hst, coalesce((select max(so_phien_ban) from public.ma_tran_phien_ban where he_sinh_thai_id = p_hst), 0) + 1,
          trim(p_ly_do), public.toi(), v_sau);
end $$;
revoke execute on function public.chup_ma_tran(uuid), public.ghi_ma_tran_phien_ban(uuid, jsonb, text) from public, anon, authenticated;

-- ═════════════ 3. Hàm đổi ma trận: thêm p_ly_do, ghi phiên bản cùng giao dịch ═════════════
drop function public.luu_vai_tro(uuid, text, text, text);
create function public.luu_vai_tro(p_hst uuid, p_ma text, p_ten text, p_mo_ta text default null, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  v_truoc := public.chup_ma_tran(p_hst);
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta) values (p_hst, p_ma, p_ten, p_mo_ta)
  on conflict (he_sinh_thai_id, ma) do update set ten = excluded.ten, mo_ta = excluded.mo_ta;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, p_ly_do);
end $$;

drop function public.dat_quyen_vai_tro(uuid, text, jsonb);
create function public.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  -- vai toàn quyền (cột toan_quyen, 588; mặc định chỉ quan_tri) không chỉnh được
  if exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma and toan_quyen) then
    raise exception 'Vai trò Quản trị luôn có toàn quyền, không chỉnh được';
  end if;
  if not exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma) then
    raise exception 'Không có vai trò này';
  end if;
  if jsonb_typeof(coalesce(p_quyen, '{}')) <> 'object' then raise exception 'Dữ liệu quyền không hợp lệ'; end if;
  if exists (
    select 1 from jsonb_each_text(coalesce(p_quyen, '{}')) e
    left join public.quyen q on q.ma = e.key
    where q.ma is null
       or e.value not in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty')
       or (not q.ap_pham_vi and e.value <> 'cong_ty')
  ) then
    raise exception 'Quyền hoặc phạm vi không hợp lệ';
  end if;
  v_truoc := public.chup_ma_tran(p_hst);
  delete from public.vai_tro_quyen where he_sinh_thai_id = p_hst and vai_tro = p_ma and not (coalesce(p_quyen, '{}') ? quyen);
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
    select p_hst, p_ma, key, value from jsonb_each_text(coalesce(p_quyen, '{}'))
  on conflict (he_sinh_thai_id, vai_tro, quyen) do update set pham_vi = excluded.pham_vi
    where public.vai_tro_quyen.pham_vi is distinct from excluded.pham_vi;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, p_ly_do);
end $$;

drop function public.xoa_vai_tro(uuid, text);
create function public.xoa_vai_tro(p_hst uuid, p_ma text, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb;
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if exists (select 1 from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma and he_thong) then
    raise exception 'Vai trò mặc định không xoá được';
  end if;
  if exists (select 1 from public.thanh_vien where he_sinh_thai_id = p_hst and vai_tro = p_ma) then
    raise exception 'Vai trò đang được gán cho nhân viên — đổi vai trò của họ trước khi xoá';
  end if;
  v_truoc := public.chup_ma_tran(p_hst);
  delete from public.vai_tro where he_sinh_thai_id = p_hst and ma = p_ma;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, p_ly_do);
end $$;

drop function public.dat_quyen_rieng(uuid, uuid, jsonb);
create function public.dat_quyen_rieng(p_nv uuid, p_cong_ty uuid, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_q jsonb := coalesce(p_quyen, '{}'); v_truoc jsonb;
begin
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;
  perform public.kiem_quan_tri_hst(v_hst);
  if jsonb_typeof(v_q) <> 'object' then raise exception 'Dữ liệu quyền không hợp lệ'; end if;
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty) then
    raise exception 'Người này không thuộc công ty này';
  end if;
  if exists (
    select 1 from jsonb_each(v_q) e left join public.quyen q on q.ma = e.key
    where q.ma is null
       or (jsonb_typeof(e.value) <> 'null' and (e.value #>> '{}') not in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty'))
       or (jsonb_typeof(e.value) <> 'null' and not q.ap_pham_vi and (e.value #>> '{}') <> 'cong_ty')
  ) then
    raise exception 'Quyền hoặc phạm vi không hợp lệ';
  end if;
  v_truoc := public.chup_ma_tran(v_hst);
  delete from public.quyen_rieng where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and not (v_q ? quyen);
  insert into public.quyen_rieng (he_sinh_thai_id, nhan_vien_id, cong_ty_id, quyen, pham_vi)
    select v_hst, p_nv, p_cong_ty, e.key, e.value #>> '{}' from jsonb_each(v_q) e
  on conflict (nhan_vien_id, cong_ty_id, quyen) do update set pham_vi = excluded.pham_vi
    where public.quyen_rieng.pham_vi is distinct from excluded.pham_vi;
  perform public.ghi_ma_tran_phien_ban(v_hst, v_truoc, p_ly_do);
end $$;

-- HST mới / nạp lại vai trò mẫu: bản 588 + ghi phiên bản (lý do cố định, không cần người nhập)
create or replace function public.chep_vai_tro_mau(p_hst uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_truoc jsonb := public.chup_ma_tran(p_hst);
begin
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu, toan_quyen)
    select p_hst, ma, ten, mo_ta, true, thu_tu, toan_quyen from public.vai_tro_mau on conflict do nothing;
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
    select p_hst, vai_tro, quyen, pham_vi from public.vai_tro_quyen_mau on conflict do nothing;
  perform public.ghi_ma_tran_phien_ban(p_hst, v_truoc, 'Khởi tạo từ vai trò mẫu');
end $$;

-- ═════════════ 3b. Gộp nợ K3: logic quyền còn so chuỗi 'quan_tri' → đọc vai_tro.toan_quyen (588) ═════════════
-- Hành vi với dữ liệu mặc định GIỮ NGUYÊN (chỉ 'quan_tri' có toan_quyen = true). Vai tuỳ chỉnh toan_quyen = true được đối xử như quản trị;
-- vai tên 'quan_tri' nhưng toan_quyen = false thì không. Mỗi hàm dưới đây là bản sau cùng của nó + đúng một thay đổi (vị từ vai).
-- Giữ nguyên chủ ý (dữ liệu mẫu / người nhận thông báo, không phải kiểm quyền): xem .team/phat-trien/T-454-K4.md mục 'Gộp nợ K3'.
create function public.vai_toan_quyen_tai(p_cong_ty uuid, p_vai_tro text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.vai_tro v join public.cong_ty c on c.he_sinh_thai_id = v.he_sinh_thai_id
                 where c.id = p_cong_ty and v.ma = p_vai_tro and v.toan_quyen)
$$;
revoke execute on function public.vai_toan_quyen_tai(uuid, text) from public, anon, authenticated;

-- tao_nhan_vien: bản 004 + vai toàn quyền đọc từ cột
create or replace function public.tao_nhan_vien(
  p_cong_ty uuid, p_ho_ten text,
  p_email text default null, p_so_dien_thoai text default null,
  p_phong_ban uuid default null, p_chuc_danh uuid default null, p_khu_vuc uuid default null,
  p_vai_tro text default 'nhan_vien', p_ngay_vao date default current_date,
  p_quan_ly uuid default null, p_ho_so jsonb default null, p_rieng_tu jsonb default null
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_hst uuid;
begin
  if not public.co_quyen(p_cong_ty, 'nhan_vien.them') then
    raise exception 'Không có quyền thêm nhân viên ở công ty này' using errcode = '42501';
  end if;
  if public.vai_toan_quyen_tai(p_cong_ty, p_vai_tro) and not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
    raise exception 'Không có quyền cấp vai trò quản trị' using errcode = '42501';
  end if;
  if p_rieng_tu is not null and p_rieng_tu <> '{}'::jsonb and not public.co_quyen(p_cong_ty, 'nhan_vien.xem_rieng_tu') then
    raise exception 'Không có quyền nhập lương / hợp đồng' using errcode = '42501';
  end if;
  select he_sinh_thai_id into v_hst from public.cong_ty where id = p_cong_ty;

  insert into public.nhan_vien (he_sinh_thai_id, ho_ten, email, so_dien_thoai, ngay_vao,
                                ngay_sinh, gioi_tinh, email_ca_nhan, quoc_tich, dan_toc)
  select v_hst, p_ho_ten, p_email, p_so_dien_thoai, p_ngay_vao,
         r.ngay_sinh, r.gioi_tinh, r.email_ca_nhan, r.quoc_tich, r.dan_toc
  from jsonb_populate_record(null::public.nhan_vien, coalesce(p_ho_so, '{}')) r
  returning id into v_id;

  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, chuc_danh_id, khu_vuc_id, vai_tro, tu_ngay, quan_ly_id)
  values (v_id, p_cong_ty, p_phong_ban, p_chuc_danh, p_khu_vuc, p_vai_tro, p_ngay_vao, p_quan_ly);

  if p_rieng_tu is not null and p_rieng_tu <> '{}'::jsonb then
    perform public.ghi_rieng_tu(v_id, p_rieng_tu);
  end if;
  return v_id;
end $$;

-- chuyen_cong_tac: bản 048 + vai toàn quyền đọc từ cột
create or replace function public.chuyen_cong_tac(
  p_nv uuid, p_cong_ty uuid, p_phong_ban uuid, p_khu_vuc uuid, p_chuc_danh uuid,
  p_vai_tro text, p_quan_ly uuid, p_ngay date, p_ly_do text default null
) returns void
language plpgsql security definer set search_path = '' as $$
declare v_cu text; v_ct uuid;
begin
  -- nhận người đang làm ở công ty KHÁC vào công ty này: phải có quyền sửa người đó ở công ty hiện tại của họ (hoặc là quản trị HST)
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty
                 and (den_ngay is null or den_ngay >= current_date)) then
    for v_ct in
      select distinct cong_ty_id from public.thanh_vien
      where nhan_vien_id = p_nv and cong_ty_id <> p_cong_ty and (den_ngay is null or den_ngay >= current_date)
    loop
      if not public.co_quyen_tren_nv_tai(p_nv, v_ct, 'nhan_vien.sua') then
        raise exception 'Người này đang thuộc công ty khác — nhờ quản lý công ty đó hoặc quản trị hệ sinh thái chuyển' using errcode = '42501';
      end if;
    end loop;
  end if;

  -- (từ đây: thân hàm 008, không đổi)
  if not public.co_quyen_tren_nv_tai(p_nv, p_cong_ty, 'nhan_vien.sua')
     or not public.trong_pham_vi(p_cong_ty, 'nhan_vien.sua', p_nv, p_phong_ban, p_khu_vuc, p_quan_ly) then
    raise exception 'Người này hoặc vị trí mới nằm ngoài phạm vi quản lý của bạn' using errcode = '42501';
  end if;
  select vai_tro into v_cu from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty
    order by tu_ngay <= current_date desc, abs(tu_ngay - current_date) limit 1;
  if coalesce(p_vai_tro, 'nhan_vien') is distinct from v_cu then
    if p_nv = public.toi() and not exists (select 1 from public.cong_ty where id = p_cong_ty
                                           and he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
      raise exception 'Không tự đổi vai trò của chính mình' using errcode = '42501';
    end if;
    if not public.co_quyen_toan_cong_ty(p_cong_ty, 'nhan_vien.sua') then
      raise exception 'Chỉ người được sửa hồ sơ toàn công ty mới đổi vai trò hoặc nhận người mới' using errcode = '42501';
    end if;
  end if;
  if public.vai_toan_quyen_tai(p_cong_ty, p_vai_tro) and not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
    raise exception 'Không có quyền cấp vai trò quản trị' using errcode = '42501';
  end if;
  if exists (select 1 from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty
             and (den_ngay is null or den_ngay >= p_ngay) and tu_ngay >= p_ngay) then
    raise exception 'Ngày hiệu lực phải sau ngày bắt đầu của vị trí hiện tại';
  end if;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.thanh_vien set den_ngay = p_ngay - 1
  where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty and (den_ngay is null or den_ngay >= p_ngay);
  insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, khu_vuc_id, chuc_danh_id, vai_tro, quan_ly_id, tu_ngay)
  values (p_nv, p_cong_ty, p_phong_ban, p_khu_vuc, p_chuc_danh, coalesce(p_vai_tro, 'nhan_vien'), p_quan_ly, p_ngay);
end $$;

-- co_the_quan_ly_tai_khoan: bản 005 + vai toàn quyền đọc từ cột
create or replace function public.co_the_quan_ly_tai_khoan(p_nv uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_nv is distinct from public.toi()
    and public.co_quyen_tren_nv(p_nv, 'nhan_vien.tai_khoan')
    -- người đích là quản trị HST → chỉ quản trị của chính HST đó
    and not exists (
      select 1 from public.quan_tri_he_sinh_thai q
      where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri()))
    -- người đích là quản trị công ty → mình phải có to_chuc.sua ở công ty đó
    and not exists (
      select 1 from public.thanh_vien tv
      where tv.nhan_vien_id = p_nv and public.vai_toan_quyen_tai(tv.cong_ty_id, tv.vai_tro)
        and (tv.den_ngay is null or tv.den_ngay >= current_date)
        and not public.co_quyen(tv.cong_ty_id, 'to_chuc.sua'))
$$;

-- cho_nghi_viec: bản 049 + vai toàn quyền đọc từ cột
create or replace function public.cho_nghi_viec(p_nv uuid, p_ngay date default (now() at time zone 'Asia/Ho_Chi_Minh')::date,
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
  -- 594: chép khối 350 (N1): FOR NO KEY UPDATE, không phải FOR UPDATE. tinh_ky_luong giữ ky_luong rồi chèn phiếu → khoá FK (KEY SHARE) trên đúng hàng nhan_vien này;
  -- FOR UPDATE xung đột với KEY SHARE nên cho_nghi_viec (giữ nhan_vien rồi chờ ky_luong FOR SHARE) và tinh_ky_luong (giữ ky_luong rồi chờ nhan_vien)
  -- chờ nhau (40P01). NO KEY UPDATE vẫn loại trừ nhau giữa chuyen_cong_tac / cho_nghi_viec (cùng người) mà không xung đột KEY SHARE,
  -- nên không còn vòng chờ; thứ tự khoá ky_luong (cong_ty_id, thang) giữ nguyên.
  perform 1 from public.nhan_vien where id = p_nv for no key update;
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
               where nhan_vien_id = p_nv and cong_ty_id = c and public.vai_toan_quyen_tai(cong_ty_id, vai_tro)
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
  end loop;

  -- 594: chép khối 350 (cho_nghi_viec): khoá các kỳ lương bị ảnh hưởng (FOR SHARE, thứ tự cố định cong_ty_id, thang — cùng thứ tự với tinh_ky_luong /
  -- chot_ky_luong, chốt giữ FOR UPDATE) TRƯỚC khi kiểm đã chốt, để chốt chạy đồng thời không lọt qua
  perform 1 from public.ky_luong
  where cong_ty_id = any (v_ct) and thang between date_trunc('month', p_ngay)::date and date_trunc('month', greatest(p_ngay, v_hom_nay))::date
  order by cong_ty_id, thang for share;
  foreach c in array v_ct loop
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

-- chuyen_han_cong_ty: bản 581 + vai toàn quyền đọc từ cột
create or replace function public.chuyen_han_cong_ty(
  p_nv uuid, p_cong_ty_moi uuid, p_ngay date, p_phong_ban uuid, p_khu_vuc uuid, p_chuc_danh uuid,
  p_vai_tro text, p_quan_ly uuid, p_ly_do text default null
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_ngay date := coalesce(p_ngay, (now() at time zone 'Asia/Ho_Chi_Minh')::date);   -- "hôm nay" theo giờ Việt Nam (như 049)
  v_hst uuid; v_ct uuid; v_admin boolean; v_cts uuid[] := '{}';   -- v_cts: các công ty cũ bị ảnh hưởng (594: chép từ 581 / sửa PR #26)
begin
  select c.he_sinh_thai_id into v_hst from public.cong_ty c where c.id = p_cong_ty_moi;
  -- khoá hồ sơ; người ở HST khác hoặc không tồn tại: không nói gì thêm
  perform 1 from public.nhan_vien n where n.id = p_nv and n.he_sinh_thai_id = v_hst for no key update;   -- NO KEY UPDATE (không FOR UPDATE): tinh_ky_luong giữ ky_luong rồi chèn phiếu cần KEY SHARE trên nhan_vien; FOR UPDATE ở đây + chờ ky_luong FOR SHARE = vòng khoá 40P01 (T-454, sửa PR #26 chép từ 581)
  if v_hst is null or not found then raise exception 'Không có quyền' using errcode = '42501'; end if;
  v_admin := public.la_quan_tri_hst_cua_nv(p_nv);
  if p_nv = public.toi() and not v_admin then
    raise exception 'Không tự chuyển công ty của chính mình' using errcode = '42501';
  end if;
  if exists (select 1 from public.quan_tri_he_sinh_thai q
             where q.nhan_vien_id = p_nv and q.he_sinh_thai_id not in (select public.hst_toi_quan_tri())) then
    raise exception 'Chỉ quản trị hệ sinh thái mới chuyển công ty cho quản trị hệ sinh thái' using errcode = '42501';
  end if;

  -- mọi công ty KHÁC (cùng HST) mà người này còn vị trí từ ngày p_ngay trở đi
  for v_ct in
    select distinct tv.cong_ty_id from public.thanh_vien tv join public.cong_ty c on c.id = tv.cong_ty_id
    where tv.nhan_vien_id = p_nv and tv.cong_ty_id <> p_cong_ty_moi and c.he_sinh_thai_id = v_hst
      and (tv.den_ngay is null or tv.den_ngay >= v_ngay)
  loop
    if not v_admin then
      if not public.co_quyen_tren_nv_tai(p_nv, v_ct, 'nhan_vien.sua') then
        raise exception 'Không có quyền sửa người này ở công ty cũ — nhờ quản lý công ty đó hoặc quản trị hệ sinh thái chuyển' using errcode = '42501';
      end if;
      if exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = p_nv and tv.cong_ty_id = v_ct and public.vai_toan_quyen_tai(tv.cong_ty_id, tv.vai_tro)
                 and (tv.den_ngay is null or tv.den_ngay >= v_ngay)) and not public.co_quyen(v_ct, 'to_chuc.sua') then
        raise exception 'Người này là quản trị công ty cũ — cần quyền sửa tổ chức ở công ty đó' using errcode = '42501';
      end if;
    end if;
    if exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = p_nv and tv.cong_ty_id = v_ct and tv.tu_ngay >= v_ngay
               and (tv.den_ngay is null or tv.den_ngay >= v_ngay)) then
      raise exception 'Người này có vị trí ở công ty cũ bắt đầu từ ngày hiệu lực trở đi — chọn ngày muộn hơn';
    end if;
    v_cts := array_append(v_cts, v_ct);
  end loop;

  -- 594: chép nguyên khối của 581 (PR #26 Codex v1: CHẶN 1 + NÊN SỬA 3). Khoá FOR SHARE mọi kỳ lương bị ảnh hưởng (công ty cũ + mới, từ tháng của
  -- ngày hiệu lực trở đi, KỂ CẢ kỳ tương lai) theo thứ tự cố định (công ty, tháng) TRƯỚC khi kiểm đã chốt, giữ tới commit. Cùng cơ chế duyet_don_nghi (050):
  -- chot_ky_luong giữ FOR UPDATE nên chốt đang chạy thì ta chờ xong rồi thấy da_chot; ta đang chạy thì chốt chờ, rồi từ chối vì vị trí thanh_vien đổi sau tinh_luc (LUONG-3).
  perform 1 from public.ky_luong kl where kl.cong_ty_id = any (v_cts || p_cong_ty_moi) and kl.thang >= date_trunc('month', v_ngay)::date
  order by kl.cong_ty_id, kl.thang for share;
  if exists (select 1 from public.ky_luong kl where kl.cong_ty_id = any (v_cts) and kl.trang_thai = 'da_chot' and kl.thang >= date_trunc('month', v_ngay)::date) then
    raise exception 'Tháng này đã chốt lương ở công ty cũ';
  end if;
  if exists (select 1 from public.ky_luong kl where kl.cong_ty_id = p_cong_ty_moi and kl.trang_thai = 'da_chot' and kl.thang >= date_trunc('month', v_ngay)::date) then
    raise exception 'Tháng này đã chốt lương ở công ty mới';
  end if;

  -- mở vị trí mới: đúng mọi luật của chuyen_cong_tac (048), không chép lại
  perform public.chuyen_cong_tac(p_nv, p_cong_ty_moi, p_phong_ban, p_khu_vuc, p_chuc_danh, p_vai_tro, p_quan_ly, v_ngay, p_ly_do);
  -- đóng mọi vị trí đang hiệu lực ở công ty khác cùng HST vào ngày hôm trước
  update public.thanh_vien tv set den_ngay = v_ngay - 1
  where tv.nhan_vien_id = p_nv and tv.cong_ty_id <> p_cong_ty_moi and (tv.den_ngay is null or tv.den_ngay >= v_ngay)
    and tv.cong_ty_id in (select c.id from public.cong_ty c where c.he_sinh_thai_id = v_hst);
end $$;

-- chan_doi_email_dang_nhap: bản 582 + vai toàn quyền đọc từ cột
create or replace function public.chan_doi_email_dang_nhap() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or new.email is not distinct from old.email then
    return new;
  end if;
  -- sau soát vòng 1 (582-1): an_danh_hoa đặt email = null (nghĩa vụ NĐ 13/2023) — chỉ khi hàm đó đặt cờ phiên và email về null
  if new.email is null and coalesce(current_setting('app.dang_an_danh', true), '') = '1' then
    return new;
  end if;
  if old.auth_user_id is not null and old.id is not distinct from public.toi() then
    raise exception 'Không có quyền đổi email đăng nhập của người này' using errcode = '42501';
  end if;
  if (old.auth_user_id is not null
      or exists (select 1 from public.quan_tri_he_sinh_thai q where q.nhan_vien_id = old.id)
      or exists (select 1 from public.thanh_vien tv
                 where tv.nhan_vien_id = old.id and public.vai_toan_quyen_tai(tv.cong_ty_id, tv.vai_tro)
                   and (tv.den_ngay is null or tv.den_ngay >= current_date)))
     and not (public.co_the_quan_ly_tai_khoan(old.id) or public.la_quan_tri_hst_cua_nv(old.id)) then
    raise exception 'Không có quyền đổi email đăng nhập của người này' using errcode = '42501';
  end if;
  return new;
end $$;

-- ═════════════ 4. Hàm đọc (chỉ quản trị HST) ═════════════
create function public.lich_su_ma_tran(p_hst uuid, p_trang int default 1, p_so_dong int default 20)
returns table (id uuid, so_phien_ban int, ly_do text, nguoi uuid, nguoi_ten text, luc timestamptz, tong bigint)
language plpgsql stable security definer set search_path = '' as $$
declare v_so int := least(greatest(coalesce(p_so_dong, 20), 1), 100); v_trang int := greatest(coalesce(p_trang, 1), 1);
begin
  perform public.kiem_quan_tri_hst(p_hst);
  return query
    select m.id, m.so_phien_ban, m.ly_do, m.nguoi, n.ho_ten, m.luc, count(*) over ()
    from public.ma_tran_phien_ban m left join public.nhan_vien n on n.id = m.nguoi
    where m.he_sinh_thai_id = p_hst
    order by m.so_phien_ban desc
    limit v_so offset (v_trang - 1) * v_so;
end $$;

create function public.xem_ma_tran_phien_ban(p_id uuid) returns public.ma_tran_phien_ban
language plpgsql stable security definer set search_path = '' as $$
declare v public.ma_tran_phien_ban;
begin
  select * into v from public.ma_tran_phien_ban where ma_tran_phien_ban.id = p_id;
  if not found then raise exception 'Không có phiên bản này' using errcode = 'P0002'; end if;
  perform public.kiem_quan_tri_hst(v.he_sinh_thai_id);
  return v;
end $$;

-- ═════════════ 5. EXECUTE ═════════════
revoke execute on function public.luu_vai_tro(uuid, text, text, text, text), public.dat_quyen_vai_tro(uuid, text, jsonb, text),
  public.xoa_vai_tro(uuid, text, text), public.dat_quyen_rieng(uuid, uuid, jsonb, text),
  public.lich_su_ma_tran(uuid, int, int), public.xem_ma_tran_phien_ban(uuid) from public, anon;
grant execute on function public.luu_vai_tro(uuid, text, text, text, text), public.dat_quyen_vai_tro(uuid, text, jsonb, text),
  public.xoa_vai_tro(uuid, text, text), public.dat_quyen_rieng(uuid, uuid, jsonb, text),
  public.lich_su_ma_tran(uuid, int, int), public.xem_ma_tran_phien_ban(uuid) to authenticated;

-- ═════════════ 6. Các HST đang có: phiên bản 1 = ma trận hiện tại ═════════════
-- (tới đây chạy bằng chủ CSDL: không có người đổi → nguoi = null)
do $$ declare h record; begin
  for h in select id from public.he_sinh_thai loop
    perform public.ghi_ma_tran_phien_ban(h.id, null, 'Phiên bản đầu: chụp ma trận hiện có khi bật phiên bản');
  end loop;
end $$;

insert into public.schema_migrations (ten) values ('594_ma_tran_co_phien_ban');
commit;
