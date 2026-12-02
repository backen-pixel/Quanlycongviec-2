-- Hoàn tác 295: bỏ hàm Sale tự đổi xưởng / phân loại khi xưởng chưa tiếp nhận (thẻ đã đổi giữ nguyên như đang có).
begin;
drop function public.doi_ban_giao_sx(uuid, uuid, text, text);
commit;
