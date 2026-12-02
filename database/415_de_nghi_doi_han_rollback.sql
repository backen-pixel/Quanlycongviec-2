-- Hoàn tác 415: bỏ đề nghị đổi hạn (bảng + hàm). Đề nghị đang chờ mất theo.
begin;
drop function if exists public.duyet_de_nghi_doi_han(uuid, boolean, text);
drop function if exists public.ds_de_nghi_doi_han();
drop function if exists public.gui_de_nghi_doi_han(uuid, date, text, text);
drop table if exists public.de_nghi_doi_han;
-- ten_ben_tre: 416 dùng — hoàn tác 416 trước rồi mới tới đây
drop function if exists public.ten_ben_tre(text);
commit;
