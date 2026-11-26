-- 050: SỬA SAU RÀ SOÁT T-447, nhóm LƯƠNG (PII-1, LUONG-1, LUONG-2, LUONG-3, LUONG-4). Không sửa migration cũ.
--   PII-1 + LUONG-4 (tách nhiệm): ghi_rieng_tu / luu_nguoi_phu_thuoc / xoa_nguoi_phu_thuoc / sua_phieu_luong từ chối (42501) khi đích là
--          chính người gọi, trừ quản trị hệ sinh thái (HST) của HST đó. Trigger BEFORE UPDATE trên nhan_vien chặn tự đổi ngay_vao /
--          phep_nam_co_ban của chính mình (trừ quản trị HST; service_role, toi() null, không bị chặn).
--          Bảng mới nhat_ky_tien: giá trị cũ/mới từng cột tiền (lương, mức đóng BHXH, số tài khoản che còn 4 số cuối, người phụ
--          thuộc, cột nhập tay của phiếu lương, ngày vào / ngày nghỉ / phép năm). Chỉ quản trị HST của HST đó đọc; client không ghi.
--          chot_ky_luong: người chốt không được có phiếu trong kỳ, và không được là người đã sửa lương / phiếu / người phụ thuộc
--          của người có phiếu trong kỳ (từ lúc kỳ tạo hoặc lần mở chốt gần nhất). Quản trị HST được miễn.
--   LUONG-1 chỉ KỲ ĐÃ TỪNG CHỐT (ky_luong.lan_chot_dau_luc: đặt ở lần chốt đầu, không xoá khi mở chốt) giữ ảnh chụp hồ sơ của phiếu
--          đã có (lương thoả thuận, mức đóng BH, cách tính thuế, cam kết 08, đoàn viên, lao động nước ngoài: phieu_luong.ho_so_chup).
--          Kỳ CHƯA từng chốt: Tính / sửa phiếu luôn lấy hồ sơ HIỆN TẠI (sửa lương → Tính → Chốt ra đúng lương mới).
--          Kỳ đã từng chốt: chỉ tinh_ky_luong(..., p_lay_lai_ho_so => true) do quản trị HST mới lấy lại hồ sơ mới (người khác 42501;
--          mỗi lần dùng ghi nhat_ky 'TINH_LAI_HO_SO'). Kỳ chưa từng chốt: cờ true vẫn chạy bình thường (đã luôn lấy hồ sơ mới).
--   LUONG-2 ngưỡng 14 ngày làm việc đếm cả ngày làm việc TRƯỚC ngày vào và SAU ngày nghỉ / hết vị trí trong tháng, cộng nghỉ không
--          hưởng lương (không lương, ốm đau, thai sản). Quy tắc dẫn lại đúng như chú thích ở 012: "không đóng khi nghỉ không hưởng
--          lương từ 14 ngày làm việc trở lên trong tháng". ANH HÙNG ĐÃ TRẢ LỜI 20/11 (L1–L4):
--          L1 ngày trước khi vào / sau khi nghỉ TÍNH vào ngưỡng 14 (PM quyết theo tứ hợp). L2 BHYT dùng chung ngưỡng 14 với BHXH / BHTN, cả
--          phần NLĐ và DN (tháng không đóng BHXH thì không đóng BHYT do công ty tính lương; nghỉ ốm / thai sản do cơ quan BHXH đóng nằm
--          ngoài phiếu lương; kế toán soát lại ở lần chạy thật đầu tiên). L3 (anh quyết) chuyển công ty giữa tháng: đóng BH CẢ THÁNG ở
--          công ty CŨ. "Chuyển" = dòng thanh_vien ở công ty A kết thúc trong tháng (không phải ngày cuối tháng) VÀ cùng người có dòng ở
--          công ty B cùng HST bắt đầu đúng ngày hôm sau. Ở A: các ngày sau khi rời A không tính là "không làm việc", mức đóng đủ tháng
--          (lương theo công vẫn theo ngày thực làm); ở B: không đóng BH tháng đó, có cảnh báo. L4 (anh quyết) thứ Bảy chấm công như ngày
--          thường: lịch mặc định {0,1,1,1,1,1,1}; ngưỡng 14 đếm theo NGÀY làm việc (ngày có cong_ngay > 0 và không phải ngày lễ = 1 ngày).
--   LUONG-3 chot_ky_luong từ chối khi dữ liệu nguồn đổi sau ky_luong.tinh_luc (đơn nghỉ duyệt / huỷ, hồ sơ riêng / người phụ thuộc /
--          ngày vào, vị trí thanh_vien của công ty): "bấm Tính lại trước khi chốt". duyet_don_nghi / huy_don_nghi khoá ky_luong
--          (FOR SHARE) trước khi kiểm thang_da_chot, chốt khoá FOR UPDATE nên hai bên không lọt vào nhau. Cột mới: ky_luong.lan_chot_dau_luc,
--          don_nghi.huy_luc. Mốc tách nhiệm (1d): từ lúc chốt kỳ liền trước của công ty (không có thì đầu tháng trước kỳ), không đặt lại khi mở chốt.
begin;

-- ═════════════ 0. Cột mới ═════════════
alter table public.phieu_luong add column ho_so_chup jsonb;                         -- ảnh chụp hồ sơ riêng lúc tính (LUONG-1)
alter table public.ky_luong add column lan_chot_dau_luc timestamptz;                  -- lần chốt đầu (không xoá khi mở chốt) → "đã từng chốt"
-- dữ liệu cũ: kỳ đang chốt, có chot_luc, hoặc đã có dòng CHOT / MO_CHOT trong nhật ký đều coi là đã từng chốt
update public.ky_luong k set lan_chot_dau_luc = coalesce(
  (select min(n.luc) from public.nhat_ky n where n.bang = 'ky_luong' and n.ban_ghi_id = k.id::text and n.hanh_dong = 'CHOT'), k.chot_luc, now())
where k.trang_thai = 'da_chot' or k.chot_luc is not null
   or exists (select 1 from public.nhat_ky n where n.bang = 'ky_luong' and n.ban_ghi_id = k.id::text and n.hanh_dong in ('CHOT', 'MO_CHOT'));
alter table public.don_nghi add column huy_luc timestamptz;                         -- thời điểm huỷ (LUONG-3)

-- ═════════════ 0b. L4: thứ Bảy chấm công như ngày thường ═════════════
alter table public.lich_lam_viec alter column cong_ngay set default '{0,1,1,1,1,1,1}';
-- công ty còn đúng lịch mặc định cũ thì sang mặc định mới (lịch tự cấu hình khác giữ nguyên; bỏ qua nếu vượt 48 giờ/tuần theo giờ làm riêng)
-- (đặt trong hàm nội bộ để test chạy đúng câu lệnh này trên dòng lịch cũ dựng sau khi áp migration)
create function public.doi_lich_mac_dinh_cu() returns int
language plpgsql security definer set search_path = '' as $$
declare v_so int;
begin
  update public.lich_lam_viec set cong_ngay = '{0,1,1,1,1,1,1}'
  where cong_ngay = '{0,1,1,1,1,1,0.5}'::numeric[]
    and (extract(epoch from gio_ra - gio_vao) / 3600 - nghi_trua_phut / 60.0) * 6 <= 48;
  get diagnostics v_so = row_count;
  return v_so;
end $$;
select public.doi_lich_mac_dinh_cu();

-- cong_trong_khoang: thân hàm 011 với lịch dự phòng mới (công ty chưa có dòng lịch)
create or replace function public.cong_trong_khoang(p_cong_ty uuid, p_tu date, p_den date, p_tru_le boolean) returns numeric
language sql stable security definer set search_path = '' as $$
  select coalesce(sum(l.cn[extract(dow from d)::int + 1]), 0)
  from generate_series(p_tu, p_den, interval '1 day') d
  cross join (select coalesce((select cong_ngay from public.lich_lam_viec where cong_ty_id = p_cong_ty), '{0,1,1,1,1,1,1}') as cn) l
  where p_den >= p_tu
    and (not p_tru_le or not exists (select 1 from public.ngay_le where cong_ty_id = p_cong_ty and ngay = d::date))
$$;

-- Số NGÀY làm việc trong [p_tu, p_den]: ngày có cong_ngay > 0 và không phải ngày lễ tính 1 ngày (cho ngưỡng 14, L4). Nội bộ.
create function public.ngay_lam_viec_trong_khoang(p_cong_ty uuid, p_tu date, p_den date) returns int
language sql stable security definer set search_path = '' as $$
  select count(*)::int
  from generate_series(p_tu, p_den, interval '1 day') d
  cross join (select coalesce((select cong_ngay from public.lich_lam_viec where cong_ty_id = p_cong_ty), '{0,1,1,1,1,1,1}') as cn) l
  where p_den >= p_tu and l.cn[extract(dow from d)::int + 1] > 0
    and not exists (select 1 from public.ngay_le where cong_ty_id = p_cong_ty and ngay = d::date)
$$;

-- ═════════════ 1. Hàm phụ ═════════════
-- Người gọi là quản trị HST của HST chứa nhân viên p_nv. Nội bộ.
create function public.la_quan_tri_hst_cua_nv(p_nv uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.nhan_vien n where n.id = p_nv and n.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
$$;

-- ═════════════ 2. Nhật ký giá trị cũ / mới của cột tiền ═════════════
create table public.nhat_ky_tien (
  id bigint generated always as identity primary key,
  he_sinh_thai_id uuid not null,
  cong_ty_id uuid,                 -- chỉ có với phiếu lương
  nhan_vien_id uuid not null,      -- người bị sửa
  bang text not null,
  ban_ghi_id text not null,
  cot text not null,
  truoc text,
  sau text,
  nguoi uuid default auth.uid(),   -- tài khoản đăng nhập; null = SQL / service
  nguoi_nv uuid default public.toi(),
  luc timestamptz not null default now()
);
create index nhat_ky_tien_nv_idx on public.nhat_ky_tien (nhan_vien_id, luc);
create index nhat_ky_tien_hst_idx on public.nhat_ky_tien (he_sinh_thai_id, luc desc);
alter table public.nhat_ky_tien enable row level security;
create policy doc on public.nhat_ky_tien for select to authenticated
  using (he_sinh_thai_id in (select public.hst_toi_quan_tri()));
revoke all on public.nhat_ky_tien from anon, authenticated;
grant select on public.nhat_ky_tien to authenticated;   -- không insert / update / delete: chỉ trigger ghi

create function public.ghi_nhat_ky_tien() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_cu jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
  v_nv uuid; v_hst uuid; v_ct uuid; v_ban text; v_cot text[]; c text; v_truoc text; v_sau text;
  v_tt text;
begin
  v_nv := (case when tg_table_name = 'nhan_vien' then v_dong ->> 'id' else v_dong ->> 'nhan_vien_id' end)::uuid;
  select n.he_sinh_thai_id into v_hst from public.nhan_vien n where n.id = v_nv;
  if v_hst is null then return null; end if;
  v_ban := coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id');

  if tg_table_name = 'nguoi_phu_thuoc' then
    -- không chép họ tên / số định danh vào nhật ký: chỉ quan hệ và tháng giảm trừ
    if tg_op <> 'UPDATE' then
      v_tt := (v_dong ->> 'quan_he') || ' ' || (v_dong ->> 'giam_tru_tu') || ' → ' || coalesce(v_dong ->> 'giam_tru_den', 'chưa hết');
      insert into public.nhat_ky_tien (he_sinh_thai_id, nhan_vien_id, bang, ban_ghi_id, cot, truoc, sau)
      values (v_hst, v_nv, tg_table_name, v_ban, case when tg_op = 'INSERT' then '(thêm)' else '(xoá)' end,
              case when tg_op = 'DELETE' then v_tt end, case when tg_op = 'INSERT' then v_tt end);
      return null;
    end if;
    v_cot := array['quan_he', 'giam_tru_tu', 'giam_tru_den', 'da_dang_ky'];
  elsif tg_table_name = 'phieu_luong' then
    if tg_op <> 'UPDATE' then return null; end if;
    select k.cong_ty_id into v_ct from public.ky_luong k where k.id = (v_dong ->> 'ky_luong_id')::uuid;
    -- chỉ cột nhân sự nhập (cột kết quả do tinh_lai_phieu tính)
    v_cot := array['phu_cap_chiu_thue', 'phu_cap_khong_chiu_thue', 'thuong', 'khau_tru_khac', 'tien_an_giua_ca', 'huu_tri_tu_nguyen'];
  elsif tg_table_name = 'nhan_vien' then
    if tg_op <> 'UPDATE' then return null; end if;
    v_cot := array['ngay_vao', 'ngay_nghi', 'phep_nam_co_ban'];
  else  -- nhan_vien_rieng_tu
    v_cot := array['luong', 'muc_dong_bhxh', 'so_tai_khoan', 'cach_tinh_thue', 'cam_ket_08', 'doan_vien_cong_doan', 'lao_dong_nuoc_ngoai'];
  end if;

  foreach c in array v_cot loop
    v_truoc := v_cu ->> c;
    v_sau := v_moi ->> c;
    if v_truoc is not distinct from v_sau then continue; end if;
    if c = 'so_tai_khoan' then   -- che: chỉ giữ 4 số cuối
      v_truoc := case when v_truoc is null then null else '****' || right(v_truoc, 4) end;
      v_sau := case when v_sau is null then null else '****' || right(v_sau, 4) end;
    end if;
    insert into public.nhat_ky_tien (he_sinh_thai_id, cong_ty_id, nhan_vien_id, bang, ban_ghi_id, cot, truoc, sau)
    values (v_hst, v_ct, v_nv, tg_table_name, v_ban, c, v_truoc, v_sau);
  end loop;
  return null;
end $$;

create trigger nhat_ky_tien_rieng_tu after insert or update or delete on public.nhan_vien_rieng_tu
  for each row execute function public.ghi_nhat_ky_tien();
create trigger nhat_ky_tien_npt after insert or update or delete on public.nguoi_phu_thuoc
  for each row execute function public.ghi_nhat_ky_tien();
create trigger nhat_ky_tien_phieu after update on public.phieu_luong
  for each row execute function public.ghi_nhat_ky_tien();
create trigger nhat_ky_tien_nhan_vien after update of ngay_vao, ngay_nghi, phep_nam_co_ban on public.nhan_vien
  for each row execute function public.ghi_nhat_ky_tien();

-- ═════════════ 3. Chặn tự sửa ngày vào / phép năm của chính mình (PII-1) ═════════════
create function public.chan_tu_sua_nhan_vien() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.id = public.toi()
     and (new.ngay_vao is distinct from old.ngay_vao or new.phep_nam_co_ban is distinct from old.phep_nam_co_ban)
     and not (old.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    raise exception 'Không tự sửa ngày vào / ngày phép của chính mình — nhờ người khác hoặc quản trị hệ sinh thái' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger chan_tu_sua before update on public.nhan_vien
  for each row execute function public.chan_tu_sua_nhan_vien();

-- ═════════════ 4. Không tự ghi hồ sơ riêng / người phụ thuộc / phiếu của chính mình (PII-1, LUONG-4) ═════════════
-- ghi_rieng_tu: thân hàm 012 + khối chặn đánh dấu 050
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
  delete from public.nguoi_phu_thuoc where id = p_id and nhan_vien_id = p_nv;
  if not found then raise exception 'Không tìm thấy người phụ thuộc'; end if;
end $$;

-- sua_phieu_luong: thân hàm 012 + khối chặn đánh dấu 050 (gọi tinh_lai_phieu giữ ảnh chụp hồ sơ)
create or replace function public.sua_phieu_luong(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare p public.phieu_luong; k public.ky_luong; r public.phieu_luong;
begin
  select * into p from public.phieu_luong where id = p_id;
  if not found then raise exception 'Không có quyền với kỳ lương này' using errcode = '42501'; end if;
  k := public.kiem_ky_mo(p.ky_luong_id);
  if p.nhan_vien_id = public.toi() and not public.la_quan_tri_hst_cua_nv(p.nhan_vien_id) then   -- 050
    raise exception 'Không tự sửa phiếu lương của chính mình' using errcode = '42501';
  end if;
  r := jsonb_populate_record(p, p_du_lieu);
  update public.phieu_luong set phu_cap_chiu_thue = coalesce(r.phu_cap_chiu_thue, 0), phu_cap_khong_chiu_thue = coalesce(r.phu_cap_khong_chiu_thue, 0),
    thuong = coalesce(r.thuong, 0), khau_tru_khac = coalesce(r.khau_tru_khac, 0), ghi_chu = r.ghi_chu,
    tien_an_giua_ca = coalesce(r.tien_an_giua_ca, 0), huu_tri_tu_nguyen = coalesce(r.huu_tri_tu_nguyen, 0)
  where id = p_id;
  perform public.tinh_lai_phieu(p.ky_luong_id, p.nhan_vien_id);
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id)
  select auth.uid(), 'phieu_luong', p_id::text, 'UPDATE',
    jsonb_build_object('cot_doi', (select coalesce(jsonb_agg(key), '[]') from jsonb_object_keys(p_du_lieu) key
      where key in ('phu_cap_chiu_thue', 'phu_cap_khong_chiu_thue', 'thuong', 'khau_tru_khac', 'ghi_chu', 'tien_an_giua_ca', 'huu_tri_tu_nguyen'))),
    k.cong_ty_id, p.nhan_vien_id, c.he_sinh_thai_id from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

-- ═════════════ 5. Tính lại phiếu: giữ ảnh chụp hồ sơ (LUONG-1) + ngưỡng 14 ngày (LUONG-2) ═════════════
-- Đổi chữ ký: thêm p_lay_lai_ho_so. Thân hàm 012 + các khối đánh dấu 050.
drop function public.tinh_lai_phieu(uuid, uuid);
create function public.tinh_lai_phieu(p_ky uuid, p_nv uuid, p_lay_lai_ho_so boolean default false) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; bh public.tham_so_bao_hiem; ts public.chinh_sach_thue_tncn; rt public.nhan_vien_rieng_tu; n public.nhan_vien; p public.phieu_luong;
  v_cuoi date; v_tv_tu date; v_tv_den date; v_vung smallint; v_ltt numeric; w_tu date; w_den date;
  v_lv numeric := 0; v_kl numeric := 0; v_cl numeric := 0; v_cho int; v_hl numeric; v_ltc numeric;
  v_nen numeric; v_nen_bhxh numeric; v_nen_bhtn numeric; v_bh_nld numeric := 0; v_bh_dn numeric := 0; v_kpcd numeric := 0; v_dp numeric := 0;
  v_tnld numeric; v_bhtn boolean; v_an numeric; v_an_vuot numeric; v_htn numeric; v_thu numeric;
  v_npt int; v_cach text; v_tnct numeric; v_thue numeric; v_cb text[] := '{}';
  v_chup jsonb; v_khong_lv numeric; v_chuyen_di boolean := false; v_chuyen_den boolean := false; v_cty_cu text; w_den_bh date;
begin
  select * into k from public.ky_luong where id = p_ky;
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;
  select * into bh from public.tham_so_bao_hiem where tu_ngay <= k.thang order by tu_ngay desc limit 1;
  select * into ts from public.chinh_sach_thue_tncn where tu_ngay <= k.thang order by tu_ngay desc limit 1;
  select coalesce(ty_le_tnld, bh.dn_tnld) into v_tnld from public.cong_ty where id = k.cong_ty_id;
  select * into n from public.nhan_vien where id = p_nv;
  select * into rt from public.nhan_vien_rieng_tu where nhan_vien_id = p_nv;
  select * into p from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = p_nv;

  -- 050 LUONG-1: chỉ kỳ ĐÃ TỪNG CHỐT (mở chốt lại) mới giữ ảnh chụp hồ sơ của phiếu đã có (ô còn trống mới đọc hồ sơ hiện tại);
  -- kỳ chưa từng chốt luôn lấy hồ sơ hiện tại. p_lay_lai_ho_so do tinh_ky_luong kiểm quyền (quản trị HST).
  if p.id is not null and not p_lay_lai_ho_so and k.lan_chot_dau_luc is not null then
    -- phiếu từ trước 050 chưa có ảnh chụp: dựng từ các cột đã chụp sẵn (cờ BH / thuế khác thì đọc hồ sơ hiện tại một lần)
    v_chup := coalesce(p.ho_so_chup, jsonb_build_object('luong', nullif(p.luong_thoa_thuan, 0),
      'muc_dong_bhxh', nullif(p.muc_dong_bh, 0), 'cach_tinh_thue', p.cach_tinh_thue));
    rt.luong := coalesce((v_chup ->> 'luong')::numeric, rt.luong);
    rt.muc_dong_bhxh := coalesce((v_chup ->> 'muc_dong_bhxh')::numeric, rt.muc_dong_bhxh);
    rt.cach_tinh_thue := coalesce(v_chup ->> 'cach_tinh_thue', rt.cach_tinh_thue);
    rt.cam_ket_08 := coalesce((v_chup ->> 'cam_ket_08')::boolean, rt.cam_ket_08);
    rt.doan_vien_cong_doan := coalesce((v_chup ->> 'doan_vien_cong_doan')::boolean, rt.doan_vien_cong_doan);
    rt.lao_dong_nuoc_ngoai := coalesce((v_chup ->> 'lao_dong_nuoc_ngoai')::boolean, rt.lao_dong_nuoc_ngoai);
  end if;

  -- thời gian thuộc công ty trong tháng
  select min(tu_ngay), max(coalesce(den_ngay, 'infinity'::date)) into v_tv_tu, v_tv_den
  from public.thanh_vien where nhan_vien_id = p_nv and cong_ty_id = k.cong_ty_id and tu_ngay <= v_cuoi and (den_ngay is null or den_ngay >= k.thang);
  select coalesce(kv.vung_luong, ct.vung_luong) into v_vung
  from public.thanh_vien tv join public.cong_ty ct on ct.id = tv.cong_ty_id left join public.khu_vuc kv on kv.id = tv.khu_vuc_id
  where tv.nhan_vien_id = p_nv and tv.cong_ty_id = k.cong_ty_id and tv.tu_ngay <= v_cuoi order by tv.tu_ngay desc limit 1;
  select muc_thang into v_ltt from public.luong_toi_thieu_vung where vung = v_vung and tu_ngay <= k.thang order by tu_ngay desc limit 1;
  w_tu := greatest(k.thang, n.ngay_vao, v_tv_tu);
  w_den := least(v_cuoi, coalesce(n.ngay_nghi, v_cuoi), v_tv_den);

  if w_den >= w_tu then
    v_lv := public.cong_trong_khoang(k.cong_ty_id, w_tu, w_den, false);
    select coalesce(sum(case when d.nua_ngay is not null then d.so_ngay
                        else public.cong_trong_khoang(k.cong_ty_id, greatest(d.tu_ngay, w_tu), least(d.den_ngay, w_den), true) end)
                    filter (where d.loai in ('khong_luong', 'om_dau', 'thai_san')), 0),
           coalesce(sum(case when d.nua_ngay is not null then d.so_ngay
                        else public.cong_trong_khoang(k.cong_ty_id, greatest(d.tu_ngay, w_tu), least(d.den_ngay, w_den), true) end)
                    filter (where d.loai in ('phep_nam', 'viec_rieng')), 0)
      into v_kl, v_cl
    from public.don_nghi d
    where d.nhan_vien_id = p_nv and d.cong_ty_id = k.cong_ty_id and d.trang_thai = 'da_duyet' and d.tu_ngay <= w_den and d.den_ngay >= w_tu;
  end if;
  select count(*) into v_cho from public.don_nghi
  where nhan_vien_id = p_nv and cong_ty_id = k.cong_ty_id and trang_thai = 'cho_duyet' and tu_ngay <= v_cuoi and den_ngay >= k.thang;

  v_hl := greatest(v_lv - v_kl, 0);
  v_ltc := round(coalesce(rt.luong, 0) * v_hl / k.cong_chuan);

  -- 050 LUONG-2: số ngày làm việc không làm = ngày làm việc ngoài khoảng [vào, nghỉ / hết vị trí] của tháng + nghỉ không hưởng lương
  -- L4: đếm theo NGÀY làm việc (thứ Bảy như ngày thường). L3: người CHUYỂN đi (dòng ở công ty này hết giữa tháng, cùng người có dòng
  -- ở công ty khác cùng HST bắt đầu đúng ngày hôm sau) vẫn đóng cả tháng ở đây → ngày sau khi rời không tính là "không làm việc".
  select exists (select 1 from public.thanh_vien a join public.thanh_vien b on b.nhan_vien_id = a.nhan_vien_id and b.cong_ty_id <> a.cong_ty_id
                   and b.tu_ngay = a.den_ngay + 1
                 join public.cong_ty ca on ca.id = a.cong_ty_id join public.cong_ty cb on cb.id = b.cong_ty_id and cb.he_sinh_thai_id = ca.he_sinh_thai_id
                 where a.nhan_vien_id = p_nv and a.cong_ty_id = k.cong_ty_id and a.den_ngay >= k.thang and a.den_ngay < v_cuoi)
    into v_chuyen_di;
  -- L3: người chuyển ĐẾN (dòng ở công ty này bắt đầu giữa tháng, đúng ngày sau khi dòng ở công ty khác cùng HST hết) → BH đã đóng ở công ty cũ
  select cc.ten into v_cty_cu
  from public.thanh_vien b join public.thanh_vien a on a.nhan_vien_id = b.nhan_vien_id and a.cong_ty_id <> b.cong_ty_id and a.den_ngay = b.tu_ngay - 1
    join public.cong_ty cc on cc.id = a.cong_ty_id join public.cong_ty cb on cb.id = b.cong_ty_id and cb.he_sinh_thai_id = cc.he_sinh_thai_id
  where b.nhan_vien_id = p_nv and b.cong_ty_id = k.cong_ty_id and b.tu_ngay > k.thang and b.tu_ngay <= v_cuoi
    -- quay lại công ty này trong cùng tháng (A→B→A): công ty này đã có đoạn trước trong tháng → đây là nơi đóng BH, không phải nơi "chuyển đến"
    and not exists (select 1 from public.thanh_vien r where r.nhan_vien_id = p_nv and r.cong_ty_id = k.cong_ty_id and r.id <> b.id
                    and r.tu_ngay < b.tu_ngay and (r.den_ngay is null or r.den_ngay >= k.thang))
  order by b.tu_ngay desc limit 1;
  v_chuyen_den := v_cty_cu is not null;
  w_den_bh := case when v_chuyen_di then v_cuoi else w_den end;
  v_khong_lv := public.ngay_lam_viec_trong_khoang(k.cong_ty_id, k.thang, v_cuoi)
              - case when w_den_bh >= w_tu then public.ngay_lam_viec_trong_khoang(k.cong_ty_id, w_tu, w_den_bh) else 0 end
              + v_kl;

  -- Bảo hiểm bắt buộc: không đóng khi không làm việc và không hưởng lương từ 14 ngày làm việc trở lên trong tháng
  -- (quy tắc chú thích ở 012; anh Hùng 20/11: L1 ngày trước vào / sau nghỉ tính vào 14 ngày; L2 BHYT chung ngưỡng với BHXH / BHTN; L3 chuyển công ty → công ty cũ đóng)
  v_nen := coalesce(rt.muc_dong_bhxh, 0);
  v_bhtn := not coalesce(rt.lao_dong_nuoc_ngoai, false);   -- lao động nước ngoài không thuộc diện BHTN
  if v_chuyen_den then
    v_cb := array_append(v_cb, 'Chuyển từ ' || v_cty_cu || ' giữa tháng: bảo hiểm tháng này đóng ở công ty cũ');
  elsif v_khong_lv >= 14 then
    v_cb := array_append(v_cb, 'Không làm việc và không hưởng lương từ 14 ngày làm việc (chưa vào / đã nghỉ / nghỉ không lương): không đóng bảo hiểm tháng này');
  elsif v_hl > 0 then
    v_nen_bhxh := least(v_nen, 20 * bh.luong_co_so);
    v_nen_bhtn := case when v_bhtn then least(v_nen, 20 * coalesce(v_ltt, v_nen)) else 0 end;
    v_bh_nld := round(v_nen_bhxh * (bh.nld_bhxh + bh.nld_bhyt) / 100 + v_nen_bhtn * bh.nld_bhtn / 100);
    v_bh_dn := round(v_nen_bhxh * (bh.dn_bhxh + v_tnld + bh.dn_bhyt) / 100 + v_nen_bhtn * bh.dn_bhtn / 100);
    v_kpcd := round(v_nen_bhxh * bh.dn_kpcd / 100);
    if coalesce(rt.doan_vien_cong_doan, false) then v_dp := least(round(v_nen_bhxh * bh.nld_doan_phi / 100), bh.tran_doan_phi); end if;
  end if;

  -- Thuế: tiền ăn giữa ca vượt trần và lương/thưởng chịu thuế; trừ BH bắt buộc và hưu trí tự nguyện (trong trần)
  v_an := coalesce(p.tien_an_giua_ca, 0);
  v_an_vuot := greatest(v_an - ts.tran_an_giua_ca, 0);
  v_htn := coalesce(p.huu_tri_tu_nguyen, 0);
  if v_an_vuot > 0 then v_cb := array_append(v_cb, 'Tiền ăn giữa ca vượt ' || replace(to_char(ts.tran_an_giua_ca, 'FM999,999,999'), ',', '.') || ' đ: phần vượt tính thuế'); end if;
  if v_htn > ts.tran_huu_tri_tu_nguyen then v_cb := array_append(v_cb, 'Hưu trí tự nguyện chỉ được trừ thuế ' || replace(to_char(ts.tran_huu_tri_tu_nguyen, 'FM999,999,999'), ',', '.') || ' đ'); end if;
  select count(*) into v_npt from public.nguoi_phu_thuoc
  where nhan_vien_id = p_nv and giam_tru_tu <= k.thang and (giam_tru_den is null or giam_tru_den >= k.thang);
  v_cach := coalesce(rt.cach_tinh_thue, 'luy_tien');
  v_tnct := greatest(v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.thuong, 0) + v_an_vuot - v_bh_nld - least(v_htn, ts.tran_huu_tri_tu_nguyen), 0);
  v_thue := case when v_cach = 'khau_tru' and coalesce(rt.cam_ket_08, false) then 0
                 else (public.tinh_thue_tncn(v_tnct, v_npt, v_cach, k.thang) ->> 'thue')::numeric end;

  if rt.luong is null then v_cb := array_append(v_cb, 'Chưa có lương thoả thuận'); end if;
  if rt.muc_dong_bhxh is null and v_hl > 0 then v_cb := array_append(v_cb, 'Chưa có mức đóng BHXH'); end if;
  if v_vung is null then v_cb := array_append(v_cb, 'Chưa gán vùng lương tối thiểu');
  elsif v_nen > 0 and v_nen < v_ltt then v_cb := array_append(v_cb, 'Mức đóng BHXH dưới lương tối thiểu vùng'); end if;
  if v_cho > 0 then v_cb := array_append(v_cb, (v_cho || ' đơn nghỉ trong tháng chưa duyệt')); end if;

  v_thu := v_ltc + coalesce(p.phu_cap_chiu_thue, 0) + coalesce(p.phu_cap_khong_chiu_thue, 0) + coalesce(p.thuong, 0) + v_an;
  insert into public.phieu_luong as x (ky_luong_id, nhan_vien_id, luong_thoa_thuan, muc_dong_bh, cong_lam_viec, nghi_co_luong, nghi_khong_luong,
    cong_huong_luong, luong_theo_cong, bh_nld, bh_dn, kpcd, doan_phi, so_npt, cach_tinh_thue, thu_nhap_chiu_thue, thue_tncn, thuc_linh, chi_phi_dn, canh_bao,
    ho_so_chup)
  values (p_ky, p_nv, coalesce(rt.luong, 0), v_nen, v_lv, v_cl, v_kl, v_hl, v_ltc, v_bh_nld, v_bh_dn, v_kpcd, v_dp, v_npt, v_cach, v_tnct, v_thue,
    v_thu - v_bh_nld - v_dp - v_htn - v_thue - coalesce(p.khau_tru_khac, 0),
    v_thu + v_bh_dn + v_kpcd,
    v_cb,
    jsonb_build_object('luong', rt.luong, 'muc_dong_bhxh', rt.muc_dong_bhxh, 'cach_tinh_thue', v_cach,   -- trống (null) chỉ với lương / mức đóng; cờ và cách tính thuế lưu giá trị hiệu lực
      'cam_ket_08', coalesce(rt.cam_ket_08, false), 'doan_vien_cong_doan', coalesce(rt.doan_vien_cong_doan, false),
      'lao_dong_nuoc_ngoai', coalesce(rt.lao_dong_nuoc_ngoai, false)))
  on conflict (ky_luong_id, nhan_vien_id) do update set
    luong_thoa_thuan = excluded.luong_thoa_thuan, muc_dong_bh = excluded.muc_dong_bh, cong_lam_viec = excluded.cong_lam_viec,
    nghi_co_luong = excluded.nghi_co_luong, nghi_khong_luong = excluded.nghi_khong_luong, cong_huong_luong = excluded.cong_huong_luong,
    luong_theo_cong = excluded.luong_theo_cong, bh_nld = excluded.bh_nld, bh_dn = excluded.bh_dn, kpcd = excluded.kpcd, doan_phi = excluded.doan_phi,
    so_npt = excluded.so_npt, cach_tinh_thue = excluded.cach_tinh_thue, thu_nhap_chiu_thue = excluded.thu_nhap_chiu_thue,
    thue_tncn = excluded.thue_tncn, thuc_linh = excluded.thuc_linh, chi_phi_dn = excluded.chi_phi_dn,
    ho_so_chup = excluded.ho_so_chup,
    canh_bao = excluded.canh_bao || case when excluded.thuc_linh < 0 then array['Thực lĩnh âm — kiểm tra khấu trừ'] else '{}' end;
end $$;

-- Tính cả kỳ (thân hàm 011 + cờ p_lay_lai_ho_so). tinh_luc = now() mỗi lần tính (mốc cho kiểm nguồn đổi ở chot_ky_luong).
drop function public.tinh_ky_luong(uuid, date);
create function public.tinh_ky_luong(p_cong_ty uuid, p_thang date, p_lay_lai_ho_so boolean default false) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date; v_cuoi date; v_cc numeric; v_id uuid; v_nv uuid; k public.ky_luong;
begin
  if not public.co_quyen(p_cong_ty, 'luong.tinh') then raise exception 'Không có quyền tính lương' using errcode = '42501'; end if;
  v_cuoi := (v_thang + interval '1 month - 1 day')::date;
  v_cc := public.cong_trong_khoang(p_cong_ty, v_thang, v_cuoi, false);
  if v_cc <= 0 then raise exception 'Lịch làm việc không có ngày công nào trong tháng'; end if;

  select id into v_id from public.ky_luong where cong_ty_id = p_cong_ty and thang = v_thang;
  if v_id is null then
    insert into public.ky_luong (cong_ty_id, thang, cong_chuan) values (p_cong_ty, v_thang, v_cc) returning id into v_id;
  else
    k := public.kiem_ky_mo(v_id);
    -- 050: kỳ đã từng chốt → lấy lại hồ sơ mới chỉ do quản trị HST, có nhật ký; kỳ chưa từng chốt: cờ không cần (đã luôn lấy hồ sơ mới)
    if p_lay_lai_ho_so and k.lan_chot_dau_luc is not null then
      if not exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
        raise exception 'Kỳ này đã từng chốt: chỉ quản trị hệ sinh thái mới được tính lại theo hồ sơ mới' using errcode = '42501';
      end if;
      insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id, nhan_vien_id)
      select auth.uid(), 'ky_luong', v_id::text, 'TINH_LAI_HO_SO', jsonb_build_object('thang', v_thang), p_cong_ty, c.he_sinh_thai_id, public.toi()
      from public.cong_ty c where c.id = p_cong_ty;
    end if;
    update public.ky_luong set cong_chuan = v_cc, tinh_luc = now() where id = v_id;
  end if;

  delete from public.phieu_luong pl where pl.ky_luong_id = v_id and not exists (
    select 1 from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.nhan_vien_id = pl.nhan_vien_id and tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_cuoi
      and (tv.den_ngay is null or tv.den_ngay >= v_thang) and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= v_thang));
  for v_nv in
    select distinct tv.nhan_vien_id from public.thanh_vien tv join public.nhan_vien n on n.id = tv.nhan_vien_id
    where tv.cong_ty_id = p_cong_ty and tv.tu_ngay <= v_cuoi and (tv.den_ngay is null or tv.den_ngay >= v_thang)
      and n.ngay_vao <= v_cuoi and (n.ngay_nghi is null or n.ngay_nghi >= v_thang)
  loop
    perform public.tinh_lai_phieu(v_id, v_nv, p_lay_lai_ho_so);
  end loop;
  return v_id;
end $$;

-- ═════════════ 6. Chốt kỳ: tách nhiệm (LUONG-4) + kiểm dữ liệu nguồn đổi (LUONG-3) ═════════════
create or replace function public.chot_ky_luong(p_ky uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  k public.ky_luong; v_toi uuid := public.toi(); v_cuoi date; v_tu timestamptz;
begin
  k := public.kiem_ky_mo(p_ky);   -- khoá hàng ky_luong (FOR UPDATE) + kiểm quyền + kỳ chưa chốt
  v_cuoi := (k.thang + interval '1 month - 1 day')::date;

  -- 050 tách nhiệm: quản trị HST của công ty này được miễn
  if not exists (select 1 from public.cong_ty c where c.id = k.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    if exists (select 1 from public.phieu_luong where ky_luong_id = p_ky and nhan_vien_id = v_toi) then
      raise exception 'Không tự chốt kỳ có phiếu lương của chính mình' using errcode = '42501';
    end if;
    -- cửa sổ: từ lúc chốt kỳ liền trước của công ty (không có thì đầu tháng trước kỳ); KHÔNG đặt lại khi mở chốt
    v_tu := coalesce(
      (select coalesce(x.chot_luc, x.lan_chot_dau_luc) from public.ky_luong x
       where x.cong_ty_id = k.cong_ty_id and x.thang = (k.thang - interval '1 month')::date),
      (k.thang - interval '1 month')::timestamptz);
    if exists (select 1 from public.nhat_ky_tien t
               where t.nguoi_nv = v_toi and t.luc >= v_tu
                 and t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky)) then
      raise exception 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ' using errcode = '42501';
    end if;
  end if;

  -- 050 dữ liệu nguồn đổi sau lần tính gần nhất → phải Tính lại (áp cho cả quản trị HST)
  if exists (select 1 from public.don_nghi d
             where d.cong_ty_id = k.cong_ty_id and d.tu_ngay <= v_cuoi and d.den_ngay >= k.thang
               and ((d.trang_thai = 'da_duyet' and d.duyet_luc > k.tinh_luc) or d.huy_luc > k.tinh_luc))
     or exists (select 1 from public.nhat_ky_tien t
                where t.luc > k.tinh_luc and t.bang <> 'phieu_luong'
                  and t.nhan_vien_id in (select nhan_vien_id from public.phieu_luong where ky_luong_id = p_ky))
     or exists (select 1 from public.nhat_ky nk
                where nk.bang = 'thanh_vien' and nk.cong_ty_id = k.cong_ty_id and nk.luc > k.tinh_luc) then
    if k.lan_chot_dau_luc is not null then
      raise exception 'Dữ liệu đã đổi sau lần tính (%) — kỳ này đã từng chốt nên Tính giữ số cũ; quản trị hệ sinh thái tính lại có lấy hồ sơ mới nếu cần',
        to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
    end if;
    raise exception 'Dữ liệu đã đổi sau lần tính (%) — bấm Tính lại trước khi chốt',
      to_char(k.tinh_luc at time zone 'Asia/Ho_Chi_Minh', 'DD/MM/YYYY HH24:MI');
  end if;

  update public.ky_luong set trang_thai = 'da_chot', chot_luc = now(), nguoi_chot = v_toi,
    lan_chot_dau_luc = coalesce(lan_chot_dau_luc, now()) where id = p_ky;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, sau, cong_ty_id, he_sinh_thai_id)
  select auth.uid(), 'ky_luong', p_ky::text, 'CHOT', jsonb_build_object('thang', k.thang), k.cong_ty_id, c.he_sinh_thai_id
  from public.cong_ty c where c.id = k.cong_ty_id;
end $$;

-- duyet_don_nghi / huy_don_nghi: thân hàm 011 + khoá ky_luong FOR SHARE trước khi kiểm thang_da_chot (đánh dấu 050)
create or replace function public.duyet_don_nghi(p_id uuid, p_dong_y boolean, p_ghi_chu text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_nghi;
begin
  select * into d from public.don_nghi where id = p_id for update;
  if not found or not public.co_quyen_tren_nv_tai(d.nhan_vien_id, d.cong_ty_id, 'nghi_phep.duyet') then
    raise exception 'Không có quyền duyệt đơn này' using errcode = '42501';
  end if;
  if d.nhan_vien_id = public.toi() and not exists (
       select 1 from public.cong_ty c where c.id = d.cong_ty_id and c.he_sinh_thai_id in (select public.hst_toi_quan_tri())) then
    raise exception 'Không tự duyệt đơn nghỉ của mình' using errcode = '42501';
  end if;
  if d.trang_thai <> 'cho_duyet' then raise exception 'Đơn đã được xử lý'; end if;
  -- 050: chờ chốt kỳ đang chạy xong (chốt giữ FOR UPDATE), và chốt chờ ta xong (FOR SHARE)
  perform 1 from public.ky_luong where cong_ty_id = d.cong_ty_id
    and thang between date_trunc('month', d.tu_ngay)::date and date_trunc('month', d.den_ngay)::date order by thang for share;
  if p_dong_y and public.thang_da_chot(d.cong_ty_id, d.tu_ngay, d.den_ngay) then raise exception 'Tháng này đã chốt lương'; end if;
  update public.don_nghi set trang_thai = case when p_dong_y then 'da_duyet' else 'tu_choi' end,
    nguoi_duyet = public.toi(), duyet_luc = now(), ghi_chu_duyet = nullif(trim(p_ghi_chu), '')
  where id = p_id;
end $$;

create or replace function public.huy_don_nghi(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare d public.don_nghi; v_toi uuid := public.toi();
begin
  select * into d from public.don_nghi where id = p_id for update;
  if not found or not (
       (d.nhan_vien_id = v_toi and (d.trang_thai = 'cho_duyet' or (d.trang_thai = 'da_duyet' and d.tu_ngay > current_date)))
    or (d.nhan_vien_id <> v_toi and d.trang_thai in ('cho_duyet', 'da_duyet')
        and public.co_quyen_tren_nv_tai(d.nhan_vien_id, d.cong_ty_id, 'nghi_phep.duyet'))) then
    raise exception 'Không huỷ được đơn này' using errcode = '42501';
  end if;
  perform 1 from public.ky_luong where cong_ty_id = d.cong_ty_id   -- 050
    and thang between date_trunc('month', d.tu_ngay)::date and date_trunc('month', d.den_ngay)::date order by thang for share;
  if public.thang_da_chot(d.cong_ty_id, d.tu_ngay, d.den_ngay) then raise exception 'Tháng này đã chốt lương'; end if;
  update public.don_nghi set trang_thai = 'da_huy', huy_luc = now() where id = p_id;
end $$;

-- ═════════════ 7. Quyền thực thi ═════════════
-- nội bộ + trigger: client không gọi trực tiếp
revoke execute on function public.ngay_lam_viec_trong_khoang(uuid, date, date), public.doi_lich_mac_dinh_cu(), public.la_quan_tri_hst_cua_nv(uuid), public.ghi_nhat_ky_tien(), public.chan_tu_sua_nhan_vien(),
  public.tinh_lai_phieu(uuid, uuid, boolean) from public, anon, authenticated;
-- hàm người dùng (create or replace giữ nguyên quyền cũ; tinh_ky_luong vừa tạo lại)
revoke execute on function public.tinh_ky_luong(uuid, date, boolean) from public, anon;
grant execute on function public.tinh_ky_luong(uuid, date, boolean) to authenticated;

insert into public.schema_migrations (ten) values ('050_tach_nhiem_luong');
commit;
