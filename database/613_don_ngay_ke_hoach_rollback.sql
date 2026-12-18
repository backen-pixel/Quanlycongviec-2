-- Lui 613: bỏ hàm liệt kê đơn theo ngày của lịch kế hoạch.
drop function if exists public.don_ngay_ke_hoach(uuid, uuid, uuid, date);
-- nhac_de_nghi_cho: áp lại thân trong 487_de_nghi_leo_thang.sql (chỉ khác chữ của loại ngay_xong).
