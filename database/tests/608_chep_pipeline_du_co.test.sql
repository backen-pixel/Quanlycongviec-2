-- Kiểm 608 (T-500, soát bù PR #29: SB29-d5): sao_chep_pipeline chép ĐỦ cờ giai đoạn, kể cả tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, giai_doan_tt.
--   Trước 608 (đỏ): hàm chỉ chép tới tao_san_xuat / so_ngay_truoc_lap (292) — pipeline chép sang công ty mới mất cổng "thu đủ tiền trước khi giao hàng",
--   cờ bàn giao Lắp đặt, đóng hết việc, đồng bộ deal và giai đoạn tóm tắt. Sau 608: chép cả đường tạo mới lẫn đường chép đè (cập nhật giai đoạn đã có).
--   01 QT (quản trị công ty + HST). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000608001', 'u608-01@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000608a01', 'h-608', 'H608');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000608c01', '30000000-0000-0000-0000-000000608a01', 'ct608', 'Công ty 608');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000608c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000608a01' and k.ma in ('kinh_doanh', 'san_xuat', 'vc_lap_dat') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000608001', '30000000-0000-0000-0000-000000608a01', '00000000-0000-0000-0000-000000608001', 'NV608 01', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000608001', '10000000-0000-0000-0000-000000608c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000608a01', '20000000-0000-0000-0000-000000608001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000608c01');
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000608a01' and ma in ('san_xuat', 'ldvc');
insert into t select 'pl_sx', id from public.module_pipeline where module_id = pg_temp.v('m_san_xuat') and cong_ty_id is null and khu_vuc_id is null and phan_loai is null and dang_hoat_dong;
insert into t select 'pl_ld', id from public.module_pipeline where module_id = pg_temp.v('m_ldvc') and cong_ty_id is null and khu_vuc_id is null and phan_loai is null and dang_hoat_dong;

-- giá trị một cột của giai đoạn thứ n (theo thu_tu) trong pipeline (text, 'null' nếu trống); các cột chép giữ nguyên thu_tu
create function pg_temp.co(p_pl text, p_n int, p_cot text) returns text language sql security definer as $$
  select coalesce(to_jsonb(b) ->> p_cot, 'null') from (select * from public.module_buoc where pipeline_id = pg_temp.v(p_pl) and dang_hoat_dong
    order by thu_tu offset p_n - 1 limit 1) b $$;
-- đặt cờ cho giai đoạn thứ n của pipeline nguồn
create function pg_temp.dat(p_pl text, p_n int, p_set text) returns void language plpgsql security definer as $$
begin
  execute format('update public.module_buoc set %s where id = (select id from public.module_buoc where pipeline_id = %L and dang_hoat_dong order by thu_tu offset %s limit 1)',
                 p_set, pg_temp.v(p_pl), p_n - 1);
end $$;
grant execute on function pg_temp.co(text, int, text), pg_temp.dat(text, int, text) to authenticated;

do $$ begin
  assert (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('pl_sx') and dang_hoat_dong) >= 3
     and (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('pl_ld') and dang_hoat_dong) >= 3, 'tiền đề: hai pipeline mặc định có ≥ 3 giai đoạn';
end $$;
-- cờ ở pipeline nguồn (bằng quyền gốc; trên giao diện đặt qua dat_co_buoc_erp / luu_giai_doan_tt)
select pg_temp.dat('pl_sx', 2, 'tao_ldvc = true, dong_het_viec = true, giai_doan_tt = 2');
select pg_temp.dat('pl_sx', 3, 'giai_doan_tt = 4');
select pg_temp.dat('pl_ld', 1, 'cong_giao_hang = true');
select pg_temp.dat('pl_ld', 2, $$dong_bo_crm = 'xong_lap', dong_het_viec = true, giai_doan_tt = 3$$);

-- ── Chép lần đầu (tạo pipeline + giai đoạn mới) ──
select pg_temp.la('00000000-0000-0000-0000-000000608001');
do $$ begin
  insert into t values ('sx_ct', public.sao_chep_pipeline(pg_temp.v('pl_sx'), pg_temp.v('ct'), null, 'Sản xuất 608'));
  insert into t values ('ld_ct', public.sao_chep_pipeline(pg_temp.v('pl_ld'), pg_temp.v('ct'), null, 'Lắp đặt 608'));
  assert pg_temp.co('sx_ct', 2, 'tao_ldvc') = 'true' and pg_temp.co('sx_ct', 2, 'dong_het_viec') = 'true', 'chép tao_ldvc / dong_het_viec (Sản xuất)';
  assert pg_temp.co('sx_ct', 2, 'giai_doan_tt') = '2' and pg_temp.co('sx_ct', 3, 'giai_doan_tt') = '4', 'chép giai_doan_tt (Sản xuất)';
  assert pg_temp.co('ld_ct', 1, 'cong_giao_hang') = 'true', 'chép cong_giao_hang — cổng thu đủ tiền trước giao hàng (Lắp đặt)';
  assert pg_temp.co('ld_ct', 2, 'dong_bo_crm') = 'xong_lap' and pg_temp.co('ld_ct', 2, 'dong_het_viec') = 'true' and pg_temp.co('ld_ct', 2, 'giai_doan_tt') = '3', 'chép dong_bo_crm / dong_het_viec / giai_doan_tt (Lắp đặt)';
  -- giai đoạn không đặt cờ thì vẫn tắt / trống
  assert pg_temp.co('sx_ct', 1, 'tao_ldvc') = 'false' and pg_temp.co('ld_ct', 2, 'cong_giao_hang') = 'false' and pg_temp.co('sx_ct', 1, 'giai_doan_tt') = 'null', 'cờ không đặt giữ nguyên tắt / trống';
end $$;

-- ── Chép đè lên pipeline đã có (đường cập nhật): nguồn đổi cờ → đích theo ──
reset role;
select pg_temp.dat('pl_sx', 2, 'tao_ldvc = false, dong_het_viec = false, giai_doan_tt = null');
select pg_temp.dat('pl_sx', 1, 'tao_ldvc = true');
select pg_temp.dat('pl_ld', 1, 'cong_giao_hang = false');
select pg_temp.dat('pl_ld', 3, 'cong_giao_hang = true');
select pg_temp.la('00000000-0000-0000-0000-000000608001');
do $$ begin
  perform public.sao_chep_pipeline(pg_temp.v('pl_sx'), pg_temp.v('ct'), null, null);
  perform public.sao_chep_pipeline(pg_temp.v('pl_ld'), pg_temp.v('ct'), null, null);
  assert pg_temp.co('sx_ct', 1, 'tao_ldvc') = 'true' and pg_temp.co('sx_ct', 2, 'tao_ldvc') = 'false' and pg_temp.co('sx_ct', 2, 'dong_het_viec') = 'false'
     and pg_temp.co('sx_ct', 2, 'giai_doan_tt') = 'null', 'chép đè cập nhật tao_ldvc / dong_het_viec / giai_doan_tt';
  assert pg_temp.co('ld_ct', 1, 'cong_giao_hang') = 'false' and pg_temp.co('ld_ct', 3, 'cong_giao_hang') = 'true', 'chép đè cập nhật cong_giao_hang';
  assert pg_temp.co('ld_ct', 2, 'dong_bo_crm') = 'xong_lap', 'chép đè giữ dong_bo_crm';
end $$;

reset role;
do $$ begin
  assert not has_function_privilege('anon', 'public.sao_chep_pipeline(uuid, uuid, uuid, text)', 'execute'), 'anon không gọi được';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.sao_chep_pipeline(uuid, uuid, uuid, text)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
