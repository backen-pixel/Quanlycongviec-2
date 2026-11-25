-- Kiểm 187: báo khi giao thẻ / đổi phụ trách (trigger hoãn tới commit — ở đây ép chạy bằng SET CONSTRAINTS ALL IMMEDIATE) và khi giao việc.
--   Không báo chính người thao tác; hàm tự báo rồi thì không báo đôi; chỉ báo người phụ trách cuối; việc: không báo khi lưu lại cùng người,
--   khi giao cho mình, khi việc đã xong. Cả file là một giao dịch nên mỗi cặp (người, thẻ) chỉ dùng cho một tình huống. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001870' || x)::uuid, 'u187' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000187a01', 'h-187', 'H187');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000187c01', '30000000-0000-0000-0000-000000187a01', 'ct187', 'Công ty 187');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000187c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000187a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001870' || x)::uuid, '30000000-0000-0000-0000-000000187a01', ('00000000-0000-0000-0000-0000001870' || x)::uuid, 'NV 187-' || x, '2024-01-01'
from unnest(array['01','02','03']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000187001', '10000000-0000-0000-0000-000000187c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000187002', '10000000-0000-0000-0000-000000187c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000187003', '10000000-0000-0000-0000-000000187c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000187a01', '20000000-0000-0000-0000-000000187001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.so(nv text, the text) returns int language sql as $$
  select count(*)::int from public.thong_bao where nhan_vien_id = pg_temp.v(nv) and ban_ghi_id = pg_temp.v(the) $$;
insert into t values ('ct', '10000000-0000-0000-0000-000000187c01'), ('qt', '20000000-0000-0000-0000-000000187001'),
  ('nv1', '20000000-0000-0000-0000-000000187002'), ('nv2', '20000000-0000-0000-0000-000000187003');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000187a01' and ma = 'crm';

do $$ begin
  assert (select tgdeferrable and tginitdeferred from pg_trigger where tgname = 'bao_doi_phu_trach' and tgrelid = 'public.ban_ghi'::regclass), 'trigger thẻ hoãn tới commit';
end $$;

select pg_temp.la('00000000-0000-0000-0000-000000187001');
do $$ begin
  -- c1: tạo thẻ giao NV1 · c2: QT tự phụ trách · c3: NV1 → NV2 trong cùng giao dịch (chỉ báo NV2)
  insert into t values
    ('c1', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C1', 'phu_trach_id', pg_temp.v('nv1')))),
    ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C2', 'phu_trach_id', pg_temp.v('qt')))),
    ('c3', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C3'))),
    ('c4', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C4'))),
    ('c5', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'C5')));
  perform public.sua_ban_ghi(pg_temp.v('c3'), jsonb_build_object('phu_trach_id', pg_temp.v('nv1')));
  perform public.sua_ban_ghi(pg_temp.v('c3'), jsonb_build_object('phu_trach_id', pg_temp.v('nv2')));
  assert pg_temp.so('nv2', 'c3') = 0, 'chưa commit thì chưa báo';
end $$;
set constraints all immediate;
set constraints all deferred;
reset role;   -- thong_bao RLS: chỉ thấy thông báo của mình → kiểm bằng quyền gốc
do $$ begin
  assert pg_temp.so('nv1', 'c1') = 1, 'tạo thẻ giao người khác → báo';
  assert (select noi_dung from public.thong_bao where nhan_vien_id = pg_temp.v('nv1') and ban_ghi_id = pg_temp.v('c1')) like 'Bạn được giao [%#%] C1 — bởi NV 187-01', 'nội dung';
  assert pg_temp.so('qt', 'c2') = 0, 'không báo chính mình';
  assert pg_temp.so('nv1', 'c3') = 0 and pg_temp.so('nv2', 'c3') = 1, 'chỉ báo phụ trách cuối';
end $$;

-- hàm tự báo (kiểu luong_den / tự giao 110): đổi phụ trách rồi gửi "Bạn được giao …" → trigger không báo đôi
do $$ begin
  update public.ban_ghi set phu_trach_id = pg_temp.v('nv1') where id = pg_temp.v('c4');
  perform public.gui_thong_bao((select he_sinh_thai_id from public.ban_ghi where id = pg_temp.v('c4')), pg_temp.v('nv1'), 'Bạn được giao C4 (quy trình tự giao)', pg_temp.v('c4'));
end $$;
set constraints all immediate;
set constraints all deferred;
do $$ begin
  assert pg_temp.so('nv1', 'c4') = 1, 'không báo đôi';
end $$;

-- việc
select pg_temp.la('00000000-0000-0000-0000-000000187001');
do $$ declare v uuid; begin
  v := public.luu_viec_ban_ghi(pg_temp.v('c5'), null, jsonb_build_object('tieu_de', 'Gọi khách', 'nguoi_lam_id', pg_temp.v('nv2'), 'han', '2030-01-02'));
  perform public.luu_viec_ban_ghi(pg_temp.v('c5'), v, jsonb_build_object('tieu_de', 'Gọi khách lần 2'));
  perform public.luu_viec_ban_ghi(pg_temp.v('c5'), v, jsonb_build_object('nguoi_lam_id', pg_temp.v('qt')));
  perform public.luu_viec_ban_ghi(pg_temp.v('c5'), null, jsonb_build_object('tieu_de', 'Xong rồi', 'nguoi_lam_id', pg_temp.v('nv1'), 'xong', true));
end $$;
reset role;
do $$ begin
  assert pg_temp.so('nv2', 'c5') = 1, 'giao việc → báo ngay, lưu lại cùng người không báo thêm';
  assert (select noi_dung from public.thong_bao where nhan_vien_id = pg_temp.v('nv2') and ban_ghi_id = pg_temp.v('c5')) like 'Bạn có việc mới: Gọi khách (hạn 02/01/2030) — [%] C5', 'nội dung việc';
  assert pg_temp.so('qt', 'c5') = 0, 'giao cho mình không báo';
  assert pg_temp.so('nv1', 'c5') = 0, 'việc đã xong không báo';
end $$;
-- thông báo việc không chặn thông báo giao thẻ cùng giao dịch
do $$ begin
  update public.ban_ghi set phu_trach_id = pg_temp.v('nv2') where id = pg_temp.v('c5');
end $$;
set constraints all immediate;
do $$ begin
  assert pg_temp.so('nv2', 'c5') = 2, 'thẻ vẫn báo dù đã có thông báo việc';
end $$;

rollback;
