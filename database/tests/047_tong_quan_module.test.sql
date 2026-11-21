-- Kiểm 047: tổng quan module CRM — số đang mở / mới / chốt / thua / tỉ lệ chốt / quá hạn / hôm nay, phễu theo giai đoạn,
-- theo nguồn, theo người phụ trách, danh sách quá hạn, giá trị; người không có quyền xem module → lỗi quyền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000470' || x)::uuid, 'u47' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000047a01', 'h-047', 'H47'), ('30000000-0000-0000-0000-000000047a02', 'h-047b', 'H47b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000047c01', '30000000-0000-0000-0000-000000047a01', 'ct47', 'Công ty 47');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000047c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000047a01' and k.ma = 'kinh_doanh' on conflict do nothing;
-- QT = quản lý công ty 47 · NB = người HST khác
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000047001', '30000000-0000-0000-0000-000000047a01', '00000000-0000-0000-0000-000000047001', 'Quản lý 47', '2024-01-01'),
  ('20000000-0000-0000-0000-000000047002', '30000000-0000-0000-0000-000000047a02', '00000000-0000-0000-0000-000000047002', 'Người khác', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000047001', '10000000-0000-0000-0000-000000047c01', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000047a01' and ma = 'crm';
-- 056 chia CRM mẫu thành 3 pipeline (9 giai đoạn). Test này dùng bộ 5 giai đoạn cũ làm dữ liệu thử: bỏ 4 giai đoạn mới, đánh số lại, gỡ cờ.
delete from public.module_buoc b using public.module m
where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000047a01' and m.ma = 'crm'
  and b.ten in ('Chuyển Deal', 'Lead không phù hợp', 'Khách mới', 'Chăm sóc sau bán');
update public.module_buoc b set thu_tu = case b.ten when 'Thiết kế – báo giá' then 3 when 'Chốt hợp đồng' then 4 else 5 end, chuyen_sang = null
from public.module m where m.id = b.module_id and m.he_sinh_thai_id = '30000000-0000-0000-0000-000000047a01' and m.ma = 'crm'
  and b.ten in ('Thiết kế – báo giá', 'Chốt hợp đồng', 'Thua / huỷ');
insert into t select 'b_' || loai || thu_tu, id from public.module_buoc where module_id = (select v from t where k = 'crm');
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, nguon) values
  ('60000000-0000-0000-0000-000000047d01', '30000000-0000-0000-0000-000000047a01', '10000000-0000-0000-0000-000000047c01', 'Khách FB', 'facebook');
-- A: mở, Tiếp nhận, quá hạn, 10tr, nguồn facebook · B: mở, giai đoạn 2, hạn hôm nay · C: chốt tháng này 20tr · D: thua tháng này
-- E: mở, tạo 10 ngày trước, chưa giao
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, han_chot, doi_tac_id, tao_luc, ket_thuc_luc)
values
  ('50000000-0000-0000-0000-00000004700a', '30000000-0000-0000-0000-000000047a01', '10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'), pg_temp.v('b_bat_dau1'), 1, 'A',
   '20000000-0000-0000-0000-000000047001', (now() at time zone 'Asia/Ho_Chi_Minh')::date - 1, '60000000-0000-0000-0000-000000047d01', now(), null),
  ('50000000-0000-0000-0000-00000004700b', '30000000-0000-0000-0000-000000047a01', '10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'), pg_temp.v('b_thuong2'), 2, 'B',
   '20000000-0000-0000-0000-000000047001', (now() at time zone 'Asia/Ho_Chi_Minh')::date, null, now(), null),
  ('50000000-0000-0000-0000-00000004700c', '30000000-0000-0000-0000-000000047a01', '10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'), pg_temp.v('b_thang4'), 3, 'C',
   '20000000-0000-0000-0000-000000047001', null, null, now(), now()),
  ('50000000-0000-0000-0000-00000004700d', '30000000-0000-0000-0000-000000047a01', '10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'), pg_temp.v('b_huy5'), 4, 'D',
   null, null, null, now(), now()),
  ('50000000-0000-0000-0000-00000004700e', '30000000-0000-0000-0000-000000047a01', '10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'), pg_temp.v('b_bat_dau1'), 5, 'E',
   null, null, null, now() - interval '10 days', null);
insert into public.ban_ghi_nhay_cam values ('50000000-0000-0000-0000-00000004700a', 10000000), ('50000000-0000-0000-0000-00000004700c', 20000000);

select pg_temp.la('00000000-0000-0000-0000-000000047001');
do $$ declare r jsonb; begin
  r := public.tong_quan_module('10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'));
  assert (r ->> 'mo')::int = 3 and (r ->> 'moi_7_ngay')::int = 4, 'đang mở 3, mới 7 ngày 4';
  assert (r ->> 'chot_thang_nay')::int = 1 and (r ->> 'thua_thang_nay')::int = 1 and (r ->> 'ti_le_chot_90')::int = 50, 'chốt / thua / tỉ lệ';
  assert (r ->> 'qua_han')::int = 1 and (r ->> 'hom_nay')::int = 1, 'quá hạn / hôm nay';
  assert (r ->> 'xem_tien')::boolean and (r ->> 'mo_gia_tri')::numeric = 10000000 and (r ->> 'chot_thang_nay_gia_tri')::numeric = 20000000, 'giá trị';
  assert (select (x ->> 'so')::int from jsonb_array_elements(r -> 'theo_buoc') x where x ->> 'loai' = 'bat_dau') = 2, 'phễu: Tiếp nhận 2';
  assert (select (x ->> 'so')::int from jsonb_array_elements(r -> 'theo_buoc') x where x ->> 'loai' = 'thang') = 1, 'phễu: chốt tháng này 1';
  assert (select (x ->> 'so')::int from jsonb_array_elements(r -> 'theo_nguon') x where x ->> 'nguon' = 'facebook') = 1, 'nguồn facebook';
  assert (select (x ->> 'mo')::int from jsonb_array_elements(r -> 'theo_nguoi') x where x ->> 'ho_ten' = 'Chưa giao') = 1, 'chưa giao 1 (E)';
  assert jsonb_array_length(r -> 'qua_han_ds') = 1 and r -> 'qua_han_ds' -> 0 ->> 'tieu_de' = 'A', 'danh sách quá hạn';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = 'module:crm:tong_quan' and hanh_dong = 'XEM'), 'xem tiền ghi nhật ký';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000047002');
do $$ begin
  begin perform public.tong_quan_module('10000000-0000-0000-0000-000000047c01', pg_temp.v('crm')); raise exception 'LỖI: người ngoài xem được';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── QT gửi module của HST khác → lỗi quyền (không lộ cấu hình giai đoạn HST khác) ──
select pg_temp.la('00000000-0000-0000-0000-000000047001');
do $$ begin
  begin perform public.tong_quan_module('10000000-0000-0000-0000-000000047c01',
    (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000047a02' and ma = 'crm'));
    raise exception 'LỖI: đọc được module HST khác'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Nhân viên phạm vi hẹp: chỉ thấy thẻ mình phụ trách (B), không thấy tiêu đề / số / tiền thẻ khác ──
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000047003', 'u4703@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000047003', '30000000-0000-0000-0000-000000047a01', '00000000-0000-0000-0000-000000047003', 'NV 47', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values ('20000000-0000-0000-0000-000000047003', '10000000-0000-0000-0000-000000047c01', 'nhan_vien', '2024-01-01');
update public.ban_ghi set phu_trach_id = '20000000-0000-0000-0000-000000047003' where id = '50000000-0000-0000-0000-00000004700b';
insert into public.ban_ghi_nhay_cam values ('50000000-0000-0000-0000-00000004700b', 3000000);
select pg_temp.la('00000000-0000-0000-0000-000000047003');
do $$ declare r jsonb; begin
  r := public.tong_quan_module('10000000-0000-0000-0000-000000047c01', pg_temp.v('crm'));
  assert (r ->> 'mo')::int = 1 and (r ->> 'qua_han')::int = 0 and jsonb_array_length(r -> 'qua_han_ds') = 0, 'chỉ thẻ B, không thấy A quá hạn';
  assert (r ->> 'mo_gia_tri')::numeric = 3000000 and not (r ->> 'tien_mot_phan')::boolean, 'tiền chỉ của B, đủ (thấy hết thẻ mình thấy)';
  assert (select count(*) from jsonb_array_elements(r -> 'theo_nguoi')) = 1, 'chỉ một dòng người phụ trách (mình)';
end $$;
reset role;
rollback;
