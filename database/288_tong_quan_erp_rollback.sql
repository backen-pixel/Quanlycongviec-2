-- Hoàn tác 288: bỏ hàm tong_quan_erp (hàm mới, chỉ đọc — không có dữ liệu nào phải trả lại).
begin;

drop function if exists public.tong_quan_erp(uuid);

commit;
