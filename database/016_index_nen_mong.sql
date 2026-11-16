-- 016: Index nền móng (rà ngày 16/11/2026).
--   • Dòng thời gian bản ghi (chi_tiet_ban_ghi) và tra nhật ký theo một bản ghi đọc nhat_ky theo (ban_ghi_id, bang) — trước đây quét cả bảng,
--     mà nhat_ky lớn nhanh (mỗi lần xem lương / xem tiền đều ghi).
--   • Khoá ngoại chưa có index: chậm khi lọc theo cột đó và khi xoá / sửa dòng được trỏ tới.
begin;

create index nhat_ky_ban_ghi_idx on public.nhat_ky (ban_ghi_id, bang);

create index ban_ghi_buoc_idx on public.ban_ghi (buoc_id);
create index ban_ghi_nguoi_tao_idx on public.ban_ghi (nguoi_tao);
create index ban_ghi_binh_luan_nguoi_idx on public.ban_ghi_binh_luan (nguoi_id);
create index don_nghi_nguoi_duyet_idx on public.don_nghi (nguoi_duyet);
create index ky_luong_nguoi_chot_idx on public.ky_luong (nguoi_chot);
create index luong_hst_idx on public.luong (he_sinh_thai_id);
create index luong_sua_boi_idx on public.luong (sua_boi);
create index luong_phien_ban_phat_hanh_boi_idx on public.luong_phien_ban (phat_hanh_boi);
create index vai_tro_quyen_quyen_idx on public.vai_tro_quyen (quyen);
create index vai_tro_quyen_mau_quyen_idx on public.vai_tro_quyen_mau (quyen);

insert into public.schema_migrations (ten) values ('016_index_nen_mong');
commit;
