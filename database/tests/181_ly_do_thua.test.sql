-- Kiểm 181: danh mục lý do thua (chỉ quản trị HST ghi, thành viên đọc, trùng tên báo lỗi) và ban_ghi.ly_do_ket_thuc
--   (vào cột huỷ ghi lý do, thiếu lý do vẫn chặn, mở lại thì xoá, chi tiết thẻ trả về). Chạy sau 180. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001810' || x)::uuid, 'u181' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000181a01', 'h-181', 'H181');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000181c01', '30000000-0000-0000-0000-000000181a01', 'ct181', 'Công ty 181');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000181c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000181a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001810' || x)::uuid, '30000000-0000-0000-0000-000000181a01', ('00000000-0000-0000-0000-0000001810' || x)::uuid, 'NV 181-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000181001', '10000000-0000-0000-0000-000000181c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000181002', '10000000-0000-0000-0000-000000181c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000181a01', '20000000-0000-0000-0000-000000181001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000181c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000181a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

do $$ begin
  assert (select count(*) from public.module_ly_do m join public.module md on md.id = m.module_id where md.ma = 'crm')
       = 5 * (select count(*) from public.module where ma = 'crm' and he_sinh_thai_id <> '30000000-0000-0000-0000-000000181a01'),
    'module crm đang có được 5 lý do sẵn';
end $$;

-- NV không ghi được danh mục
select pg_temp.la('00000000-0000-0000-0000-000000181002');
do $$ begin
  begin perform public.luu_module_ly_do(pg_temp.v('crm'), '[{"ten": "Giá cao"}]'); raise exception 'LỖI: NV lưu được';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000181001');
do $$ declare r jsonb; begin
  perform public.luu_module_ly_do(pg_temp.v('crm'), '[{"ten": " Giá cao "}, {"ten": "Đối thủ"}]');
  assert (select string_agg(ten, '|' order by thu_tu) from public.module_ly_do where module_id = pg_temp.v('crm')) = 'Giá cao|Đối thủ', 'thêm, cắt khoảng trắng';
  insert into t select 'l_doi', id from public.module_ly_do where module_id = pg_temp.v('crm') and ten = 'Đối thủ';
  perform public.luu_module_ly_do(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('id', pg_temp.v('l_doi'), 'ten', 'Chọn đối thủ', 'dang_dung', false)));
  assert (select string_agg(ten || ':' || dang_dung, '|') from public.module_ly_do where module_id = pg_temp.v('crm')) = 'Chọn đối thủ:false', 'sửa + xoá dòng vắng';
  begin perform public.luu_module_ly_do(pg_temp.v('crm'), '[{"ten": "A"}, {"ten": "a"}]'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Lý do bị trùng: a', sqlerrm; end;

  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C1"}'));
  begin perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_4'), ' x '); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Ghi lý do huỷ / thua', sqlerrm; end;
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_4'), '  Giá cao  ');
  assert (select ly_do_ket_thuc from public.ban_ghi where id = pg_temp.v('c1')) = 'Giá cao', 'ghi lý do';
  r := public.chi_tiet_ban_ghi(pg_temp.v('c1'));
  assert r ->> 'ly_do_ket_thuc' = 'Giá cao', 'chi tiết trả lý do';
  -- mở lại → xoá; thua lần nữa lý do khác → ghi đè
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_2'), 'Khách quay lại');   -- 486: mở lại cần lý do
  assert (select ly_do_ket_thuc is null from public.ban_ghi where id = pg_temp.v('c1')), 'mở lại xoá lý do';
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_4'), 'Khách đi nước ngoài');
  assert (select ly_do_ket_thuc from public.ban_ghi where id = pg_temp.v('c1')) = 'Khách đi nước ngoài', 'lý do gõ tay';
  -- sang cột thắng: không có lý do
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_6'));
  assert (select ly_do_ket_thuc is null from public.ban_ghi where id = pg_temp.v('c1')), 'thắng không có lý do';
end $$;
reset role;

-- NV đọc được danh mục (RLS theo HST), không ghi thẳng bảng
select pg_temp.la('00000000-0000-0000-0000-000000181002');
do $$ begin
  assert (select count(*) from public.module_ly_do where module_id = pg_temp.v('crm')) = 1, 'NV đọc danh mục';
  begin insert into public.module_ly_do (module_id, he_sinh_thai_id, ten) values (pg_temp.v('crm'), '30000000-0000-0000-0000-000000181a01', 'x');
    raise exception 'LỖI: ghi thẳng bảng'; exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
