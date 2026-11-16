-- 008: PHẠM VI QUYỀN (docs/04 bước Q1, docs/03 P2 #12).
--   Mỗi ô ma trận (vai trò × quyền) có thêm phạm vi: ca_nhan < tham_gia (người mình quản lý) < phong_ban | khu_vuc < cong_ty.
--   Quyền áp lên một nhân viên cụ thể (quyen.ap_pham_vi) xét theo VỊ TRÍ của người đó; quyền cấp công ty luôn là cong_ty.
--   co_quyen(cong_ty, quyen) giữ nghĩa cũ = "có quyền ở phạm vi nào đó" (để hiện nút / menu). Quyết định trên một người
--   đi qua MỘT đường: trong_pham_vi() → co_quyen_tren_nv_tai() → co_quyen_tren_nv().
--   Thêm quyền nhan_vien.xem (trước đây ai cùng công ty cũng thấy nhau): cấp toàn công ty cho mọi vai trò hiện có → hành vi không đổi.
--   Đóng đường ghi thẳng bảng thanh_vien: mọi thay đổi vị trí qua chuyen_cong_tac / tao_nhan_vien / cho_nghi_viec.
begin;

-- ═════════════ 1. Dữ liệu ═════════════
alter table public.quyen add column ap_pham_vi boolean not null default false;
insert into public.quyen (ma, nhom, ten, mo_ta, thu_tu) values
  ('nhan_vien.xem', 'Hồ sơ nhân sự', 'Xem hồ sơ nhân viên', 'Thấy hồ sơ, vị trí công tác, lịch sử của đồng nghiệp', 5);
update public.quyen set ap_pham_vi = true
where ma in ('nhan_vien.xem', 'nhan_vien.sua', 'nhan_vien.xem_rieng_tu', 'nhan_vien.tai_khoan', 'nhan_vien.an_danh');

alter table public.vai_tro_quyen add column pham_vi text not null default 'cong_ty'
  check (pham_vi in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty'));
alter table public.vai_tro_quyen_mau add column pham_vi text not null default 'cong_ty'
  check (pham_vi in ('ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty'));

insert into public.vai_tro_quyen_mau (vai_tro, quyen) select ma, 'nhan_vien.xem' from public.vai_tro_mau;
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen)
  select he_sinh_thai_id, ma, 'nhan_vien.xem' from public.vai_tro on conflict do nothing;

create or replace function public.chep_vai_tro_mau(p_hst uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.vai_tro (he_sinh_thai_id, ma, ten, mo_ta, he_thong, thu_tu)
    select p_hst, ma, ten, mo_ta, true, thu_tu from public.vai_tro_mau on conflict do nothing;
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
    select p_hst, vai_tro, quyen, pham_vi from public.vai_tro_quyen_mau on conflict do nothing;
$$;

-- đổi phạm vi cũng phải vào nhật ký
drop trigger nhat_ky_vai_tro_quyen on public.vai_tro_quyen;
create trigger nhat_ky_vai_tro_quyen after insert or update or delete on public.vai_tro_quyen
  for each row execute function public.ghi_nhat_ky();

-- ═════════════ 2. Đường quyết định trên một nhân viên ═════════════
-- Người ở vị trí (phòng ban, khu vực, quản lý) tại p_cong_ty có nằm trong phạm vi quyền p_quyen của tôi không.
-- Bản thân luôn nằm trong mọi phạm vi (nếu vai trò có quyền đó). Quản trị HST: toàn quyền như co_quyen().
create function public.trong_pham_vi(
  p_cong_ty uuid, p_quyen text, p_nv uuid, p_phong_ban uuid, p_khu_vuc uuid, p_quan_ly uuid
) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.cong_ty c
    where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())
  ) or exists (
    select 1
    from public.thanh_vien toi
    join public.vai_tro_quyen vq on vq.he_sinh_thai_id = toi.he_sinh_thai_id and vq.vai_tro = toi.vai_tro and vq.quyen = p_quyen
    where toi.nhan_vien_id = public.toi() and toi.cong_ty_id = p_cong_ty
      and toi.tu_ngay <= current_date and (toi.den_ngay is null or toi.den_ngay >= current_date)
      and (p_nv = toi.nhan_vien_id or case vq.pham_vi
        when 'cong_ty'   then true
        when 'khu_vuc'   then p_khu_vuc = toi.khu_vuc_id
        when 'phong_ban' then p_phong_ban = toi.phong_ban_id
        when 'tham_gia'  then p_quan_ly = toi.nhan_vien_id
        else false end)
  )
$$;

-- Có quyền ở phạm vi TOÀN CÔNG TY (dùng cho thao tác không gắn một người: đổi vai trò, nhận người mới vào công ty).
create function public.co_quyen_toan_cong_ty(p_cong_ty uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.trong_pham_vi(p_cong_ty, p_quyen, null, null, null, null)
$$;

-- Xét theo vị trí HIỆN TẠI của p_nv ở công ty đó; người đã nghỉ thì vị trí cuối cùng, người sắp vào thì vị trí sắp tới.
create function public.co_quyen_tren_nv_tai(p_nv uuid, p_cong_ty uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.trong_pham_vi(p_cong_ty, p_quyen, p_nv, d.phong_ban_id, d.khu_vuc_id, d.quan_ly_id)
  from (select 1) x
  left join lateral (
    select phong_ban_id, khu_vuc_id, quan_ly_id from public.thanh_vien
    where nhan_vien_id = p_nv and cong_ty_id = p_cong_ty
    order by tu_ngay <= current_date desc, abs(tu_ngay - current_date)
    limit 1
  ) d on true
$$;

-- Giữ chữ ký cũ: có quyền trên p_nv ở BẤT KỲ công ty nào người đó từng thuộc (B8: người đã nghỉ vẫn tra được).
-- shortcut: gọi theo từng dòng trong RLS nhan_vien — ổn với vài nghìn nhân viên; nhiều hơn thì tính sẵn tập phạm vi một lần mỗi câu lệnh.
create or replace function public.co_quyen_tren_nv(p_nv uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from (select distinct cong_ty_id from public.thanh_vien where nhan_vien_id = p_nv) ct
    where public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, p_quyen)
  )
$$;

-- Web dùng để ẩn / hiện nút trên MỘT hồ sơ (thay cho co_quyen theo công ty).
create function public.quyen_cua_toi_tren_nv(p_nv uuid) returns table (cong_ty_id uuid, quyen text)
language sql stable security definer set search_path = '' as $$
  select ct.cong_ty_id, q.ma
  from (select distinct cong_ty_id from public.thanh_vien where nhan_vien_id = p_nv) ct
  cross join public.quyen q
  where q.ap_pham_vi and public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, q.ma)
$$;

-- ═════════════ 3. Thấy hồ sơ theo phạm vi ═════════════
drop policy doc on public.nhan_vien;
create policy doc on public.nhan_vien for select to authenticated
  using (id = (select public.toi()) or public.co_quyen_tren_nv(id, 'nhan_vien.xem'));

-- ═════════════ 4. Thay đổi vị trí chỉ qua hàm ═════════════
drop policy them on public.thanh_vien;
drop policy sua on public.thanh_vien;
revoke insert, update on public.thanh_vien from authenticated;

create or replace function public.chuyen_cong_tac(
  p_nv uuid, p_cong_ty uuid, p_phong_ban uuid, p_khu_vuc uuid, p_chuc_danh uuid,
  p_vai_tro text, p_quan_ly uuid, p_ngay date, p_ly_do text default null
) returns void
language plpgsql security definer set search_path = '' as $$
declare v_cu text;
begin
  -- người này (vị trí hiện tại) VÀ vị trí mới đều phải nằm trong phạm vi: trưởng phòng không đẩy người ra ngoài / kéo người vào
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
  if p_vai_tro = 'quan_tri' and not public.co_quyen(p_cong_ty, 'to_chuc.sua') then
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

-- ═════════════ 5. Lưu ma trận: { "mã quyền": "phạm vi" } ═════════════
drop function public.dat_quyen_vai_tro(uuid, text, text[]);
create function public.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kiem_quan_tri_hst(p_hst);
  if p_ma = 'quan_tri' then raise exception 'Vai trò Quản trị luôn có toàn quyền, không chỉnh được'; end if;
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
  delete from public.vai_tro_quyen where he_sinh_thai_id = p_hst and vai_tro = p_ma and not (coalesce(p_quyen, '{}') ? quyen);
  insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen, pham_vi)
    select p_hst, p_ma, key, value from jsonb_each_text(coalesce(p_quyen, '{}'))
  on conflict (he_sinh_thai_id, vai_tro, quyen) do update set pham_vi = excluded.pham_vi
    where public.vai_tro_quyen.pham_vi is distinct from excluded.pham_vi;
end $$;

-- ═════════════ 6. GRANT ═════════════
revoke execute on function public.trong_pham_vi(uuid, text, uuid, uuid, uuid, uuid), public.co_quyen_toan_cong_ty(uuid, text),
  public.co_quyen_tren_nv_tai(uuid, uuid, text), public.quyen_cua_toi_tren_nv(uuid),
  public.dat_quyen_vai_tro(uuid, text, jsonb) from public, anon;
grant execute on function public.trong_pham_vi(uuid, text, uuid, uuid, uuid, uuid), public.co_quyen_toan_cong_ty(uuid, text),
  public.co_quyen_tren_nv_tai(uuid, uuid, text), public.quyen_cua_toi_tren_nv(uuid),
  public.dat_quyen_vai_tro(uuid, text, jsonb) to authenticated;

commit;
