-- Kiểm 277: hạn việc thẻ Sản xuất theo hạn cột (ngày lắp − số ngày): việc chạy ngay / hết chờ bị kéo về hạn cột, hạn sớm giữ,
--   việc chờ không đụng, đổi ngày lắp dời việc đúng hạn cột cũ, hạn sửa tay giữ, thẻ CRM không áp. ROLLBACK.
begin;

insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000277a01', 'h-277', 'H277');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000277c01', '30000000-0000-0000-0000-000000277a01', 'x277', 'Xưởng 277');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000277c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000277a01' and k.ma in ('san_xuat', 'kinh_doanh') on conflict do nothing;

create temp table t (k text primary key, v uuid, s text);
insert into t select 'sx', id, null from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000277a01' and ma = 'san_xuat';
insert into t select 'crm', id, null from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000277a01' and ma = 'crm';
insert into t select 'b1', id, ma_chuan from public.module_buoc where module_id = (select v from t where k = 'sx') and loai = 'bat_dau' and dang_hoat_dong;
insert into t select 'b2', id, ma_chuan from public.module_buoc where module_id = (select v from t where k = 'sx') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'c1', id, ma_chuan from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'thuong' and dang_hoat_dong order by thu_tu limit 1;
update public.module_buoc set so_ngay_truoc_lap = 10 where id = (select v from t where k = 'b1');
update public.module_buoc set so_ngay_truoc_lap = 5 where id = (select v from t where k = 'b2');
update public.module_buoc set so_ngay_truoc_lap = 5 where id = (select v from t where k = 'c1');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, ngay_lap) values
  ('50000000-0000-0000-0000-000000277b01', '30000000-0000-0000-0000-000000277a01', '10000000-0000-0000-0000-000000277c01', (select v from t where k = 'sx'),
   (select v from t where k = 'b1'), 1, 'Đơn 277', '2027-11-20'),
  ('50000000-0000-0000-0000-000000277b02', '30000000-0000-0000-0000-000000277a01', '10000000-0000-0000-0000-000000277c01', (select v from t where k = 'crm'),
   (select v from t where k = 'c1'), 1, 'Deal 277', '2027-11-20');
-- việc cột 2 (hạn cột = 20 − 5 = 15/11): v1 chạy ngay hạn 30/11, v2 chạy ngay hạn sớm 01/11, v3 chờ giai đoạn, v4 sẽ sửa tay; v9 thẻ CRM
insert into public.ban_ghi_viec (id, ban_ghi_id, tieu_de, ma_chuan, han, cho_giai_doan) values
  ('70000000-0000-0000-0000-000000277001', '50000000-0000-0000-0000-000000277b01', 'Cắt ván', (select s from t where k = 'b2'), '2027-11-30', false),
  ('70000000-0000-0000-0000-000000277002', '50000000-0000-0000-0000-000000277b01', 'Đặt phụ kiện', (select s from t where k = 'b2'), '2027-11-01', false),
  ('70000000-0000-0000-0000-000000277003', '50000000-0000-0000-0000-000000277b01', 'Dán cạnh', (select s from t where k = 'b2'), null, true),
  ('70000000-0000-0000-0000-000000277004', '50000000-0000-0000-0000-000000277b01', 'Kiểm bản vẽ', (select s from t where k = 'b2'), '2027-11-15', false),
  ('70000000-0000-0000-0000-000000277009', '50000000-0000-0000-0000-000000277b02', 'Gọi khách', (select s from t where k = 'c1'), '2027-11-30', false);
create function pg_temp.han(x text) returns date language sql as $$ select han from public.ban_ghi_viec where id = ('70000000-0000-0000-0000-00000027700' || x)::uuid $$;

do $$ begin
  assert pg_temp.han('1') = '2027-11-15', 'việc chạy ngay: kéo về hạn cột, được ' || pg_temp.han('1');
  assert pg_temp.han('2') = '2027-11-01', 'hạn sớm giữ';
  assert pg_temp.han('3') is null, 'việc chờ giai đoạn không đụng';
  assert pg_temp.han('9') = '2027-11-30', 'thẻ CRM không áp';
end $$;
-- hết chờ giai đoạn với hạn mẫu muộn → kéo về hạn cột; sửa tay hạn (chỉ cột han) → giữ
update public.ban_ghi_viec set cho_giai_doan = false, han = '2027-12-05' where id = '70000000-0000-0000-0000-000000277003';
update public.ban_ghi_viec set han = '2027-11-12' where id = '70000000-0000-0000-0000-000000277004';
do $$ begin
  assert pg_temp.han('3') = '2027-11-15', 'hết chờ: kéo về hạn cột';
  assert pg_temp.han('4') = '2027-11-12', 'sửa tay giữ';
end $$;
-- đổi ngày lắp 20 → 25/11: việc đúng hạn cột cũ (15) dời sang 20; hạn sớm / sửa tay giữ; việc xong không đụng
update public.ban_ghi_viec set xong_luc = now() where id = '70000000-0000-0000-0000-000000277003';
update public.ban_ghi set ngay_lap = '2027-11-25' where id = '50000000-0000-0000-0000-000000277b01';
do $$ begin
  assert pg_temp.han('1') = '2027-11-20', 'dời theo hạn cột mới, được ' || pg_temp.han('1');
  assert pg_temp.han('2') = '2027-11-01' and pg_temp.han('4') = '2027-11-12', 'hạn sớm + sửa tay giữ';
  assert pg_temp.han('3') = '2027-11-15', 'việc xong không đụng';
end $$;

rollback;
