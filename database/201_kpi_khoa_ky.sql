-- 201: khoá kỳ KPI theo công ty + module + tháng (giờ Việt Nam).
--   · kpi_khoa_ky: một dòng = tháng đã khoá. Không cấp bảng; đọc / ghi qua hàm.
--   · kpi_khoa_thang(công ty, module, tháng, khoá?): khoá / mở khoá — quản lý KPI công ty (kpi_quan_ly, như Tính lại / mục tiêu).
--   · kpi_trang_thai_khoa(công ty, module, tháng): ai xem được module ở công ty thì đọc được tháng đã khoá chưa, ai khoá, lúc nào.
--   · tinh_lai_kpi: tháng đã khoá thì báo lỗi, không xoá / ghi lại sổ (thân dựng lại từ bản đang chạy trên DB dev).
--   · Trigger BEFORE INSERT trên kpi_so_diem: dòng điểm rơi vào tháng đã khoá thì bỏ qua (return null) — không báo lỗi, vì ghi sổ chạy
--     trong trigger của nhat_ky khi thẻ đổi; báo lỗi sẽ chặn luôn việc sửa thẻ. kpi_ghi_tu_nhat_ky giữ nguyên.
-- Hoàn tác: 201_kpi_khoa_ky_rollback.sql.
begin;

create table public.kpi_khoa_ky (
  cong_ty_id uuid not null references public.cong_ty(id) on delete cascade,
  module_id uuid not null references public.module(id) on delete cascade,
  thang date not null check (extract(day from thang) = 1),
  khoa_boi uuid references public.nhan_vien(id) on delete set null,
  khoa_luc timestamptz not null default now(),
  primary key (cong_ty_id, module_id, thang)
);
alter table public.kpi_khoa_ky enable row level security;   -- không cấp bảng: đọc / ghi qua hàm

create function public.kpi_khoa_thang(p_cong_ty uuid, p_module uuid, p_thang date, p_khoa boolean) returns boolean
language plpgsql security definer set search_path = '' as $$
declare v_thang date := date_trunc('month', p_thang)::date;
begin
  perform public.kpi_ma_module(p_cong_ty, p_module);
  if not public.kpi_quan_ly(p_cong_ty) then raise exception 'Chỉ quản lý công ty mới khoá / mở khoá được kỳ KPI' using errcode = '42501'; end if;
  if p_khoa is null or p_thang is null then raise exception 'Thiếu tháng hoặc trạng thái khoá'; end if;
  if p_khoa then
    insert into public.kpi_khoa_ky (cong_ty_id, module_id, thang, khoa_boi) values (p_cong_ty, p_module, v_thang, public.toi()) on conflict do nothing;
  else
    delete from public.kpi_khoa_ky where cong_ty_id = p_cong_ty and module_id = p_module and thang = v_thang;
  end if;
  return p_khoa;
end $$;

create function public.kpi_trang_thai_khoa(p_cong_ty uuid, p_module uuid, p_thang date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.kpi_ma_module(p_cong_ty, p_module);
  return coalesce((select jsonb_build_object('khoa', true, 'khoa_luc', k.khoa_luc, 'khoa_boi', nv.ho_ten)
                   from public.kpi_khoa_ky k left join public.nhan_vien nv on nv.id = k.khoa_boi
                   where k.cong_ty_id = p_cong_ty and k.module_id = p_module and k.thang = date_trunc('month', p_thang)::date),
                  '{"khoa": false}');
end $$;

create function public.kpi_so_diem_chan_khoa() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.kpi_khoa_ky k where k.cong_ty_id = new.cong_ty_id and k.module_id = new.module_id
               and k.thang = date_trunc('month', new.luc at time zone 'Asia/Ho_Chi_Minh')::date) then
    return null;
  end if;
  return new;
end $$;
revoke execute on function public.kpi_so_diem_chan_khoa() from public, anon, authenticated;
create trigger kpi_so_diem_chan_khoa before insert on public.kpi_so_diem for each row execute function public.kpi_so_diem_chan_khoa();

CREATE OR REPLACE FUNCTION public.tinh_lai_kpi(p_cong_ty uuid, p_module uuid, p_thang date)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_tu timestamptz := date_trunc('month', p_thang)::timestamp at time zone 'Asia/Ho_Chi_Minh';
        v_den timestamptz := (date_trunc('month', p_thang) + interval '1 month')::timestamp at time zone 'Asia/Ho_Chi_Minh';
        k public.nhat_ky; v_n int;
begin
  perform public.kpi_ma_module(p_cong_ty, p_module);
  if not public.kpi_quan_ly(p_cong_ty) then raise exception 'Chỉ quản lý công ty mới tính lại được KPI' using errcode = '42501'; end if;
  -- 201: tháng đã khoá giữ nguyên sổ điểm
  if exists (select 1 from public.kpi_khoa_ky where cong_ty_id = p_cong_ty and module_id = p_module and thang = date_trunc('month', p_thang)::date) then
    raise exception 'Tháng này đã khoá KPI — mở khoá trước khi tính lại'; end if;
  delete from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den;
  for k in select * from public.nhat_ky where cong_ty_id = p_cong_ty and bang = 'ban_ghi' and hanh_dong in ('INSERT', 'UPDATE')
             and luc >= v_tu and luc < v_den and sau ->> 'module_id' = p_module::text order by id loop
    perform public.kpi_ghi_tu_nhat_ky(k);
  end loop;
  select count(*) into v_n from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den;
  return v_n;
end $function$;

revoke execute on function public.kpi_khoa_thang(uuid, uuid, date, boolean), public.kpi_trang_thai_khoa(uuid, uuid, date) from public, anon;
grant execute on function public.kpi_khoa_thang(uuid, uuid, date, boolean), public.kpi_trang_thai_khoa(uuid, uuid, date) to authenticated;

commit;
