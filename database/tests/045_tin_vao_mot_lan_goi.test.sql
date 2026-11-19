-- Kiểm 045: khach_can_ten_nhieu (chỉ khách mới, Trang đang bật, kèm token); ghi_tin_vao ghi tin + tên + báo xong,
-- lỗi thì hẹn lại như tin_vao_xong; người dùng không gọi được. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000045001', 'u45@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000045a01', 'h-045', 'H45');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000045001', '30000000-0000-0000-0000-000000045a01', '00000000-0000-0000-0000-000000045001', '45-01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
select '20000000-0000-0000-0000-000000045001', id, 'quan_tri', '2024-01-01' from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000045a01' and loai = 'chung';
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id, dang_bat)
select ('70000000-0000-0000-0000-000000045a0' || n)::uuid, '30000000-0000-0000-0000-000000045a01', c.id, 'facebook', '45450' || n, 'Trang 45-' || n, m.id, n = 1
from public.cong_ty c, public.module m, unnest(array[1, 2]) n
where c.he_sinh_thai_id = '30000000-0000-0000-0000-000000045a01' and c.loai = 'chung' and m.he_sinh_thai_id = c.he_sinh_thai_id and m.ma = 'marketing';
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000045a01', 'v1:tok-1'), ('70000000-0000-0000-0000-000000045a02', 'v1:tok-2');
insert into public.tin_vao (kenh, tai_khoan, du_lieu, ma_su_kien) values
  ('facebook', '454501', '{}', 'e45-1'), ('facebook', '454501', '{}', 'e45-2'), ('facebook', '454502', '{}', 'e45-3');
create temp table t (k text primary key, v bigint);
grant all on t to service_role;
insert into t select 'id' || row_number() over (order by id), id from public.tin_vao where ma_su_kien like 'e45-%';

select pg_temp.may();
do $$ declare r jsonb; i1 bigint := (select v from t where k = 'id1'); i3 bigint := (select v from t where k = 'id3'); begin
  -- khách mới (Trang bật) → token; Trang tắt → không
  r := public.khach_can_ten_nhieu('[{"kenh":"facebook","tai_khoan":"454501","ma":"psid-a"},{"kenh":"facebook","tai_khoan":"454501","ma":"psid-a"},
                                    {"kenh":"facebook","tai_khoan":"454502","ma":"psid-x"}]');
  assert jsonb_array_length(r) = 1 and r -> 0 ->> 'token' = 'v1:tok-1', 'một khách mới, bỏ trùng, bỏ Trang tắt';
  assert public.khach_can_ten_nhieu('"rac"') = '[]', 'không phải danh sách';
  -- ghi tin + tên + xong (một lần gọi)
  update public.tin_vao set trang_thai = 'dang_chay', so_lan_thu = 1 where id = i1;
  r := public.ghi_tin_vao(i1, jsonb_build_object('p_kenh', 'facebook', 'p_tai_khoan', '454501', 'p_ma_khach', 'psid-a', 'p_ten_khach', 'Nguyễn Lan',
        'p_chieu', 'vao', 'p_ma_tin', 'm.1', 'p_noi_dung', 'Báo giá', 'p_tep', '[]'::jsonb, 'p_luc', now()), true, null);
  assert r ->> 'loi' is null and (r ->> 'tin_moi')::boolean, 'ghi được';
  assert (select trang_thai from public.tin_vao where id = i1) = 'xong', 'báo xong';
  assert (select ten_hien_thi = 'Nguyễn Lan' and thu_ten_luc is not null from public.doi_tac_kenh where ma = 'psid-a'), 'ghi tên + đã hỏi';
  assert jsonb_array_length(public.khach_can_ten_nhieu('[{"kenh":"facebook","tai_khoan":"454501","ma":"psid-a"}]')) = 0, 'khách đã có: không hỏi lại';
  -- ghi lỗi (Trang tắt) → hẹn lại, không mất tin
  update public.tin_vao set trang_thai = 'dang_chay', so_lan_thu = 1 where id = i3;
  r := public.ghi_tin_vao(i3, jsonb_build_object('p_kenh', 'facebook', 'p_tai_khoan', '454502', 'p_ma_khach', 'psid-x', 'p_chieu', 'vao', 'p_ma_tin', 'm.x'));
  assert r ->> 'loi' like 'Chưa kết nối%', 'báo lỗi';
  assert (select trang_thai = 'cho' and loi like 'Chưa kết nối%' and chay_luc > now() from public.tin_vao where id = i3), 'hẹn lại như tin_vao_xong';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000045001');
do $$ begin
  begin perform public.khach_can_ten_nhieu('[]'); raise exception 'LỖI: người dùng lấy được token'; exception when insufficient_privilege then null; end;
  begin perform public.ghi_tin_vao(1, '{}'); raise exception 'LỖI: người dùng ghi tin'; exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
