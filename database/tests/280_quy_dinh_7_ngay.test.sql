-- Kiểm 280: quy định 7 ngày khi bàn giao (sớm nhất hôm nay + 6); ngày hoàn thành SX = lắp − 2 + lịch hẹn "Hoàn thiện SX";
--   đổi ngày lắp dời ngày hoàn thành đang theo quy định; xưởng tự xếp thì giữ và lịch hẹn theo ngày xưởng xếp. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.loi(p_sql text) returns text language plpgsql as $$
begin execute p_sql; return null; exception when others then return sqlerrm; end $$;
grant execute on function pg_temp.loi(text) to authenticated;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002800' || x)::uuid, 'u280' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000280a01', 'h-280', 'H280');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000280c01', '30000000-0000-0000-0000-000000280a01', 'ban280', 'Bán 280'),
  ('10000000-0000-0000-0000-000000280c02', '30000000-0000-0000-0000-000000280a01', 'xuong280', 'Xưởng 280');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k cross join (values ('10000000-0000-0000-0000-000000280c01'::uuid, 'kinh_doanh'), ('10000000-0000-0000-0000-000000280c02'::uuid, 'san_xuat')) v(c, ma)
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000280a01' and k.ma = v.ma on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002800' || x)::uuid, '30000000-0000-0000-0000-000000280a01', ('00000000-0000-0000-0000-0000002800' || x)::uuid, 'NV 280-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000280001', '10000000-0000-0000-0000-000000280c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000280002', '10000000-0000-0000-0000-000000280c02', 'quan_doc_xuong', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.bg(k text) returns public.ban_ghi language sql security definer as $$ select * from public.ban_ghi where id = pg_temp.v(k) $$;
grant execute on function pg_temp.bg(text) to authenticated;
create function pg_temp.hen(p text) returns date language sql security definer as $$
  select e.han_chot from public.ban_ghi_lien_ket lk join public.ban_ghi e on e.id = lk.dich_id where lk.nguon_id = pg_temp.v('deal') and lk.canh_id like 'tay:su_kien:%' and e.tieu_de like p || '%' limit 1 $$;
grant execute on function pg_temp.hen(text) to authenticated;
create function pg_temp.ngay(n int) returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date + n $$;
grant execute on function pg_temp.ngay(int) to authenticated;
insert into t values ('ban', '10000000-0000-0000-0000-000000280c01'), ('xuong', '10000000-0000-0000-0000-000000280c02');
-- 645: test này dựng thẻ Sản xuất bằng bàn giao thẳng; từ 645 xưởng có CRM thì đơn vào CRM của xưởng trước → công ty xưởng ở đây bỏ mục CRM
delete from public.cong_ty_module cm using public.module m where m.id = cm.module_id and m.ma = 'crm'
  and cm.cong_ty_id in (select v from t where k in ('xuong'));
insert into t select ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000280a01' and ma in ('crm', 'san_xuat');
insert into t select 'd_thang', id from public.module_buoc where module_id = pg_temp.v('crm') and nhom = 'deal' and loai = 'thang' and dang_hoat_dong order by thu_tu limit 1;
insert into t select 'pl_loai', id from public.module_truong where module_id = pg_temp.v('san_xuat') and ten = 'Phân loại';
delete from public.cong_ty_module where cong_ty_id = pg_temp.v('ban') and module_id = pg_temp.v('san_xuat');
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id, nguoi_tao, ket_thuc_luc) values
  ('50000000-0000-0000-0000-000000280b01', '30000000-0000-0000-0000-000000280a01', pg_temp.v('ban'), pg_temp.v('crm'), pg_temp.v('d_thang'), 1, 'Bếp chị Hà',
   '20000000-0000-0000-0000-000000280001', '20000000-0000-0000-0000-000000280001', now());
insert into t values ('deal', '50000000-0000-0000-0000-000000280b01');

select pg_temp.la('00000000-0000-0000-0000-000000280001');
do $$ begin
  assert pg_temp.loi(format('select public.tao_the_san_xuat(%L, %L, %L)', pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(5), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp')))) like 'Quy định 7 ngày: ngày lắp sớm nhất%', 'ngày lắp < hôm nay + 6 bị chặn';
  insert into t values ('sx', public.tao_the_san_xuat(pg_temp.v('deal'), pg_temp.v('xuong'),
    jsonb_build_object('ngay_lap', pg_temp.ngay(6), 'truong', jsonb_build_object(pg_temp.v('pl_loai'), 'Tủ bếp'))));
end $$;
reset role;
do $$ begin
  -- 466: lắp − 2 rơi vào ngày nghỉ thì lùi về ngày làm trước đó (như dòng kiểm 8 ngày bên dưới; so cứng thì đỏ khi hôm nay + 4 là Chủ nhật)
  assert (pg_temp.bg('sx')).ngay_xong_kh = public.lui_ve_ngay_lam(pg_temp.v('xuong'), pg_temp.ngay(4)), 'ngày hoàn thành = lắp − 2';
  assert pg_temp.hen('Hoàn thiện SX — ') = public.lui_ve_ngay_lam(pg_temp.v('xuong'), pg_temp.ngay(4)), 'lịch hẹn Hoàn thiện SX';
end $$;
-- đổi ngày lắp: ngày hoàn thành đang theo quy định dời theo (không chặn 7 ngày khi đã bàn giao)
select pg_temp.la('00000000-0000-0000-0000-000000280001');
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(10), 'Thử dời ngày', 'noi_bo'); end $$;
reset role;
do $$ begin
  -- 466: lắp − 2 rơi vào ngày nghỉ thì lùi về ngày làm trước đó (test cũ so cứng, đỏ khi chạy vào thứ Bảy)
  assert (pg_temp.bg('sx')).ngay_xong_kh = public.lui_ve_ngay_lam(pg_temp.v('xuong'), pg_temp.ngay(8))
     and pg_temp.hen('Hoàn thiện SX — ') = public.lui_ve_ngay_lam(pg_temp.v('xuong'), pg_temp.ngay(8)), 'dời theo lắp mới − 2';
end $$;
-- xưởng tự xếp ngày xong → lịch hẹn theo; đổi ngày lắp tiếp thì giữ ngày xưởng xếp
-- ngày xưởng tự xếp +5: không trùng "lắp cũ − 2" kể cả khi lùi ngày nghỉ (466) — +7 trùng khi chạy vào thứ Bảy
select pg_temp.la('00000000-0000-0000-0000-000000280002');
do $$ begin perform public.xep_ngay_xong(pg_temp.v('sx'), pg_temp.ngay(5), 'Đổi lịch thử'); end $$;
reset role;
do $$ begin assert pg_temp.hen('Hoàn thiện SX — ') = pg_temp.ngay(5), 'lịch hẹn theo ngày xưởng xếp'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000280001');
do $$ begin perform public.dat_ngay_lap(pg_temp.v('deal'), pg_temp.ngay(12), 'Thử dời ngày', 'noi_bo'); end $$;
reset role;
do $$ begin
  assert (pg_temp.bg('sx')).ngay_xong_kh = pg_temp.ngay(5) and pg_temp.hen('Lắp đặt — ') = pg_temp.ngay(12), 'giữ ngày xưởng xếp, lịch lắp dời';
end $$;

rollback;
