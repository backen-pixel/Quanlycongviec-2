-- Hoàn tác 644: bỏ hàm và bảng phản hồi trợ lý AI. MẤT các phản hồi đã ghi (không phần nghiệp vụ nào đọc bảng này).
begin;

drop function if exists public.ai_phan_hoi_ghi(uuid, text, text, text, text[]);
drop table if exists public.ai_phan_hoi;
delete from public.schema_migrations where ten = '644_ai_phan_hoi';

commit;
