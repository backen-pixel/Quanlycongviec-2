-- Hoàn tác 278: bỏ hàm đếm lịch cho hộp Kế hoạch SX & VC/LĐ.
begin;
drop function public.lich_ke_hoach(uuid, uuid, uuid, date, date);
commit;
