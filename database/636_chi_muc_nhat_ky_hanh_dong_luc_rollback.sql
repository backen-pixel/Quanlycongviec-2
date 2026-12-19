-- Hoàn tác 636: bỏ chỉ mục nhat_ky (hanh_dong, luc desc). Không mất dữ liệu; các câu đọc quay về nhat_ky_luc_idx / quét bảng như trước.
begin;

drop index if exists public.nhat_ky_hanh_dong_luc_idx;

commit;
