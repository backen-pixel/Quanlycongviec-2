-- HOÀN TÁC 053: bỏ hàm bao_cao_module (không có dữ liệu nào phải khôi phục).
begin;
drop function if exists public.bao_cao_module(uuid, uuid, date, date);
delete from public.schema_migrations where ten = '053_bao_cao_module';
commit;
