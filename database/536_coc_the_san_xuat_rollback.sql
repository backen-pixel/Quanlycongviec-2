-- Hoàn tác 536: bỏ coc_the_sx. Thẻ Sản xuất không còn dòng "Cọc: đã thu / chưa thu" (route /ban-ghi/:id/coc báo lỗi, giao diện tự ẩn dòng).
begin;
drop function public.coc_the_sx(uuid);
delete from public.schema_migrations where ten = '536_coc_the_san_xuat';
commit;
