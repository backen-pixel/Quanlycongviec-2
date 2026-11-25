-- Kiểm 071: gộp khách trùng SĐT — điều kiện (cùng công ty, cùng SĐT, quyền trên khách / thẻ / hội thoại), chuyển thẻ, kênh,
-- hội thoại (dồn tin cùng Trang, bỏ tin trùng mã; khác Trang đổi chủ), nhật ký tự động, điền ô trống, nhật ký GOP. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · QT = quản lý công ty A · N1, N2 = nhân viên A · B = công ty khác cùng HST
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000710' || x)::uuid, 'u71' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000071a01', 'h-071', 'H71');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000071a01', '30000000-0000-0000-0000-000000071a01', 'A71', 'A71'),
  ('10000000-0000-0000-0000-000000071b01', '30000000-0000-0000-0000-000000071a01', 'B71', 'B71');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000710' || x)::uuid, '30000000-0000-0000-0000-000000071a01', ('00000000-0000-0000-0000-0000000710' || x)::uuid, '71-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000071a01', '20000000-0000-0000-0000-000000071001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000071002', '10000000-0000-0000-0000-000000071a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000071003', '10000000-0000-0000-0000-000000071a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000071004', '10000000-0000-0000-0000-000000071a01', 'nhan_vien', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000071a01' and ma = 'crm';

-- ── N1: kh1 (giữ), kh2 cùng số khác đầu số, kh4 khác số; mỗi khách một thẻ N1 tạo ──
select pg_temp.la('00000000-0000-0000-0000-000000071003');
do $$ declare v uuid; begin
  insert into t values ('kh1', public.luu_doi_tac('10000000-0000-0000-0000-000000071a01', null, '{"ten": "Anh Nam", "sdt": "0903123456", "ghi_chu": "Khách cũ"}'));
  insert into t values ('kh2', public.luu_doi_tac('10000000-0000-0000-0000-000000071a01', null,
    '{"ten": "Nam FB", "sdt": "+84903123456", "email": "nam@x.vn", "dia_chi": "Q7", "ghi_chu": "Hỏi qua Facebook"}'));
  insert into t values ('kh4', public.luu_doi_tac('10000000-0000-0000-0000-000000071a01', null, '{"ten": "Khác số", "sdt": "0911000111"}'));
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000071a01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 1"}'); insert into t values ('t1', v); perform public.gan_doi_tac(v, pg_temp.v('kh1'));
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000071a01', pg_temp.v('crm'), '{"tieu_de": "Thẻ 2"}'); insert into t values ('t2', v); perform public.gan_doi_tac(v, pg_temp.v('kh2'));
end $$;
reset role;
-- kh5: cùng số, N1 tạo, nhưng có thẻ t5 của N2 mà N1 không tham gia
insert into t values ('kh5', gen_random_uuid());
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt, tao_boi)
values ((select v from t where k = 'kh5'), '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', 'Nam số 3', '84903123456', '20000000-0000-0000-0000-000000071003');
insert into t values ('t5', gen_random_uuid());
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, doi_tac_id)
select (select v from t where k = 't5'), '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', m.id,
       (select id from public.module_buoc where module_id = m.id and loai = 'bat_dau' order by thu_tu limit 1), 99, 'Thẻ của N2',
       '20000000-0000-0000-0000-000000071004', '20000000-0000-0000-0000-000000071004', (select v from t where k = 'kh5')
from public.module m where m.id = (select v from t where k = 'crm');
-- khách công ty B cùng số
insert into t values ('khb', gen_random_uuid());
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, ten, sdt) values
  ((select v from t where k = 'khb'), '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071b01', 'Nam bên B', '0903123456');
-- hội thoại: Trang P — kh1 (m1, m2) và kh2 (m2 trùng, m3); Trang Q — kh2 (m4). Nhật ký tự động trên hội thoại kh2 / Trang P.
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id) values
  ('70000000-0000-0000-0000-000000071a01', '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', 'facebook', '717171', 'Trang P', (select v from t where k = 'crm')),
  ('70000000-0000-0000-0000-000000071a02', '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', 'zalo', '727272', 'OA Q', (select v from t where k = 'crm'));
insert into public.doi_tac_kenh (doi_tac_id, kenh, tai_khoan, ma) values ((select v from t where k = 'kh2'), 'facebook', '717171', 'psid-nam');
insert into t (k, v) values ('ht1', gen_random_uuid()), ('ht2', gen_random_uuid()), ('ht3', gen_random_uuid());
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id, tin_cuoi_luc, tin_cuoi_khach) values
  ((select v from t where k = 'ht1'), '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', '70000000-0000-0000-0000-000000071a01',
   (select v from t where k = 'kh1'), (select v from t where k = 't1'), now() - interval '2 day', now() - interval '2 day'),
  ((select v from t where k = 'ht2'), '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', '70000000-0000-0000-0000-000000071a01',
   (select v from t where k = 'kh2'), (select v from t where k = 't2'), now() - interval '1 hour', now() - interval '1 hour'),
  ((select v from t where k = 'ht3'), '30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', '70000000-0000-0000-0000-000000071a02',
   (select v from t where k = 'kh2'), (select v from t where k = 't2'), now(), now());
insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, luc) values
  ((select v from t where k = 'ht1'), (select v from t where k = 't1'), 'vao', 'm1', 'một', now() - interval '3 day'),
  ((select v from t where k = 'ht1'), (select v from t where k = 't1'), 'vao', 'm2', 'hai', now() - interval '2 day'),
  ((select v from t where k = 'ht2'), (select v from t where k = 't2'), 'vao', 'm2', 'hai', now() - interval '2 day'),
  ((select v from t where k = 'ht2'), (select v from t where k = 't2'), 'vao', 'm3', 'ba', now() - interval '1 hour'),
  ((select v from t where k = 'ht3'), (select v from t where k = 't2'), 'vao', 'm4', 'bốn', now());
insert into public.tu_dong_nhat_ky (he_sinh_thai_id, cong_ty_id, ket_noi_id, hoi_thoai_id, doi_tac_id, viec, ket_qua, chi_tiet)
values ('30000000-0000-0000-0000-000000071a01', '10000000-0000-0000-0000-000000071a01', '70000000-0000-0000-0000-000000071a01',
        (select v from t where k = 'ht2'), (select v from t where k = 'kh2'), 'tao_lead', 'xong', null);

-- ── Từ chối: danh sách rỗng / chỉ chính nó, khác số, người khác không sửa được, thẻ của người khác, khác công ty ──
select pg_temp.la('00000000-0000-0000-0000-000000071003');
do $$ begin
  begin perform public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh1')]); raise exception 'LỖI: gộp vào chính nó';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh4')]); raise exception 'LỖI: gộp khác số';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; assert sqlerrm like '%khác số điện thoại%', sqlerrm; end;
  begin perform public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh5')]); raise exception 'LỖI: chuyển thẻ người khác';
    exception when insufficient_privilege then assert sqlerrm like '%thẻ bạn không được sửa%', sqlerrm; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000071004');
do $$ begin
  begin perform public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh2')]); raise exception 'LỖI: N2 gộp khách của N1';
    exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000071001');
do $$ begin
  begin perform public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('khb')]); raise exception 'LỖI: gộp khác công ty';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; assert sqlerrm like '%cùng công ty%', sqlerrm; end;
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.doi_tac where id in (pg_temp.v('kh2'), pg_temp.v('kh4'), pg_temp.v('kh5'))) = 3, 'từ chối thì không đổi gì';
end $$;

-- ── N1 gộp kh2 vào kh1 ──
select pg_temp.la('00000000-0000-0000-0000-000000071003');
do $$ declare r jsonb; begin
  r := public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh2'), pg_temp.v('kh2'), null]);
  assert r = '{"khach": 1, "the": 1, "hoi_thoai": 2, "tin": 1}', r::text;
end $$;
reset role;
do $$ declare d public.doi_tac; begin
  assert not exists (select 1 from public.doi_tac where id = pg_temp.v('kh2')), 'bản bỏ đã xoá';
  assert (select doi_tac_id from public.ban_ghi where id = pg_temp.v('t2')) = pg_temp.v('kh1'), 'thẻ chuyển sang bản giữ';
  assert (select doi_tac_id from public.doi_tac_kenh where ma = 'psid-nam') = pg_temp.v('kh1'), 'định danh kênh chuyển';
  assert not exists (select 1 from public.kh_hoi_thoai where id = pg_temp.v('ht2')), 'hội thoại cùng Trang đã dồn';
  assert (select array_agg(ma_tin order by luc) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht1')) = array['m1', 'm2', 'm3'], 'tin dồn, bỏ trùng';
  assert (select tin_cuoi_khach > now() - interval '2 hour' from public.kh_hoi_thoai where id = pg_temp.v('ht1')), 'tin cuối lấy mới nhất';
  assert (select ban_ghi_id from public.kh_hoi_thoai where id = pg_temp.v('ht1')) = pg_temp.v('t1'), 'hội thoại giữ thẻ của bản giữ';
  assert (select doi_tac_id from public.kh_hoi_thoai where id = pg_temp.v('ht3')) = pg_temp.v('kh1'), 'hội thoại khác Trang đổi chủ';
  assert (select hoi_thoai_id = pg_temp.v('ht1') and doi_tac_id = pg_temp.v('kh1') from public.tu_dong_nhat_ky where ket_noi_id = '70000000-0000-0000-0000-000000071a01'),
    'nhật ký tự động theo sang';
  select * into d from public.doi_tac where id = pg_temp.v('kh1');
  assert d.ten = 'Anh Nam' and d.sdt = '0903123456' and d.email = 'nam@x.vn' and d.dia_chi = 'Q7', 'giữ tên/số, điền ô trống';
  assert d.ghi_chu = E'Khách cũ\nHỏi qua Facebook', d.ghi_chu;
  assert exists (select 1 from public.nhat_ky where bang = 'doi_tac' and hanh_dong = 'GOP' and ban_ghi_id = pg_temp.v('kh1')::text
                 and sau -> 'gop_tu' ? pg_temp.v('kh2')::text), 'nhật ký GOP';
  assert not exists (select 1 from public.nhat_ky where bang = 'doi_tac' and (coalesce(sau::text, '') || coalesce(truoc::text, '')) like '%903123456%'),
    'nhật ký không ghi SĐT';
end $$;

-- ── QT (sửa được mọi thẻ công ty) gộp được kh5 có thẻ của N2 ──
select pg_temp.la('00000000-0000-0000-0000-000000071002');
do $$ declare r jsonb; begin
  r := public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh5')]);
  assert (r ->> 'the')::int = 1, 'QT chuyển thẻ của N2';
  begin perform public.gop_doi_tac(pg_temp.v('kh1'), array[pg_temp.v('kh5')]); raise exception 'LỖI: gộp lại khách đã xoá';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;
do $$ begin
  assert (select doi_tac_id from public.ban_ghi where id = pg_temp.v('t5')) = pg_temp.v('kh1'), 'thẻ N2 về bản giữ';
end $$;
rollback;
