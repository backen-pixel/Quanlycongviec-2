-- Kiểm 170: ba module mẫu (khong_gian_chung, su_kien, ke_hoach) — HST mới có đủ module / giai đoạn / trường / khối / công ty;
--   HST đang có đã được chép; tao_viec_giao_cheo: nhân viên giao việc cho người khác từ deal mình xem được, có liên kết, người nhận thấy,
--   chặn người không xem được deal, chặn giao từ chính thẻ không gian chung, kiểm trường; khoá chuc_nang "lich". ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST · NV1, NV2, NV3 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001700' || x)::uuid, 'u170' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000170a01', 'h-170', 'H170');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000170c01', '30000000-0000-0000-0000-000000170a01', 'ct170', 'Công ty 170');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001700' || x)::uuid, '30000000-0000-0000-0000-000000170a01', ('00000000-0000-0000-0000-0000001700' || x)::uuid, 'NV 170-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000170001', '10000000-0000-0000-0000-000000170c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000170002', '10000000-0000-0000-0000-000000170c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000170003', '10000000-0000-0000-0000-000000170c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000170004', '10000000-0000-0000-0000-000000170c01', 'nhan_vien', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000170a01', '20000000-0000-0000-0000-000000170001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000170c01'), ('qt', '20000000-0000-0000-0000-000000170001'),
  ('nv1', '20000000-0000-0000-0000-000000170002'), ('nv2', '20000000-0000-0000-0000-000000170003'), ('nv3', '20000000-0000-0000-0000-000000170004');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000170a01' and ma in ('crm', 'khong_gian_chung', 'su_kien', 'ke_hoach');
insert into t select 'loai_loi', id from public.module_truong where module_id = pg_temp.v('khong_gian_chung') and ten = 'Loại lỗi';

-- 1. HST mới: ba module, giai đoạn, trường, chuc_nang, khối, công ty dùng được
do $$ begin
  if (select count(*) from t where k in ('khong_gian_chung', 'su_kien', 'ke_hoach')) <> 3 then raise exception 'HST mới thiếu module mẫu'; end if;
  if (select count(*) from public.module_buoc where module_id = pg_temp.v('khong_gian_chung')) <> 5
     or (select count(*) from public.module_buoc where module_id = pg_temp.v('su_kien')) <> 5
     or (select count(*) from public.module_buoc where module_id = pg_temp.v('ke_hoach')) <> 4 then raise exception 'Sai số giai đoạn'; end if;
  if pg_temp.v('loai_loi') is null or (select kieu from public.module_truong where id = pg_temp.v('loai_loi')) <> 'chon_mot'
     or not (select lua_chon from public.module_truong where id = pg_temp.v('loai_loi')) ? 'Lỗi nhân viên' then raise exception 'Thiếu trường Loại lỗi'; end if;
  if (select count(*) from public.module_truong where module_id = pg_temp.v('ke_hoach')) <> 6 then raise exception 'Kế hoạch thiếu trường'; end if;
  if (select count(*) from public.module_truong where module_id = pg_temp.v('crm')) <> 0 then raise exception 'CRM không được thêm trường mẫu'; end if;
  if not (select (chuc_nang ->> 'lich')::boolean and (chuc_nang ->> 'tep')::boolean and (chuc_nang ->> 'viec')::boolean
          from public.module where id = pg_temp.v('khong_gian_chung')) then raise exception 'Sai chuc_nang'; end if;
  if (select count(*) from public.cong_ty_module where cong_ty_id = pg_temp.v('ct')
      and module_id in (pg_temp.v('khong_gian_chung'), pg_temp.v('su_kien'), pg_temp.v('ke_hoach'))) <> 3 then raise exception 'Công ty chưa có ba module'; end if;
  if not exists (select 1 from public.khoi_module km join public.khoi k on k.id = km.khoi_id
                 where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000170a01' and k.ma = 'vc_lap_dat' and km.module_id = pg_temp.v('su_kien'))
    then raise exception 'Sự kiện chưa vào khối Vận chuyển – Lắp đặt'; end if;
  if (select count(*) from public.quyen where module in ('khong_gian_chung', 'su_kien', 'ke_hoach')) <> 21 then raise exception 'Thiếu mã quyền'; end if;
  -- chép lại không nhân đôi
  perform public.chep_module_mau('30000000-0000-0000-0000-000000170a01');
  if (select count(*) from public.module_truong where module_id = pg_temp.v('ke_hoach')) <> 6 then raise exception 'Chép lại nhân đôi trường'; end if;
  -- 2. HST đang có (trước 170) đều đã có ba module và giai đoạn
  if exists (select 1 from public.he_sinh_thai h where (select count(*) from public.module m where m.he_sinh_thai_id = h.id
             and m.ma in ('khong_gian_chung', 'su_kien', 'ke_hoach') and exists (select 1 from public.module_buoc b where b.module_id = m.id)) <> 3)
    then raise exception 'Có HST chưa được chép module'; end if;
end $$;

-- 3. NV1 tạo deal, giao việc cho NV2
select pg_temp.la('00000000-0000-0000-0000-000000170002');
insert into t select 'deal', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Deal 170"}');
insert into t select 'kgc', public.tao_viec_giao_cheo(pg_temp.v('deal'),
  jsonb_build_object('tieu_de', 'Đo lại kích thước', 'phu_trach_id', pg_temp.v('nv2'), 'han_chot', '2030-01-05', 'gia_tri', 999,
                     'truong', jsonb_build_object(pg_temp.v('loai_loi')::text, 'Lỗi nhân viên')));
do $$ declare b public.ban_ghi; v jsonb; begin
  select * into b from public.ban_ghi where id = pg_temp.v('kgc');
  if b.module_id <> pg_temp.v('khong_gian_chung') or b.phu_trach_id <> pg_temp.v('nv2') or b.han_chot <> '2030-01-05'
     or b.truong ->> pg_temp.v('loai_loi')::text <> 'Lỗi nhân viên' then raise exception 'Thẻ giao chéo sai: %', to_jsonb(b); end if;
  if not public.co_quyen_ban_ghi(pg_temp.v('kgc'), 'xem') then raise exception 'Người giao không theo dõi được việc'; end if;
  v := public.chi_tiet_ban_ghi(pg_temp.v('deal'), false) -> 'lien_ket';
  if not exists (select 1 from jsonb_array_elements(v) x where x ->> 'id' = pg_temp.v('kgc')::text and x ->> 'module_ma' = 'khong_gian_chung')
    then raise exception 'Deal không thấy liên kết: %', v; end if;
end $$;
-- không giao từ chính thẻ không gian chung; trường sai lựa chọn bị chặn
do $$ begin
  perform public.tao_viec_giao_cheo(pg_temp.v('kgc'), '{"tieu_de": "x"}');
  raise exception 'LỌT: giao từ thẻ không gian chung';
exception when raise_exception then if sqlerrm like 'LỌT%' then raise; end if; end $$;
do $$ begin
  perform public.tao_viec_giao_cheo(pg_temp.v('deal'), jsonb_build_object('tieu_de', 'x', 'truong', jsonb_build_object(pg_temp.v('loai_loi')::text, 'Không có')));
  raise exception 'LỌT: lựa chọn ngoài danh sách';
exception when raise_exception then if sqlerrm like 'LỌT%' then raise; end if; end $$;

-- 4. NV2 (người nhận) thấy thẻ, không thấy deal (chỉ tóm tắt qua liên kết)
select pg_temp.la('00000000-0000-0000-0000-000000170003');
do $$ begin
  if not public.co_quyen_ban_ghi(pg_temp.v('kgc'), 'sua') then raise exception 'Người nhận không sửa được việc'; end if;
  if not exists (select 1 from public.ban_ghi where id = pg_temp.v('kgc')) then raise exception 'RLS: người nhận không đọc được thẻ'; end if;
end $$;

-- 5. NV3 không xem được deal → không giao được từ deal đó
select pg_temp.la('00000000-0000-0000-0000-000000170004');
do $$ begin
  perform public.tao_viec_giao_cheo(pg_temp.v('deal'), '{"tieu_de": "x"}');
  raise exception 'LỌT: người không xem được deal vẫn giao việc';
exception when insufficient_privilege then null; end $$;

-- 6. khoá "lich": quản trị HST bật / tắt được, nhân viên thì không
do $$ begin
  perform public.dat_chuc_nang_module(pg_temp.v('ke_hoach'), '{"lich": false}');
  raise exception 'LỌT: nhân viên đổi chức năng module';
exception when others then if sqlerrm like 'LỌT%' then raise; end if; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000170001');
select public.dat_chuc_nang_module(pg_temp.v('ke_hoach'), '{"lich": false}');
do $$ begin
  if (select chuc_nang ->> 'lich' from public.module where id = pg_temp.v('ke_hoach')) <> 'false' then raise exception 'Không tắt được lịch'; end if;
end $$;

reset role;
select 'OK 170' as ket_qua;
rollback;
