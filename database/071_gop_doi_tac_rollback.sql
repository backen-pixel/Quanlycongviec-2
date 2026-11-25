-- Hoàn tác 071: chỉ bỏ hàm gộp. Khách đã gộp KHÔNG khôi phục được (bản bỏ đã xoá; nhật ký 'GOP' ghi id các bản bỏ để tra).
begin;
drop function if exists public.gop_doi_tac(uuid, uuid[]);
delete from public.schema_migrations where ten = '071_gop_doi_tac';
commit;
