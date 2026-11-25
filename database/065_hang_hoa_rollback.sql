-- HOÀN TÁC 065: bỏ danh mục hàng hoá và quyền hang_hoa.quan_ly (mất dữ liệu hàng hoá đã nhập).
begin;

drop function public.luu_hang_hoa(uuid, uuid, jsonb);
drop table public.hang_hoa;
drop table public.hang_hoa_nhom;
drop function public.thay_hang_hoa(uuid, uuid);
drop function public.quan_ly_hang_hoa(uuid, uuid);
delete from public.vai_tro_quyen where quyen = 'hang_hoa.quan_ly';
delete from public.vai_tro_quyen_mau where quyen = 'hang_hoa.quan_ly';
delete from public.quyen where ma = 'hang_hoa.quan_ly';
delete from public.schema_migrations where ten = '065_hang_hoa';

commit;
