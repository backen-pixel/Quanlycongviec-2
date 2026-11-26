-- Kiểm 244: điều kiện sang Deal (đặt / kiểm / chặn chuyen_buoc thẳng và qua cột cờ / cho qua khi đủ / rỗng = như cũ),
--   chuyển thẻ sang công ty khác (đủ quyền: đúng pipeline + khu vực + phụ trách + gắn / chép khách + nhật ký hai công ty; thiếu quyền ở
--   công ty đích, nhân viên ngoài thẻ, quản trị HST khác bị chặn; công ty không dùng module bị chặn; thẻ có chứng từ bị chặn; sau chuyển
--   người chỉ ở công ty cũ không xem được), xoá thẻ (ẩn khỏi ds_ban_ghi / RLS tìm / chi tiết, quản trị mở bằng the_da_xoa, khôi phục,
--   chặn SĐT vào sdt_chan), QUYỀN anon / hàm nội bộ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- HST A: QT = quản trị HST + quản trị CT1 · QL1 = quản trị CT1 · QL12 = quản trị CT1 và CT2 · NV1 = nhân viên CT1
-- HST B: NGOAI = quản trị HST B. CT1, CT2 dùng CRM; CT3 không dùng CRM.
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002440' || x)::uuid, 'u244' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000244a01', 'h-244', 'H244'), ('30000000-0000-0000-0000-000000244a02', 'h-244b', 'H244B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000244c01', '30000000-0000-0000-0000-000000244a01', 'ct244', 'Công ty 244'),
  ('10000000-0000-0000-0000-000000244c02', '30000000-0000-0000-0000-000000244a01', 'ct244b', 'Công ty 244B'),
  ('10000000-0000-0000-0000-000000244c03', '30000000-0000-0000-0000-000000244a01', 'ct244c', 'Công ty 244C'),
  ('10000000-0000-0000-0000-000000244c09', '30000000-0000-0000-0000-000000244a02', 'ct244x', 'Công ty HST khác');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c.id, k.id, k.he_sinh_thai_id from public.cong_ty c join public.khoi k on k.he_sinh_thai_id = c.he_sinh_thai_id and k.ma = 'kinh_doanh'
where c.id in ('10000000-0000-0000-0000-000000244c01', '10000000-0000-0000-0000-000000244c02', '10000000-0000-0000-0000-000000244c09') on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002440' || x)::uuid, case when x = '05' then '30000000-0000-0000-0000-000000244a02' else '30000000-0000-0000-0000-000000244a01' end::uuid,
       ('00000000-0000-0000-0000-0000002440' || x)::uuid, 'NV 244-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000244001', '10000000-0000-0000-0000-000000244c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000244002', '10000000-0000-0000-0000-000000244c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000244003', '10000000-0000-0000-0000-000000244c01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000244003', '10000000-0000-0000-0000-000000244c02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000244004', '10000000-0000-0000-0000-000000244c01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000244005', '10000000-0000-0000-0000-000000244c09', 'quan_tri', '2024-01-01', null);
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values
  ('30000000-0000-0000-0000-000000244a01', '20000000-0000-0000-0000-000000244001'), ('30000000-0000-0000-0000-000000244a02', '20000000-0000-0000-0000-000000244005');
delete from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000244c03';   -- CT3 không dùng module nào
insert into public.khu_vuc (id, cong_ty_id, ma, ten) values ('40000000-0000-0000-0000-000000244002', '10000000-0000-0000-0000-000000244c02', 'kv2', 'KV2');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct1', '10000000-0000-0000-0000-000000244c01'), ('ct2', '10000000-0000-0000-0000-000000244c02'),
  ('ct3', '10000000-0000-0000-0000-000000244c03'), ('kv2', '40000000-0000-0000-0000-000000244002'),
  ('qt', '20000000-0000-0000-0000-000000244001'), ('ql1', '20000000-0000-0000-0000-000000244002'), ('ql12', '20000000-0000-0000-0000-000000244003'),
  ('nv1', '20000000-0000-0000-0000-000000244004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000244a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
insert into t select 'mac_dinh', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;
-- khách: kh1 (CT1) và kh2 (CT2) cùng 9 số cuối; kh3 (CT1) không trùng ai; kh4 (CT1) để chặn
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt, ghi_chu) values
  ('50000000-0000-0000-0000-000000244001', '30000000-0000-0000-0000-000000244a01', '10000000-0000-0000-0000-000000244c01', 'khach', 'Khách 1', '0903111222', null),
  ('50000000-0000-0000-0000-000000244002', '30000000-0000-0000-0000-000000244a01', '10000000-0000-0000-0000-000000244c02', 'khach', 'Khách 1 ở CT2', '84903111222', null),
  ('50000000-0000-0000-0000-000000244003', '30000000-0000-0000-0000-000000244a01', '10000000-0000-0000-0000-000000244c01', 'khach', 'Khách 3', '0911000333', 'Ghi chú nội bộ CT1'),
  ('50000000-0000-0000-0000-000000244004', '30000000-0000-0000-0000-000000244a01', '10000000-0000-0000-0000-000000244c01', 'khach', 'Khách 4', '0988777666', null);
insert into t values ('kh1', '50000000-0000-0000-0000-000000244001'), ('kh2', '50000000-0000-0000-0000-000000244002'),
  ('kh3', '50000000-0000-0000-0000-000000244003'), ('kh4', '50000000-0000-0000-0000-000000244004');

-- ── QUYỀN hàm ──
do $$ begin
  assert not has_function_privilege('anon', 'public.chuyen_cong_ty_the(uuid, uuid, uuid, uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.xoa_the(uuid, text, boolean)', 'execute')
     and not has_function_privilege('anon', 'public.khoi_phuc_the(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.the_da_xoa(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.dat_dieu_kien_deal(uuid, jsonb)', 'execute')
     and not has_function_privilege('anon', 'public.kiem_dieu_kien_deal(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.cong_ty_nhan_the(uuid)', 'execute'), 'anon không gọi được hàm 244';
  assert has_function_privilege('authenticated', 'public.chuyen_cong_ty_the(uuid, uuid, uuid, uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.xoa_the(uuid, text, boolean)', 'execute'), 'authenticated gọi được';
  assert not has_function_privilege('authenticated', 'public.thieu_dieu_kien_deal(uuid)', 'execute')
     and not has_function_privilege('authenticated', 'public.ten_dieu_kien_deal(text[])', 'execute'), 'hàm nội bộ đóng';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.xoa_the(uuid, text, boolean)'::regprocedure)
     and (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.chuyen_cong_ty_the(uuid, uuid, uuid, uuid, text)'::regprocedure),
    'security definer + search_path rỗng';
  assert (select dieu_kien_deal = '{}' from public.module where id = pg_temp.v('crm')), 'mặc định không có điều kiện';
end $$;

-- ═════════ A. Điều kiện sang Deal ═════════
select pg_temp.la('00000000-0000-0000-0000-000000244004');   -- NV1 không đặt được
do $$ begin
  begin perform public.dat_dieu_kien_deal(pg_temp.v('crm'), '["khach"]'); raise exception 'LỖI: NV1 đặt điều kiện';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ declare v_loi text; begin
  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 1", "phu_trach_id": null}'));
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 2"}'));
  -- rỗng: như cũ, sang Deal được
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_3'));
  assert (select o.nhom from public.ban_ghi b join public.module_buoc o on o.id = b.buoc_id where b.id = pg_temp.v('c2')) = 'deal', 'không điều kiện: sang Deal';
  begin perform public.dat_dieu_kien_deal(pg_temp.v('crm'), '["khach", "tien"]'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm like 'Điều kiện không hợp lệ%', sqlerrm; end;
  perform public.dat_dieu_kien_deal(pg_temp.v('crm'), '["phu_trach", "khach", "sdt", "dia_chi"]');
  assert (select dieu_kien_deal from public.module where id = pg_temp.v('crm')) = array['khach', 'sdt', 'dia_chi', 'phu_trach'], 'lưu theo thứ tự chuẩn';
  assert public.kiem_dieu_kien_deal(pg_temp.v('c1')) -> 'thieu' = '["khach", "sdt", "dia_chi", "phu_trach"]', 'thiếu đủ 4';
  -- qua cột có cờ chuyển Deal và vào thẳng giai đoạn Deal đều bị chặn
  begin perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_3')); raise exception 'LỖI: thiếu điều kiện vẫn qua cột cờ';
    exception when raise_exception then v_loi := sqlerrm; end;
  assert v_loi = 'Chưa đủ điều kiện sang Deal — còn thiếu: gắn khách, SĐT khách, địa chỉ khách, người phụ trách', v_loi;
  begin perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_5')); raise exception 'LỖI: thiếu điều kiện vẫn vào thẳng Deal';
    exception when raise_exception then assert sqlerrm like 'Chưa đủ điều kiện sang Deal%', sqlerrm; end;
  -- trong Lead vẫn đi lại được
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_2'));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c1')) = pg_temp.v('b_2'), 'trong Lead không kiểm';
end $$;
reset role;
-- gắn khách (chưa có địa chỉ), giao phụ trách → còn thiếu đúng địa chỉ
update public.ban_ghi set doi_tac_id = pg_temp.v('kh1') where id = pg_temp.v('c1');
select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ begin
  perform public.sua_ban_ghi(pg_temp.v('c1'), jsonb_build_object('phu_trach_id', pg_temp.v('qt')));
  assert public.kiem_dieu_kien_deal(pg_temp.v('c1')) -> 'thieu' = '["dia_chi"]', 'chỉ còn thiếu địa chỉ';
  begin perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_3')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Chưa đủ điều kiện sang Deal — còn thiếu: địa chỉ khách', sqlerrm; end;
end $$;
reset role;
update public.doi_tac set dia_chi = '12 Lê Lợi' where id = pg_temp.v('kh1');
select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ begin
  assert public.kiem_dieu_kien_deal(pg_temp.v('c1')) -> 'thieu' = '[]', 'đủ điều kiện';
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_3'));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('c1')) = pg_temp.v('b_5'), 'đủ điều kiện: qua cột cờ sang Deal';
  perform public.dat_dieu_kien_deal(pg_temp.v('crm'), '[]');
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000244005');   -- người HST khác không kiểm được thẻ
do $$ begin
  begin perform public.kiem_dieu_kien_deal(pg_temp.v('c1')); raise exception 'LỖI: người ngoài kiểm điều kiện';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ═════════ B. Chuyển công ty ═════════
select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ begin
  insert into t values ('pl_ct2', public.sao_chep_pipeline(pg_temp.v('mac_dinh'), pg_temp.v('ct2'), null, 'PL CT2'));
  perform public.luu_viec_ban_ghi(pg_temp.v('c1'), null, '{"tieu_de": "Gọi lại khách"}');
end $$;
reset role;

-- QL1 chỉ ở CT1: không thấy CT2 trong danh sách, bị chặn khi chuyển (cách ly công ty)
select pg_temp.la('00000000-0000-0000-0000-000000244002');
do $$ begin
  assert public.co_quyen_ban_ghi(pg_temp.v('c1'), 'sua'), 'tiền đề: QL1 sửa được thẻ ở CT1';
  assert public.cong_ty_nhan_the(pg_temp.v('c1')) = '[]', 'QL1 không có công ty nhận nào';
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct2'), null, null, 'Khách chuyển nhà'); raise exception 'LỖI: QL1 chuyển sang CT2';
    exception when insufficient_privilege then assert sqlerrm = 'Bạn không có quyền sửa thẻ ở công ty "Công ty 244B"', sqlerrm; end;
  -- tự giao mình làm phụ trách ở CT2 cũng không lọt (không thuộc CT2)
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct2'), null, pg_temp.v('ql1'), 'Khách chuyển nhà'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người phụ trách không thuộc công ty này', sqlerrm; end;
end $$;
reset role;
-- NV1 (ngoài thẻ) và NGOAI (quản trị HST khác) bị chặn ngay
select pg_temp.la('00000000-0000-0000-0000-000000244004');
do $$ begin
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct2'), null, null, 'Thử chuyển'); raise exception 'LỖI: NV1 chuyển';
    exception when insufficient_privilege then assert sqlerrm = 'Không có quyền chuyển thẻ này', sqlerrm; end;
  assert public.cong_ty_nhan_the(pg_temp.v('c1')) = '[]', 'NV1 không có công ty nhận';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000244005');
do $$ begin
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), '10000000-0000-0000-0000-000000244c09', null, null, 'Thử chuyển'); raise exception 'LỖI: NGOAI chuyển';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000244003');   -- QL12: quản trị cả CT1 và CT2
do $$ declare r public.ban_ghi; v jsonb; begin
  assert public.cong_ty_nhan_the(pg_temp.v('c1')) = jsonb_build_array(jsonb_build_object('id', pg_temp.v('ct2'), 'ten', 'Công ty 244B')), 'QL12 chỉ thấy CT2 (CT3 không dùng CRM)';
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct3'), null, null, 'Thử chuyển'); raise exception 'LỖI: sang công ty không dùng CRM';
    exception when raise_exception then assert sqlerrm like 'Công ty "Công ty 244C" chưa dùng module%', sqlerrm; end;
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), '10000000-0000-0000-0000-000000244c09', null, null, 'Thử chuyển'); raise exception 'LỖI: sang HST khác';
    exception when raise_exception then assert sqlerrm = 'Công ty nhận không hợp lệ', sqlerrm; end;
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct2'), null, null, 'x'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Ghi lý do chuyển công ty', sqlerrm; end;
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct2'), null, pg_temp.v('nv1'), 'Khách chuyển nhà'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Người phụ trách không thuộc công ty này', sqlerrm; end;
  v := public.chuyen_cong_ty_the(pg_temp.v('c1'), pg_temp.v('ct2'), pg_temp.v('kv2'), pg_temp.v('ql12'), 'Khách chuyển nhà vào KV2');
  select * into r from public.ban_ghi where id = pg_temp.v('c1');
  assert r.cong_ty_id = pg_temp.v('ct2') and r.khu_vuc_id = pg_temp.v('kv2') and r.phu_trach_id = pg_temp.v('ql12') and r.so = 1, 'đổi công ty / khu vực / phụ trách / số';
  assert (select s.pipeline_id = pg_temp.v('pl_ct2') and s.ma_chuan = (select ma_chuan from public.module_buoc where id = pg_temp.v('b_5'))
          from public.module_buoc s where s.id = r.buoc_id), 'sang pipeline CT2, cùng mã giai đoạn';
  assert r.doi_tac_id = pg_temp.v('kh2') and v ->> 'khach' = 'gan', 'gắn khách cùng SĐT ở CT2';
  assert exists (select 1 from public.ban_ghi_viec where ban_ghi_id = pg_temp.v('c1') and tieu_de = 'Gọi lại khách'), 'việc đi theo thẻ';
  assert public.co_quyen_ban_ghi(pg_temp.v('c1'), 'xem'), 'QL12 vẫn xem được ở CT2';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('c1')::text and cong_ty_id = pg_temp.v('ct2')
                 and ly_do = 'Chuyển từ Công ty 244 sang Công ty 244B: Khách chuyển nhà vào KV2' and truoc ->> 'cong_ty_id' = pg_temp.v('ct1')::text), 'nhật ký công ty mới';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi_chuyen_cong_ty' and ban_ghi_id = pg_temp.v('c1')::text and cong_ty_id = pg_temp.v('ct1')
                 and ly_do = 'Khách chuyển nhà vào KV2'), 'nhật ký công ty cũ';
  assert exists (select 1 from public.doi_tac where id = pg_temp.v('kh1') and cong_ty_id = pg_temp.v('ct1')), 'khách cũ ở lại CT1';
end $$;
-- sau khi chuyển: QL1 (chỉ CT1) không còn xem được thẻ
select pg_temp.la('00000000-0000-0000-0000-000000244002');
do $$ begin
  assert not public.co_quyen_ban_ghi(pg_temp.v('c1'), 'xem'), 'QL1 mất quyền xem';
  assert not exists (select 1 from public.ban_ghi where id = pg_temp.v('c1')), 'RLS: QL1 không đọc được thẻ';
  begin perform public.chi_tiet_ban_ghi(pg_temp.v('c1')); raise exception 'LỖI: QL1 mở thẻ đã sang CT2';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- QT (quản trị HST): chuyển thẻ có khách không trùng → chép khách (không chép ghi chú nội bộ); thẻ có chứng từ → chặn
select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ begin
  insert into t values ('c3', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 3", "phu_trach_id": null}'));
  insert into t values ('c6', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ có báo giá"}'));
end $$;
reset role;
update public.ban_ghi set doi_tac_id = pg_temp.v('kh3') where id = pg_temp.v('c3');
insert into public.chung_tu (he_sinh_thai_id, cong_ty_id, ban_ghi_id, loai, so, trang_thai)
values ('30000000-0000-0000-0000-000000244a01', pg_temp.v('ct1'), pg_temp.v('c6'), 'bao_gia', 1, 'nhap');
select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ declare v jsonb; r public.ban_ghi; k public.doi_tac; begin
  v := public.chuyen_cong_ty_the(pg_temp.v('c3'), pg_temp.v('ct2'), null, null, 'Chia lại địa bàn');
  select * into r from public.ban_ghi where id = pg_temp.v('c3');
  select * into k from public.doi_tac where id = r.doi_tac_id;
  assert v ->> 'khach' = 'chep' and k.cong_ty_id = pg_temp.v('ct2') and k.sdt = '0911000333' and k.ten = 'Khách 3' and k.ghi_chu is null, 'chép khách sang CT2';
  assert r.so = 2 and r.phu_trach_id is null, 'số kế tiếp ở CT2, chưa giao ai';
  assert (select s.pipeline_id from public.module_buoc s where s.id = r.buoc_id) = pg_temp.v('pl_ct2'), 'thẻ chép sang pipeline CT2';
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c6'), pg_temp.v('ct2'), null, null, 'Chia lại địa bàn'); raise exception 'LỖI: thẻ có chứng từ vẫn chuyển';
    exception when raise_exception then assert sqlerrm like 'Thẻ đã có báo giá%', sqlerrm; end;
  begin perform public.chuyen_cong_ty_the(pg_temp.v('c3'), pg_temp.v('ct2'), null, null, 'Lần nữa'); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Thẻ đang ở công ty này', sqlerrm; end;
end $$;
reset role;

-- ═════════ C. Xoá thẻ ═════════
select pg_temp.la('00000000-0000-0000-0000-000000244001');
do $$ begin
  insert into t values ('c4', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 4', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t values ('c5', public.tao_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), '{"tieu_de": "Thẻ 5", "phu_trach_id": null}'));
end $$;
reset role;
update public.ban_ghi set doi_tac_id = pg_temp.v('kh4') where id = pg_temp.v('c4');

-- người ngoài: NGOAI, NV1 trên thẻ không phụ trách
select pg_temp.la('00000000-0000-0000-0000-000000244005');
do $$ begin
  begin perform public.xoa_the(pg_temp.v('c4'), 'Khách ảo', true); raise exception 'LỖI: NGOAI xoá thẻ';
    exception when insufficient_privilege then null; end;
  assert public.the_da_xoa(pg_temp.v('c4')) is null, 'NGOAI không đọc thẻ';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000244004');
do $$ declare v jsonb; begin
  begin perform public.xoa_the(pg_temp.v('c5'), 'Khách ảo', false); raise exception 'LỖI: NV1 xoá thẻ không phụ trách';
    exception when insufficient_privilege then null; end;
  begin perform public.xoa_the(pg_temp.v('c4'), 'ab', false); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Ghi lý do xoá thẻ', sqlerrm; end;
  -- NV1 phụ trách c4 (quyền chốt phạm vi cá nhân) → xoá được, chặn SĐT
  v := public.xoa_the(pg_temp.v('c4'), 'Khách ảo, gọi không nghe', true);
  assert (v ->> 'chan_sdt')::boolean, 'báo đã chặn';
  assert not exists (select 1 from jsonb_array_elements(public.ds_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'))) x where (x ->> 'id')::uuid = pg_temp.v('c4')), 'NV1: ẩn khỏi ds';
  assert not exists (select 1 from public.ban_ghi where id = pg_temp.v('c4')), 'NV1: RLS / ô tìm không thấy';
  begin perform public.xoa_the(pg_temp.v('c4'), 'Xoá lần nữa', false); raise exception 'LỖI: xoá lại thẻ đã xoá';
    exception when insufficient_privilege then null; end;
  begin perform public.khoi_phuc_the(pg_temp.v('c4')); raise exception 'LỖI: NV1 khôi phục';
    exception when insufficient_privilege then null; end;
  assert public.the_da_xoa(pg_temp.v('c4')) is null, 'NV1 không mở được thẻ đã xoá';
end $$;
reset role;
do $$ begin
  assert (select da_xoa_luc is not null and da_xoa_boi = pg_temp.v('nv1') and ly_do_xoa = 'Khách ảo, gọi không nghe' from public.ban_ghi where id = pg_temp.v('c4')), 'đánh dấu xoá, không xoá cứng';
  assert exists (select 1 from public.sdt_chan where he_sinh_thai_id = '30000000-0000-0000-0000-000000244a01' and so9 = '988777666'
                 and ghi_chu like 'Xoá thẻ #%: Khách ảo, gọi không nghe'), 'SĐT vào danh sách chặn';
  assert public.sdt_bi_chan('30000000-0000-0000-0000-000000244a01', '+84988777666'), 'sdt_bi_chan nhận số';
  assert exists (select 1 from public.nhat_ky where bang = 'ban_ghi' and ban_ghi_id = pg_temp.v('c4')::text and ly_do = 'Xoá thẻ: Khách ảo, gọi không nghe'), 'nhật ký xoá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000244001');   -- QT: ẩn ở mọi danh sách, mở bằng the_da_xoa, khôi phục
do $$ declare v jsonb; begin
  assert not exists (select 1 from jsonb_array_elements(public.ds_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'))) x where (x ->> 'id')::uuid = pg_temp.v('c4')), 'QT: ẩn khỏi ds';
  assert not exists (select 1 from jsonb_array_elements(public.ds_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'), true) -> 'ds') x where (x ->> 'id')::uuid = pg_temp.v('c4')), 'QT: ẩn khỏi ds chỉ mở';
  assert not exists (select 1 from public.ban_ghi where id = pg_temp.v('c4')), 'QT: RLS / ô tìm không thấy';
  begin perform public.chi_tiet_ban_ghi(pg_temp.v('c4')); raise exception 'LỖI: chi tiết thẻ đã xoá';
    exception when insufficient_privilege then null; end;
  begin perform public.sua_ban_ghi(pg_temp.v('c4'), '{"tieu_de": "Sửa thẻ đã xoá"}'); raise exception 'LỖI: sửa thẻ đã xoá';
    exception when insufficient_privilege then null; end;
  v := public.the_da_xoa(pg_temp.v('c4'));
  assert v ->> 'ly_do_xoa' = 'Khách ảo, gọi không nghe' and v ->> 'da_xoa_boi_ten' = 'NV 244-04' and (v -> 'quyen' ->> 'khoi_phuc')::boolean, 'QT mở thẻ đã xoá';
  assert public.the_da_xoa(pg_temp.v('c5')) is null, 'the_da_xoa chỉ cho thẻ đã xoá';
  -- khách không có SĐT: không chặn được, thẻ không bị xoá
  begin perform public.xoa_the(pg_temp.v('c5'), 'Trùng thẻ', true); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Khách của thẻ chưa có SĐT để chặn', sqlerrm; end;
  assert public.co_quyen_ban_ghi(pg_temp.v('c5'), 'xem'), 'thẻ 5 chưa bị xoá';
  perform public.khoi_phuc_the(pg_temp.v('c4'));
  assert exists (select 1 from jsonb_array_elements(public.ds_ban_ghi(pg_temp.v('ct1'), pg_temp.v('crm'))) x where (x ->> 'id')::uuid = pg_temp.v('c4')), 'khôi phục: hiện lại';
  begin perform public.khoi_phuc_the(pg_temp.v('c4')); raise exception 'LỖI';
    exception when raise_exception then assert sqlerrm = 'Thẻ này chưa bị xoá', sqlerrm; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000244004');
do $$ begin
  assert exists (select 1 from public.ban_ghi where id = pg_temp.v('c4')), 'NV1 thấy lại thẻ đã khôi phục';
end $$;
reset role;

rollback;
