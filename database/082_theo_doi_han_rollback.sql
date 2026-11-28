-- Hoàn tác 082: bỏ theo_doi_han.
begin;

drop function public.theo_doi_han(uuid, uuid, int);
delete from public.schema_migrations where ten = '082_theo_doi_han';
commit;
