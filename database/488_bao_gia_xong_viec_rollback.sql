-- Hoàn tác 488: bỏ trigger tự xong việc "Báo giá". Việc đã tự xong giữ nguyên (kết quả ghi rõ "Tự xong: báo giá …").
begin;

drop trigger if exists bao_gia_xong_viec on public.chung_tu;
drop function if exists public.bao_gia_xong_viec();

delete from public.schema_migrations where ten = '488_bao_gia_xong_viec';

commit;
