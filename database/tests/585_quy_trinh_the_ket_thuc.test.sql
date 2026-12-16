-- Kiểm 585 (LUONG-5): yêu cầu duyệt sinh trước khi thẻ kết thúc không chạy tiếp luồng (không tạo thẻ mới), bị huỷ khi thẻ vào
-- giai đoạn huỷ / thắng, không còn ở ds_cho_duyet; thẻ còn mở duyệt như cũ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

create function pg_temp.loi(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when others then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'lỗi sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
grant execute on function pg_temp.loi(text, text) to authenticated;

-- 01 QH quản lý HST · 02 QT quản lý công ty (duyệt) · 03 NV nhân viên
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000057b' || lpad(n::text, 2, '0'))::uuid, 'u57b' || n || '@t.local' from generate_series(1, 3) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000057b01', 'h-357b', 'H57b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000057b01', '30000000-0000-0000-0000-000000057b01', 'A57b', 'A57b');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000057b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000057b01',
       ('00000000-0000-0000-0000-000000057b' || lpad(n::text, 2, '0'))::uuid, '57b-' || n, '2024-01-01' from generate_series(1, 3) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000057b01', '10000000-0000-0000-0000-000000057b01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000057b02', '10000000-0000-0000-0000-000000057b01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000057b03', '10000000-0000-0000-0000-000000057b01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000057b01', '20000000-0000-0000-0000-000000057b01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000057b01';
insert into t select 'b_' || m.ma || '_' || b.loai || '_' || b.thu_tu, b.id
from public.module_buoc b join public.module m on m.id = b.module_id where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000057b01';
insert into t select 'huy_crm', b.id from public.module_buoc b join public.module m on m.id = b.module_id
where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000057b01' and m.ma = 'crm' and b.loai = 'huy' order by b.thu_tu limit 1;
insert into t select 'thang_crm', b.id from public.module_buoc b join public.module m on m.id = b.module_id
where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000057b01' and m.ma = 'crm' and b.loai = 'thang' order by b.thu_tu limit 1;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- Luồng: CRM "Tư vấn" (thuong_2) → Duyệt (QT) → Đồng ý: bàn giao sang Sản xuất.
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000057b01', '30000000-0000-0000-0000-000000057b01', 'Đơn 57',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'duyet', 'loai', 'duyet', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('vai_tro', 'quan_tri')),
      jsonb_build_object('id', 'sx', 'loai', 'module', 'module_id', pg_temp.v('m_san_xuat'), 'x', 0, 'y', 0)),
    'canh', jsonb_build_array(
      jsonb_build_object('id', 'e_chot', 'tu', 'crm', 'tu_cong', pg_temp.v('b_crm_thuong_2'), 'den', 'duyet'),
      jsonb_build_object('id', 'e_thang', 'tu', 'crm', 'tu_cong', pg_temp.v('thang_crm'), 'den', 'duyet'),   -- luồng 023: chốt xong mới duyệt
      jsonb_build_object('id', 'e_dy', 'tu', 'duyet', 'tu_cong', 'dong_y', 'den', 'sx', 'cau_hinh', jsonb_build_object('giao_cho', 'vai_tro:nhan_vien')))));
select pg_temp.la('00000000-0000-0000-0000-000000057b01');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000057b01');

-- Hai thẻ vào "Tư vấn" → hai yêu cầu chờ duyệt
select pg_temp.la('00000000-0000-0000-0000-000000057b03');
do $$ declare v uuid; begin
  for i in 1..2 loop
    v := public.tao_ban_ghi('10000000-0000-0000-0000-000000057b01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 57", "gia_tri": 1000000}');
    insert into t values ('the' || i, v);
    perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
  end loop;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.luong_cho_duyet where trang_thai = 'cho') = 2, 'hai yêu cầu đang chờ';
end $$;

-- ── Thẻ 1: khách huỷ qua chuyen_buoc → yêu cầu bị huỷ, QT bấm Đồng ý không sinh thẻ Sản xuất ──
select pg_temp.la('00000000-0000-0000-0000-000000057b01');
select public.chuyen_buoc(pg_temp.v('the1'), pg_temp.v('huy_crm'), 'Khách huỷ');
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
do $$ begin
  assert not exists (select 1 from jsonb_array_elements(public.ds_cho_duyet()) x where (x ->> 'ban_ghi_id')::uuid = pg_temp.v('the1')), 'ds_cho_duyet không liệt kê thẻ đã huỷ';
  -- yêu cầu đã bị huỷ khi thẻ vào giai đoạn huỷ → bấm Đồng ý phải bị từ chối rõ ràng (không còn khối nuốt lỗi)
  assert pg_temp.loi(format('select public.duyet_luong(%L, true)', (select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the1'))),
                     'đã được xử lý'), 'duyệt yêu cầu của thẻ đã huỷ phải báo đã xử lý';
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the1')) = 'tu_choi', 'yêu cầu thẻ huỷ là tu_choi';
  assert (select ly_do from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the1')) = 'thẻ đã kết thúc', 'lý do ghi rõ';
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 0, 'không tạo thẻ Sản xuất cho đơn đã huỷ';
  assert (select trang_thai from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the2')) = 'cho', 'thẻ 2 không bị đụng';
end $$;

-- ── Thẻ 2: yêu cầu cũ hơn lúc kết thúc (kết thúc đặt thẳng, bỏ qua chuyen_buoc) → duyet_luong cũng chặn ──
update public.luong_cho_duyet set tao_luc = now() - interval '1 day' where ban_ghi_id = pg_temp.v('the2');
-- tắt tạm trigger (session_replication_role = replica) để kiểm lớp phòng thủ thứ hai của duyet_luong (trigger thường huỷ yêu cầu trước)
set local session_replication_role = replica;
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('the2');
set local session_replication_role = origin;
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
do $$ begin
  assert jsonb_array_length(public.ds_cho_duyet()) = 0, 'ds_cho_duyet trống';
  perform public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the2')), true);
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the2')) = 'tu_choi', 'thẻ 2: yêu cầu bị đóng';
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 0, 'thẻ 2: không tạo thẻ Sản xuất';
end $$;

-- ── Đối chứng: thẻ còn mở được duyệt như cũ (đi tiếp luồng, sinh thẻ Sản xuất) ──
select pg_temp.la('00000000-0000-0000-0000-000000057b03');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000057b01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 57 mở", "gia_tri": 1000000}');
  insert into t values ('the3', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
select public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the3')), true);
reset role;
do $$ begin
  assert (select trang_thai from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the3')) = 'dong_y', 'thẻ mở: đồng ý';
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 1, 'thẻ mở: có thẻ Sản xuất';
end $$;

-- ── 585-1: thẻ đóng bằng đường đặt ket_thuc_luc THẲNG (037 / 580), rồi mở lại bằng chuyen_buoc → yêu cầu cũ không sống lại ──
select pg_temp.la('00000000-0000-0000-0000-000000057b03');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000057b01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 57 mở lại", "gia_tri": 1000000}');
  insert into t values ('the4', v);
  perform public.chuyen_buoc(v, pg_temp.v('b_crm_thuong_2'));
end $$;
reset role;
insert into t select 'yc_cu4', id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the4') and trang_thai = 'cho';
update public.luong_cho_duyet set tao_luc = now() - interval '1 day' where id = pg_temp.v('yc_cu4');   -- yêu cầu tạo từ hôm qua
update public.ban_ghi set ket_thuc_luc = now() where id = pg_temp.v('the4');                              -- đóng thẳng, không qua chuyen_buoc
select pg_temp.la('00000000-0000-0000-0000-000000057b01');
select public.chuyen_buoc(pg_temp.v('the4'), pg_temp.v('b_crm_bat_dau_1'), 'Mở lại để kiểm thử');                                -- mở lại về giai đoạn đang mở
reset role;
do $$ begin
  assert (select ket_thuc_luc from public.ban_ghi where id = pg_temp.v('the4')) is null, 'thẻ đã mở lại';
  assert not exists (select 1 from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the4') and trang_thai = 'cho'), '585-1: yêu cầu cũ không còn ở trạng thái chờ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
do $$ begin
  assert not exists (select 1 from jsonb_array_elements(public.ds_cho_duyet()) x where (x ->> 'ban_ghi_id')::uuid = pg_temp.v('the4')), 'yêu cầu cũ không ở ds_cho_duyet';
  assert pg_temp.loi(format('select public.duyet_luong(%L, true)', pg_temp.v('yc_cu4')), ''), '585-1: bấm Đồng ý yêu cầu cũ phải bị từ chối';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 1, '585-1: không sinh thẻ Sản xuất từ yêu cầu cũ (vẫn chỉ 1 thẻ của thẻ 3)';
end $$;

-- ── 585-2: thẻ đã mở lại đi lại đúng bước có node duyệt → SINH yêu cầu mới (không bị unique của 023 + on conflict do nothing chặn) ──
select pg_temp.la('00000000-0000-0000-0000-000000057b03');
select public.chuyen_buoc(pg_temp.v('the4'), pg_temp.v('b_crm_thuong_2'));
reset role;
do $$ begin
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the4') and trang_thai = 'cho') = 1, '585-2: thẻ mở lại phải có yêu cầu duyệt mới';
  -- trigger huy_yeu_cau_khi_ket_thuc (585) nhả khoá bằng đổi nut_id (không xoá dòng): yêu cầu cũ còn đó, tu_choi, không còn giữ khoá duy nhất
  assert (select trang_thai = 'tu_choi' and nut_id like '%~huy~%' from public.luong_cho_duyet where id = pg_temp.v('yc_cu4')), 'yêu cầu cũ đã bị huỷ và nhả khoá';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
select public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the4') and trang_thai = 'cho'), true);
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 2, '585-2: yêu cầu mới duyệt được và đi tiếp luồng';
end $$;

-- ── 585-3: luồng 023 "chốt rồi duyệt": yêu cầu sinh CÙNG giao dịch thẻ vào giai đoạn thắng (tao_luc = ket_thuc_luc) vẫn duyệt được ──
-- (đổi "<" thành "<=" hoặc lọc trơn "ket_thuc_luc is not null" làm ca này đỏ)
select pg_temp.la('00000000-0000-0000-0000-000000057b03');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000057b01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 57 chốt", "gia_tri": 1000000}');
  insert into t values ('the5', v);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b01');
select public.chuyen_buoc(pg_temp.v('the5'), pg_temp.v('thang_crm'));
reset role;
do $$ begin
  assert (select ket_thuc_luc from public.ban_ghi where id = pg_temp.v('the5')) is not null, 'thẻ 5 đã thắng';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the5') and trang_thai = 'cho') = 1, 'chốt xong sinh yêu cầu duyệt';
  assert (select tao_luc from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the5')) = (select ket_thuc_luc from public.ban_ghi where id = pg_temp.v('the5')),
    'dựng đúng: yêu cầu tạo cùng lúc thẻ kết thúc';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
do $$ begin
  assert exists (select 1 from jsonb_array_elements(public.ds_cho_duyet()) x where (x ->> 'ban_ghi_id')::uuid = pg_temp.v('the5')), 'ds_cho_duyet liệt kê yêu cầu của thẻ vừa chốt';
end $$;
select public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the5')), true);
reset role;
do $$ begin
  assert (select trang_thai from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the5')) = 'dong_y', 'chốt rồi duyệt: đồng ý';
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 3, 'chốt rồi duyệt: có thẻ Sản xuất';
end $$;

-- ── 585-A (vòng 2): chốt → mở lại → chốt lại: đúng MỘT yêu cầu 'cho' và duyệt được ──
select pg_temp.la('00000000-0000-0000-0000-000000057b03');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000057b01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 57 chốt lại", "gia_tri": 1000000}');
  insert into t values ('the6', v);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b01');
select public.chuyen_buoc(pg_temp.v('the6'), pg_temp.v('thang_crm'));
select public.chuyen_buoc(pg_temp.v('the6'), pg_temp.v('b_crm_bat_dau_1'), 'Mở lại để kiểm thử');   -- bấm nhầm, đưa về giai đoạn mở
reset role;
do $$ begin
  assert not exists (select 1 from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the6') and trang_thai = 'cho'), '585-A: mở lại phải huỷ cả yêu cầu sinh cùng lúc chốt';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b01');
select public.chuyen_buoc(pg_temp.v('the6'), pg_temp.v('thang_crm'));          -- chốt lại
reset role;
do $$ begin
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the6') and trang_thai = 'cho') = 1, '585-A: chốt lại phải có đúng một yêu cầu cho';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000057b02');
select public.duyet_luong((select id from public.luong_cho_duyet where ban_ghi_id = pg_temp.v('the6') and trang_thai = 'cho'), true);
reset role;
do $$ begin
  assert (select count(*) from public.ban_ghi where module_id = pg_temp.v('m_san_xuat')) = 4, '585-A: chốt lại duyệt được, có thẻ Sản xuất';
end $$;

rollback;
