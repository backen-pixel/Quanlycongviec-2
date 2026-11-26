-- HOÀN TÁC 202: bỏ hàm đọc sổ điểm KPI của một thẻ (không có dữ liệu nào phải khôi phục).
begin;
drop function if exists public.kpi_so_diem_the(uuid);
drop index if exists public.kpi_so_diem_the_idx;
commit;
