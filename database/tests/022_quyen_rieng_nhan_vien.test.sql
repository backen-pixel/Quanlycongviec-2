-- Kiểm 022: quyền riêng từng người — thêm / bớt so với vai trò, chỉ quản lý HST đặt, Quản lý công ty không bị bớt. ROLLBACK.
begin;

-- 595 K7b: 4 cửa đổi ma trận quyền đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký 594 cho test này:
-- mỗi lần gọi một request_id mới, version = phiên bản ma trận hiện tại của HST (đọc bỏ qua RLS). Luật 594 được kiểm y như trước.
create function pg_temp.k7_vm(p_hst uuid) returns int language sql security definer as $k7$
  select coalesce(max(so_phien_ban), 0) from public.ma_tran_phien_ban where he_sinh_thai_id = p_hst $k7$;
create function pg_temp.luu_vai_tro(p_hst uuid, p_ma text, p_ten text, p_mo_ta text default null, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.luu_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_ten, p_mo_ta, p_ly_do); end $k7$;
create function pg_temp.dat_quyen_vai_tro(p_hst uuid, p_ma text, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.dat_quyen_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_quyen, p_ly_do); end $k7$;
create function pg_temp.xoa_vai_tro(p_hst uuid, p_ma text, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.xoa_vai_tro(gen_random_uuid(), p_hst, pg_temp.k7_vm(p_hst), p_ma, p_ly_do); end $k7$;
create function pg_temp.dat_quyen_rieng(p_nv uuid, p_cong_ty uuid, p_quyen jsonb, p_ly_do text default null) returns void
language plpgsql as $k7$ begin perform public.dat_quyen_rieng(gen_random_uuid(), p_nv, p_cong_ty,
  pg_temp.k7_vm((select he_sinh_thai_id from public.cong_ty where id = p_cong_ty)), p_quyen, p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- AD = quản lý HST · QT = Quản lý công ty · NS = Nhân sự · N1, N2 = nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000220' || x)::uuid, 'u22' || x || '@t.local'
from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000022a01', 'h-022', 'H22');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000022a01', '30000000-0000-0000-0000-000000022a01', 'A22', 'A22');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000220' || x)::uuid, '30000000-0000-0000-0000-000000022a01', ('00000000-0000-0000-0000-0000000220' || x)::uuid, '22-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000022001', '10000000-0000-0000-0000-000000022a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000022002', '10000000-0000-0000-0000-000000022a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000022003', '10000000-0000-0000-0000-000000022a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000022004', '10000000-0000-0000-0000-000000022a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000022005', '10000000-0000-0000-0000-000000022a01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000022a01', '20000000-0000-0000-0000-000000022001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000022a01' and ma = 'crm';

-- ── Nhân sự không đặt được quyền riêng (chống tự nâng quyền) ──
select pg_temp.la('00000000-0000-0000-0000-000000022003');
do $$ begin
  begin perform pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000022004', '10000000-0000-0000-0000-000000022a01', '{"nhan_vien.sua": "cong_ty"}');
    raise exception 'LỖI: nhân sự đặt quyền riêng'; exception when insufficient_privilege then null; end;
end $$;

-- ── Quản lý HST: N1 (…004) thêm sửa hồ sơ, bớt tạo CRM; QT (…002) bị bớt xem CRM nhưng vẫn toàn quyền ──
select pg_temp.la('00000000-0000-0000-0000-000000022001');
do $$ begin
  begin perform pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000022004', '10000000-0000-0000-0000-000000022a01', '{"to_chuc.sua": "phong_ban"}');
    raise exception 'LỖI: quyền cấp công ty nhận phạm vi phòng ban'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000022004', '10000000-0000-0000-0000-000000022a01', '{"khong.co": "cong_ty"}');
    raise exception 'LỖI: mã quyền lạ'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000022004', '10000000-0000-0000-0000-000000022a01',
    '{"nhan_vien.sua": "cong_ty", "crm.tao": null}', 'Thử ma trận 366');
  perform pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000022002', '10000000-0000-0000-0000-000000022a01', '{"crm.xem": null}', 'Thử ma trận 366');
  assert (select count(*) from public.quyen_rieng where cong_ty_id = '10000000-0000-0000-0000-000000022a01') = 3, '3 dòng quyền riêng';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000022004');
do $$ begin
  assert public.co_quyen('10000000-0000-0000-0000-000000022a01', 'nhan_vien.sua'), 'N1 được thêm quyền sửa hồ sơ';
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000022005', 'nhan_vien.sua'), 'sửa được hồ sơ đồng nghiệp (toàn công ty)';
  assert not public.co_quyen('10000000-0000-0000-0000-000000022a01', 'crm.tao'), 'N1 bị bớt quyền tạo CRM';
  assert public.co_quyen('10000000-0000-0000-0000-000000022a01', 'crm.xem'), 'quyền khác của vai trò vẫn còn';
  assert exists (select 1 from public.quyen_cua_toi() where quyen = 'nhan_vien.sua'), 'menu web nhận quyền thêm';
  begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000022a01', (select v from t where k = 'crm'), '{"tieu_de": "x"}');
    raise exception 'LỖI: tạo CRM khi bị bớt quyền'; exception when insufficient_privilege then null; end;
  assert (select count(*) from public.quyen_rieng) = 3, 'thấy quyền riêng của người mình xem được hồ sơ (cả công ty)';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000022005');
do $$ begin
  assert not public.co_quyen('10000000-0000-0000-0000-000000022a01', 'nhan_vien.sua'), 'N2 không bị ảnh hưởng';
  assert public.co_quyen('10000000-0000-0000-0000-000000022a01', 'crm.tao'), 'N2 vẫn tạo được CRM';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000022002');
do $$ begin
  assert public.co_quyen('10000000-0000-0000-0000-000000022a01', 'crm.xem'), 'Quản lý công ty không bị bớt quyền';
end $$;

-- ── Bỏ hết quyền riêng → về đúng vai trò; có nhật ký ──
select pg_temp.la('00000000-0000-0000-0000-000000022001');
select pg_temp.dat_quyen_rieng('20000000-0000-0000-0000-000000022004', '10000000-0000-0000-0000-000000022a01', '{}', 'Thử ma trận 366');
select pg_temp.la('00000000-0000-0000-0000-000000022004');
do $$ begin
  assert not public.co_quyen('10000000-0000-0000-0000-000000022a01', 'nhan_vien.sua'), 'về vai trò: hết quyền sửa';
  assert public.co_quyen('10000000-0000-0000-0000-000000022a01', 'crm.tao'), 'về vai trò: tạo CRM lại được';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'quyen_rieng' and nhan_vien_id = '20000000-0000-0000-0000-000000022004') = 4,
    'thêm 2 + bỏ 2 đều có nhật ký (' || (select count(*) from public.nhat_ky where bang = 'quyen_rieng' and nhan_vien_id = '20000000-0000-0000-0000-000000022004') || ')';
end $$;

select 'TAT CA KIEM DAT' as ket_qua;
rollback;
