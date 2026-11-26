-- HOÀN TÁC 185: bỏ tự nhắc hạn (mất sổ đã nhắc; thông báo đã gửi vẫn còn). Gỡ lời gọi trong thoChayNen.js trước khi chạy.
begin;
drop function public.nhac_han_crm();
drop table public.nhac_da_gui;
delete from public.schema_migrations where ten = '185_nhac_han_crm';
commit;
