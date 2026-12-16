-- Kiểm 367 mục 8 (T-454 K7b): 4 cửa đổi ma trận quyền qua cửa ghi chuẩn. Phiên bản = so_phien_ban lớn nhất của HST.
-- Gửi trùng → một phiên bản; version lệch → PT409; khác HST / không phải quản trị HST → 42501; luật 366 (lý do, PII, vai toàn quyền) giữ.
-- Chạy dưới SET ROLE authenticated + request.jwt.claims. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
create function pg_temp.ma(p_sql text) returns text language plpgsql as $$
declare s text; h text;
begin execute p_sql; return 'ok';
exception when others then get stacked diagnostics s = returned_sqlstate, h = pg_exception_hint;
  return s || coalesce('/' || nullif(h, ''), '');
end $$;
create function pg_temp.vm(p_hst uuid) returns int language sql security definer as $$
  select coalesce(max(so_phien_ban), 0) from public.ma_tran_phien_ban where he_sinh_thai_id = p_hst $$;
create temp table t67b (k text primary key, gt jsonb);
grant all on t67b to authenticated;

-- H1 (công ty A) · H2 (công ty B). 01 QH1 quản trị H1 · 02 QH2 quản trị H2 · 03 NV nhân viên A · 04 X nhân viên A · 05 tài khoản không có hồ sơ
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000067b' || lpad(n::text, 2, '0'))::uuid, 'u67b' || n || '@t.local'
  from generate_series(1, 5) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000067b01', 'h-367b1', 'H67B1'),
  ('30000000-0000-0000-0000-000000067b02', 'h-367b2', 'H67B2');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000067b01', '30000000-0000-0000-0000-000000067b01', 'A67B', 'A67B'),
  ('10000000-0000-0000-0000-000000067b02', '30000000-0000-0000-0000-000000067b02', 'B67B', 'B67B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000067b' || lpad(n::text, 2, '0'))::uuid,
       case when n = 2 then '30000000-0000-0000-0000-000000067b02' else '30000000-0000-0000-0000-000000067b01' end::uuid,
       ('00000000-0000-0000-0000-000000067b' || lpad(n::text, 2, '0'))::uuid, '67b-' || n, date '2020-01-01'
from generate_series(1, 4) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000067b01', '20000000-0000-0000-0000-000000067b01'),
  ('30000000-0000-0000-0000-000000067b02', '20000000-0000-0000-0000-000000067b02');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000067b01', '10000000-0000-0000-0000-000000067b01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000067b02', '10000000-0000-0000-0000-000000067b02', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000067b03', '10000000-0000-0000-0000-000000067b01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000067b04', '10000000-0000-0000-0000-000000067b01', 'nhan_vien', '2020-01-01');

-- ═════════════ 1. EXECUTE + chữ ký cũ đã bỏ ═════════════
do $$ begin
  assert pg_temp.vm('30000000-0000-0000-0000-000000067b01') = 1, 'HST mới: phiên bản 1 (khởi tạo từ vai trò mẫu)';
  assert not has_function_privilege('authenticated', 'public.phien_ban_ma_tran(uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.ma_tran_bat_dau(uuid, text, uuid, uuid, int, jsonb)', 'execute')
     and not has_function_privilege('authenticated', 'public.ma_tran_xong(uuid, text, uuid, uuid, uuid, int, text)', 'execute'), 'nội bộ mở cho authenticated';
  assert has_function_privilege('authenticated', 'public.luu_vai_tro(uuid, uuid, int, text, text, text, text, boolean)', 'execute')
     and has_function_privilege('authenticated', 'public.dat_quyen_vai_tro(uuid, uuid, int, text, jsonb, text)', 'execute')
     and has_function_privilege('authenticated', 'public.xoa_vai_tro(uuid, uuid, int, text, text)', 'execute')
     and has_function_privilege('authenticated', 'public.dat_quyen_rieng(uuid, uuid, uuid, int, jsonb, text)', 'execute'), 'cửa không mở cho authenticated';
  assert not has_function_privilege('anon', 'public.dat_quyen_vai_tro(uuid, uuid, int, text, jsonb, text)', 'execute'), 'anon gọi được';
  assert to_regprocedure('public.luu_vai_tro(uuid, text, text, text, text)') is null
     and to_regprocedure('public.dat_quyen_vai_tro(uuid, text, jsonb, text)') is null
     and to_regprocedure('public.xoa_vai_tro(uuid, text, text)') is null
     and to_regprocedure('public.dat_quyen_rieng(uuid, uuid, jsonb, text)') is null, 'còn chữ ký 366 (đường vòng bỏ qua version)';
end $$;

-- ═════════════ 2. Lần đầu → đúng một phiên bản, một nhật ký, một yêu cầu ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ declare v jsonb; begin
  v := public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000067b01', 1, 'nhan_su',
    '{"nhan_vien.xem": "cong_ty"}', 'Thu gọn quyền nhân sự');
  assert v = jsonb_build_object('id', '30000000-0000-0000-0000-000000067b01', 'version', 2, 'trang_thai', 'da_luu', 'lap_lai', false), v::text;
  insert into t67b values ('a1', v);
end $$;
reset role;
do $$ begin
  assert pg_temp.vm('30000000-0000-0000-0000-000000067b01') = 2, 'một phiên bản mới';
  assert (select count(*) from public.nhat_ky where request_id = '67b00000-0000-0000-0000-0000000000a1') = 1, 'một dòng nhật ký có request_id';
  assert (select count(*) from public.yeu_cau_ghi where request_id = '67b00000-0000-0000-0000-0000000000a1' and cong_ty_id is null
          and he_sinh_thai_id = '30000000-0000-0000-0000-000000067b01') = 1, 'một yêu cầu cấp HST';
end $$;

-- ═════════════ 3. Gửi trùng → kết quả cũ, không thêm phiên bản; dùng lại cho việc khác → 55000 ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ declare v jsonb; begin
  v := public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000067b01', 1, 'nhan_su',
    '{"nhan_vien.xem": "cong_ty"}', 'Thu gọn quyền nhân sự');
  assert v - 'lap_lai' = (select gt from t67b where k = 'a1') - 'lap_lai' and (v ->> 'lap_lai')::boolean, 'gửi trùng: ' || v::text;
  assert pg_temp.ma($q$select public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000067b01', 1, 'nhan_su',
    '{"nhan_vien.xem": "phong_ban"}', 'Thu gọn quyền nhân sự')$q$) = '55000/REQUEST_DA_DUNG', 'cùng R khác nội dung';
  assert pg_temp.ma($q$select public.xoa_vai_tro('67b00000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000067b01', 2, 'nhan_su',
    'Thử dùng lại mã')$q$) = '55000/REQUEST_DA_DUNG', 'cùng R khác hàm';
end $$;
reset role;
do $$ begin
  assert pg_temp.vm('30000000-0000-0000-0000-000000067b01') = 2, 'gửi trùng: không thêm phiên bản';
  assert (select count(*) from public.nhat_ky where request_id = '67b00000-0000-0000-0000-0000000000a1') = 1, 'gửi trùng: không thêm nhật ký';
  assert (select pham_vi from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000067b01' and vai_tro = 'nhan_su'
          and quyen = 'nhan_vien.xem') = 'cong_ty', 'REQUEST_DA_DUNG: không ghi';
end $$;

-- ═════════════ 4. Version lệch → PT409, không ghi gì ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ begin
  assert pg_temp.ma($q$select public.dat_quyen_rieng('67b00000-0000-0000-0000-0000000000a2', '20000000-0000-0000-0000-000000067b04',
    '10000000-0000-0000-0000-000000067b01', 1, '{"crm.xem": null}', 'Bớt CRM của X')$q$) = 'PT409/LECH_PHIEN_BAN', 'quyền riêng bản cũ';
  assert pg_temp.ma($q$select public.luu_vai_tro('67b00000-0000-0000-0000-0000000000a3', '30000000-0000-0000-0000-000000067b01', 1, 'ke_toan',
    'Kế toán', null, 'Thêm vai trò kế toán', true)$q$) = 'PT409/LECH_PHIEN_BAN', 'thêm vai trò bản cũ';
  assert pg_temp.ma($q$select public.xoa_vai_tro('67b00000-0000-0000-0000-0000000000a3', '30000000-0000-0000-0000-000000067b01', null, 'nhan_su',
    'Bỏ vai trò nhân sự')$q$) = 'PT409/LECH_PHIEN_BAN', 'version null';
end $$;
reset role;
do $$ begin
  assert pg_temp.vm('30000000-0000-0000-0000-000000067b01') = 2, 'PT409: không thêm phiên bản';
  assert not exists (select 1 from public.vai_tro where he_sinh_thai_id = '30000000-0000-0000-0000-000000067b01' and ma = 'ke_toan'), 'PT409: không thêm vai trò';
  assert not exists (select 1 from public.yeu_cau_ghi where request_id in ('67b00000-0000-0000-0000-0000000000a2', '67b00000-0000-0000-0000-0000000000a3')),
    'PT409: không giữ yêu cầu';
  assert not exists (select 1 from public.nhat_ky where request_id in ('67b00000-0000-0000-0000-0000000000a2', '67b00000-0000-0000-0000-0000000000a3')),
    'PT409: không nhật ký';
end $$;

-- ═════════════ 5. Thêm (mã đã có → TRUNG sau replay), quyền riêng, xoá, không đổi thật ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ declare v jsonb; begin
  v := public.luu_vai_tro('67b00000-0000-0000-0000-0000000000a4', '30000000-0000-0000-0000-000000067b01', 2, 'ke_toan', 'Kế toán', null,
    'Thêm vai trò kế toán', true);
  assert (v ->> 'version')::int = 3, 'thêm vai trò: ' || v::text;
  v := public.luu_vai_tro('67b00000-0000-0000-0000-0000000000a4', '30000000-0000-0000-0000-000000067b01', 2, 'ke_toan', 'Kế toán', null,
    'Thêm vai trò kế toán', true);
  assert (v ->> 'lap_lai')::boolean and (v ->> 'version')::int = 3, 'gửi lại lần thêm đã thành công: kết quả cũ, không vấp TRUNG';
  assert pg_temp.ma($q$select public.luu_vai_tro('67b00000-0000-0000-0000-0000000000a5', '30000000-0000-0000-0000-000000067b01', 3, 'ke_toan',
    'Kế toán 2', null, 'Thêm lần nữa', true)$q$) = '23505/TRUNG', 'thêm mã đã có (request mới) → TRUNG';
  v := public.dat_quyen_rieng('67b00000-0000-0000-0000-0000000000a6', '20000000-0000-0000-0000-000000067b04', '10000000-0000-0000-0000-000000067b01',
    3, '{"crm.xem": null}', 'Bớt CRM của X');
  assert (v ->> 'version')::int = 4 and v ->> 'id' = '30000000-0000-0000-0000-000000067b01', 'quyền riêng: ' || v::text;
  v := public.xoa_vai_tro('67b00000-0000-0000-0000-0000000000a7', '30000000-0000-0000-0000-000000067b01', 4, 'ke_toan', 'Bỏ vai trò kế toán');
  assert (v ->> 'version')::int = 5 and v ->> 'trang_thai' = 'da_xoa', 'xoá: ' || v::text;
  v := public.xoa_vai_tro('67b00000-0000-0000-0000-0000000000a7', '30000000-0000-0000-0000-000000067b01', 4, 'ke_toan', 'Bỏ vai trò kế toán');
  assert (v ->> 'lap_lai')::boolean, 'gửi lại xoá (vai đã mất): kết quả cũ';
  -- không đổi thật: không bắt lý do (366), không thêm phiên bản, vẫn một yêu cầu + một nhật ký
  v := public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a8', '30000000-0000-0000-0000-000000067b01', 5, 'nhan_su',
    '{"nhan_vien.xem": "cong_ty"}', null);
  assert (v ->> 'version')::int = 5 and not (v ->> 'lap_lai')::boolean, 'không đổi thật: ' || v::text;
  -- luật 366 giữ: thiếu lý do khi đổi thật → 22023; PII ở lý do → P0001; vai toàn quyền → P0001
  assert pg_temp.ma($q$select public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a9', '30000000-0000-0000-0000-000000067b01', 5, 'nhan_su',
    '{}', 'abc')$q$) = '22023', 'thiếu lý do → 22023';
  assert pg_temp.ma($q$select public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a9', '30000000-0000-0000-0000-000000067b01', 5, 'nhan_su',
    '{}', 'Theo yêu cầu 0912345678')$q$) = 'P0001', 'PII ở lý do → P0001';
  assert pg_temp.ma($q$select public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a9', '30000000-0000-0000-0000-000000067b01', 5, 'quan_tri',
    '{}', 'Chỉnh vai quản trị')$q$) = 'P0001', 'vai toàn quyền → P0001';
end $$;
reset role;
do $$ begin
  assert (select cong_ty_id from public.yeu_cau_ghi where request_id = '67b00000-0000-0000-0000-0000000000a6') = '10000000-0000-0000-0000-000000067b01',
    'yêu cầu quyền riêng mang công ty';
  assert (select count(*) from public.ma_tran_phien_ban where he_sinh_thai_id = '30000000-0000-0000-0000-000000067b01') = 5, '5 phiên bản';
  assert not exists (select 1 from public.yeu_cau_ghi where request_id in ('67b00000-0000-0000-0000-0000000000a5', '67b00000-0000-0000-0000-0000000000a9')),
    'lỗi luật: không giữ yêu cầu';
  assert (select count(*) from public.nhat_ky where request_id = '67b00000-0000-0000-0000-0000000000a8') = 1, 'không đổi thật: vẫn một nhật ký';
end $$;

-- ═════════════ 6. Khác HST / không phải quản trị HST / chưa đăng nhập → 42501, không giữ yêu cầu ═════════════
do $$ declare u text; begin
  foreach u in array array['02', '03'] loop   -- QH2 (quản trị H2) · NV (nhân viên A)
    perform pg_temp.la(('00000000-0000-0000-0000-000000067b' || u)::uuid);
    assert pg_temp.ma(format('select public.dat_quyen_vai_tro(%L, %L, 5, %L, %L, %L)', gen_random_uuid(), '30000000-0000-0000-0000-000000067b01',
      'nhan_su', '{}', 'Đổi trái phép')) = '42501', u || ': đặt quyền vai H1';
    assert pg_temp.ma(format('select public.luu_vai_tro(%L, %L, 5, %L, %L, null, %L, true)', gen_random_uuid(), '30000000-0000-0000-0000-000000067b01',
      'x_x', 'X', 'Đổi trái phép')) = '42501', u || ': thêm vai H1';
    assert pg_temp.ma(format('select public.xoa_vai_tro(%L, %L, 5, %L, %L)', gen_random_uuid(), '30000000-0000-0000-0000-000000067b01',
      'nhan_su', 'Đổi trái phép')) = '42501', u || ': xoá vai H1';
    assert pg_temp.ma(format('select public.dat_quyen_rieng(%L, %L, %L, 5, %L, %L)', gen_random_uuid(), '20000000-0000-0000-0000-000000067b04',
      '10000000-0000-0000-0000-000000067b01', '{}', 'Đổi trái phép')) = '42501', u || ': quyền riêng ở A';
    perform set_config('role', 'none', true);
  end loop;
  perform pg_temp.la('00000000-0000-0000-0000-000000067b05');
  assert pg_temp.ma(format('select public.xoa_vai_tro(%L, %L, 5, %L, %L)', gen_random_uuid(), '30000000-0000-0000-0000-000000067b01',
    'nhan_su', 'Đổi trái phép')) = '42501/CHUA_DANG_NHAP', 'không hồ sơ: CHUA_DANG_NHAP';
  perform set_config('role', 'none', true);
  assert pg_temp.vm('30000000-0000-0000-0000-000000067b01') = 5, 'bị chặn: không thêm phiên bản';
  assert not exists (select 1 from public.yeu_cau_ghi where nhan_vien_id in ('20000000-0000-0000-0000-000000067b02', '20000000-0000-0000-0000-000000067b03')),
    'bị chặn: không giữ yêu cầu';
end $$;
reset role;

-- ═════════════ 7. Yêu cầu của tôi (cấp HST) + replay khi đã mất quyền ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ begin
  assert jsonb_array_length(public.yeu_cau_cua_toi(100) -> 'du_lieu') = 5, 'QH1 thấy 5 yêu cầu của mình (a1, a4, a6, a7, a8)';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000067b02');
do $$ begin
  assert jsonb_array_length(public.yeu_cau_cua_toi(100) -> 'du_lieu') = 0, 'QH2 không thấy yêu cầu của QH1';
end $$;
reset role;
-- B2 (soát K7b): dòng yeu_cau_ghi TRỐNG công ty (việc cấp HST) — quản trị thứ hai CÙNG HST không thấy dòng của QH1; QH1 thấy của mình
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000067b06', 'u67b6@t.local');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
  values ('20000000-0000-0000-0000-000000067b06', '30000000-0000-0000-0000-000000067b01', '00000000-0000-0000-0000-000000067b06', '67b-6', '2020-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000067b01', '20000000-0000-0000-0000-000000067b06');
do $$ begin
  assert (select count(*) from public.yeu_cau_ghi where nhan_vien_id = '20000000-0000-0000-0000-000000067b01' and cong_ty_id is null) = 4,
    'dữ liệu thử: QH1 có 4 dòng trống công ty (a1, a4, a7, a8)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000067b06');
do $$ begin
  assert (select count(*) from public.yeu_cau_ghi) = 0, 'quản trị thứ hai cùng HST: đọc thẳng bảng thấy 0 dòng';
  assert jsonb_array_length(public.yeu_cau_cua_toi(100) -> 'du_lieu') = 0, 'quản trị thứ hai cùng HST: yeu_cau_cua_toi = 0';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000067b02');
do $$ begin
  assert (select count(*) from public.yeu_cau_ghi) = 0, 'quản trị HST khác: đọc thẳng bảng thấy 0 dòng';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ begin
  assert (select count(*) from public.yeu_cau_ghi where cong_ty_id is null) = 4, 'QH1 đọc thẳng bảng thấy 4 dòng trống công ty của mình';
end $$;
reset role;
delete from public.quan_tri_he_sinh_thai where nhan_vien_id = '20000000-0000-0000-0000-000000067b01';
select pg_temp.la('00000000-0000-0000-0000-000000067b01');
do $$ begin
  assert pg_temp.ma($q$select public.dat_quyen_vai_tro('67b00000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-000000067b01', 1, 'nhan_su',
    '{"nhan_vien.xem": "cong_ty"}', 'Thu gọn quyền nhân sự')$q$) = '42501', 'mất quản trị HST: replay bị chặn';
end $$;
reset role;

rollback;
