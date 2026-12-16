-- Kiểm 030: kết nối kênh (quản trị HST, token chỉ ghi), hàng đợi vào (không trùng, thử lại), ghi tin (khách, hội thoại, thẻ mới,
-- thẻ đã kết thúc → thẻ mới), ai xem được tin, thông báo người phụ trách. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true),   -- luu_ket_noi_kenh đặt cả khoá này
         set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- QH = quản trị HST · QT = quản lý công ty A · N1 = nhân viên A · QB = quản lý công ty B
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000300' || x)::uuid, 'u30' || x || '@t.local'
from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000030a01', 'h-030', 'H30');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000030a01', '30000000-0000-0000-0000-000000030a01', 'A30', 'A30'),
  ('10000000-0000-0000-0000-000000030b01', '30000000-0000-0000-0000-000000030a01', 'B30', 'B30');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000300' || x)::uuid, '30000000-0000-0000-0000-000000030a01', ('00000000-0000-0000-0000-0000000300' || x)::uuid, '30-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000030a01', '20000000-0000-0000-0000-000000030001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000030002', '10000000-0000-0000-0000-000000030a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000030003', '10000000-0000-0000-0000-000000030a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000030004', '10000000-0000-0000-0000-000000030b01', 'quan_tri', '2024-01-01');

-- backend giả: luu_ket_noi_kenh chỉ service_role gọi; ở đây truyền auth.uid() của người đang test như backend truyền req.user.id
create function pg_temp.luu(p_cong_ty uuid, p_id uuid, p_kenh text, p_tk text, p_ten text, p_module uuid, p_bat boolean, p_token text,
                            p_quyen text[] default '{}', p_hh timestamptz default null) returns uuid language sql security definer as $$
  select public.luu_ket_noi_kenh(auth.uid(), p_cong_ty, p_id, p_kenh, p_tk, p_ten, p_module, p_bat, p_token, p_quyen, p_hh) $$;
grant execute on function pg_temp.luu(uuid, uuid, text, text, text, uuid, boolean, text, text[], timestamptz) to authenticated;
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000030a01' and ma = 'marketing';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
-- công ty B chưa dùng Marketing
delete from public.cong_ty_module where cong_ty_id = '10000000-0000-0000-0000-000000030b01' and module_id = (select v from t where k = 'mkt');
-- Kịch bản viết trước 031 (Trang nối vào công ty A): cho A vào khối Marketing bằng tay. Luồng thật (đơn vị chung): test 031.
insert into public.cong_ty_khoi select '10000000-0000-0000-0000-000000030a01', id, he_sinh_thai_id from public.khoi
where he_sinh_thai_id = '30000000-0000-0000-0000-000000030a01' and ma = 'marketing';

-- ── Kết nối: nhân viên thường không làm được; tạo phải có token mã hoá; module phải đang dùng; token không đọc được ──
select pg_temp.la('00000000-0000-0000-0000-000000030003');
do $$ begin
  begin perform pg_temp.luu('10000000-0000-0000-0000-000000030a01', null, 'facebook', '111', 'Trang A', pg_temp.v('mkt'), true, 'v1:ma-hoa-thu');
    raise exception 'LỖI: nhân viên tạo được kết nối'; exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.ket_noi_kenh), 'nhân viên không thấy kết nối';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030001');
do $$ begin
  begin perform pg_temp.luu('10000000-0000-0000-0000-000000030a01', null, 'facebook', '111', 'Trang A', pg_temp.v('mkt'), true, 'EAAB-chua-ma-hoa-0123456789');
    raise exception 'LỖI: nhận token chưa mã hoá'; exception when check_violation then null; end;
end $$;
do $$ declare v uuid; begin
  begin perform pg_temp.luu('10000000-0000-0000-0000-000000030a01', null, 'facebook', '111', 'Trang A', pg_temp.v('mkt'), true, null);
    raise exception 'LỖI: tạo kết nối không token'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform pg_temp.luu('10000000-0000-0000-0000-000000030b01', null, 'facebook', '222', 'Trang B', pg_temp.v('mkt'), true, 'v1:ma-hoa-thu');
    raise exception 'LỖI: nối vào module công ty chưa dùng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  v := pg_temp.luu('10000000-0000-0000-0000-000000030a01', null, 'facebook', '111', 'Trang A', pg_temp.v('mkt'), true, 'v1:ma-hoa-thu');
  insert into t values ('kn', v);
  assert (select ten from public.ket_noi_kenh where id = v) = 'Trang A', 'quản trị HST thấy kết nối';
  begin perform 1 from public.ket_noi_bi_mat; raise exception 'LỖI: đọc thẳng token'; exception when insufficient_privilege then null; end;
  begin perform public.lay_token_kenh('facebook', '111'); raise exception 'LỖI: người dùng gọi lay_token_kenh'; exception when insufficient_privilege then null; end;
  begin perform public.ghi_tin_khach('facebook', '111', 'u1', null, 'vao', 'm0', 'x', '[]', now());
    raise exception 'LỖI: người dùng gọi ghi_tin_khach'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ begin
  assert exists (select 1 from public.ket_noi_kenh), 'quản lý công ty (quyền ket_noi_kenh.quan_ly mặc định) thấy kết nối';
  -- có quyền quản lý vẫn KHÔNG gọi thẳng được hàm ghi token (bỏ qua bước backend kiểm token đúng Trang)
  begin perform public.luu_ket_noi_kenh('00000000-0000-0000-0000-000000030002', '10000000-0000-0000-0000-000000030a01', null, 'facebook',
      '444', 'Trang D', pg_temp.v('mkt'), true, 'v1:tu-che');
    raise exception 'LỖI: người dùng gọi thẳng luu_ket_noi_kenh'; exception when insufficient_privilege then null; end;
end $$;
-- Trang đã thuộc công ty A: quản lý công ty B không nối được (kể cả qua module khác)
select pg_temp.la('00000000-0000-0000-0000-000000030004');
do $$ begin
  begin perform pg_temp.luu('10000000-0000-0000-0000-000000030b01', null, 'facebook', '111', 'Chiếm',
      (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000030a01' and ma = 'crm'), true, 'v1:ma-hoa-khac');
    raise exception 'LỖI: công ty B nối được Trang của công ty A'; exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.ket_noi_kenh), 'QB không thấy kết nối công ty A';
end $$;

-- ── Hàng đợi vào: Page lạ bị bỏ, sự kiện trùng chỉ một dòng, lỗi 3 lần thì dừng ──
select pg_temp.may();
do $$ declare r jsonb; v_id bigint; begin
  assert public.lay_token_kenh('facebook', '111') = 'v1:ma-hoa-thu', 'máy chủ đọc được token';
  assert not public.nhan_tin_vao('facebook', '999', 'e0', '{}'), 'Page chưa nối → bỏ';
  assert public.nhan_tin_vao('facebook', '111', 'e1', '{"a": 1}') and public.nhan_tin_vao('facebook', '111', 'e1', '{"a": 1}'), 'nhận';
  assert (select count(*) from public.tin_vao where ma_su_kien = 'e1') = 1, 'trùng chỉ một dòng';
  r := public.tin_vao_nhat(10);
  assert jsonb_array_length(r) = 1 and jsonb_array_length(public.tin_vao_nhat(10)) = 0, 'đã nhặt thì không nhặt lại ngay';
  v_id := (r -> 0 ->> 'id')::bigint;
  perform public.tin_vao_xong(v_id, 'lỗi 1');
  assert (select trang_thai from public.tin_vao where id = v_id) = 'cho', 'lỗi lần 1 → hẹn lại';
  update public.tin_vao set so_lan_thu = 3 where id = v_id;
  perform public.tin_vao_xong(v_id, 'lỗi 3');
  assert (select trang_thai from public.tin_vao where id = v_id) = 'loi', 'quá 3 lần → lỗi hẳn';
end $$;

-- ── Ghi tin: khách mới → khách + hội thoại + thẻ Marketing ở bước Mới; tin sau cùng thẻ; trùng mã tin bỏ; tin ra ghi được ──
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '111', 'psid-0001', 'Chị Lan', 'vao', 'mid.1', 'Cho hỏi giá tủ bếp', '[]', now() - interval '2 minutes');
  assert (r ->> 'the_moi')::boolean and (r ->> 'tin_moi')::boolean, 'thẻ mới + tin mới';
  insert into t values ('the1', (r ->> 'ban_ghi_id')::uuid);
  assert (select b.tieu_de like 'Chị Lan — Cho hỏi giá%' and mb.loai = 'bat_dau' and d.nguon = 'facebook'
          from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id join public.doi_tac d on d.id = b.doi_tac_id
          where b.id = pg_temp.v('the1')), 'thẻ ở bước bắt đầu, gắn khách nguồn facebook';
  r := public.ghi_tin_khach('facebook', '111', 'psid-0001', null, 'vao', 'mid.2', 'Kích thước 3m', '[]', now() - interval '1 minute');
  assert not (r ->> 'the_moi')::boolean and (r ->> 'ban_ghi_id')::uuid = pg_temp.v('the1'), 'tin sau vào cùng thẻ';
  r := public.ghi_tin_khach('facebook', '111', 'psid-0001', null, 'vao', 'mid.2', 'Kích thước 3m', '[]', now());
  assert not (r ->> 'tin_moi')::boolean, 'trùng mã tin → bỏ';
  r := public.ghi_tin_khach('facebook', '111', 'psid-0001', null, 'ra', 'mid.3', 'Dạ em gửi báo giá', '[]', now());
  assert (r ->> 'tin_moi')::boolean, 'tin Page trả lời';
  assert (select count(*) from public.doi_tac where nguon = 'facebook' and cong_ty_id = '10000000-0000-0000-0000-000000030a01') = 1, 'một khách';
end $$;

-- ── Ai xem tin: QT A xem; N1 (chưa tham gia thẻ) không; giao N1 phụ trách thì xem được và có thông báo tin mới; QB không ──
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ begin
  assert jsonb_array_length(public.hoi_thoai_cua_the(pg_temp.v('the1'))) = 3, 'QT thấy 3 tin';
  assert (public.hoi_thoai_cua_the(pg_temp.v('the1')) -> 0 ->> 'noi_dung') = 'Cho hỏi giá tủ bếp', 'cũ → mới';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030003');
do $$ begin
  begin perform public.hoi_thoai_cua_the(pg_temp.v('the1')); raise exception 'LỖI: N1 xem tin thẻ không tham gia'; exception when insufficient_privilege then null; end;
  assert not exists (select 1 from public.kh_tin_nhan), 'N1 không đọc thẳng được tin';
end $$;
reset role;
update public.ban_ghi set phu_trach_id = '20000000-0000-0000-0000-000000030003' where id = (select v from t where k = 'the1');
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '111', 'psid-0001', null, 'vao', 'mid.4', 'Bao giờ có hàng?', '[]', now()); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030003');
do $$ begin
  assert jsonb_array_length(public.hoi_thoai_cua_the(pg_temp.v('the1'))) = 4, 'N1 phụ trách thì thấy';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000030003' and noi_dung like 'Tin nhắn mới: Bao giờ%'),
    'báo người phụ trách';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030004');
do $$ begin
  begin perform public.hoi_thoai_cua_the(pg_temp.v('the1')); raise exception 'LỖI: QB xem tin công ty A'; exception when insufficient_privilege then null; end;
end $$;

-- ── Thẻ đã kết thúc → khách nhắn lại thì mở thẻ mới; tin cũ vẫn ở thẻ cũ ──
reset role;
update public.ban_ghi set ket_thuc_luc = now() where id = (select v from t where k = 'the1');
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '111', 'psid-0001', null, 'ra', 'mid.4b', 'Cảm ơn chị', '[]', now());
  assert (r ->> 'ban_ghi_id')::uuid = pg_temp.v('the1') and not (r ->> 'the_moi')::boolean, 'Page trả lời sau khi đóng → vẫn vào thẻ cũ';
  r := public.ghi_tin_khach('facebook', '111', 'psid-0001', null, 'vao', 'mid.5', 'Tôi muốn làm thêm tủ áo', '[]', now());
  assert (r ->> 'the_moi')::boolean and (r ->> 'ban_ghi_id')::uuid <> pg_temp.v('the1'), 'mở thẻ mới';
  assert (select count(*) from public.kh_tin_nhan where ban_ghi_id = pg_temp.v('the1')) = 5, 'tin cũ ở thẻ cũ';
end $$;

-- ── Gỡ khách khỏi thẻ: tin của chính thẻ vẫn hiện ──
reset role;
-- thẻ the1 đã kết thúc (dòng 151): trigger 580 chan_doi_khach_the_ket_thuc chặn đổi khách → dấu giao dịch (chỉ trong test, quanh đúng câu UPDATE)
insert into public._cho_doi_khach_the_ket_thuc (txid) values (pg_catalog.txid_current()) on conflict do nothing;
update public.ban_ghi set doi_tac_id = null where id = (select v from t where k = 'the1');
delete from public._cho_doi_khach_the_ket_thuc where txid = pg_catalog.txid_current();
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ begin
  assert jsonb_array_length(public.hoi_thoai_cua_the(pg_temp.v('the1'))) = 5, 'gỡ khách vẫn thấy tin của thẻ';
end $$;

-- ── Module ngừng dùng → khách mới nhắn bị báo lỗi (không lặng lẽ mất); quản trị HST thấy và cho chạy lại tin lỗi ──
reset role;
update public.module set dang_hoat_dong = false where id = (select v from t where k = 'mkt');
select pg_temp.may();
do $$ begin
  begin perform public.ghi_tin_khach('facebook', '111', 'psid-0002', null, 'vao', 'mid.6', 'Alo', '[]', now());
    raise exception 'LỖI: tạo thẻ ở module đã ngừng'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030003');
do $$ begin
  begin perform public.tin_vao_loi('10000000-0000-0000-0000-000000030a01'); raise exception 'LỖI: nhân viên xem tin lỗi'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ begin
  assert (public.tin_vao_loi('10000000-0000-0000-0000-000000030a01') ->> 'so')::int = 1 and
         public.tin_vao_loi('10000000-0000-0000-0000-000000030a01') ->> 'loi_cuoi' = 'lỗi 3', 'thấy 1 tin lỗi';
  assert public.tin_vao_chay_lai('10000000-0000-0000-0000-000000030a01') = 1, 'chạy lại';
  begin perform 1 from public.tin_vao; raise exception 'LỖI: người dùng đọc thẳng tin_vao'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin assert (select trang_thai from public.tin_vao where ma_su_kien = 'e1') = 'cho', 'về hàng đợi'; end $$;
update public.module set dang_hoat_dong = true where id = (select v from t where k = 'mkt');

-- ── Kiểm token hằng ngày: hỏng → "cần kết nối lại" + báo người đã kết nối (một lần) ──
update public.ket_noi_kenh set kiem_luc = now() - interval '2 days' where id = (select v from t where k = 'kn');
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ket_noi_can_kiem(10);
  assert jsonb_array_length(r) = 1 and r -> 0 ->> 'token' = 'v1:ma-hoa-thu', 'tới hạn kiểm';
  perform public.ket_noi_ghi_kiem(pg_temp.v('kn'), false, 'Error validating access token', null, null);
  perform public.ket_noi_ghi_kiem(pg_temp.v('kn'), false, 'Error validating access token', null, null);
  assert jsonb_array_length(public.ket_noi_can_kiem(10)) = 0, 'vừa kiểm thì chưa tới hạn';
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.ket_noi_kenh where id = (select v from t where k = 'kn')) = 'can_ket_noi_lai', 'đổi trạng thái';
  assert (select count(*) from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000030001' and noi_dung like 'Kết nối Facebook%cần kết nối lại%') = 1,
    'báo người đã kết nối đúng một lần';
end $$;

-- ── Gỡ: xoá token, ngừng nhận tin; nối lại cùng Trang dùng lại dòng cũ ──
select pg_temp.la('00000000-0000-0000-0000-000000030003');
do $$ begin
  begin perform public.go_ket_noi_kenh(pg_temp.v('kn')); raise exception 'LỖI: nhân viên gỡ được'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ begin
  perform public.go_ket_noi_kenh(pg_temp.v('kn'));
  begin perform pg_temp.luu('10000000-0000-0000-0000-000000030a01', pg_temp.v('kn'), 'facebook', '111', 'Trang A', pg_temp.v('mkt'), true, null);
    raise exception 'LỖI: bật lại kết nối đã gỡ mà không có token'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
select pg_temp.may();
do $$ begin
  assert public.lay_token_kenh('facebook', '111') is null, 'gỡ thì xoá token';
  assert not public.nhan_tin_vao('facebook', '111', 'e9', '{}'), 'gỡ thì không nhận tin';
end $$;
-- Trang đã gỡ ở công ty A: công ty B vẫn bị chặn, câu báo nói đúng tình trạng (không bảo "bên kia gỡ trước")
select pg_temp.la('00000000-0000-0000-0000-000000030004');
do $$ begin
  perform pg_temp.luu('10000000-0000-0000-0000-000000030b01', null, 'facebook', '111', 'Chiếm',
    (select id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000030a01' and ma = 'crm'), true, 'v1:ma-hoa-khac');
  raise exception 'LỖI: công ty B nối Trang công ty A đã gỡ';
exception when insufficient_privilege then
  assert sqlerrm like 'Trang này từng nối với một công ty khác%', 'câu báo Trang đã gỡ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ declare v uuid; begin
  v := pg_temp.luu('10000000-0000-0000-0000-000000030a01', null, 'facebook', '111', 'Trang A', pg_temp.v('mkt'), true, 'v1:ma-hoa-moi',
                               array['pages_messaging'], null);
  assert v = pg_temp.v('kn'), 'nối lại dùng dòng cũ (giữ lịch sử hội thoại)';
  assert (select trang_thai = 'tot' and dang_bat and quyen = array['pages_messaging'] from public.ket_noi_kenh where id = v), 'nối lại: bật, trạng thái tốt';
end $$;

-- ── Kết nối tạm (sau đăng nhập Facebook): chỉ người bấm đọc được, không thấy token; biết Trang nào đã nối ──
select pg_temp.may();
do $$ begin
  insert into t values ('tam', public.ket_noi_tam_ghi('10000000-0000-0000-0000-000000030a01', '00000000-0000-0000-0000-000000030002', 'facebook',
    '[{"id": "111", "ten": "Trang A", "tasks": ["MESSAGING"], "token": "v1:x"}, {"id": "333", "ten": "Trang C", "tasks": [], "token": "v1:y"}]'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030002');
do $$ declare r jsonb; begin
  r := public.ket_noi_tam_doc(pg_temp.v('tam'));
  assert r::text not like '%v1:%', 'không lộ token';
  assert (select x ->> 'da_noi' from jsonb_array_elements(r -> 'trang') x where x ->> 'id' = '111') = 'cong_ty_nay', 'Trang đã nối';
  assert (select x ->> 'da_noi' from jsonb_array_elements(r -> 'trang') x where x ->> 'id' = '333') is null, 'Trang mới';
  begin perform public.ket_noi_tam_lay(pg_temp.v('tam')); raise exception 'LỖI: người dùng lấy được token tạm'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000030001');
do $$ begin
  begin perform public.ket_noi_tam_doc(pg_temp.v('tam')); raise exception 'LỖI: người khác đọc kết nối tạm';
  exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;

reset role;
rollback;
