-- Kiểm 182: thẻ Thắng → mở lại → Thắng chỉ một điểm "chot"; Thua → mở lại → Thua chỉ một điểm "thua"; "vao_buoc" vẫn tính mỗi lần vào.
--   Tái hiện lỗi: chạy file này trên DB CHƯA có 182 (node chay-sql.js test …) → assert "chot một lần" hỏng. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000182001', 'u182@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000182a01', 'h-182', 'H182');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000182c01', '30000000-0000-0000-0000-000000182a01', 'ct182', 'Công ty 182');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000182c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000182a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000182001', '30000000-0000-0000-0000-000000182a01', '00000000-0000-0000-0000-000000182001', 'QT 182', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000182001', '10000000-0000-0000-0000-000000182c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000182a01', '20000000-0000-0000-0000-000000182001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.diem(p_the uuid, p_su_kien text) returns int language sql security definer as $$
  select count(*)::int from public.kpi_so_diem where ban_ghi_id = p_the and su_kien = p_su_kien $$;
grant execute on function pg_temp.diem(uuid, text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000182c01');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000182a01' and ma = 'crm';
-- b_2 Tư vấn · b_5 Thiết kế · b_6 Chốt (thang, tự sang b_8) · b_7 Thua (huy)
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');

select pg_temp.la('00000000-0000-0000-0000-000000182001');
do $$ begin
  perform public.luu_kpi_quy_tac(pg_temp.v('crm'), jsonb_build_array(
    jsonb_build_object('su_kien', 'the_moi', 'diem', 1), jsonb_build_object('su_kien', 'chot', 'diem', 10),
    jsonb_build_object('su_kien', 'thua', 'diem', 3), jsonb_build_object('su_kien', 'vao_buoc', 'buoc_id', pg_temp.v('b_5'), 'diem', 2)));

  insert into t values ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C1"}'));
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_5'));
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_6'));
  assert pg_temp.diem(pg_temp.v('c1'), 'chot') = 1, 'chốt lần đầu có điểm';
  -- mở lại rồi Thắng lần nữa (486: mở lại cần lý do)
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_5'), 'Mở lại thử');
  perform public.chuyen_buoc(pg_temp.v('c1'), pg_temp.v('b_6'));
  assert pg_temp.diem(pg_temp.v('c1'), 'chot') = 1, 'chot một lần mỗi thẻ, đang có ' || pg_temp.diem(pg_temp.v('c1'), 'chot');
  assert pg_temp.diem(pg_temp.v('c1'), 'vao_buoc') = 2, 'vào giai đoạn vẫn tính mỗi lần';
  assert pg_temp.diem(pg_temp.v('c1'), 'the_moi') = 1, 'thẻ mới một lần';

  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), '{"tieu_de": "C2"}'));
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_5'));
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_7'), 'Giá cao');
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_5'), 'Mở lại thử');
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_7'), 'Giá cao lần nữa');
  assert pg_temp.diem(pg_temp.v('c2'), 'thua') = 1, 'thua một lần mỗi thẻ, đang có ' || pg_temp.diem(pg_temp.v('c2'), 'thua');
  -- thua rồi mở lại và thắng: vẫn được điểm chốt
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_5'), 'Mở lại thử');
  perform public.chuyen_buoc(pg_temp.v('c2'), pg_temp.v('b_6'));
  assert pg_temp.diem(pg_temp.v('c2'), 'chot') = 1, 'thua rồi thắng vẫn có điểm chốt';
end $$;
reset role;

rollback;
