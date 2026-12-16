-- Hoàn tác 539: bỏ thanh_vien_du_an_the (hộp phân công quay về danh sách mọi nhân viên công ty).
begin;
drop function public.thanh_vien_du_an_the(uuid);
delete from public.schema_migrations where ten = '539_thanh_vien_du_an_the';
commit;
