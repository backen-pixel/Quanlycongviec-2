-- Hoàn tác 254: bỏ hàm sửa đơn hàng / hoá đơn.
begin;
drop function public.sua_chung_tu(uuid, jsonb);
commit;
