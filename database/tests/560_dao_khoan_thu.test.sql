-- Kiểm 560: khoản thu sai thì ĐẢO (dòng âm trỏ dòng gốc, lý do ≥ 10 ký tự), không sửa / xoá được; huỷ hoá đơn khi đã đảo hết; người không chốt và HST khác bị chặn.
--   Dựng như test 461 (chép từ test 532 cũ, 532 đã bị 560 thay). ROLLBACK.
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
create function pg_temp.dao(p_id uuid) returns text language plpgsql as $$
begin perform public.dao_khoan_thu(p_id, 'Ghi nhầm khoản thu'); return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.dot(p_the uuid, p_ds jsonb) returns text language plpgsql as $$
begin perform public.luu_dot_tt(p_the, p_ds); return 'OK';
exception when insufficient_privilege then return 'CHAN'; when others then return sqlerrm; end $$;
create function pg_temp.cong_no(p_ct uuid) returns numeric language sql as $$
  select coalesce(sum((x ->> 'con_no')::numeric), 0) from jsonb_array_elements(public.ds_chung_tu(p_ct, 'hoa_don', '{"con_no": true}')) x $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000005320' || x)::uuid, 'u532' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000532a01', 'h-532', 'H532'), ('30000000-0000-0000-0000-000000532a02', 'h-532b', 'H532b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000532c01', '30000000-0000-0000-0000-000000532a01', 'ct532a', 'Công ty 532A'),
  ('10000000-0000-0000-0000-000000532c02', '30000000-0000-0000-0000-000000532a02', 'ct532x', 'Công ty 532X');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) select
  ('20000000-0000-0000-0000-0000005320' || x)::uuid, case when x = '04' then '30000000-0000-0000-0000-000000532a02' else '30000000-0000-0000-0000-000000532a01' end::uuid,
  ('00000000-0000-0000-0000-0000005320' || x)::uuid, 'NV532 ' || x, '2024-01-01'
  from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000532001', '10000000-0000-0000-0000-000000532c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000532002', '10000000-0000-0000-0000-000000532c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000532003', '10000000-0000-0000-0000-000000532c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000532004', '10000000-0000-0000-0000-000000532c02', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000532a01', '20000000-0000-0000-0000-000000532001');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000532a01' and vai_tro = 'nhan_vien' and quyen = 'crm.chot';

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
grant execute on function pg_temp.thu(uuid, numeric), pg_temp.dao(uuid), pg_temp.dot(uuid, jsonb), pg_temp.cong_no(uuid) to authenticated;
insert into t values ('a', '10000000-0000-0000-0000-000000532c01');
insert into t select 'm_crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000532a01' and ma = 'crm';

-- ── AD: deal giao NV (N2 tham gia), hoá đơn 11.000.000; đợt Cọc 5 tr (quá hạn) + Còn lại 6 tr ──
select pg_temp.la('00000000-0000-0000-0000-000000532001');
do $$ begin
  insert into t values ('deal', public.tao_ban_ghi(pg_temp.v('a'), pg_temp.v('m_crm'),
    '{"tieu_de": "Bếp nhà chị E", "phu_trach_id": "20000000-0000-0000-0000-000000532002"}'));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('deal'), array['20000000-0000-0000-0000-000000532003'::uuid]);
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
select pg_temp.la('00000000-0000-0000-0000-000000532001');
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
values ('60000000-0000-0000-0000-000000532e01', '30000000-0000-0000-0000-000000532a01', pg_temp.v('a'), pg_temp.v('deal'), 'hoa_don', 53201, 'da_thu', -2000000, -2000000);

-- ── K2: AD thu 3 tr (đợt Cọc), rồi thu 7 tr → vượt còn phải thu của deal (còn 6 tr) dù hoá đơn gốc còn 8 tr; Công nợ = tab Tiền ──
select pg_temp.la('00000000-0000-0000-0000-000000532001');
do $$ declare v jsonb; begin
  insert into t values ('k1', public.ghi_khoan_thu(pg_temp.v('hd'), jsonb_build_object('so_tien', 3000000, 'dot_id', pg_temp.v('coc'),
    'hinh_thuc', 'tien_mat', 'ngay', current_date - 1, 'ghi_chu', 'Cọc tiền mặt')));
  assert pg_temp.thu(pg_temp.v('hd'), 7000000) like 'Thu vượt số còn phải thu của deal (còn 6%000%000 đ, đã trừ hoá đơn giảm)', 'K2: ' || pg_temp.thu(pg_temp.v('hd'), 7000000);
  assert pg_temp.thu('60000000-0000-0000-0000-000000532e01', 1000) like 'Thu vượt số còn nợ của hoá đơn%', 'hoá đơn giảm không nhận thu';
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'con_phai_thu')::numeric = 6000000 and pg_temp.cong_no(pg_temp.v('a')) = 6000000,
    'Công nợ = tab Tiền: ' || pg_temp.cong_no(pg_temp.v('a')) || ' / ' || v::text;
  assert pg_temp.thu(pg_temp.v('hd'), 6000000) = 'OK', 'thu đúng số còn lại';
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'con_phai_thu')::numeric = 0 and pg_temp.cong_no(pg_temp.v('a')) = 0, 'hết nợ ở cả hai màn: ' || pg_temp.cong_no(pg_temp.v('a'));
  assert pg_temp.thu(pg_temp.v('hd'), 1000) like 'Thu vượt số còn phải thu của deal (còn 0 đ%', 'không thu dư';
end $$;

-- ── NV (xem tiền, không chốt): không thu, không xoá ──
select pg_temp.la('00000000-0000-0000-0000-000000532002');
do $$ begin
  assert pg_temp.thu(pg_temp.v('hd'), 1000) = 'CHAN' and pg_temp.dao(pg_temp.v('k1')) = 'CHAN', 'NV không chốt: không thu, không đảo';
end $$;
-- ── N2 (không xem tiền): không thu / xoá / sửa đợt; Công nợ trống; không đọc nhật ký tiền ──
select pg_temp.la('00000000-0000-0000-0000-000000532003');
do $$ begin
  assert pg_temp.thu(pg_temp.v('hd'), 1000) = 'CHAN' and pg_temp.dao(pg_temp.v('k1')) = 'CHAN'
     and pg_temp.dot(pg_temp.v('deal'), '[]') = 'CHAN', 'N2 bị chặn';
  assert public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}') = '[]', 'N2 không thấy công nợ';
  assert not exists (select 1 from public.nhat_ky where bang in ('khoan_thu', 'ban_ghi_dot_tt')), 'N2 không đọc nhật ký tiền';
end $$;
-- ── X (HST khác): bị chặn, không thấy gì ──
select pg_temp.la('00000000-0000-0000-0000-000000532004');
do $$ begin
  assert pg_temp.thu(pg_temp.v('hd'), 1000) = 'CHAN' and pg_temp.dao(pg_temp.v('k1')) = 'CHAN'
     and pg_temp.dot(pg_temp.v('deal'), '[]') = 'CHAN', 'X bị chặn';
  assert public.ds_chung_tu(pg_temp.v('a'), 'hoa_don', '{"con_no": true}') = '[]', 'X không thấy công nợ công ty A';
  assert not exists (select 1 from public.nhat_ky where bang in ('khoan_thu', 'ban_ghi_dot_tt')), 'X không đọc nhật ký tiền';
end $$;

-- ── 560: AD đảo khoản thu k1 (3 tr, đợt Cọc) ──
reset role;
insert into t select 'k6', id from public.khoan_thu where chung_tu_id = pg_temp.v('hd') and so_tien = 6000000;
create temp table dot_con as select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'so_tien', so_tien, 'han', han)) v
  from public.ban_ghi_dot_tt where ban_ghi_id = pg_temp.v('deal') and ten = 'Còn lại';
grant select on dot_con to authenticated;
select pg_temp.la('00000000-0000-0000-0000-000000532001');
create function pg_temp.dao2(p_id uuid, p_ly text) returns text language plpgsql as $$
begin perform public.dao_khoan_thu(p_id, p_ly); return 'OK'; exception when others then return sqlerrm; end $$;
create function pg_temp.huy(p_id uuid) returns text language plpgsql as $$
begin perform public.doi_trang_thai_chung_tu(p_id, 'huy'); return 'OK'; exception when others then return sqlerrm; end $$;
do $$ declare v jsonb; begin
  assert pg_temp.dao2(pg_temp.v('k1'), null) like '%cần ghi lý do%' and pg_temp.dao2(pg_temp.v('k1'), 'ngắn') like '%cần ghi lý do%', 'thiếu / ngắn lý do phải chặn';
  insert into t values ('d1', public.dao_khoan_thu(pg_temp.v('k1'), 'Kế toán ghi nhầm hoá đơn'));   -- có lý do thì đảo được
  assert pg_temp.dao2(pg_temp.v('k1'), 'Bấm đảo lần thứ hai') = 'Khoản thu này đã đảo rồi', 'mỗi dòng đảo một lần';
  assert pg_temp.dao2(pg_temp.v('d1'), 'Đảo luôn dòng đảo') = 'Đây là dòng đảo, không đảo lại được', 'dòng đảo không đảo lại';
  -- tiền tính lại ở mọi màn: còn phải thu deal 3 tr, đợt Cọc về 0, hoá đơn "thu một phần"
  v := public.tien_du_an(pg_temp.v('deal'));
  assert (v ->> 'con_phai_thu')::numeric = 3000000 and pg_temp.cong_no(pg_temp.v('a')) = 3000000, 'còn phải thu 3 tr: ' || v::text;
  v := public.ds_chung_tu_ban_ghi(pg_temp.v('deal'));
  assert (select (x ->> 'da_thu')::numeric from jsonb_array_elements(v -> 'dot') x where x ->> 'ten' = 'Cọc') = 0, 'đợt Cọc về 0';
  assert (select (x ->> 'da_dao')::boolean from jsonb_array_elements(v -> 'thu') x where x ->> 'id' = pg_temp.v('k1')::text), 'tab Tiền: dòng gốc có da_dao';
  assert (select x ->> 'dao_cua_id' = pg_temp.v('k1')::text and x ->> 'ly_do' = 'Kế toán ghi nhầm hoá đơn' and (x ->> 'so_tien')::numeric = -3000000
          from jsonb_array_elements(v -> 'thu') x where x ->> 'id' = pg_temp.v('d1')::text), 'tab Tiền: dòng đảo trỏ gốc, có lý do';
  v := public.chi_tiet_chung_tu(pg_temp.v('hd'));
  assert v ->> 'trang_thai' = 'thu_mot_phan' and (v ->> 'da_thu')::numeric = 6000000, 'hoá đơn tính lại: ' || (v ->> 'trang_thai');
  assert (select (x ->> 'da_dao')::boolean from jsonb_array_elements(v -> 'thu') x where x ->> 'id' = pg_temp.v('k1')::text)
     and (select x ->> 'dao_cua_id' from jsonb_array_elements(v -> 'thu') x where x ->> 'id' = pg_temp.v('d1')::text) = pg_temp.v('k1')::text, 'chi tiết hoá đơn có da_dao / dao_cua_id';
  -- còn 6 tr thu thật → chưa huỷ hoá đơn được; đảo nốt thì huỷ được
  assert pg_temp.huy(pg_temp.v('hd')) like 'Hoá đơn còn khoản thu%', 'còn thu thì không huỷ: ' || pg_temp.huy(pg_temp.v('hd'));
  assert pg_temp.dao2(pg_temp.v('k6'), 'Khách chuyển nhầm công ty') = 'OK', 'đảo nốt 6 tr';
  assert pg_temp.huy(pg_temp.v('hd')) = 'OK', 'đã đảo hết thì huỷ được';
  -- deal từng có khoản thu (kể cả đã đảo) không xoá được: giữ vết tiền, chuyển Thua / huỷ
  begin perform public.xoa_the(pg_temp.v('deal'), 'Tạo nhầm deal'); raise exception 'LỖI: xoá deal có khoản thu đã đảo';
    exception when raise_exception then assert sqlerrm like '%khoản thu%', sqlerrm; end;
  -- bỏ đợt Cọc: khoá ngoại đặt dot_id = null trên dòng gốc và dòng đảo, trigger cho qua
  perform public.luu_dot_tt(pg_temp.v('deal'), (select d.v from dot_con d), 'Khách đổi lịch thanh toán');   -- 481: xoá đợt đã tới hạn cần lý do
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.khoan_thu where id in (pg_temp.v('k1'), pg_temp.v('d1')) and dot_id is null) = 2, 'dot_id về null trên cả hai dòng';
  assert exists (select 1 from public.nhat_ky where bang = 'khoan_thu' and hanh_dong = 'INSERT' and ban_ghi_id = pg_temp.v('d1')::text
                 and sau ->> 'ly_do' = 'Kế toán ghi nhầm hoá đơn' and (truoc ->> 'so_tien')::numeric = 3000000 and truoc ->> 'khoan_goc' = pg_temp.v('k1')::text),
    'nhật ký: lý do + đủ dòng gốc';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000532002' and noi_dung like 'Đảo một khoản thu%Kế toán ghi nhầm hoá đơn'
                 and noi_dung !~ '[0-9]{1,3}([.,][0-9]{3})+|[0-9]{6,}'), 'Sale phụ trách được báo, tin không có số tiền';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000532001' and noi_dung like 'Đảo một khoản thu%'), 'không báo chính người đảo';
  -- sổ thu chỉ ghi thêm, kể cả với quyền chủ bảng
  begin update public.khoan_thu set so_tien = 1 where id = pg_temp.v('k1'); raise exception 'LỖI: sửa khoản thu';
    exception when raise_exception then assert sqlerrm like 'Sổ thu chỉ ghi thêm%', sqlerrm; end;
  begin delete from public.khoan_thu where id = pg_temp.v('d1'); raise exception 'LỖI: xoá dòng đảo';
    exception when raise_exception then assert sqlerrm like 'Sổ thu chỉ ghi thêm%', sqlerrm; end;
  begin delete from public.chung_tu where id = pg_temp.v('hd'); raise exception 'LỖI: xoá hoá đơn kéo theo khoản thu';
    exception when restrict_violation then null; end;
  begin insert into public.khoan_thu (chung_tu_id, so_tien, ngay) values (pg_temp.v('hd'), -1, current_date); raise exception 'LỖI: dòng âm không trỏ gốc';
    exception when check_violation then null; end;
  assert (select count(*) from public.khoan_thu where chung_tu_id = pg_temp.v('hd')) = 4, 'đủ 4 dòng: 2 gốc + 2 đảo';
  assert not exists (select 1 from pg_proc where proname = 'xoa_khoan_thu'), 'không còn hàm xoá khoản thu';
  assert not has_function_privilege('anon', 'public.dao_khoan_thu(uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.dao_khoan_thu(uuid, text)', 'execute'), 'quyền gọi hàm';
  assert (select prosecdef and proconfig = array['search_path=""'] from pg_proc where oid = 'public.dao_khoan_thu(uuid, text)'::regprocedure), 'definer + search_path rỗng';
end $$;

rollback;
