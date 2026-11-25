-- 100: KPI CRM gọn theo module chung (thay kpi_definitions / kpi_targets / kpi_periods / crm_kpi_ledger / crm_kpi_scoring_rules của QLCV1).
--   · kpi_quy_tac  : điểm cho một sự kiện của thẻ trong module — thẻ mới, vào một giai đoạn (module_buoc), chuyển Deal,
--                    chuyển Khách, chốt (vào cột 'thang'), thua (vào cột 'huy'). Một quy tắc / (module, sự kiện, giai đoạn).
--   · kpi_muc_tieu : mục tiêu điểm / số chốt theo THÁNG cho một người HOẶC một khu vực (nhóm) của công ty.
--   · kpi_so_diem  : sổ điểm. Ghi từ nhat_ky (mỗi lần thẻ đổi được ghi đủ dòng trước / sau — 006), nên:
--       – trigger trên nhat_ky ghi ngay khi thẻ đổi giai đoạn;
--       – tinh_lai_kpi() xoá sổ của một tháng rồi đọc lại nhật ký tháng đó theo quy tắc hiện hành (đổi điểm xong bấm Tính lại).
--     Điểm tính cho người phụ trách và khu vực của thẻ TẠI LÚC sự kiện (lấy từ dòng nhật ký).
--   · Đọc qua hàm: kpi_xep_hang (bảng xếp hạng người + khu vực), kpi_scorecard (một người một tháng).
--   Bỏ so với QLCV1: giờ làm / ngày lễ / nghỉ phép riêng KPI, KPI B, executive, điểm theo hạn SLA, cộng trừ tay.
--   Tháng theo giờ Việt Nam. Hoàn tác: 100_kpi_crm_rollback.sql.
begin;

-- ═════════════ 1. Bảng ═════════════
create table public.kpi_quy_tac (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null,
  he_sinh_thai_id uuid not null,
  su_kien text not null check (su_kien in ('the_moi', 'vao_buoc', 'chuyen_deal', 'chuyen_khach', 'chot', 'thua')),
  buoc_id uuid references public.module_buoc(id) on delete cascade,
  diem numeric(8, 2) not null check (diem between -1000 and 1000),
  dang_dung boolean not null default true,
  foreign key (module_id, he_sinh_thai_id) references public.module(id, he_sinh_thai_id) on delete cascade,
  check ((su_kien = 'vao_buoc') = (buoc_id is not null)),
  unique nulls not distinct (module_id, su_kien, buoc_id)
);
alter table public.kpi_quy_tac enable row level security;
create policy doc on public.kpi_quy_tac for select to authenticated
  using (he_sinh_thai_id in (select c.he_sinh_thai_id from public.cong_ty c where c.id in (select public.cong_ty_cua_toi())));
grant select on public.kpi_quy_tac to authenticated;

create table public.kpi_muc_tieu (
  id uuid primary key default gen_random_uuid(),
  cong_ty_id uuid not null references public.cong_ty(id) on delete cascade,
  module_id uuid not null references public.module(id) on delete cascade,
  thang date not null check (extract(day from thang) = 1),
  nhan_vien_id uuid references public.nhan_vien(id) on delete cascade,
  khu_vuc_id uuid,
  diem numeric(10, 2) check (diem >= 0),
  so_chot int check (so_chot >= 0),
  foreign key (khu_vuc_id, cong_ty_id) references public.khu_vuc(id, cong_ty_id) on delete cascade,
  check ((nhan_vien_id is null) <> (khu_vuc_id is null)),
  unique nulls not distinct (cong_ty_id, module_id, thang, nhan_vien_id, khu_vuc_id)
);
alter table public.kpi_muc_tieu enable row level security;   -- không cấp bảng: đọc / ghi qua hàm

create table public.kpi_so_diem (
  id bigint generated always as identity primary key,
  nhat_ky_id bigint not null,
  su_kien text not null,
  cong_ty_id uuid not null,
  module_id uuid not null,
  ban_ghi_id uuid not null,
  buoc_id uuid,
  nhan_vien_id uuid not null,
  khu_vuc_id uuid,
  diem numeric(8, 2) not null,
  luc timestamptz not null,
  unique (nhat_ky_id, su_kien)
);
create index kpi_so_diem_ky_idx on public.kpi_so_diem (cong_ty_id, module_id, luc);
alter table public.kpi_so_diem enable row level security;    -- không cấp bảng: đọc qua hàm

-- ═════════════ 2. Ghi sổ từ một dòng nhật ký ═════════════
-- Một dòng nhật ký 'ban_ghi' (INSERT hoặc UPDATE) → 0..n dòng sổ theo quy tắc đang dùng của module. Thẻ chưa giao → không ghi.
create function public.kpi_ghi_tu_nhat_ky(k public.nhat_ky) returns void
language sql security definer set search_path = '' as $$
  insert into public.kpi_so_diem (nhat_ky_id, su_kien, cong_ty_id, module_id, ban_ghi_id, buoc_id, nhan_vien_id, khu_vuc_id, diem, luc)
  select k.id, q.su_kien, (k.sau ->> 'cong_ty_id')::uuid, q.module_id, (k.sau ->> 'id')::uuid, q.buoc_id,
         (k.sau ->> 'phu_trach_id')::uuid, (k.sau ->> 'khu_vuc_id')::uuid, q.diem, k.luc
  from public.kpi_quy_tac q
  left join public.module_buoc moi on moi.id = (k.sau ->> 'buoc_id')::uuid
  left join public.module_buoc cu on cu.id = (k.truoc ->> 'buoc_id')::uuid
  where q.module_id = (k.sau ->> 'module_id')::uuid and q.dang_dung
    and k.sau ->> 'phu_trach_id' is not null
    and case q.su_kien
      when 'the_moi' then k.hanh_dong = 'INSERT'
      when 'vao_buoc' then q.buoc_id = moi.id and (k.truoc is null or k.truoc ->> 'buoc_id' is distinct from k.sau ->> 'buoc_id')
      when 'chuyen_deal' then k.sau ->> 'chuyen_deal_luc' is not null and k.truoc ->> 'chuyen_deal_luc' is null
      when 'chuyen_khach' then k.sau ->> 'chuyen_khach_luc' is not null and k.truoc ->> 'chuyen_khach_luc' is null
      when 'chot' then moi.loai = 'thang' and cu.loai is distinct from 'thang'   -- đi giữa hai cột 'thang' (Chốt → Khách mới) không chốt lần hai
      when 'thua' then moi.loai = 'huy' and cu.loai is distinct from 'huy'
    end
  on conflict do nothing;
$$;
revoke execute on function public.kpi_ghi_tu_nhat_ky(public.nhat_ky) from public, anon, authenticated;

create function public.kpi_nhat_ky_moi() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.kpi_ghi_tu_nhat_ky(new);
  return null;
end $$;
create trigger kpi_so_diem after insert on public.nhat_ky
  for each row when (new.bang = 'ban_ghi' and new.hanh_dong in ('INSERT', 'UPDATE')) execute function public.kpi_nhat_ky_moi();

-- ═════════════ 3. Quyền + kỳ ═════════════
-- Quản lý KPI một công ty = quản trị HST hoặc vai trò Quản lý công ty ('quan_tri') đang hiệu lực ở công ty đó.
create function public.kpi_quan_ly(p_cong_ty uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.cong_ty c where c.id = p_cong_ty and c.he_sinh_thai_id in (select public.hst_toi_quan_tri()))
      or exists (select 1 from public.thanh_vien tv where tv.nhan_vien_id = public.toi() and tv.cong_ty_id = p_cong_ty
                   and tv.vai_tro = 'quan_tri' and tv.tu_ngay <= current_date and (tv.den_ngay is null or tv.den_ngay >= current_date));
$$;

-- Mã module (đã kiểm module thuộc HST của công ty và người gọi có quyền xem module ở công ty đó).
create function public.kpi_ma_module(p_cong_ty uuid, p_module uuid) returns text
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text;
begin
  select ma into v_ma from public.module where id = p_module
    and he_sinh_thai_id = (select he_sinh_thai_id from public.cong_ty where id = p_cong_ty);
  if v_ma is null or not public.co_quyen(p_cong_ty, v_ma || '.xem') then raise exception 'Không có quyền xem module này' using errcode = '42501'; end if;
  return v_ma;
end $$;

-- ═════════════ 4. Ghi: quy tắc, mục tiêu, tính lại ═════════════
-- Thay cả bộ quy tắc của module. p_ds: [{su_kien, buoc_id?, diem, dang_dung?}]
create function public.luu_kpi_quy_tac(p_module uuid, p_ds jsonb) returns void
language plpgsql security definer set search_path = '' as $$
declare v_hst uuid;
begin
  select he_sinh_thai_id into v_hst from public.module where id = p_module;
  if v_hst is null then raise exception 'Không có module này'; end if;
  perform public.kiem_quan_tri_hst(v_hst);
  if p_ds is null or jsonb_typeof(p_ds) <> 'array' then raise exception 'Danh sách quy tắc không hợp lệ'; end if;
  if jsonb_array_length(p_ds) > 60 then raise exception 'Tối đa 60 quy tắc'; end if;
  if exists (select 1 from jsonb_array_elements(p_ds) x where x ->> 'buoc_id' is not null
               and not exists (select 1 from public.module_buoc b where b.id::text = x ->> 'buoc_id' and b.module_id = p_module)) then
    raise exception 'Giai đoạn không thuộc module này';
  end if;
  delete from public.kpi_quy_tac where module_id = p_module;
  insert into public.kpi_quy_tac (module_id, he_sinh_thai_id, su_kien, buoc_id, diem, dang_dung)
  select p_module, v_hst, x ->> 'su_kien', nullif(x ->> 'buoc_id', '')::uuid, (x ->> 'diem')::numeric, coalesce((x ->> 'dang_dung')::boolean, true)
  from jsonb_array_elements(p_ds) x;
exception when unique_violation then raise exception 'Mỗi sự kiện / giai đoạn chỉ một quy tắc';
end $$;

-- Đặt mục tiêu tháng cho một người HOẶC một khu vực. Cả hai giá trị null → xoá mục tiêu.
create function public.luu_kpi_muc_tieu(p_cong_ty uuid, p_module uuid, p_thang date, p_nhan_vien uuid, p_khu_vuc uuid,
                                        p_diem numeric, p_so_chot int) returns void
language plpgsql security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date;
begin
  perform public.kpi_ma_module(p_cong_ty, p_module);
  if not public.kpi_quan_ly(p_cong_ty) then raise exception 'Chỉ quản lý công ty mới đặt được mục tiêu' using errcode = '42501'; end if;
  if (p_nhan_vien is null) = (p_khu_vuc is null) then raise exception 'Chọn một người hoặc một khu vực'; end if;
  if p_nhan_vien is not null and not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nhan_vien and cong_ty_id = p_cong_ty) then
    raise exception 'Người này không thuộc công ty';
  end if;
  delete from public.kpi_muc_tieu where cong_ty_id = p_cong_ty and module_id = p_module and thang = v_thang
    and nhan_vien_id is not distinct from p_nhan_vien and khu_vuc_id is not distinct from p_khu_vuc;
  if p_diem is not null or p_so_chot is not null then
    insert into public.kpi_muc_tieu (cong_ty_id, module_id, thang, nhan_vien_id, khu_vuc_id, diem, so_chot)
    values (p_cong_ty, p_module, v_thang, p_nhan_vien, p_khu_vuc, p_diem, p_so_chot);
  end if;
end $$;

-- Xoá sổ của tháng rồi đọc lại nhật ký tháng đó theo quy tắc hiện hành. Trả số dòng sổ mới.
create function public.tinh_lai_kpi(p_cong_ty uuid, p_module uuid, p_thang date) returns int
language plpgsql security definer set search_path = '' as $$
declare v_tu timestamptz := date_trunc('month', p_thang)::timestamp at time zone 'Asia/Ho_Chi_Minh';
        v_den timestamptz := (date_trunc('month', p_thang) + interval '1 month')::timestamp at time zone 'Asia/Ho_Chi_Minh';
        k public.nhat_ky; v_n int;
begin
  perform public.kpi_ma_module(p_cong_ty, p_module);
  if not public.kpi_quan_ly(p_cong_ty) then raise exception 'Chỉ quản lý công ty mới tính lại được KPI' using errcode = '42501'; end if;
  delete from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den;
  for k in select * from public.nhat_ky where cong_ty_id = p_cong_ty and bang = 'ban_ghi' and hanh_dong in ('INSERT', 'UPDATE')
             and luc >= v_tu and luc < v_den and sau ->> 'module_id' = p_module::text order by id loop
    perform public.kpi_ghi_tu_nhat_ky(k);
  end loop;
  select count(*) into v_n from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den;
  return v_n;
end $$;

-- ═════════════ 5. Đọc: xếp hạng, scorecard ═════════════
-- Xếp hạng tháng: người (có điểm hoặc có mục tiêu) và khu vực. p_khu_vuc lọc theo khu vực của thẻ lúc ghi điểm.
create function public.kpi_xep_hang(p_cong_ty uuid, p_module uuid, p_thang date, p_khu_vuc uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date;
        v_tu timestamptz := v_thang::timestamp at time zone 'Asia/Ho_Chi_Minh';
        v_den timestamptz := (v_thang + interval '1 month')::timestamp at time zone 'Asia/Ho_Chi_Minh';
begin
  perform public.kpi_ma_module(p_cong_ty, p_module);
  return (
    with sd as (
      select * from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den
        and (p_khu_vuc is null or khu_vuc_id = p_khu_vuc)),
    mt as (select * from public.kpi_muc_tieu where cong_ty_id = p_cong_ty and module_id = p_module and thang = v_thang),
    nguoi as (
      select n.id, nv.ho_ten ten, coalesce(s.diem, 0) diem, coalesce(s.so_moi, 0) so_moi, coalesce(s.so_deal, 0) so_deal,
             coalesce(s.so_chot, 0) so_chot, coalesce(s.so_thua, 0) so_thua, m.diem muc_tieu_diem, m.so_chot muc_tieu_chot,
             round(100 * coalesce(s.diem, 0) / nullif(m.diem, 0)) ti_le
      from (select nhan_vien_id id from sd union select nhan_vien_id from mt where nhan_vien_id is not null and p_khu_vuc is null) n
      join public.nhan_vien nv on nv.id = n.id
      left join (select nhan_vien_id, sum(diem) diem, count(*) filter (where su_kien = 'the_moi') so_moi,
                        count(*) filter (where su_kien = 'chuyen_deal') so_deal, count(*) filter (where su_kien = 'chot') so_chot,
                        count(*) filter (where su_kien = 'thua') so_thua
                 from sd group by 1) s on s.nhan_vien_id = n.id
      left join mt m on m.nhan_vien_id = n.id),
    kv as (
      select k.id, coalesce(kv.ten, 'Chưa gán khu vực') ten, coalesce(s.diem, 0) diem, coalesce(s.so_chot, 0) so_chot,
             m.diem muc_tieu_diem, m.so_chot muc_tieu_chot, round(100 * coalesce(s.diem, 0) / nullif(m.diem, 0)) ti_le
      from (select khu_vuc_id id from sd union select khu_vuc_id from mt where khu_vuc_id is not null
              and (p_khu_vuc is null or khu_vuc_id = p_khu_vuc)) k
      left join public.khu_vuc kv on kv.id = k.id
      left join (select khu_vuc_id, sum(diem) diem, count(*) filter (where su_kien = 'chot') so_chot from sd group by 1) s
        on s.khu_vuc_id is not distinct from k.id
      left join mt m on m.khu_vuc_id = k.id)
    select jsonb_build_object(
      'thang', v_thang,
      'quan_ly', public.kpi_quan_ly(p_cong_ty),
      'tong_diem', (select coalesce(sum(diem), 0) from sd),
      'nguoi', (select coalesce(jsonb_agg(to_jsonb(x) order by x.diem desc, x.ten), '[]') from nguoi x),
      'khu_vuc', (select coalesce(jsonb_agg(to_jsonb(x) order by x.diem desc, x.ten), '[]') from kv x)));
end $$;

-- Scorecard một người một tháng. Xem của mình luôn được; xem người khác cần quyền xem module ở công ty.
-- Tên thẻ chỉ hiện khi người xem thấy thẻ đó (pham_vi_ban_ghi … '.xem').
create function public.kpi_scorecard(p_cong_ty uuid, p_module uuid, p_thang date, p_nhan_vien uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ma text;
        v_thang date := date_trunc('month', p_thang)::date;
        v_tu timestamptz := v_thang::timestamp at time zone 'Asia/Ho_Chi_Minh';
        v_den timestamptz := (v_thang + interval '1 month')::timestamp at time zone 'Asia/Ho_Chi_Minh';
begin
  v_ma := public.kpi_ma_module(p_cong_ty, p_module);
  if not exists (select 1 from public.thanh_vien where nhan_vien_id = p_nhan_vien and cong_ty_id = p_cong_ty)
     and not exists (select 1 from public.kpi_so_diem where nhan_vien_id = p_nhan_vien and cong_ty_id = p_cong_ty) then
    raise exception 'Người này không thuộc công ty';
  end if;
  return (
    with sd as (
      select s.*, b.ten buoc from public.kpi_so_diem s left join public.module_buoc b on b.id = s.buoc_id
      where s.cong_ty_id = p_cong_ty and s.module_id = p_module and s.nhan_vien_id = p_nhan_vien and s.luc >= v_tu and s.luc < v_den),
    mt as (select * from public.kpi_muc_tieu where cong_ty_id = p_cong_ty and module_id = p_module and thang = v_thang and nhan_vien_id = p_nhan_vien)
    select jsonb_build_object(
      'thang', v_thang,
      'nguoi', (select jsonb_build_object('id', id, 'ten', ho_ten) from public.nhan_vien where id = p_nhan_vien),
      'diem', (select coalesce(sum(diem), 0) from sd),
      'so_chot', (select count(*) from sd where su_kien = 'chot'),
      'muc_tieu_diem', (select diem from mt), 'muc_tieu_chot', (select so_chot from mt),
      'theo_su_kien', (select coalesce(jsonb_agg(x order by x.diem desc), '[]') from (
                         select su_kien, buoc, count(*) so_lan, sum(diem) diem from sd group by 1, 2) x),
      'theo_ngay', (select jsonb_agg(jsonb_build_object('ngay', g::date, 'diem',
                       (select coalesce(sum(diem), 0) from sd where (sd.luc at time zone 'Asia/Ho_Chi_Minh')::date = g::date)) order by g)
                    from generate_series(v_thang, v_thang + interval '1 month' - interval '1 day', interval '1 day') g),
      'dong', (select coalesce(jsonb_agg(x order by x.luc desc), '[]') from (
                 select sd.luc, sd.su_kien, sd.buoc, sd.diem, sd.ban_ghi_id,
                        case when ok then b.so end so, case when ok then b.tieu_de end tieu_de
                 from sd left join public.ban_ghi b on b.id = sd.ban_ghi_id
                 cross join lateral (select b.id is not null and public.pham_vi_ban_ghi(b.cong_ty_id, v_ma || '.xem', b.id, b.phu_trach_id,
                                            b.phong_ban_id, b.khu_vuc_id) ok) p
                 order by sd.luc desc limit 200) x)));
end $$;

revoke execute on function public.kpi_quan_ly(uuid), public.kpi_ma_module(uuid, uuid),
  public.luu_kpi_quy_tac(uuid, jsonb), public.luu_kpi_muc_tieu(uuid, uuid, date, uuid, uuid, numeric, int),
  public.tinh_lai_kpi(uuid, uuid, date), public.kpi_xep_hang(uuid, uuid, date, uuid), public.kpi_scorecard(uuid, uuid, date, uuid)
  from public, anon;
grant execute on function public.kpi_quan_ly(uuid), public.kpi_ma_module(uuid, uuid),
  public.luu_kpi_quy_tac(uuid, jsonb), public.luu_kpi_muc_tieu(uuid, uuid, date, uuid, uuid, numeric, int),
  public.tinh_lai_kpi(uuid, uuid, date), public.kpi_xep_hang(uuid, uuid, date, uuid), public.kpi_scorecard(uuid, uuid, date, uuid)
  to authenticated;

-- ═════════════ 6. Bộ quy tắc mặc định cho CRM đang có + ghi sổ từ nhật ký cũ ═════════════
-- Mặc định như QLCV1 (thắng +10, thua −1) cộng thẻ mới +1, chuyển Deal +3.
insert into public.kpi_quy_tac (module_id, he_sinh_thai_id, su_kien, diem)
select m.id, m.he_sinh_thai_id, q.su_kien, q.diem
from public.module m cross join (values ('the_moi', 1), ('chuyen_deal', 3), ('chot', 10), ('thua', -1)) q(su_kien, diem)
where m.ma = 'crm' on conflict do nothing;
select public.kpi_ghi_tu_nhat_ky(k) from public.nhat_ky k
where k.bang = 'ban_ghi' and k.hanh_dong in ('INSERT', 'UPDATE')
  and (k.sau ->> 'module_id')::uuid in (select id from public.module where ma = 'crm');

insert into public.schema_migrations (ten) values ('100_kpi_crm');
commit;
