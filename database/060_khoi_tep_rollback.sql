-- Hoàn tác 060: bỏ bảng, hàm, policy kho. Kho "ban_ghi" chỉ bỏ khi đã trống (tệp trong kho phải xoá bằng API Storage trước).
begin;

drop policy qlcv_ban_ghi_tep_doc on storage.objects;
drop policy qlcv_ban_ghi_tep_tai on storage.objects;
drop policy qlcv_ban_ghi_tep_xoa on storage.objects;
drop function public.ds_tep_ban_ghi(uuid), public.them_tep_ban_ghi(uuid, text, text, text), public.xoa_tep_ban_ghi(uuid),
  public.tep_ban_ghi_con_dung(text), public.the_cua_tep(text);
drop table public.ban_ghi_tep;
set local storage.allow_delete_query = 'true'; -- Supabase chặn xoá thẳng; chỉ xoá kho khi đã trống nên không mất tệp
delete from storage.buckets where id = 'ban_ghi' and not exists (select 1 from storage.objects where bucket_id = 'ban_ghi');

delete from public.schema_migrations where ten = '060_khoi_tep';
commit;
