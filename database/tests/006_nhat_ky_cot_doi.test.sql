-- Kiểm 006: tạo vùng riêng tư rỗng → nhật ký không liệt kê cột nào; ghi 1 cột → chỉ cột đó. ROLLBACK.
begin;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-0000000006a1', 'h-006', 'H');
insert into public.nhan_vien (id, he_sinh_thai_id, ho_ten) values ('20000000-0000-0000-0000-0000000006a1', '30000000-0000-0000-0000-0000000006a1', 'A');
insert into public.nhan_vien_rieng_tu (nhan_vien_id) values ('20000000-0000-0000-0000-0000000006a1');
update public.nhan_vien_rieng_tu set ngan_hang = 'VCB' where nhan_vien_id = '20000000-0000-0000-0000-0000000006a1';
do $$ begin
  assert (select sau -> 'cot_doi' from public.nhat_ky where bang = 'nhan_vien_rieng_tu' and hanh_dong = 'INSERT'
          and nhan_vien_id = '20000000-0000-0000-0000-0000000006a1') = '[]'::jsonb, 'tạo dòng rỗng → không cột nào';
  assert (select sau -> 'cot_doi' from public.nhat_ky where bang = 'nhan_vien_rieng_tu' and hanh_dong = 'UPDATE'
          and nhan_vien_id = '20000000-0000-0000-0000-0000000006a1') = '["ngan_hang"]'::jsonb, 'chỉ cột thật sự đổi';
end $$;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
