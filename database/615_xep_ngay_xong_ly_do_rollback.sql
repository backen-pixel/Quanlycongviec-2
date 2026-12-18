-- Lui 615: trả quyền gọi thẳng dat_ngay_xong_kh, bỏ hàm xếp có lý do (route /ban-ghi/:id/ngay-xong phải lui về gọi dat_ngay_xong_kh trước).
grant execute on function public.dat_ngay_xong_kh(uuid, date) to authenticated;
drop function if exists public.xep_ngay_xong(uuid, date, text);
