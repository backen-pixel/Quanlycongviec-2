-- Hoàn tác 445: bỏ ba hàm đọc của trang Hạn. Không có dữ liệu nào mất.
begin;
drop function if exists public.ds_han_sap_toi(uuid, int);
drop function if exists public.ds_de_nghi_toi_gui();
drop function if exists public.lich_su_gia_han(uuid, int);
commit;
