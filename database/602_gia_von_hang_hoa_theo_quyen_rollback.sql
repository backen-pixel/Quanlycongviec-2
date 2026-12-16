-- DOI-AI
-- Lui 602_gia_von_hang_hoa_theo_quyen: bỏ cửa gia_von_hang_hoa; bỏ quyền đọc từng cột, trả quyền đọc cả bảng hang_hoa cho authenticated như 065:63
--   (revoke all trên bảng gỡ luôn quyền theo cột). Trạng thái sau lui = trạng thái mà các migration 001…601 dựng.
--   Ghi chú: trên Supabase, các quyền cấp mặc định cho anon / authenticated (insert/update/delete…) mà 602 gỡ KHÔNG được trả lại:
--   repo không cấp chúng, mọi ghi đi qua luu_hang_hoa (SECURITY DEFINER), và RLS không có policy ghi nên vốn đã chặn.
--   Lui xong thì mọi thành viên công ty lại đọc được giá vốn (lỗ cũ của 258 mở lại).
begin;

drop function public.gia_von_hang_hoa(uuid, uuid);
revoke all on public.hang_hoa from anon, authenticated;
grant select on public.hang_hoa to authenticated;

delete from public.schema_migrations where ten = '602_gia_von_hang_hoa_theo_quyen';
commit;
