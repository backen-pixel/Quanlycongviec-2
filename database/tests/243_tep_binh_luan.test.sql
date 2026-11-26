-- Kiểm 243: trả lời theo luồng (cùng thẻ, một cấp, báo người viết gốc), cảm xúc bật / tắt, bình luận riêng tư (quản trị / người tham gia
--   ngoài nhóm KHÔNG thấy ở chi tiết thẻ, RLS bảng, tổng quan, lịch sử báo cáo ngày), đã xem + số chưa đọc, tệp mang giai đoạn của việc,
--   quyền anon / người ngoài thẻ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002430' || x)::uuid, 'u243' || x || '@t.local' from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000243a01', 'h-243', 'H243');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000243c01', '30000000-0000-0000-0000-000000243a01', 'ct243', 'Công ty 243');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000243c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000243a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002430' || x)::uuid, '30000000-0000-0000-0000-000000243a01', ('00000000-0000-0000-0000-0000002430' || x)::uuid, 'NV 243-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
select ('20000000-0000-0000-0000-0000002430' || x)::uuid, '10000000-0000-0000-0000-000000243c01', case x when '01' then 'quan_tri' else 'nhan_vien' end, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000243a01', '20000000-0000-0000-0000-000000243001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- qt = quản trị; nv1 = phụ trách thẻ c; nv2 = không xem được thẻ c; nv3, nv4 = người tham gia thẻ c
insert into t values ('ct', '10000000-0000-0000-0000-000000243c01'), ('qt', '20000000-0000-0000-0000-000000243001'),
  ('nv1', '20000000-0000-0000-0000-000000243002'), ('nv2', '20000000-0000-0000-0000-000000243003'),
  ('nv3', '20000000-0000-0000-0000-000000243004'), ('nv4', '20000000-0000-0000-0000-000000243005');
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000243a01' and ma = 'crm';

select pg_temp.la('00000000-0000-0000-0000-000000243001');
do $$ begin
  insert into t values ('c', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ 243', 'phu_trach_id', pg_temp.v('nv1'))));
  insert into t values ('c2', public.tao_ban_ghi(pg_temp.v('ct'), pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Thẻ khác 243')));
  perform public.dat_nguoi_ban_ghi(pg_temp.v('c'), array[pg_temp.v('nv3'), pg_temp.v('nv4')]);
  insert into t values ('v1', public.luu_viec_ban_ghi(pg_temp.v('c'), null, jsonb_build_object('tieu_de', 'Đo hiện trạng')));
end $$;
reset role;

-- ── quyền: anon không gọi / không đọc; một bản binh_luan_ban_ghi; hàm luật nội bộ không mở cho authenticated ──
do $$ begin
  assert not has_function_privilege('anon', 'public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean, uuid, boolean)', 'execute')
     and not has_function_privilege('anon', 'public.cam_xuc_binh_luan(uuid, text)', 'execute')
     and not has_function_privilege('anon', 'public.da_xem_binh_luan(uuid)', 'execute')
     and not has_function_privilege('anon', 'public.toi_xem_binh_luan(uuid)', 'execute'), 'anon không được gọi';
  assert has_function_privilege('authenticated', 'public.cam_xuc_binh_luan(uuid, text)', 'execute')
     and has_function_privilege('authenticated', 'public.da_xem_binh_luan(uuid)', 'execute')
     and has_function_privilege('authenticated', 'public.binh_luan_ban_ghi(uuid, text, uuid[], text, text, uuid[], boolean, uuid, boolean)', 'execute'), 'authenticated gọi được';
  assert not has_function_privilege('authenticated', 'public.nv_xem_binh_luan(uuid, uuid)', 'execute'), 'nv_xem_binh_luan là hàm nội bộ';
  assert not has_table_privilege('anon', 'public.ban_ghi_binh_luan_cam_xuc', 'select') and not has_table_privilege('anon', 'public.ban_ghi_binh_luan_xem', 'select'), 'anon không đọc bảng mới';
  assert not has_table_privilege('authenticated', 'public.ban_ghi_binh_luan_cam_xuc', 'insert') and not has_table_privilege('authenticated', 'public.ban_ghi_binh_luan_xem', 'update'), 'authenticated chỉ SELECT';
  assert (select relrowsecurity from pg_class where oid = 'public.ban_ghi_binh_luan_cam_xuc'::regclass)
     and (select relrowsecurity from pg_class where oid = 'public.ban_ghi_binh_luan_xem'::regclass), 'bảng mới bật RLS';
  assert (select count(*) from pg_proc where proname = 'binh_luan_ban_ghi' and pronamespace = 'public'::regnamespace) = 1, 'chỉ một bản binh_luan_ban_ghi';
  assert (select prosecdef and proconfig @> array['search_path=""'] from pg_proc where oid = 'public.da_xem_binh_luan(uuid)'::regprocedure), 'security definer + search_path rỗng';
end $$;

-- ── luồng trả lời ──
select pg_temp.la('00000000-0000-0000-0000-000000243004');   -- nv3
do $$ begin
  insert into t values ('cu', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Kiểu gọi cũ'));
  insert into t values ('p', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Bình luận gốc công khai'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243005');   -- nv4 trả lời nv3
do $$ begin
  insert into t values ('r1', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Trả lời của NV4', p_tra_loi => pg_temp.v('p'), p_rieng => true));
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'Trả lời cấp 2', p_tra_loi => pg_temp.v('r1')); raise exception 'LỖI: trả lời được cấp 2';
  exception when invalid_parameter_value then null; end;
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c2'), 'Trả lời chéo thẻ', p_tra_loi => pg_temp.v('p')); raise exception 'LỖI: trả lời chéo thẻ';
  exception when insufficient_privilege or invalid_parameter_value then null; end;
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'Trả lời id lạ', p_tra_loi => gen_random_uuid()); raise exception 'LỖI: trả lời id lạ';
  exception when invalid_parameter_value then null; end;
end $$;
-- quản trị viết ở thẻ c2, rồi thử dùng nó làm gốc cho trả lời ở thẻ c
select pg_temp.la('00000000-0000-0000-0000-000000243001');
do $$ begin
  insert into t values ('p2', public.binh_luan_ban_ghi(pg_temp.v('c2'), 'Gốc ở thẻ khác'));
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'Trả lời gốc thẻ khác', p_tra_loi => pg_temp.v('p2')); raise exception 'LỖI: gốc khác thẻ';
  exception when invalid_parameter_value then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243003');   -- nv2 không xem được thẻ
do $$ begin
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'lén', p_tra_loi => pg_temp.v('p')); raise exception 'LỖI: NV2 trả lời được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ declare r public.ban_ghi_binh_luan; begin
  select * into r from public.ban_ghi_binh_luan where id = pg_temp.v('cu');
  assert r.tra_loi_id is null and not r.rieng, 'gọi kiểu cũ: không luồng, công khai';
  select * into r from public.ban_ghi_binh_luan where id = pg_temp.v('r1');
  assert r.tra_loi_id = pg_temp.v('p') and not r.rieng, 'trả lời gắn gốc, theo cờ công khai của gốc (bỏ p_rieng)';
  assert (select count(*) from public.thong_bao where nhan_vien_id = pg_temp.v('nv3') and ban_ghi_id = pg_temp.v('c') and noi_dung like '%trả lời bình luận của bạn%') = 1,
    'người viết gốc nhận thông báo trả lời';
  assert (select count(*) from public.ban_ghi_binh_luan where ban_ghi_id = pg_temp.v('c') and noi_dung like 'Trả lời%') = 1, 'không lưu trả lời sai';
end $$;

-- ── bình luận riêng tư ──
select pg_temp.la('00000000-0000-0000-0000-000000243004');   -- nv3 viết riêng, không nhắc ai; rồi riêng có nhắc nv4
do $$ begin
  insert into t values ('rg', public.binh_luan_ban_ghi(pg_temp.v('c'), 'BÍ MẬT giá chốt 243', p_rieng => true));
  insert into t values ('rg2', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Riêng nhắc @NV 243-05', array[pg_temp.v('nv4')], p_rieng => true));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243002');   -- nv1 phụ trách: thấy, trả lời → trả lời cũng riêng
do $$ declare d jsonb; begin
  d := public.chi_tiet_ban_ghi(pg_temp.v('c'));
  assert exists (select 1 from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'id' = pg_temp.v('rg')::text and (x ->> 'rieng')::boolean), 'phụ trách thấy bình luận riêng';
  assert (select count(*) from public.ban_ghi_binh_luan where id = pg_temp.v('rg')) = 1, 'RLS: phụ trách đọc được dòng riêng';
  insert into t values ('rr', public.binh_luan_ban_ghi(pg_temp.v('c'), 'Phụ trách trả lời riêng', p_tra_loi => pg_temp.v('rg')));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243001');   -- quản trị: xem được thẻ nhưng ngoài nhóm
do $$ declare d jsonb; begin
  d := public.chi_tiet_ban_ghi(pg_temp.v('c'));
  assert not exists (select 1 from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'id' in (pg_temp.v('rg')::text, pg_temp.v('rr')::text, pg_temp.v('rg2')::text)),
    'quản trị không thấy bình luận / trả lời riêng';
  assert d::text not like '%BÍ MẬT%', 'không lộ nội dung riêng ở chi tiết thẻ';
  assert (select count(*) from public.ban_ghi_binh_luan where id in (pg_temp.v('rg'), pg_temp.v('rr'), pg_temp.v('rg2'))) = 0, 'RLS: quản trị không đọc được dòng riêng';
  assert (select count(*) from public.ban_ghi_binh_luan where id = pg_temp.v('p')) = 1, 'RLS: dòng công khai vẫn đọc được';
  assert not public.toi_xem_binh_luan(pg_temp.v('rg')) and public.toi_xem_binh_luan(pg_temp.v('p')), 'toi_xem_binh_luan đúng luật';
  begin perform public.binh_luan_ban_ghi(pg_temp.v('c'), 'QT trả lời riêng', p_tra_loi => pg_temp.v('rg')); raise exception 'LỖI: quản trị trả lời bình luận riêng';
  exception when invalid_parameter_value then null; end;
  begin perform public.cam_xuc_binh_luan(pg_temp.v('rg'), 'like'); raise exception 'LỖI: quản trị thả cảm xúc bình luận riêng';
  exception when insufficient_privilege then null; end;
  d := public.tong_quan_module(pg_temp.v('ct'), pg_temp.v('crm'), (now() at time zone 'Asia/Ho_Chi_Minh')::date, (now() at time zone 'Asia/Ho_Chi_Minh')::date);
  assert (d -> 'hoat_dong_gan_day')::text not like '%BÍ MẬT%', 'tổng quan không lộ bình luận riêng';
  assert (d -> 'hoat_dong_gan_day')::text like '%Bình luận gốc công khai%', 'tổng quan vẫn có bình luận công khai';
  d := public.bcn_crm_lich_su(pg_temp.v('ct'), pg_temp.v('nv3'), (now() at time zone 'Asia/Ho_Chi_Minh')::date);
  assert d::text not like '%BÍ MẬT%' and d::text like '%(Bình luận riêng tư)%', 'lịch sử ngày: giấu nội dung riêng, vẫn đếm hoạt động';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243005');   -- nv4 tham gia: không thấy rg / rr, thấy rg2 (được nhắc)
do $$ declare d jsonb; begin
  d := public.chi_tiet_ban_ghi(pg_temp.v('c'));
  assert not exists (select 1 from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'id' in (pg_temp.v('rg')::text, pg_temp.v('rr')::text)), 'người tham gia ngoài nhóm không thấy';
  assert exists (select 1 from jsonb_array_elements(d -> 'dong_thoi_gian') x where x ->> 'id' = pg_temp.v('rg2')::text), 'người được nhắc thấy bình luận riêng';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243004');   -- nv3 (người viết gốc) thấy trả lời riêng của phụ trách
do $$ declare d jsonb; begin
  d := public.chi_tiet_ban_ghi(pg_temp.v('c'));
  assert exists (select 1 from jsonb_array_elements(d -> 'dong_thoi_gian') x
                 where x ->> 'id' = pg_temp.v('rr')::text and x ->> 'tra_loi_id' = pg_temp.v('rg')::text and (x ->> 'rieng')::boolean), 'người viết gốc thấy trả lời riêng';
end $$;
reset role;
do $$ begin
  assert (select rieng from public.ban_ghi_binh_luan where id = pg_temp.v('rr')), 'trả lời bình luận riêng tự riêng';
end $$;

-- ── cảm xúc ──
select pg_temp.la('00000000-0000-0000-0000-000000243005');   -- nv4
do $$ declare d jsonb; x jsonb; begin
  assert public.cam_xuc_binh_luan(pg_temp.v('p'), 'like'), 'bật like';
  assert not public.cam_xuc_binh_luan(pg_temp.v('p'), 'like'), 'bấm lại → tắt like';
  assert public.cam_xuc_binh_luan(pg_temp.v('p'), 'tim'), 'bật tim';
  assert (select count(*) from public.ban_ghi_binh_luan_cam_xuc where binh_luan_id = pg_temp.v('p')) = 1, 'còn đúng một cảm xúc';
  begin perform public.cam_xuc_binh_luan(pg_temp.v('p'), 'gian_du'); raise exception 'LỖI: nhận cảm xúc lạ';
  exception when invalid_parameter_value then null; end;
  assert public.cam_xuc_binh_luan(pg_temp.v('rg2'), 'xong'), 'được nhắc → thả được trên bình luận riêng';
  d := public.chi_tiet_ban_ghi(pg_temp.v('c'));
  select e -> 'cam_xuc' into x from jsonb_array_elements(d -> 'dong_thoi_gian') e where e ->> 'id' = pg_temp.v('p')::text;
  assert x = jsonb_build_array(jsonb_build_object('ma', 'tim', 'nguoi', jsonb_build_array('NV 243-05'), 'cua_toi', true)), 'chi tiết trả cảm xúc gom theo loại: ' || x::text;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243001');   -- quản trị: thấy cảm xúc trên bình luận công khai, không thấy trên bình luận riêng
do $$ begin
  assert (select count(*) from public.ban_ghi_binh_luan_cam_xuc where binh_luan_id = pg_temp.v('p')) = 1, 'RLS cảm xúc: bình luận công khai';
  assert (select count(*) from public.ban_ghi_binh_luan_cam_xuc where binh_luan_id = pg_temp.v('rg2')) = 0, 'RLS cảm xúc: bình luận riêng bị ẩn';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243003');   -- nv2 ngoài thẻ
do $$ begin
  begin perform public.cam_xuc_binh_luan(pg_temp.v('p'), 'like'); raise exception 'LỖI: NV2 thả cảm xúc';
  exception when insufficient_privilege then null; end;
  begin perform public.cam_xuc_binh_luan(gen_random_uuid(), 'like'); raise exception 'LỖI: id lạ không báo quyền';
  exception when insufficient_privilege then null; end;
  begin perform public.da_xem_binh_luan(pg_temp.v('c')); raise exception 'LỖI: NV2 ghi đã xem';
  exception when insufficient_privilege then null; end;
  assert (select count(*) from public.ban_ghi_binh_luan_cam_xuc) = 0 and (select count(*) from public.ban_ghi_binh_luan) = 0
     and (select count(*) from public.ban_ghi_binh_luan_xem) = 0, 'NV2 không đọc được gì của thẻ c';
end $$;

-- ── đã xem + chưa đọc: lùi giờ bình luận để so với lần xem (cùng giao dịch now() không đổi) ──
reset role;
update public.ban_ghi_binh_luan set tao_luc = now() - interval '10 minutes' where ban_ghi_id = pg_temp.v('c');
update public.ban_ghi_binh_luan set tao_luc = now() - interval '1 minute' where id = pg_temp.v('rg2');   -- bình luận mới nhất của nv3 (riêng, nhắc nv4)
select pg_temp.la('00000000-0000-0000-0000-000000243005');   -- nv4 chưa mở tab: đếm bình luận người khác mình thấy (cu, p, rg2; không rg / rr)
do $$ declare d jsonb; begin
  assert (public.chi_tiet_ban_ghi(pg_temp.v('c')) ->> 'binh_luan_chua_doc')::int = 3, 'chưa đọc trước khi mở tab: ' || (public.chi_tiet_ban_ghi(pg_temp.v('c')) ->> 'binh_luan_chua_doc');
  d := public.da_xem_binh_luan(pg_temp.v('c'));
  assert d ->> 'binh_luan_id' = pg_temp.v('r1')::text and d -> 'nguoi' = '[]'::jsonb, 'đã xem của nv4: chưa ai xem sau trả lời của mình';
  assert (public.chi_tiet_ban_ghi(pg_temp.v('c')) ->> 'binh_luan_chua_doc')::int = 0, 'mở tab xong hết chưa đọc';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243001');   -- quản trị mở tab (ngoài nhóm của rg2)
do $$ begin perform public.da_xem_binh_luan(pg_temp.v('c')); end $$;
select pg_temp.la('00000000-0000-0000-0000-000000243004');   -- nv3: bình luận mới nhất là rg2 → "Đã xem" chỉ có nv4, không có quản trị
do $$ declare d jsonb; begin
  d := public.da_xem_binh_luan(pg_temp.v('c'));
  assert d ->> 'binh_luan_id' = pg_temp.v('rg2')::text, 'bình luận mới nhất của tôi';
  assert d -> 'nguoi' = jsonb_build_array('NV 243-05'), 'đã xem: chỉ người xem được bình luận riêng: ' || (d -> 'nguoi')::text;
  assert (select count(*) from public.ban_ghi_binh_luan_xem where ban_ghi_id = pg_temp.v('c')) = 3, 'RLS đã xem: người xem thẻ đọc được';
end $$;

-- ── tệp theo việc: tên giai đoạn của việc ──
reset role;
insert into t values ('f1', gen_random_uuid()), ('f2', gen_random_uuid());
insert into public.ban_ghi_tep (id, ban_ghi_id, duong, ten, loai, co, tao_boi, viec_id) values
  (pg_temp.v('f1'), pg_temp.v('c'), pg_temp.v('c') || '/x/a.png', 'a.png', 'image/png', 10, pg_temp.v('nv1'), pg_temp.v('v1')),
  (pg_temp.v('f2'), pg_temp.v('c'), pg_temp.v('c') || '/x/b.pdf', 'b.pdf', 'application/pdf', 10, pg_temp.v('nv1'), null);
select pg_temp.la('00000000-0000-0000-0000-000000243002');
do $$ declare d jsonb; v_ten text; begin
  select mb.ten into v_ten from public.ban_ghi b join public.module_buoc mb on mb.id = b.buoc_id where b.id = pg_temp.v('c');
  d := public.ds_tep_ban_ghi(pg_temp.v('c'));
  assert (select x ->> 'giai_doan' from jsonb_array_elements(d) x where x ->> 'id' = pg_temp.v('f1')::text) = v_ten, 'tệp gắn việc mang tên giai đoạn của việc';
  assert (select x ->> 'viec' from jsonb_array_elements(d) x where x ->> 'id' = pg_temp.v('f1')::text) = 'Đo hiện trạng', 'tệp gắn việc mang tên việc';
  assert (select x -> 'giai_doan' from jsonb_array_elements(d) x where x ->> 'id' = pg_temp.v('f2')::text) = 'null'::jsonb, 'tệp chung không có giai đoạn';
end $$;

-- ── xoá bình luận gốc: trả lời của người khác còn, thành bình luận thường ──
select pg_temp.la('00000000-0000-0000-0000-000000243004');
do $$ begin perform public.xoa_binh_luan_ban_ghi(pg_temp.v('p')); end $$;
reset role;
do $$ begin
  assert (select tra_loi_id from public.ban_ghi_binh_luan where id = pg_temp.v('r1')) is null, 'xoá gốc: trả lời còn, bỏ liên kết';
  assert not exists (select 1 from public.ban_ghi_binh_luan_cam_xuc where binh_luan_id = pg_temp.v('p')), 'xoá gốc: cảm xúc đi theo';
end $$;

rollback;
