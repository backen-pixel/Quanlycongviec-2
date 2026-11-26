-- Kiểm 369 (soát vòng 1, C1): chuyen_buoc xét cột CUỐI khi thẻ tự chuyển (Lead→Deal→Khách). ROLLBACK.
--   Dựng cột không kết thúc (b3) tự chuyển sang nhóm khách (cột kết thúc b8): thẻ có yêu cầu duyệt đang chờ → vào b3 → tự sang b8
--   kết thúc → yêu cầu bị huỷ (357); mở lại về b2 → yêu cầu do hệ thống huỷ bị dọn, luồng sinh yêu cầu mới (unique 023 không chặn).
begin;
create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000369a01', 'u369a1@t.local'), ('00000000-0000-0000-0000-000000369a02', 'u369a2@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000369a01', 'h-369a', 'H369a');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000369a01', '30000000-0000-0000-0000-000000369a01', 'A369a', 'A369a');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000369a01', '30000000-0000-0000-0000-000000369a01', '00000000-0000-0000-0000-000000369a01', '369a-1', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369a02', '30000000-0000-0000-0000-000000369a01', '00000000-0000-0000-0000-000000369a02', '369a-2', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000369a01', '10000000-0000-0000-0000-000000369a01', 'nhan_su', '2024-01-01'),
  ('20000000-0000-0000-0000-000000369a02', '10000000-0000-0000-0000-000000369a01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000369a01', '20000000-0000-0000-0000-000000369a01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000369a01';
insert into t select 'b' || b.thu_tu, b.id from public.module_buoc b join public.module m on m.id = b.module_id
  where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000369a01' and m.ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000369a01', '30000000-0000-0000-0000-000000369a01', 'Đơn 369',
  jsonb_build_object(
    'nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('m_crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'duyet', 'loai', 'duyet', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('vai_tro', 'quan_tri')),
      jsonb_build_object('id', 'sx', 'loai', 'module', 'module_id', pg_temp.v('m_san_xuat'), 'x', 0, 'y', 0)),
    'canh', jsonb_build_array(jsonb_build_object('id', 'e1', 'tu', 'crm', 'tu_cong', pg_temp.v('b2'), 'den', 'duyet'),
      jsonb_build_object('id', 'e2', 'tu', 'crm', 'tu_cong', pg_temp.v('b3'), 'den', 'duyet'),
      jsonb_build_object('id', 'e_dy', 'tu', 'duyet', 'tu_cong', 'dong_y', 'den', 'sx', 'cau_hinh', jsonb_build_object('giao_cho', 'vai_tro:nhan_vien')))));
select pg_temp.la('00000000-0000-0000-0000-000000369a01');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000369a01');
reset role;
-- b3 (không kết thúc) tự chuyển sang nhóm khách → cột cuối là cột thắng của nhóm khách
update public.module_buoc set chuyen_sang = 'khach' where id = pg_temp.v('b3');

select pg_temp.la('00000000-0000-0000-0000-000000369a02');
do $$ declare v uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369a01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 369"}');
  insert into t values ('the', v);
  perform public.chuyen_buoc(v, pg_temp.v('b2'));
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, 'vào b2: có 1 yêu cầu duyệt đang chờ';
  perform public.chuyen_buoc(v, pg_temp.v('b3'));
  assert (select loai from public.module_buoc where id = (select buoc_id from public.ban_ghi where id = v)) = 'thang'
     and (select ket_thuc_luc is not null from public.ban_ghi where id = v), 'tự chuyển sang cột kết thúc';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 0, 'C1: cột cuối kết thúc → không còn yêu cầu đang chờ';
  assert exists (select 1 from public.nhat_ky where bang = 'luong_cho_duyet' and (sau ->> 'ban_ghi_id') = v::text and (sau ->> 'trang_thai') = 'tu_choi'), 'C1: yêu cầu bị huỷ vì thẻ kết thúc (lịch sử huỷ nằm trong nhat_ky; dòng hệ thống huỷ được xoá để nhả khoá duy nhất)';
  -- mở lại: về b2 (đang mở) → dọn yêu cầu huỷ của hệ thống, luồng sinh yêu cầu mới
  perform public.chuyen_buoc(v, pg_temp.v('b2'));
  assert (select ket_thuc_luc is null from public.ban_ghi where id = v), 'đã mở lại';
  assert not exists (select 1 from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'tu_choi' and ly_do like 'thẻ đã kết thúc%'), 'mở lại: yêu cầu huỷ của hệ thống bị dọn';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, 'mở lại vào b2: yêu cầu mới đang chờ';
end $$;

-- Codex v1 CHẶN 1: cột trung gian b3 CÓ trigger luồng (cạnh e2) sinh yêu cầu mới → tự sang b8 đóng thẻ → không còn yêu cầu chờ, duyệt bị từ chối
do $$ declare v uuid; yc uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369a01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 369 trung gian"}');
  perform public.chuyen_buoc(v, pg_temp.v('b3'));
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = v), 'b3 tự sang cột kết thúc';
  assert not exists (select 1 from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho'), 'CHẶN 1: yêu cầu sinh ở cột trung gian không còn chờ sau khi thẻ đóng';
  select (sau ->> 'id')::uuid into yc from public.nhat_ky where bang = 'luong_cho_duyet' and (sau ->> 'ban_ghi_id') = v::text order by id limit 1;
  assert yc is not null, 'yêu cầu từ cột trung gian có tồn tại (đã bị huỷ)';
  begin
    perform public.duyet_luong(yc, true);
    assert false, 'CHẶN 1: duyệt phải bị từ chối';
  exception when assert_failure then raise; when others then
    assert sqlerrm like '%Không có quyền duyệt%' or sqlerrm like '%đã được xử lý%', 'duyệt báo sai: ' || sqlerrm;
  end;
end $$;

-- Codex chốt: yêu cầu do hệ thống huỷ ở cột trung gian giữ khoá duy nhất → nếu cột cuối (b8) CŨNG nối cùng nút duyệt, yêu cầu mới ở b8 bị nuốt.
-- Xuất bản phiên bản mới của luồng có thêm cạnh b8 → duyệt (cùng nút "duyet" với cạnh b3).
reset role;
update public.luong set ban_nhap = jsonb_set(ban_nhap, '{canh}', (ban_nhap -> 'canh')
  || jsonb_build_array(jsonb_build_object('id', 'e3', 'tu', 'crm', 'tu_cong', pg_temp.v('b8'), 'den', 'duyet')))
where id = '60000000-0000-0000-0000-000000369a01';
select pg_temp.la('00000000-0000-0000-0000-000000369a01');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000369a01');
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000369a02');
do $$ declare v uuid; yc uuid; begin
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000369a01', pg_temp.v('m_crm'), '{"tieu_de": "Thẻ 369 hai cạnh"}');
  perform public.chuyen_buoc(v, pg_temp.v('b3'));   -- b3 → (tự chuyển) b8 kết thúc
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = v), 'b3 tự sang b8 kết thúc';
  assert (select count(*) from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho') = 1, 'ca 1: đúng 1 yêu cầu duyệt đang chờ (sinh ở b8), không bị khoá duy nhất nuốt';
  select id into yc from public.luong_cho_duyet where ban_ghi_id = v and trang_thai = 'cho';
  perform public.duyet_luong(yc, true);
  assert (select trang_thai from public.luong_cho_duyet where id = yc) = 'dong_y', 'ca 1: duyệt được';
end $$;
reset role;
rollback;
