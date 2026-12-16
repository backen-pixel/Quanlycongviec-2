-- Lui 600: bỏ hàm gửi đề nghị xếp lại lệnh; xoá mọi đề nghị loại 'ngay_xong' (mất lịch sử các đề nghị này);
--   trả ràng buộc loại như 415. Hàm duyet_de_nghi_doi_han: áp lại thân trong database/415_de_nghi_doi_han.sql.
drop function if exists public.gui_de_nghi_xep_lenh(uuid, date, text);
delete from public.de_nghi_doi_han where loai = 'ngay_xong';
alter table public.de_nghi_doi_han drop constraint de_nghi_doi_han_loai_check;
alter table public.de_nghi_doi_han add constraint de_nghi_doi_han_loai_check check (loai in ('han_chot', 'ngay_lap'));
do $$ begin raise notice 'Áp lại duyet_de_nghi_doi_han từ 415_de_nghi_doi_han.sql để lui hết 600'; end $$;
