-- 612: KHO VIDEO BÀI HỌC (mục Kiến thức, /kien-thuc — pkmax-bit 17/12 "đưa lên supabase").
--   Kho Storage riêng 'kien_thuc' (không công khai) chứa video hướng dẫn và phụ đề; đường trong kho = đường trong docs/video.
--   · ĐỌC: mọi người đã đăng nhập (video chỉ chụp dữ liệu thử, là tài liệu hướng dẫn chung — không theo công ty).
--   · GHI / XOÁ: không có policy → client không tải lên, không xoá được; chỉ script backend/scripts/tai-video-kien-thuc.js (khoá secret) tải lên.
--   NỚI? Thêm một kho mới ai đăng nhập cũng đọc; KHÔNG đụng kho 'ban_ghi', 'chat' và policy của chúng. Không chứa dữ liệu khách thật.
--   Hoàn tác: 612_kho_kien_thuc_rollback.sql.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('kien_thuc', 'kien_thuc', false, 52428800, array['video/mp4', 'text/vtt'])
on conflict (id) do nothing;

create policy qlcv_kien_thuc_doc on storage.objects for select to authenticated using (bucket_id = 'kien_thuc');
