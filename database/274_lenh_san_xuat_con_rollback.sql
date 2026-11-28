-- Hoàn tác 274: bỏ hàm thông tin lệnh / đơn con. Thẻ đã tạo (phát sinh, xưởng khác) và loại "Sự cố xưởng" đang dùng vẫn giữ —
-- loại chưa dùng thì xoá.
begin;
drop function public.tao_sx_con(uuid, text, jsonb);
drop function public.ds_xuong_khac(uuid);
drop function public.thong_tin_lenh(uuid);
delete from public.module_phat_sinh_loai l using public.module m
where m.id = l.module_id and m.ma = 'san_xuat' and l.ten = 'Sự cố xưởng'
  and not exists (select 1 from public.ban_ghi_phat_sinh p where p.loai_id = l.id);
commit;
