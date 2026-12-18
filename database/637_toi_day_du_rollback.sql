-- Hoàn tác 637: bỏ hàm toi_day_du. Không mất dữ liệu, không đổi quyền.
-- LƯU Ý: đưa backend về bản /auth/toi đọc từng câu TRƯỚC khi chạy file này, không thì không ai vào được web (API trả 503 "Không kiểm được quyền").
begin;

drop function public.toi_day_du();

commit;
