-- Kiểm 461: thu không vượt còn phải thu của deal (K2), xoá khoản thu giữ đủ dấu vết (K3), sửa đợt có nhật ký trước / sau (K4),
--   Công nợ cộng hoá đơn giảm = còn phải thu của tab Tiền.
--   Deal hoá đơn 11.000.000 (gồm thuế) + hoá đơn giảm −2.000.000 → còn phải thu 9.000.000.
--   01 AD (quản trị, xem tiền + chốt) · 02 NV phụ trách (xem tiền, KHÔNG chốt) · 03 N2 tham gia (không xem tiền) · 04 X (HST khác). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
-- 'CHAN' = bị chặn vì quyền (42501); lỗi khác trả nguyên văn; không lỗi trả 'OK'.
create function pg_temp.thu(p_hd uuid, p_tien numeric) returns text language plpgsql as $$
begin perform public.ghi_khoan_thu(p_hd, jsonb_build_object('so_tien', p_tien)); return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.xoa(p_id uuid) returns text language plpgsql as $$
begin perform public.dao_khoan_thu(p_id, 'Ghi nhầm khoản thu'); return 'OK';   -- 560: xoá thành đảo
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.dot(p_the uuid, p_ds jsonb) returns text language plpgsql as $$
begin perform public.luu_dot_tt(p_the, p_ds); return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.cong_no(p_ct uuid) returns numeric language sql as $$
  select coalesce(sum((x ->> 'con_no')::numeric), 0) from jsonb_array_elements(public.ds_chung_tu(p_ct, 'hoa_don', '{"con_no": true}')) x $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000004610' || x)::uuid, 'u461' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000461a01', 'h-461', 'H461'), ('30000000-0000-0000-0000-000000461a02', 'h-461b', 'H461b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000461c01', '30000000-0000-0000-0000-000000461a01', 'ct461a', 'Công ty 461A'),
  ('10000000-0000-0000-0000-000000461c02', '30000000-0000-0000-0000-000000461a02', 'ct461x', 'Công ty 461X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000004610' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000461a02' else '30000000-0000-0000-0000-000000461a01' end::uuid,
  ('00000000-0000-0000-0000-0000004610' || x)::uuid, 'NV461 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000461001', '10000000-0000-0000-0000-000000461c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000461002', '10000000-0000-0000-0000-000000461c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000461003', '10000000-0000-0000-0000-000000461c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000461004', '10000000-0000-0000-0000-000000461c02', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000461a01', '20000000-0000-0000-0000-000000461001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000461a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
grant execute on function pg_temp.thu(uuid, numeric), pg_temp.xoa(uuid), pg_temp.dot(uuid, jsonb), pg_temp.cong_no(uuid) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000461c01');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000461a01' and ma = 'crm';

-- ── AD: deal giao NV (N2 tham gia), hoá đơn 11.000.000; đợt Cọc 5 tr (quá hạn) + Còn lại 6 tr ──
select pg_temp.la('00000000-0000-0000-0000-000000461001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị E", "phu_trach_id": "20000000-0000-0000-0000-000000461002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000461003'::uuid]);
  perform public.luu_dong_ban_ghi(pg_temp.v('deal'), '[{"ten": "Tủ bếp", "so_luong": 1, "don_gia": 10000000, "thue": 10}]');
  insert into t values ('hd', public.chuyen_chung_tu(public.chuyen_chung_tu(public.tao_bao_gia(pg_temp.v('deal')))));
  assert pg_temp.dot(pg_temp.v('deal'), jsonb_build_array(jsonb_build_object('ten', 'Cọc', 'so_tien', 5000000, 'han', current_date - 3),
    jsonb_build_object('ten', 'Còn lại', 'so_tien', 6000000, 'han', current_date + 30))) = 'OK', 'lưu đợt';
end $$;
reset role;
insert into t select 'coc', id from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal') and ten = 'Cọc';
create temp table dot_cu as select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'so_tien', so_tien, 'han', han) order by thu_tu) v
  from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal');
grant select on dot_cu to authenticated;

-- ── K4: nhật ký đợt — có đổi mới ghi; trước / sau đủ tên, số tiền, hạn ──
do $$ declare v_n int; begin
  v_n := (select count(*) from public.nhat_ky where bang = 'ban_ghi_dot_tt' and ban_ghi_id = pg_temp.v('deal')::text);
  assert v_n = 1, 'lần đầu: 1 dòng, có ' || v_n;
  assert (select truoc -> 'dot' = '[]' and jsonb_array_length(sau -> 'dot') = 2 and (sau -> 'dot' -> 0 ->> 'so_tien')::numeric = 5000000
          from public.nhat_ky where bang = 'ban_ghi_dot_tt' and ban_ghi_id = pg_temp.v('deal')::text), 'trước rỗng, sau 2 đợt';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000461001');
do $$ declare v jsonb := (select v from dot_cu); begin
  assert pg_temp.dot(pg_temp.v('deal'), v) = 'OK', 'lưu y nguyên';
  assert pg_temp.dot(pg_temp.v('deal'), jsonb_set(v, '{0,so_tien}', '4000000')) = 'OK', 'đổi Cọc 5 → 4 tr';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where bang = 'ban_ghi_dot_tt' and ban_ghi_id = pg_temp.v('deal')::text) = 2, 'lưu y nguyên không ghi; đổi thì ghi';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_dot_tt' and ban_ghi_id = pg_temp.v('deal')::text
                 and (truoc -> 'dot' -> 0 ->> 'so_tien')::numeric = 5000000 and (sau -> 'dot' -> 0 ->> 'so_tien')::numeric = 4000000
                 and sau -> 'dot' -> 0 ->> 'han' = (current_date - 3)::text), 'trước 5 tr / sau 4 tr, có hạn';
end $$;
-- Hoá đơn giảm −2.000.000 (như 425 lập) → còn phải thu deal 9.000.000, hoá đơn gốc vẫn còn nợ 11.000.000
insert into public.chung_tu (id, he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai, tong_truoc_thue, tong_tien)
values ('60000000-0000-0000-0000-000000461e01', '30000000-0000-0000-0000-000000461a01', pg_temp.v('a'), pg_temp.v('deal'), 'hoa_don', 46101, 'da_thu', -2000000, -2000000);

-- ── K2: AD thu 3 tr (đợt Cọc), rồi thu 7 tr → vượt còn phải thu của deal (còn 6 tr) dù hoá đơn gốc còn 8 tr; Công nợ = tab Tiền ──
select pg_temp.la('00000000-0000-0000-0000-000000461001');
do $$ declare v jsonb; begin
  insert into t values ('k1', public.ghi_khoan_thu(pg_temp.v('hd'), jsonb_build_object('so_tien', 3000000, 'dot_id', pg_temp.v('coc'),
    'hinh_thuc', 'tien_mat', 'ngay', current_date - 1, 'ghi_chu', 'Cọc tiền mặt')));
  assert pg_temp.thu(pg_temp.v('hd'), 7000000) like 'Thu vượt số còn phải thu của deal (còn 6%000%000 đ, đã trừ hoá đơn giảm)', 'K2: ' || pg_temp.thu(pg_temp.v('hd'), 7000000);
  assert pg_temp.thu('60000000-0000-0000-0000-000000461e01', 1000) like 'Thu vượt số còn nợ của hoá đơn%', 'hoá đơn giảm không nhận thu';
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'con_phai_thu')::numeric = 6000000 and pg_temp.cong_no(pg_temp.v('a')) = 6000000,
    'Công nợ = tab Tiền: ' || pg_temp.cong_no(pg_temp.v('a')) || ' / ' || v::text;
  assert pg_temp.thu(pg_temp.v('hd'), 6000000) = 'OK', 'thu đúng số còn lại';
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'con_phai_thu')::numeric = 0 and pg_temp.cong_no(pg_temp.v('a')) = 0, 'hết nợ ở cả hai màn: ' || pg_temp.cong_no(pg_temp.v('a'));
  assert pg_temp.thu(pg_temp.v('hd'), 1000) like 'Thu vượt số còn phải thu của deal (còn 0 đ%', 'không thu dư';
end $$;

-- ── NV (xem tiền, không chốt): không thu, không xoá ──
select pg_temp.la('00000000-0000-0000-0000-000000461002');
do $$ begin
  assert pg_temp.thu(pg_temp.v('hd'), 1000) = 'CHAN' and pg_temp.xoa(pg_temp.v('k1')) = 'CHAN', 'NV không chốt';
end $$;
-- ── N2 (không xem tiền): không thu / xoá / sửa đợt; Công nợ trống; không đọc nhật ký tiền ──
select pg_temp.la('00000000-0000-0000-0000-000000461003');
do $$ begin
  assert pg_temp.thu(pg_temp.v('hd'), 1000) = 'CHAN' and pg_temp.xoa(pg_temp.v('k1')) = 'CHAN'
     and pg_temp.dot(pg_temp.v('deal'), '[]') = 'CHAN', 'N2 bị chặn';
  assert public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}') = '[]', 'N2 không thấy công nợ';
  assert not exists (select 1 from public.nhat_ky where bang in ('khoan_thu', 'ban_ghi_dot_tt')), 'N2 không đọc nhật ký tiền';
end $$;
-- ── X (HST khác): bị chặn, không thấy gì ──
select pg_temp.la('00000000-0000-0000-0000-000000461004');
do $$ begin
  assert pg_temp.thu(pg_temp.v('hd'), 1000) = 'CHAN' and pg_temp.xoa(pg_temp.v('k1')) = 'CHAN'
     and pg_temp.dot(pg_temp.v('deal'), '[]') = 'CHAN', 'X bị chặn';
  assert public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}') = '[]', 'X không thấy công nợ công ty A';
  assert not exists (select 1 from public.nhat_ky where bang in ('khoan_thu', 'ban_ghi_dot_tt')), 'X không đọc nhật ký tiền';
end $$;

-- ── K3 (560: đảo thay xoá): AD đảo khoản thu 3 tr → nhật ký giữ số tiền, ngày, hình thức, đợt, hoá đơn của dòng gốc ──
select pg_temp.la('00000000-0000-0000-0000-000000461001');
do $$ begin assert pg_temp.xoa(pg_temp.v('k1')) = 'OK', 'AD đảo'; end $$;
reset role;
do $$ declare k jsonb; begin
  select truoc into k from public.nhat_ky where bang = 'khoan_thu' and hanh_dong = 'INSERT' and truoc ->> 'khoan_goc' = pg_temp.v('k1')::text;
  assert (k ->> 'so_tien')::numeric = 3000000 and k ->> 'ngay' = (current_date - 1)::text and k ->> 'hinh_thuc' = 'tien_mat'
     and k ->> 'dot' = 'Cọc' and (k ->> 'dot_id')::uuid = pg_temp.v('coc') and (k ->> 'hoa_don')::uuid = pg_temp.v('hd')
     and k ->> 'ma_hoa_don' like 'HD-%' and k ->> 'ghi_chu' = 'Cọc tiền mặt' and k ->> 'nguoi_tao' = '20000000-0000-0000-0000-000000461001',
    'K3 nhật ký đủ: ' || coalesce(k::text, 'không có');
  assert (select sau ->> 'hoa_don' from public.nhat_ky where bang = 'khoan_thu' and hanh_dong = 'INSERT' and truoc ->> 'khoan_goc' = pg_temp.v('k1')::text)
    = pg_temp.v('hd')::text, 'sau giữ {hoa_don} như cũ';
  assert exists (select 1 from public.khoan_thu where id = pg_temp.v('k1'))
     and exists (select 1 from public.khoan_thu where dao_cua_id = pg_temp.v('k1') and so_tien = -3000000), 'dòng gốc còn, có dòng đảo −3 tr';
  assert (select prosecdef and proconfig = array['search_path=""'] from pg_proc where oid = 'public.ghi_khoan_thu(uuid, jsonb)'::regprocedure), 'definer + search_path rỗng';
  assert not has_function_privilege('anon', 'public.ghi_khoan_thu(uuid, jsonb)', 'execute') and not has_function_privilege('anon', 'public.dao_khoan_thu(uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.luu_dot_tt(uuid, jsonb, text)', 'execute') and not has_function_privilege('anon', 'public.ds_chung_tu(uuid, text, jsonb)', 'execute')
     and has_function_privilege('authenticated', 'public.dao_khoan_thu(uuid, text)', 'execute'), 'quyền gọi hàm';
end $$;

rollback;
