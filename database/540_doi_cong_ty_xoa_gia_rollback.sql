-- Hoàn tác 540: bỏ trigger xoá giá khi thẻ Sản xuất / Lắp đặt đổi công ty (giá cũ đã xoá không về lại).
begin;
drop trigger doi_cong_ty_xoa_gia on public.ban_ghi;
drop function public.doi_cong_ty_xoa_gia();
delete from public.schema_migrations where ten = '540_doi_cong_ty_xoa_gia';
commit;
