-- Kiểm 230: tao_su_kien_tu_the — nhân viên tạo lịch hẹn cho mình từ deal xem được (đúng module, ngày, trường, liên kết, bỏ gia_tri);
--   QUYỀN: nhân viên không tạo cho người khác (su_kien.tao phạm vi cá nhân), mất su_kien.tao thì không tạo được, người không xem
--   được deal không tạo và không đọc được danh sách; quản trị giao cho người khác thì người đó được thông báo, mở được sự kiện
--   nhưng không đọc được deal; trường của sự kiện không mở được chỉ lộ khi sự kiện tạo từ thẻ (không phải luồng bàn giao). Chặn: thiếu ngày, tạo từ chính thẻ sự kiện, lựa chọn ngoài danh sách. anon không gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST · NV1, NV2, NV3 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002300' || x)::uuid, 'u230' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000230a01', 'h-230', 'H230');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000230c01', '30000000-0000-0000-0000-000000230a01', 'ct230', 'Công ty 230');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000230c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000230a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002300' || x)::uuid, '30000000-0000-0000-0000-000000230a01', ('00000000-0000-0000-0000-0000002300' || x)::uuid, 'NV 230-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000230001', '10000000-0000-0000-0000-000000230c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000230002', '10000000-0000-0000-0000-000000230c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000230003', '10000000-0000-0000-0000-000000230c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000230004', '10000000-0000-0000-0000-000000230c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000230a01', '20000000-0000-0000-0000-000000230001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000230c01'), ('qt', '20000000-0000-0000-0000-000000230001'),
  ('nv1', '20000000-0000-0000-0000-000000230002'), ('nv2', '20000000-0000-0000-0000-000000230003'), ('nv3', '20000000-0000-0000-0000-000000230004');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000230a01' and ma in ('crm', 'su_kien');
insert into t select case ten when 'Loại sự kiện' then 'loai' when 'Giờ bắt đầu' then 'gio' else 'dia_diem' end, id
from public.module_truong where module_id = pg_temp.v('su_kien') and ten in ('Loại sự kiện', 'Giờ bắt đầu', 'Địa điểm');

do $$ begin
  if (select count(*) from t where k in ('crm', 'su_kien', 'loai', 'gio', 'dia_diem')) <> 5 then raise exception 'Thiếu module / trường mẫu của su_kien'; end if;
  if has_function_privilege('anon', 'public.tao_su_kien_tu_the(uuid, jsonb)', 'execute')
     or has_function_privilege('anon', 'public.ds_su_kien_the(uuid)', 'execute') then raise exception 'LỌT: anon gọi được hàm'; end if;
end $$;

-- 1. NV1 tạo deal, tạo lịch hẹn cho chính mình
select pg_temp.la('00000000-0000-0000-0000-000000230002');
insert into t select 'deal', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Deal 230"}');
insert into t select 'sk1', public.tao_su_kien_tu_the(pg_temp.v('deal'),
  jsonb_build_object('tieu_de', 'Deal 230 – Chị Lan', 'han_chot', '2030-01-05', 'gia_tri', 999, 'module_id', pg_temp.v('crm'),
    'truong', jsonb_build_object(pg_temp.v('loai')::text, 'Khảo sát', pg_temp.v('gio')::text, '08:30', pg_temp.v('dia_diem')::text, '12 Lê Lợi')));
do $$ declare b public.ban_ghi; v jsonb; begin
  select * into b from public.ban_ghi where id = pg_temp.v('sk1');
  if b.module_id <> pg_temp.v('su_kien') or b.cong_ty_id <> pg_temp.v('ct') or b.phu_trach_id <> pg_temp.v('nv1') or b.han_chot <> '2030-01-05'
     or b.truong ->> pg_temp.v('loai')::text <> 'Khảo sát' or b.truong ->> pg_temp.v('gio')::text <> '08:30' then raise exception 'Sự kiện sai: %', to_jsonb(b); end if;
  v := public.chi_tiet_ban_ghi(pg_temp.v('deal'), false) -> 'lien_ket';
  if not exists (select 1 from jsonb_array_elements(v) x where x ->> 'id' = pg_temp.v('sk1')::text and x ->> 'module_ma' = 'su_kien'
                 and x ->> 'chieu' = 'di' and x ->> 'han_chot' = '2030-01-05' and (x ->> 'mo_duoc')::boolean)
    then raise exception 'Deal không thấy sự kiện: %', v; end if;
  v := public.ds_su_kien_the(pg_temp.v('deal'));
  if jsonb_array_length(v) <> 1 or v -> 0 ->> 'id' <> pg_temp.v('sk1')::text
     or v -> 0 -> 'truong' <> '[{"ten": "Loại sự kiện", "kieu": "chon_mot", "gia_tri": "Khảo sát"}, {"ten": "Giờ bắt đầu", "kieu": "chu", "gia_tri": "08:30"}, {"ten": "Địa điểm", "kieu": "chu", "gia_tri": "12 Lê Lợi"}]'::jsonb
    then raise exception 'ds_su_kien_the sai: %', v; end if;
  if exists (select 1 from public.thong_bao where ban_ghi_id = pg_temp.v('sk1')) then raise exception 'Tự tạo cho mình không cần thông báo'; end if;
end $$;

-- 2. chặn: thiếu ngày, tạo từ chính thẻ sự kiện, lựa chọn ngoài danh sách
do $$ begin
  perform public.tao_su_kien_tu_the(pg_temp.v('deal'), '{"tieu_de": "x"}');
  raise exception 'LỌT: sự kiện không có ngày';
exception when raise_exception then if sqlerrm like 'LỌT%' then raise; end if; end $$;
do $$ begin
  perform public.tao_su_kien_tu_the(pg_temp.v('sk1'), '{"tieu_de": "x", "han_chot": "2030-01-06"}');
  raise exception 'LỌT: tạo sự kiện từ thẻ sự kiện';
exception when raise_exception then if sqlerrm like 'LỌT%' then raise; end if; end $$;
do $$ begin
  perform public.tao_su_kien_tu_the(pg_temp.v('deal'), jsonb_build_object('tieu_de', 'x', 'han_chot', '2030-01-06', 'truong', jsonb_build_object(pg_temp.v('loai')::text, 'Không có')));
  raise exception 'LỌT: lựa chọn ngoài danh sách';
exception when raise_exception then if sqlerrm like 'LỌT%' then raise; end if; end $$;

-- 3. QUYỀN: nhân viên (su_kien.tao phạm vi cá nhân) không tạo lịch hẹn giao cho người khác
do $$ begin
  perform public.tao_su_kien_tu_the(pg_temp.v('deal'), jsonb_build_object('tieu_de', 'x', 'han_chot', '2030-01-06', 'phu_trach_id', pg_temp.v('nv2')));
  raise exception 'LỌT: nhân viên tạo sự kiện cho người khác';
exception when insufficient_privilege then null; end $$;

-- 4. QUYỀN: NV3 không xem được deal → không tạo, không đọc danh sách
select pg_temp.la('00000000-0000-0000-0000-000000230004');
do $$ begin
  perform public.tao_su_kien_tu_the(pg_temp.v('deal'), '{"tieu_de": "x", "han_chot": "2030-01-06"}');
  raise exception 'LỌT: người không xem được deal vẫn tạo sự kiện';
exception when insufficient_privilege then null; end $$;
do $$ begin
  perform public.ds_su_kien_the(pg_temp.v('deal'));
  raise exception 'LỌT: người không xem được deal vẫn đọc danh sách sự kiện';
exception when insufficient_privilege then null; end $$;

-- 5. quản trị tạo lịch hẹn giao cho NV2 → NV2 được thông báo, mở được sự kiện, KHÔNG đọc được deal
select pg_temp.la('00000000-0000-0000-0000-000000230001');
insert into t select 'sk2', public.tao_su_kien_tu_the(pg_temp.v('deal'),
  jsonb_build_object('tieu_de', 'Lắp đặt', 'han_chot', '2030-02-01', 'phu_trach_id', pg_temp.v('nv2')));
do $$ begin
  if (select phu_trach_id from public.ban_ghi where id = pg_temp.v('sk2')) <> pg_temp.v('nv2') then raise exception 'Sai người phụ trách'; end if;
  if jsonb_array_length(public.ds_su_kien_the(pg_temp.v('deal'))) <> 2 then raise exception 'Quản trị không thấy đủ hai sự kiện'; end if;
end $$;
reset role;
do $$ begin
  if exists (select 1 from public.ban_ghi_nhay_cam where ban_ghi_id = pg_temp.v('sk1')) then raise exception 'LỌT: gia_tri lọt vào sự kiện'; end if;
  if (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv2') and ban_ghi_id = pg_temp.v('sk2')
      and noi_dung like 'Bạn có lịch hẹn 01/02/2030: %Lắp đặt — từ %Deal 230') <> 1
    then raise exception 'Thiếu / sai thông báo: %', (select jsonb_agg(noi_dung) from public.thong_bao where ban_ghi_id = pg_temp.v('sk2')); end if;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000230003');
do $$ begin
  if not public.co_quyen_ban_ghi(pg_temp.v('sk2'), 'xem') or not exists (select 1 from public.ban_ghi where id = pg_temp.v('sk2'))
    then raise exception 'Người phụ trách không mở được sự kiện'; end if;
  if public.co_quyen_ban_ghi(pg_temp.v('deal'), 'xem') then raise exception 'LỌT: người phụ trách sự kiện xem được deal'; end if;
  perform public.ds_su_kien_the(pg_temp.v('deal'));
  raise exception 'LỌT: người phụ trách sự kiện đọc được danh sách của deal';
exception when insufficient_privilege then null; end $$;

-- 6. QUYỀN: nhân viên mất su_kien.tao → không tạo được cả cho mình; vẫn đọc danh sách (xem được deal), kể cả sự kiện không mở được
reset role;
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000230a01' and vai_tro = 'nhan_vien' and quyen = 'su_kien.tao';
select pg_temp.la('00000000-0000-0000-0000-000000230002');
do $$ begin
  perform public.tao_su_kien_tu_the(pg_temp.v('deal'), '{"tieu_de": "x", "han_chot": "2030-01-06"}');
  raise exception 'LỌT: không có su_kien.tao vẫn tạo sự kiện';
exception when insufficient_privilege then null; end $$;
do $$ begin
  if public.co_quyen_ban_ghi(pg_temp.v('sk2'), 'xem') then raise exception 'Giả định sai: NV1 mở được sự kiện của NV2'; end if;
  if jsonb_array_length(public.ds_su_kien_the(pg_temp.v('deal'))) <> 2 then raise exception 'Người xem deal phải thấy tóm tắt cả hai sự kiện'; end if;
end $$;

-- 7. QUYỀN: sự kiện tạo từ thẻ → người xem deal thấy trường dù không mở được; sự kiện do luồng bàn giao (canh_id khác) → chỉ thấy dòng
reset role;
update public.ban_ghi set truong = jsonb_build_object(pg_temp.v('dia_diem')::text, '99 Nội Bộ') where id = pg_temp.v('sk2');
select pg_temp.la('00000000-0000-0000-0000-000000230002');
do $$ declare v jsonb; begin
  select x -> 'truong' into v from jsonb_array_elements(public.ds_su_kien_the(pg_temp.v('deal'))) x where x ->> 'id' = pg_temp.v('sk2')::text;
  if v -> 0 ->> 'gia_tri' is distinct from '99 Nội Bộ' then raise exception 'Sự kiện tạo từ thẻ phải hiện trường cho người xem deal: %', v; end if;
end $$;
reset role;
update public.ban_ghi_lien_ket set canh_id = 'canh-luong-230' where dich_id = pg_temp.v('sk2');
select pg_temp.la('00000000-0000-0000-0000-000000230002');
do $$ declare v jsonb; begin
  select x -> 'truong' into v from jsonb_array_elements(public.ds_su_kien_the(pg_temp.v('deal'))) x where x ->> 'id' = pg_temp.v('sk2')::text;
  if v is distinct from '[]'::jsonb then raise exception 'LỌT: trường của sự kiện luồng bàn giao lộ cho người không mở được: %', v; end if;
end $$;
-- quản trị mở được sự kiện → vẫn thấy trường dù liên kết do luồng tạo
select pg_temp.la('00000000-0000-0000-0000-000000230001');
do $$ declare v jsonb; begin
  select x -> 'truong' into v from jsonb_array_elements(public.ds_su_kien_the(pg_temp.v('deal'))) x where x ->> 'id' = pg_temp.v('sk2')::text;
  if v -> 0 ->> 'gia_tri' is distinct from '99 Nội Bộ' then raise exception 'Người mở được sự kiện phải thấy trường: %', v; end if;
end $$;

reset role;
select 'OK 230' as ket_qua;
rollback;
