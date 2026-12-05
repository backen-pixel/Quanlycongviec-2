-- Hoàn tác 531: bỏ dat_ngay_lap_rieng. Ngày lắp riêng đã sửa giữ nguyên; sau hoàn tác lại không sửa được sau khi tạo đơn.
begin;
drop function public.dat_ngay_lap_rieng(uuid, date, text);
delete from public.schema_migrations where ten = '531_sua_ngay_lap_rieng';
commit;
