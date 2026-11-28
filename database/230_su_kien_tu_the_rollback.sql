-- HOÀN TÁC 230: bỏ hai hàm mới (tao_su_kien_tu_the, ds_su_kien_the). Không hàm cũ nào bị sửa nên không có thân để khôi phục.
--   Sự kiện đã tạo và liên kết 'tay:su_kien:…' giữ nguyên (vẫn hiện ở khối Quy trình của thẻ nguồn qua chi_tiet_ban_ghi.lien_ket).
begin;

drop function public.ds_su_kien_the(uuid);
drop function public.tao_su_kien_tu_the(uuid, jsonb);

delete from public.schema_migrations where ten = '230_su_kien_tu_the';
commit;
