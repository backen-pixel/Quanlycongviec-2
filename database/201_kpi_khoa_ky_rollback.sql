-- HOÀN TÁC 201: bỏ khoá kỳ KPI (mất danh sách tháng đã khoá — sổ điểm không đổi), đưa tinh_lai_kpi về thân 100
-- (lấy bằng pg_get_functiondef trên DB dev trước khi áp 201).
begin;
drop trigger if exists kpi_so_diem_chan_khoa on public.kpi_so_diem;
drop function if exists public.kpi_so_diem_chan_khoa();
drop function if exists public.kpi_trang_thai_khoa(uuid, uuid, date);
drop function if exists public.kpi_khoa_thang(uuid, uuid, date, boolean);
drop table if exists public.kpi_khoa_ky;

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
  delete from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den;
  for k in select * from public.nhat_ky where cong_ty_id = p_cong_ty and bang = 'ban_ghi' and hanh_dong in ('INSERT', 'UPDATE')
             and luc >= v_tu and luc < v_den and sau ->> 'module_id' = p_module::text order by id loop
    perform public.kpi_ghi_tu_nhat_ky(k);
  end loop;
  select count(*) into v_n from public.kpi_so_diem where cong_ty_id = p_cong_ty and module_id = p_module and luc >= v_tu and luc < v_den;
  return v_n;
end $function$;

commit;
