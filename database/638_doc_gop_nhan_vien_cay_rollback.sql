-- Hoàn tác 638: bỏ hai hàm đọc gộp. Không mất dữ liệu, không đổi quyền.
-- LUI MÃ BACKEND TRƯỚC (routes/nhanVien.js GET / và routes/toChuc.js GET /cay đang gọi hai hàm này).
begin;

drop function if exists public.thong_ke_nhan_vien(uuid, date);
drop function if exists public.cay_to_chuc(int);

delete from public.schema_migrations where ten = '638_doc_gop_nhan_vien_cay';

commit;
