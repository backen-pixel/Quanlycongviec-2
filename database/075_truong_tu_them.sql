-- 075: TRƯỜNG TỰ THÊM CỦA MODULE (docs/10 tầng 1–2, docs/14 #5) — thay "loại lead" / "người giới thiệu" của QLCV1 (crm_lead_types, crm_referrers)
--   1. module_truong: trường của module (tên, kiểu, lựa chọn, bắt buộc, thứ tự). Đọc: thành viên HST (RLS như module_nguon 054);
--      ghi: luu_module_truong (thay cả danh sách), chỉ quản trị HST. Trường đã lưu KHÔNG đổi kiểu (giá trị cũ sẽ lệch kiểu).
--   2. ban_ghi.truong jsonb: { "<id trường>": giá trị }. Giá trị theo kiểu: chu → chuỗi ≤ 1000, so → số, tien → số nguyên ≥ 0,
--      ngay → 'YYYY-MM-DD', chon_mot → một chuỗi trong lua_chon, chon_nhieu → mảng chuỗi trong lua_chon. null / "" / [] = xoá.
--      chuan_truong kiểm kiểu + gộp; tao_ban_ghi (chép 054) nhận p_du_lieu.truong và đòi đủ trường bắt buộc;
--      dat_truong_ban_ghi (quyền sửa thẻ) chỉ cấm XOÁ trường bắt buộc — thẻ tạo trước khi thêm trường bắt buộc vẫn sửa được.
--      Lead tự tạo từ kênh (030/031) chèn thẳng, không qua tao_ban_ghi → không bị chặn vì thiếu trường bắt buộc.
--   3. Mỗi CRM đang có được sẵn hai trường "Loại lead" (chọn một, chưa có lựa chọn — quản trị tự thêm) và "Người giới thiệu" (chữ).
--   Hoàn tác: 075_truong_tu_them_rollback.sql.
begin;

create table public.module_truong (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  ten text not null check (length(trim(ten)) between 1 and 60),
  kieu text not null check (kieu in ('chu', 'so', 'tien', 'ngay', 'chon_mot', 'chon_nhieu')),
  lua_chon jsonb not null default '[]' check (jsonb_typeof(lua_chon) = 'array' and jsonb_array_length(lua_chon) <= 50),
  bat_buoc boolean not null default false,
  thu_tu int not null default 0,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id)
);
create index module_truong_module_idx on public.module_truong (module_id, thu_tu);
alter table public.module_truong enable row level security;
create policy doc on public.module_truong for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
grant select on public.module_truong to authenticated;

alter table public.ban_ghi add column truong jsonb not null default '{}' check (jsonb_typeof(truong) = 'object');

-- Kiểm kiểu từng giá trị trong p_moi rồi gộp vào p_cu. p_tao: đòi đủ trường bắt buộc; không thì chỉ cấm xoá trường bắt buộc.
create function public.chuan_truong(p_module uuid, p_cu jsonb, p_moi jsonb, p_tao boolean) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare f public.module_truong; k text; v jsonb; kq jsonb := coalesce(p_cu, '{}'); v_thieu text;
begin
  if p_moi is null or jsonb_typeof(p_moi) <> 'object' then raise exception 'Dữ liệu trường không hợp lệ'; end if;
  for k, v in select * from jsonb_each(p_moi) loop
    select * into f from public.module_truong where module_id = p_module and id::text = k;
    if not found then raise exception 'Trường không thuộc module này'; end if;
    if jsonb_typeof(v) = 'string' then v := to_jsonb(trim(v #>> '{}')); end if;
    if v in ('null'::jsonb, '""'::jsonb, '[]'::jsonb) then
      if f.bat_buoc then raise exception 'Trường "%" là bắt buộc', f.ten; end if;
      kq := kq - k; continue;
    end if;
    if f.kieu = 'chu' then
      if jsonb_typeof(v) <> 'string' or length(v #>> '{}') > 1000 then raise exception 'Trường "%" phải là chữ, tối đa 1000 ký tự', f.ten; end if;
    elsif f.kieu = 'so' then
      if jsonb_typeof(v) <> 'number' then raise exception 'Trường "%" phải là số', f.ten; end if;
    elsif f.kieu = 'tien' then
      if jsonb_typeof(v) <> 'number' or (v #>> '{}')::numeric < 0 or (v #>> '{}')::numeric <> trunc((v #>> '{}')::numeric)
         or (v #>> '{}')::numeric >= 1e15 then raise exception 'Trường "%" phải là số tiền nguyên, không âm', f.ten; end if;
    elsif f.kieu = 'ngay' then
      if jsonb_typeof(v) <> 'string' or (v #>> '{}') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Trường "%" phải là ngày', f.ten; end if;
      begin perform (v #>> '{}')::date; exception when others then raise exception 'Trường "%" phải là ngày', f.ten; end;
    elsif f.kieu = 'chon_mot' then
      if jsonb_typeof(v) <> 'string' or not f.lua_chon ? (v #>> '{}') then raise exception 'Trường "%": chọn một giá trị trong danh sách', f.ten; end if;
    else  -- chon_nhieu
      if jsonb_typeof(v) <> 'array' or exists (select 1 from jsonb_array_elements(v) x where jsonb_typeof(x) <> 'string' or not f.lua_chon ? (x #>> '{}')) then
        raise exception 'Trường "%": chỉ chọn giá trị trong danh sách', f.ten;
      end if;
      select jsonb_agg(distinct x) into v from jsonb_array_elements(v) x;
    end if;
    kq := kq || jsonb_build_object(k, v);
  end loop;
  if p_tao then
    select string_agg(ten, ', ' order by thu_tu) into v_thieu from public.module_truong where module_id = p_module and bat_buoc and not kq ? id::text;
    if v_thieu is not null then raise exception 'Chưa điền trường bắt buộc: %', v_thieu; end if;
  end if;
  return kq;
end $$;
revoke execute on function public.chuan_truong(uuid, jsonb, jsonb, boolean) from public, anon, authenticated;

-- Thay cả danh sách theo thứ tự mảng: dòng có id thì sửa (giữ kiểu), không id thì thêm, id không còn trong mảng thì xoá.
-- shortcut: xoá trường không dọn giá trị trong ban_ghi.truong (khoá mồ côi, giao diện bỏ qua) — dọn khi cần đếm dung lượng.
create function public.luu_module_truong(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid; v_n jsonb; v_i int := 0; v_kieu text; v_lc jsonb;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách trường không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 50 then raise exception 'Tối đa 50 trường'; end if;
  if exists (select 1 from jsonb_array_elements(p_ds) n where n ? 'id'
             and not exists (select 1 from public.module_truong t where t.id::text = n ->> 'id' and t.module_id = p_module)) then
    raise exception 'Trường không thuộc module này';
  end if;
  delete from public.module_truong where module_id = p_module
    and id::text not in (select n ->> 'id' from jsonb_array_elements(p_ds) n where n ? 'id');
  for v_n in select * from jsonb_array_elements(p_ds) loop
    v_i := v_i + 1;
    v_kieu := coalesce((select kieu from public.module_truong where id::text = v_n ->> 'id'), v_n ->> 'kieu');
    v_lc := case when v_kieu in ('chon_mot', 'chon_nhieu') then coalesce(v_n -> 'lua_chon', '[]') else '[]' end;
    if jsonb_typeof(v_lc) <> 'array' or exists (select 1 from jsonb_array_elements(v_lc) x where jsonb_typeof(x) <> 'string' or length(trim(x #>> '{}')) not between 1 and 100)
       or (select count(distinct x) from jsonb_array_elements(v_lc) x) <> jsonb_array_length(v_lc) then
      raise exception 'Lựa chọn của trường "%" không hợp lệ (chữ 1–100 ký tự, không trùng)', v_n ->> 'ten';
    end if;
    if v_n ? 'id' then
      update public.module_truong set ten = trim(v_n ->> 'ten'), lua_chon = v_lc, bat_buoc = coalesce((v_n ->> 'bat_buoc')::boolean, false), thu_tu = v_i
      where id = (v_n ->> 'id')::uuid;
    else
      insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, lua_chon, bat_buoc, thu_tu)
      values (p_module, v_hst, trim(v_n ->> 'ten'), v_kieu, v_lc, coalesce((v_n ->> 'bat_buoc')::boolean, false), v_i);
    end if;
  end loop;
end $$;

create function public.dat_truong_ban_ghi(p_id uuid, p_truong jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.ban_ghi;
begin
  select * into b from public.ban_ghi where id = p_id for update;
  if not found or not public.co_quyen_ban_ghi(p_id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  update public.ban_ghi set truong = public.chuan_truong(b.module_id, b.truong, p_truong, false), cap_nhat_luc = now() where id = p_id;
end $$;
revoke execute on function public.luu_module_truong(uuid, jsonb), public.dat_truong_ban_ghi(uuid, jsonb) from public, anon;
grant execute on function public.luu_module_truong(uuid, jsonb), public.dat_truong_ban_ghi(uuid, jsonb) to authenticated;

-- như 054, thêm: p_du_lieu.truong qua chuan_truong (đòi đủ trường bắt buộc) rồi lưu vào cột truong
create or replace function public.tao_ban_ghi(p_cong_ty uuid, p_module uuid, p_du_lieu jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  m public.module; c public.cong_ty; r public.ban_ghi; v_buoc public.module_buoc; v_gia numeric; v_id uuid; v_truong jsonb;
begin
  select * into c from public.cong_ty where id = p_cong_ty;
  select * into m from public.module where id = p_module and he_sinh_thai_id = c.he_sinh_thai_id and dang_hoat_dong;
  if not found or not exists (select 1 from public.quyen where module = m.ma) then raise exception 'Không có module này'; end if;
  r := jsonb_populate_record(null::public.ban_ghi, p_du_lieu - 'truong');
  if (p_du_lieu ->> 'buoc_id') is not null then
    select * into v_buoc from public.module_buoc where id = r.buoc_id and module_id = m.id and dang_hoat_dong and loai in ('bat_dau', 'thuong');
  else
    select * into v_buoc from public.module_buoc where module_id = m.id and dang_hoat_dong and loai = 'bat_dau' order by thu_tu limit 1;
  end if;
  if v_buoc.id is null then raise exception 'Giai đoạn không hợp lệ (không tạo thẳng vào giai đoạn kết thúc)'; end if;
  if r.han_chot is null and v_buoc.han_ngay is not null then
    r.han_chot := (now() at time zone 'Asia/Ho_Chi_Minh')::date + v_buoc.han_ngay;
  end if;

  r.phu_trach_id := case when p_du_lieu ? 'phu_trach_id' then r.phu_trach_id else public.toi() end;
  select p.p_phu_trach, p.p_phong_ban, p.p_khu_vuc into r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id
  from public.kiem_vi_tri_ban_ghi(p_cong_ty, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, true) p;
  if not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.tao', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền tạo bản ghi ở vị trí này' using errcode = '42501';
  end if;
  v_gia := (p_du_lieu ->> 'gia_tri')::numeric;
  if v_gia is not null and not public.pham_vi_ban_ghi(p_cong_ty, m.ma || '.xem_nhay_cam', null, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id) then
    raise exception 'Không có quyền nhập giá trị tiền' using errcode = '42501';
  end if;
  v_truong := public.chuan_truong(m.id, '{}', coalesce(p_du_lieu -> 'truong', '{}'), true);

  perform pg_advisory_xact_lock(hashtext(p_cong_ty::text || p_module::text));
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, mo_ta, phu_trach_id, phong_ban_id, khu_vuc_id,
                              han_chot, uu_tien, nguoi_tao, truong)
  values (c.he_sinh_thai_id, p_cong_ty, m.id, v_buoc.id,
          coalesce((select max(so) from public.ban_ghi where cong_ty_id = p_cong_ty and module_id = m.id), 0) + 1,
          r.tieu_de, r.mo_ta, r.phu_trach_id, r.phong_ban_id, r.khu_vuc_id, r.han_chot, coalesce(r.uu_tien, 'thuong'), public.toi(), v_truong)
  returning id into v_id;
  -- người tạo khác người phụ trách vẫn theo dõi được (phạm vi "tham_gia")
  if public.toi() is distinct from r.phu_trach_id and public.toi() is not null then
    insert into public.ban_ghi_nguoi values (v_id, public.toi(), 'theo_doi');
  end if;
  if v_gia is not null then insert into public.ban_ghi_nhay_cam values (v_id, v_gia); end if;
  return v_id;
end $$;

-- Hai trường sẵn cho CRM đang có (thay loại lead / người giới thiệu của QLCV1)
insert into public.module_truong (module_id, he_sinh_thai_id, ten, kieu, thu_tu)
select m.id, m.he_sinh_thai_id, t.ten, t.kieu, t.thu_tu
from public.module m cross join (values ('Loại lead', 'chon_mot', 1), ('Người giới thiệu', 'chu', 2)) t(ten, kieu, thu_tu)
where m.ma = 'crm' and not exists (select 1 from public.module_truong x where x.module_id = m.id);

insert into public.schema_migrations (ten) values ('075_truong_tu_them');
commit;
