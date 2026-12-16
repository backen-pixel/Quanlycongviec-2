-- Hoàn tác 547: bỏ hàm báo dự án trễ / sắp trễ; xoá dấu chống trùng của hai loại mới, trả ràng buộc loại như 410. Tin đã gửi giữ nguyên.
begin;
drop function if exists public.nhac_du_an_tre();
delete from public.nhac_da_gui where loai in ('du_an_nguy_co', 'du_an_tre');
alter table public.nhac_da_gui drop constraint nhac_da_gui_loai_check;
alter table public.nhac_da_gui add constraint nhac_da_gui_loai_check
  check (loai in ('the_sap_han', 'the_qua_han', 'viec_sap_han', 'viec_qua_han', 'cham_soc', 'pm_the_qua_han',
                  'pm_the_sap_han', 'leo_thang', 'chua_tiep_nhan', 'pm_chua_tiep_nhan', 'tom_tat_pm'));
commit;
