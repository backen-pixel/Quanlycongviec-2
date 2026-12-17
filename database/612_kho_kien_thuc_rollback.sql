-- Hoàn tác 612: bỏ quyền đọc kho video bài học; kho chỉ xoá khi đã trống (xoá tệp trong kho bằng bảng điều khiển Supabase trước).
drop policy if exists qlcv_kien_thuc_doc on storage.objects;
delete from storage.buckets where id = 'kien_thuc' and not exists (select 1 from storage.objects where bucket_id = 'kien_thuc');
