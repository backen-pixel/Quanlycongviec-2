-- HOÀN TÁC 100: bỏ trigger sổ điểm, các hàm và ba bảng KPI (mất quy tắc, mục tiêu, sổ điểm — sổ dựng lại được từ nhật ký).
begin;
drop trigger if exists kpi_so_diem on public.nhat_ky;
drop function if exists public.kpi_nhat_ky_moi();
drop function if exists public.kpi_scorecard(uuid, uuid, date, uuid);
drop function if exists public.kpi_xep_hang(uuid, uuid, date, uuid);
drop function if exists public.tinh_lai_kpi(uuid, uuid, date);
drop function if exists public.luu_kpi_muc_tieu(uuid, uuid, date, uuid, uuid, numeric, int);
drop function if exists public.luu_kpi_quy_tac(uuid, jsonb);
drop function if exists public.kpi_ma_module(uuid, uuid);
drop function if exists public.kpi_quan_ly(uuid);
drop function if exists public.kpi_ghi_tu_nhat_ky(public.nhat_ky);
drop table if exists public.kpi_so_diem, public.kpi_muc_tieu, public.kpi_quy_tac;
delete from public.schema_migrations where ten = '100_kpi_crm';
commit;
