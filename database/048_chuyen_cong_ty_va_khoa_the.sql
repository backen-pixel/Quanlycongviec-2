-- 048: SỬA SAU ĐỐI CHIẾU T-426 (B1, B2, B7). Không sửa migration cũ; hàm giữ đúng chữ ký, thân hàm viết lại.
--   B1  co_quyen_tren_nv / quyen_cua_toi_tren_nv: chỉ xét công ty mà người đó CÒN dòng thành viên hiệu lực (đang làm hoặc sắp vào).
--       Người đã chuyển sang công ty khác cùng HST không còn nằm trong phạm vi quản lý công ty cũ (hồ sơ, hồ sơ riêng, lương,
--       cho nghỉ, ẩn danh, đặt lại mật khẩu, nhật ký đều đi qua hàm này). Người KHÔNG còn dòng hiệu lực nào (nghỉ hẳn) → xét
--       công ty của dòng đóng gần nhất (giữ B8 của 001: người đã nghỉ vẫn tra được bởi quản lý công ty cuối).
--   B2  chuyen_cong_tac: nhận một người đang làm ở công ty KHÁC (cùng HST) vào công ty mình chỉ khi người gọi có nhan_vien.sua trên
--       người đó ở công ty hiện tại của họ (quản trị HST có sẵn), như hàm co_quyen_tren_nv_tai. Nhận người mới / người đã nghỉ hẳn,
--       và đổi vị trí trong nội bộ công ty (kể cả người kiêm nhiệm đã có dòng hiệu lực ở công ty này) giữ như cũ.
--   B7  sua_ban_ghi từ chối thẻ đã thắng / huỷ (ket_thuc_luc không null) — kể cả gia_tri; chuyen_buoc ra khỏi thẻ đã kết thúc
--       (mở lại, hoặc thắng ↔ huỷ) đòi quyền "chot". Ghi vào bảng ban_ghi chỉ qua hàm (không cấp insert/update cho client) nên
--       không thêm trigger cấp bảng: hàm DEFINER khác của luồng / marketing ghi cap_nhat_luc, doi_tac_id, phu_trach_id… cần chạy tiếp.
begin;

-- ═════════════ B1 ═════════════
-- Tập công ty dùng để xét quyền trên p_nv. Hàm nội bộ: chỉ các hàm DEFINER bên dưới gọi.
-- shortcut: gọi theo từng dòng trong RLS nhan_vien (như bản 008) — ổn với vài nghìn nhân viên.
create function public.cong_ty_xet_quyen_cua_nv(p_nv uuid) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select distinct tv.cong_ty_id
  from public.thanh_vien tv
  where tv.nhan_vien_id = p_nv
    and ((tv.den_ngay is null or tv.den_ngay >= current_date)
         or (not exists (select 1 from public.thanh_vien x
                         where x.nhan_vien_id = p_nv and (x.den_ngay is null or x.den_ngay >= current_date))
             and tv.den_ngay = (select max(y.den_ngay) from public.thanh_vien y where y.nhan_vien_id = p_nv)))
$$;
revoke execute on function public.cong_ty_xet_quyen_cua_nv(uuid) from public, anon, authenticated;

create or replace function public.co_quyen_tren_nv(p_nv uuid, p_quyen text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.cong_ty_xet_quyen_cua_nv(p_nv) ct(cong_ty_id)
    where public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, p_quyen)
  )
$$;

create or replace function public.quyen_cua_toi_tren_nv(p_nv uuid) returns table (cong_ty_id uuid, quyen text)
language sql stable security definer set search_path = '' as $$
  select ct.cong_ty_id, q.ma
  from public.cong_ty_xet_quyen_cua_nv(p_nv) ct(cong_ty_id)
  cross join public.quyen q
  where q.ap_pham_vi and q.module is null and public.co_quyen_tren_nv_tai(p_nv, ct.cong_ty_id, q.ma)
$$;

-- ═════════════ B2 ═════════════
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

-- ═════════════ B7 ═════════════
create or replace function public.sua_ban_ghi(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; r public.ban_ghi; m public.module; v_gia numeric;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if b.ket_thuc_luc is not null then
    raise exception 'Thẻ đã kết thúc (thắng / huỷ) — người có quyền "Chốt / thắng" mở lại giai đoạn trước khi sửa';
  end if;
  select * into m from public.module where id = b.module_id;
  r := jsonb_populate_record(b, p_du_lieu - 'id' - 'cong_ty_id' - 'module_id' - 'buoc_id' - 'so' - 'nguoi_tao' - 'he_sinh_thai_id');
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(b.cong_ty_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, false) p;
  if (r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) is distinct from (b.phu_trach_id, b.phong_ban_id, b.khu_vuc_id)
     and not public.pham_vi_ban_ghi(b.cong_ty_id, m.ma || '.sua', p_id, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Vị trí mới nằm ngoài phạm vi của bạn' using errcode = '42501';
  end if;
  update public.ban_ghi set tieu_de = r.tieu_de, mo_ta = r.mo_ta, phu_trach_id = r.phu_trach_id, phong_ban_id = r.phong_ban_id,
    khu_vuc_id = r.khu_vuc_id, han_chot = r.han_chot, uu_tien = r.uu_tien, cap_nhat_luc = now()
  where id = p_id;
  if p_du_lieu ? 'gia_tri' then
    if not public.co_quyen_ban_ghi(p_id, 'xem_nhay_cam') then raise exception 'Không có quyền sửa giá trị tiền' using errcode = '42501'; end if;
    v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
    insert into public.ban_ghi_nhay_cam values (p_id, v_gia) on conflict (ban_ghi_id) do update set gia_tri = excluded.gia_tri;
    insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
    values (auth.uid(), 'ban_ghi_nhay_cam', p_id::text, 'UPDATE', jsonb_build_object('cot_doi', jsonb_build_array('gia_tri')), b.cong_ty_id, b.he_sinh_thai_id);
  end if;
end $$;

create or replace function public.chuyen_buoc(p_id uuid, p_buoc uuid, p_ly_do text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi; d public.module_buoc;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'chuyen_buoc') then
    raise exception 'Không có quyền chuyển giai đoạn bản ghi này' using errcode = '42501';
  end if;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id and dang_hoat_dong;
  if not found then raise exception 'Giai đoạn không thuộc module này'; end if;
  if d.id = b.buoc_id then return; end if;
  -- đưa thẻ ra khỏi giai đoạn kết thúc (thắng / huỷ) = mở lại: cần quyền chốt như khi chốt
  if b.ket_thuc_luc is not null and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Thẻ đã kết thúc — cần quyền "Chốt / thắng" để mở lại hoặc đổi kết quả' using errcode = '42501';
  end if;
  if d.loai = 'thang' and not public.co_quyen_ban_ghi(p_id, 'chot') then
    raise exception 'Cần quyền "Chốt / thắng" để đưa vào giai đoạn %', d.ten using errcode = '42501';
  end if;
  if d.loai = 'huy' then
    if not public.co_quyen_ban_ghi(p_id, 'huy') then raise exception 'Cần quyền "Huỷ / thua"' using errcode = '42501'; end if;
    if length(trim(coalesce(p_ly_do, ''))) < 3 then raise exception 'Ghi lý do huỷ / thua'; end if;
  end if;
  perform set_config('app.ly_do', coalesce(p_ly_do, ''), true);
  update public.ban_ghi set buoc_id = d.id, cap_nhat_luc = now(),
    ket_thuc_luc = case when d.loai in ('thang', 'huy') then now() end
  where id = p_id;
end $$;

insert into public.schema_migrations (ten) values ('048_chuyen_cong_ty_va_khoa_the');
commit;
