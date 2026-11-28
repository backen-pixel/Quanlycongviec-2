-- Kiểm 257: phản hồi Xác nhận / Từ chối của người tham gia (báo người tạo, người ngoài bị chặn, bỏ phản hồi), trường Giờ kết thúc,
--   lich_su_kien trả người tạo / tham gia + phản hồi / giờ kết thúc / lý do huỷ / số bình luận; anon không gọi. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị HST · NV1, NV2, NV3 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002570' || x)::uuid, 'u257' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000257a01', 'h-257', 'H257');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000257c01', '30000000-0000-0000-0000-000000257a01', 'ct257', 'Công ty 257');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000257c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000257a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002570' || x)::uuid, '30000000-0000-0000-0000-000000257a01', ('00000000-0000-0000-0000-0000002570' || x)::uuid, 'NV 257-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000257001', '10000000-0000-0000-0000-000000257c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000257002', '10000000-0000-0000-0000-000000257c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000257003', '10000000-0000-0000-0000-000000257c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000257004', '10000000-0000-0000-0000-000000257c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000257a01', '20000000-0000-0000-0000-000000257001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000257c01'), ('qt', '20000000-0000-0000-0000-000000257001'),
  ('nv1', '20000000-0000-0000-0000-000000257002'), ('nv2', '20000000-0000-0000-0000-000000257003'), ('nv3', '20000000-0000-0000-0000-000000257004');
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000257a01' and ma in ('crm', 'su_kien');
insert into t select case ten when 'Loại sự kiện' then 'loai' when 'Giờ bắt đầu' then 'gio' else 'dia_diem' end, id
from public.module_truong where module_id = pg_temp.v('su_kien') and ten in ('Loại sự kiện', 'Giờ bắt đầu', 'Địa điểm');

do $$ begin
  if (select count(*) from t where k in ('crm', 'su_kien', 'loai', 'gio', 'dia_diem')) <> 5 then raise exception 'Thiếu module / trường mẫu của su_kien'; end if;
  if has_function_privilege('anon', 'public.tao_su_kien_tu_the(uuid, jsonb)', 'execute')
     or has_function_privilege('anon', 'public.ds_su_kien_the(uuid)', 'execute') then raise exception 'LỌT: anon gọi được hàm'; end if;
end $$;
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, dia_chi)
values ('40000000-0000-0000-0000-000000257001', '30000000-0000-0000-0000-000000257a01', '10000000-0000-0000-0000-000000257c01', 'khach', 'Chị Lan', '0909000257', '12 Lê Lợi');
do $$ begin assert not has_function_privilege('anon', 'public.lich_su_kien(uuid, date, date)', 'execute'), 'anon không gọi được'; end $$;
create function pg_temp.lich(a date, b date) returns jsonb language sql as $$ select public.lich_su_kien(pg_temp.v('ct'), a, b) $$;
grant execute on function pg_temp.lich(date, date) to authenticated;

do $$ begin
  assert not has_function_privilege('anon', 'public.phan_hoi_su_kien(uuid, text)', 'execute'), 'anon không phản hồi';
  assert not has_table_privilege('authenticated', 'public.su_kien_phan_hoi', 'select'), 'bảng phản hồi đóng';
  assert exists (select 1 from public.module_truong where module_id = pg_temp.v('su_kien') and ten = 'Giờ kết thúc'), 'có trường Giờ kết thúc';
end $$;
insert into t select 'gio_kt', id from public.module_truong where module_id = pg_temp.v('su_kien') and ten = 'Giờ kết thúc';

-- NV1 tạo deal + sự kiện có giờ kết thúc; thêm NV2 làm người tham gia
select pg_temp.la('00000000-0000-0000-0000-000000257002');
insert into t select 'deal', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "Deal 257"}');
insert into t select 'sk1', public.tao_su_kien_tu_the(pg_temp.v('deal'),
  jsonb_build_object('tieu_de', 'Lắp đặt chị Lan', 'han_chot', '2030-01-05', 'mo_ta', 'Mang thang',
    'truong', jsonb_build_object(pg_temp.v('loai')::text, 'Lắp đặt', pg_temp.v('gio')::text, '08:30', pg_temp.v('gio_kt')::text, '11:00')));
reset role;
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (pg_temp.v('sk1'), pg_temp.v('nv2'), 'tham_gia');

select pg_temp.la('00000000-0000-0000-0000-000000257003');
do $$ declare x jsonb; v_loi text; begin
  perform public.phan_hoi_su_kien(pg_temp.v('sk1'), 'xac_nhan');
  x := pg_temp.lich('2030-01-01', '2030-01-31') -> 0;
  assert x ->> 'gio' = '08:30' and x ->> 'gio_ket_thuc' = '11:00' and x ->> 'mo_ta' = 'Mang thang', 'giờ bắt đầu / kết thúc / ghi chú: ' || x::text;
  assert x ->> 'nguoi_tao' = 'NV 257-02' and x ->> 'tao_luc' is not null, 'người tạo';
  assert jsonb_array_length(x -> 'tham_gia') = 1 and x -> 'tham_gia' -> 0 ->> 'phan_hoi' = 'xac_nhan', 'tham gia + phản hồi';
  assert (x ->> 'toi_trong')::boolean and x ->> 'toi_phan_hoi' = 'xac_nhan', 'phản hồi của tôi';
  perform public.phan_hoi_su_kien(pg_temp.v('sk1'), 'tu_choi');
  assert pg_temp.lich('2030-01-01', '2030-01-31') -> 0 ->> 'toi_phan_hoi' = 'tu_choi', 'đổi phản hồi';
  perform public.phan_hoi_su_kien(pg_temp.v('sk1'), null);
  assert pg_temp.lich('2030-01-01', '2030-01-31') -> 0 -> 'toi_phan_hoi' = 'null'::jsonb, 'bỏ phản hồi';
  begin perform public.phan_hoi_su_kien(pg_temp.v('sk1'), 'co'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi = 'Phản hồi không hợp lệ', coalesce(v_loi, 'không lỗi');
  perform public.phan_hoi_su_kien(pg_temp.v('sk1'), 'xac_nhan');
end $$;

-- NV3 không trong sự kiện; phản hồi vào deal (không phải sự kiện) bị chặn
select pg_temp.la('00000000-0000-0000-0000-000000257004');
do $$ declare v_loi text; begin
  begin perform public.phan_hoi_su_kien(pg_temp.v('sk1'), 'xac_nhan'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi is not null, 'người ngoài không phản hồi được';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000257002');
do $$ declare v_loi text; begin
  begin perform public.phan_hoi_su_kien(pg_temp.v('deal'), 'xac_nhan'); v_loi := null; exception when others then v_loi := sqlerrm; end;
  assert v_loi = 'Không có sự kiện này', coalesce(v_loi, 'không lỗi');
end $$;

reset role;
do $$ begin
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and noi_dung like 'NV 257-03 đã xác nhận sự kiện %') >= 1, 'báo người tạo';
end $$;

rollback;
