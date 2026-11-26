-- Kiểm 225: gọi kiểu cũ (2 / 3 tham số) vẫn chạy; loại + kết quả + tệp lưu đúng (tệp thẻ khác / id lạ bị bỏ, loại sai bị chặn);
--   @Tất cả nhắc phụ trách + người tham gia trừ người viết; sửa / xoá CHỈ người viết còn xem được thẻ (quản trị cũng không), có nhật ký. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002250' || x)::uuid, 'u225' || x || '@t.local' from unnest(array['01','02','03','04']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000225a01', 'h-225', 'H225');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000225c01', '30000000-0000-0000-0000-000000225a01', 'ct225', 'Công ty 225');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000225c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000225a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002250' || x)::uuid, '30000000-0000-0000-0000-000000225a01', ('00000000-0000-0000-0000-0000002250' || x)::uuid, 'NV 225-' || x, '2024-01-01'
from unnest(array['01','02','03','04']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000225001', '10000000-0000-0000-0000-000000225c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000225002', '10000000-0000-0000-0000-000000225c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000225003', '10000000-0000-0000-0000-000000225c01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000225004', '10000000-0000-0000-0000-000000225c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000225a01', '20000000-0000-0000-0000-000000225001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t values ('ct', '10000000-0000-0000-0000-000000225c01'), ('qt', '20000000-0000-0000-0000-000000225001'),
  ('nv1', '20000000-0000-0000-0000-000000225002'), ('nv2', '20000000-0000-0000-0000-000000225003'), ('nv3', '20000000-0000-0000-0000-000000225004');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000225a01' and ma = 'crm';

-- thẻ c: NV1 phụ trách, NV3 tham gia, NV2 không dính (không xem được). Thẻ c2: thẻ khác, để thử gắn tệp sai thẻ.
select pg_temp.la('00000000-0000-0000-0000-000000225001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 225', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ khác 225')));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('c'), array[pg_temp.v('nv3')]);
end $$;
reset role;
insert into t values ('f1', gen_random_uuid()), ('f2', gen_random_uuid());
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, tao_boi) values
  (pg_temp.v('f1'), pg_temp.v('c'),  pg_temp.v('c')  || '/x/anh.png', 'anh.png', 'image/png', 10, pg_temp.v('nv1')),
  (pg_temp.v('f2'), pg_temp.v('c2'), pg_temp.v('c2') || '/x/la.pdf',  'la.pdf',  'application/pdf', 10, pg_temp.v('qt'));

do $$ begin
  -- 243 thêm p_tra_loi, p_rieng: kiểm theo tên để đúng cả trước lẫn sau 243
  assert (select bool_and(not has_function_privilege('anon', p.oid, 'execute')) from pg_proc p where p.proname = 'binh_luan_ban_ghi' and p.pronamespace = 'public'::regnamespace)
     and not has_function_privilege('anon', 'public.sua_binh_luan_ban_ghi(uuid, text, text)', 'execute')
     and not has_function_privilege('anon', 'public.xoa_binh_luan_ban_ghi(uuid)', 'execute'), 'anon không được gọi';
  assert (select count(*) from pg_proc where proname = 'binh_luan_ban_ghi' and pronamespace = 'public'::regnamespace) = 1, 'chỉ còn một bản binh_luan_ban_ghi';
end $$;

-- NV1 (phụ trách): kiểu cũ, hoạt động có loại + kết quả + tệp, @Tất cả
select pg_temp.la('00000000-0000-0000-0000-000000225002');
do $$ begin
  insert into t values ('cu2', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Kiểu cũ hai tham số'));
  insert into t values ('cu3', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Kiểu cũ có nhắc', array[pg_temp.v('qt'), pg_temp.v('nv2')]));
  insert into t values ('goi', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Gọi khách hẹn đo', '{}', 'goi_dien', '  Khách hẹn thứ 7  ',
    array[pg_temp.v('f1'), pg_temp.v('f2'), gen_random_uuid()]));
  insert into t values ('gc', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Ghi chú thường', p_ket_qua => 'không lưu'));
  insert into t values ('tc', public.binh_luan_ban_ghi(pg_temp.v('c'), '@Tất cả họp 3 giờ', p_tat_ca => true));
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'x', p_loai => 'la_lung'); raise exception 'LỖI: nhận loại lạ';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; end;
end $$;
-- QT viết @Tất cả: nhắc NV1 (phụ trách) + NV3 (tham gia)
select pg_temp.la('00000000-0000-0000-0000-000000225001');
do $$ begin
  insert into t values ('tcqt', public.binh_luan_ban_ghi(pg_temp.v('c'), 'QT gọi @Tất cả', p_tat_ca => true));
end $$;
-- NV2 không xem được thẻ: không bình luận được
select pg_temp.la('00000000-0000-0000-0000-000000225003');
do $$ begin
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'lén', p_loai => 'goi_dien'); raise exception 'LỖI: NV2 bình luận được'; exception when insufficient_privilege then null; end;
  begin perform public.sua_binh_luan_ban_ghi(pg_temp.v('goi'), 'lén sửa'); raise exception 'LỖI: NV2 sửa được'; exception when insufficient_privilege then null; end;
  begin perform public.xoa_binh_luan_ban_ghi(pg_temp.v('goi')); raise exception 'LỖI: NV2 xoá được'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ declare r public.ban_ghi_binh_luan; begin
  select * into r from public.ban_ghi_binh_luan where id = pg_temp.v('cu2');
  assert r.loai = 'ghi_chu' and r.ket_qua is null and r.tep = '{}' and r.sua_luc is null and r.nhac_ten = '{}', 'kiểu cũ 2 tham số: ' || to_jsonb(r)::text;
  assert (select nhac_ten from public.ban_ghi_binh_luan where id = pg_temp.v('cu3')) = array[pg_temp.v('qt')], 'kiểu cũ 3 tham số vẫn lọc nhắc';
  select * into r from public.ban_ghi_binh_luan where id = pg_temp.v('goi');
  assert r.loai = 'goi_dien' and r.ket_qua = 'Khách hẹn thứ 7', 'loại + kết quả: ' || to_jsonb(r)::text;
  assert r.tep = array[pg_temp.v('f1')], 'chỉ giữ tệp của thẻ này: ' || r.tep::text;
  assert (select ket_qua from public.ban_ghi_binh_luan where id = pg_temp.v('gc')) is null, 'ghi chú không lưu kết quả';
  assert (select nhac_ten from public.ban_ghi_binh_luan where id = pg_temp.v('tc')) = array[pg_temp.v('nv3')], '@Tất cả của NV1 → NV3 (trừ mình)';
  assert (select array_agg(x order by x::text) from unnest((select nhac_ten from public.ban_ghi_binh_luan where id = pg_temp.v('tcqt'))) x)
       = (select array_agg(x order by x::text) from unnest(array[pg_temp.v('nv1'), pg_temp.v('nv3')]) x), '@Tất cả của QT → NV1 + NV3';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv3') and ban_ghi_id = pg_temp.v('c') and noi_dung like '%nhắc bạn trong%@Tất cả%') = 2, 'NV3 nhận 2 thông báo @Tất cả';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = pg_temp.v('nv2') and noi_dung like '%nhắc bạn trong%'), 'NV2 không xem được thẻ thì không bị nhắc';
  assert not exists (select 1 from public.ban_ghi_binh_luan where noi_dung in ('x', 'lén')), 'loại lạ / người ngoài không ghi được';
end $$;

-- sửa / xoá: quản trị và người tham gia KHÔNG sửa, xoá được bình luận của NV1
select pg_temp.la('00000000-0000-0000-0000-000000225001');
do $$ begin
  begin perform public.sua_binh_luan_ban_ghi(pg_temp.v('goi'), 'QT sửa'); raise exception 'LỖI: QT sửa được'; exception when insufficient_privilege then null; end;
  begin perform public.xoa_binh_luan_ban_ghi(pg_temp.v('goi')); raise exception 'LỖI: QT xoá được'; exception when insufficient_privilege then null; end;
  begin perform public.sua_binh_luan_ban_ghi(gen_random_uuid(), 'không có'); raise exception 'LỖI: sửa id lạ'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000225004');
do $$ begin
  begin perform public.xoa_binh_luan_ban_ghi(pg_temp.v('goi')); raise exception 'LỖI: NV3 xoá được'; exception when insufficient_privilege then null; end;
  insert into t values ('nv3bl', public.binh_luan_ban_ghi(pg_temp.v('c'), 'NV3 viết'));
end $$;
-- NV1 sửa của mình: không đổi gì thì không đánh dấu; đổi thì có sua_luc + nhật ký; rồi xoá
select pg_temp.la('00000000-0000-0000-0000-000000225002');
do $$ begin
  perform public.sua_binh_luan_ban_ghi(pg_temp.v('goi'), ' Gọi khách hẹn đo ', 'Khách hẹn thứ 7');
end $$;
reset role;
do $$ begin assert (select sua_luc from public.ban_ghi_binh_luan where id = pg_temp.v('goi')) is null, 'không đổi gì thì chưa "đã sửa"'; end $$;
select pg_temp.la('00000000-0000-0000-0000-000000225002');
do $$ begin
  perform public.sua_binh_luan_ban_ghi(pg_temp.v('goi'), 'Gọi khách, hẹn đo chủ nhật', 'Đổi sang chủ nhật');
  perform public.xoa_binh_luan_ban_ghi(pg_temp.v('gc'));
end $$;
-- QT bỏ NV3 khỏi thẻ → NV3 hết xem được thẻ thì cũng hết sửa / xoá bình luận cũ của mình
select pg_temp.la('00000000-0000-0000-0000-000000225001');
do $$ begin perform public.dat_nguoi_ban_ghi(pg_temp.v('c'), '{}'); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000225004');
do $$ begin
  begin perform public.sua_binh_luan_ban_ghi(pg_temp.v('nv3bl'), 'sửa sau khi rời thẻ'); raise exception 'LỖI: NV3 rời thẻ vẫn sửa được'; exception when insufficient_privilege then null; end;
  begin perform public.xoa_binh_luan_ban_ghi(pg_temp.v('nv3bl')); raise exception 'LỖI: NV3 rời thẻ vẫn xoá được'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ declare r public.ban_ghi_binh_luan; k public.nhat_ky; begin
  select * into r from public.ban_ghi_binh_luan where id = pg_temp.v('goi');
  assert r.noi_dung = 'Gọi khách, hẹn đo chủ nhật' and r.ket_qua = 'Đổi sang chủ nhật' and r.sua_luc is not null and r.loai = 'goi_dien' and r.tep = array[pg_temp.v('f1')],
    'sau sửa: ' || to_jsonb(r)::text;
  select * into k from public.nhat_ky where bang = 'ban_ghi_binh_luan' and ban_ghi_id = pg_temp.v('goi')::text;
  assert k.hanh_dong = 'UPDATE' and k.truoc ->> 'noi_dung' = 'Gọi khách hẹn đo' and k.sau ->> 'noi_dung' = 'Gọi khách, hẹn đo chủ nhật'
     and k.cong_ty_id = pg_temp.v('ct') and k.nguoi = '00000000-0000-0000-0000-000000225002', 'nhật ký sửa: ' || to_jsonb(k)::text;
  assert not exists (select 1 from public.ban_ghi_binh_luan where id = pg_temp.v('gc')), 'đã xoá';
  select * into k from public.nhat_ky where bang = 'ban_ghi_binh_luan' and ban_ghi_id = pg_temp.v('gc')::text;
  assert k.hanh_dong = 'DELETE' and k.truoc ->> 'noi_dung' = 'Ghi chú thường' and k.truoc ->> 'ban_ghi_id' = pg_temp.v('c')::text, 'nhật ký xoá: ' || to_jsonb(k)::text;
  assert (select count(*) from public.nhat_ky where bang = 'ban_ghi_binh_luan' and ban_ghi_id in (select v::text from t)) = 2, 'người không có quyền không để lại nhật ký sửa / xoá';
  assert (select noi_dung from public.ban_ghi_binh_luan where id = pg_temp.v('nv3bl')) = 'NV3 viết', 'bình luận NV3 nguyên vẹn';
  assert exists (select 1 from public.ban_ghi_tep where id = pg_temp.v('f1')), 'xoá / sửa bình luận không đụng tệp';
end $$;

rollback;
