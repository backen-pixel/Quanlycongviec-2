-- Kiểm 110: pipeline theo công ty / khu vực (ADR 0001).
--   Dữ liệu cũ vào pipeline mặc định; tạo pipeline Q2 = chép, thẻ Q2 sang bước cùng mã; thẻ mới theo khu vực; không kéo sang bước pipeline khác;
--   đổi khu vực ánh xạ theo ma_chuan (thiếu → cột bắt đầu; thẻ đã đóng thiếu bước kết thúc cùng mã → chặn);
--   luồng chạy từ bước pipeline riêng cùng mã, đổi pipeline không chạy lại; khu vực công ty khác / người không phải quản trị HST bị chặn. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000110001', 'u110a@t.local'), ('00000000-0000-0000-0000-000000110002', 'u110b@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000110a01', 'h-110', 'H110');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000110c01', '30000000-0000-0000-0000-000000110a01', 'ct110a', 'Công ty A'),
  ('10000000-0000-0000-0000-000000110c02', '30000000-0000-0000-0000-000000110a01', 'ct110b', 'Công ty B');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select c, k.id, k.he_sinh_thai_id from public.khoi k,
  unnest(array['10000000-0000-0000-0000-000000110c01', '10000000-0000-0000-0000-000000110c02']::uuid[]) c
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000110a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000110b01', '10000000-0000-0000-0000-000000110c01', 'HCM'),
  ('40000000-0000-0000-0000-000000110b02', '10000000-0000-0000-0000-000000110c01', 'Q2'),
  ('40000000-0000-0000-0000-000000110b03', '10000000-0000-0000-0000-000000110c02', 'Hà Nội B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000110001', '30000000-0000-0000-0000-000000110a01', '00000000-0000-0000-0000-000000110001', 'Quản trị 110', '2024-01-01'),
  ('20000000-0000-0000-0000-000000110002', '30000000-0000-0000-0000-000000110a01', '00000000-0000-0000-0000-000000110002', 'Quản lý cty A', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000110001', '10000000-0000-0000-0000-000000110c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000110001', '10000000-0000-0000-0000-000000110c02', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000110002', '10000000-0000-0000-0000-000000110c01', 'quan_tri', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000110a01', '20000000-0000-0000-0000-000000110001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
-- bước của pipeline p theo mã
create function pg_temp.b(p uuid, ma text) returns uuid language sql as $$ select id from public.module_buoc where pipeline_id = p and ma_chuan = ma and dang_hoat_dong $$;
grant execute on function pg_temp.b(uuid, text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000110a01' and ma = 'crm';
insert into t select 'pl_md', id from public.module_pipeline where module_id = pg_temp.v('crm') and cong_ty_id is null;

-- ── dữ liệu: mọi bước có pipeline + mã; HST mới có pipeline mặc định (trigger) mang đúng 9 bước mẫu ──
do $$ begin
  assert not exists (select 1 from public.module_buoc where pipeline_id is null or ma_chuan is null), 'mọi bước có pipeline + mã';
  assert not exists (select 1 from public.module m where not exists (select 1 from public.module_pipeline p where p.module_id = m.id and p.cong_ty_id is null)),
    'mọi module có pipeline mặc định';
  assert (select string_agg(ma_chuan, ',' order by thu_tu) from public.module_buoc where pipeline_id = pg_temp.v('pl_md')) = 'b1,b2,b3,b4,b5,b6,b7,b8,b9',
    'pipeline mặc định của HST mới: 9 bước mẫu, mã b1..b9';
  assert public.pipeline_cua(pg_temp.v('crm'), '10000000-0000-0000-0000-000000110c01', '40000000-0000-0000-0000-000000110b02') = pg_temp.v('pl_md'),
    'chưa có pipeline riêng: mọi khu vực dùng mặc định';
end $$;

-- luồng: vào "Thiết kế – báo giá" (b5, bước của pipeline MẶC ĐỊNH trên cạnh) → báo người phụ trách
insert into public.luong (id, he_sinh_thai_id, ten, ban_nhap) values ('60000000-0000-0000-0000-000000110a01', '30000000-0000-0000-0000-000000110a01', 'L110',
  jsonb_build_object('nut', jsonb_build_array(
      jsonb_build_object('id', 'crm', 'loai', 'module', 'module_id', pg_temp.v('crm'), 'x', 0, 'y', 0),
      jsonb_build_object('id', 'tb', 'loai', 'thong_bao', 'x', 0, 'y', 0, 'cau_hinh', jsonb_build_object('gui_cho', 'nguoi_phu_trach', 'noi_dung', 'Báo giá'))),
    'canh', jsonb_build_array(jsonb_build_object('id', 'e1', 'tu', 'crm', 'tu_cong', pg_temp.b(pg_temp.v('pl_md'), 'b5'), 'den', 'tb'))));

select pg_temp.la('00000000-0000-0000-0000-000000110001');
select public.phat_hanh_luong('60000000-0000-0000-0000-000000110a01');
do $$ declare c uuid := '10000000-0000-0000-0000-000000110c01'; q2 uuid := '40000000-0000-0000-0000-000000110b02'; hcm uuid := '40000000-0000-0000-0000-000000110b01';
  b public.ban_ghi; v_kt timestamptz; n int; begin
  -- thẻ có trước pipeline riêng: Q2 ở Tư vấn (b2), Q2 đã chốt (b8), HCM ở Tư vấn
  insert into t values ('the_q2', public.tao_ban_ghi(c, pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Q2 cũ', 'khu_vuc_id', q2)));
  perform public.chuyen_buoc(pg_temp.v('the_q2'), pg_temp.b(pg_temp.v('pl_md'), 'b2'));
  insert into t values ('the_dong', public.tao_ban_ghi(c, pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Q2 đã chốt', 'khu_vuc_id', q2)));
  perform public.chuyen_buoc(pg_temp.v('the_dong'), pg_temp.b(pg_temp.v('pl_md'), 'b6'));
  select ket_thuc_luc into v_kt from public.ban_ghi where id = pg_temp.v('the_dong');
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('the_dong')) = pg_temp.b(pg_temp.v('pl_md'), 'b8') and v_kt is not null, 'thẻ chốt ở Khách mới';
  insert into t values ('the_hcm', public.tao_ban_ghi(c, pg_temp.v('crm'), jsonb_build_object('tieu_de', 'HCM cũ', 'khu_vuc_id', hcm)));
  perform public.chuyen_buoc(pg_temp.v('the_hcm'), pg_temp.b(pg_temp.v('pl_md'), 'b2'));

  -- tạo pipeline Q2 = chép pipeline đang áp, giữ mã; thẻ Q2 sang bước cùng mã, thẻ HCM ở yên, thẻ đã chốt giữ ngày chốt
  insert into t values ('pl_q2', public.tao_pipeline(pg_temp.v('crm'), c, q2, null));
  assert (select ten from public.module_pipeline where id = pg_temp.v('pl_q2')) = 'Q2', 'tên mặc định = tên khu vực';
  assert (select string_agg(ma_chuan || ':' || loai || ':' || nhom || ':' || coalesce(chuyen_sang, '-'), ',' order by thu_tu) from public.module_buoc where pipeline_id = pg_temp.v('pl_q2'))
       = (select string_agg(ma_chuan || ':' || loai || ':' || nhom || ':' || coalesce(chuyen_sang, '-'), ',' order by thu_tu) from public.module_buoc where pipeline_id = pg_temp.v('pl_md')),
    'chép đủ bước, mã, loại, nhóm, cờ';
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('the_q2')) = pg_temp.b(pg_temp.v('pl_q2'), 'b2'), 'thẻ Q2 sang b2 của pipeline Q2';
  select * into b from public.ban_ghi where id = pg_temp.v('the_dong');
  assert b.buoc_id = pg_temp.b(pg_temp.v('pl_q2'), 'b8') and b.ket_thuc_luc = v_kt, 'thẻ đã chốt sang b8 Q2, giữ ngày chốt';
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('the_hcm')) = pg_temp.b(pg_temp.v('pl_md'), 'b2'), 'thẻ HCM ở yên pipeline mặc định';
  assert not exists (select 1 from public.luong_nhat_ky where ban_ghi_id in (pg_temp.v('the_q2'), pg_temp.v('the_dong'))), 'sang pipeline riêng không chạy luồng';

  -- sửa pipeline Q2: thêm "Khảo sát Q2" (chỉ Q2 có) và cột kết thúc "Xong Q2"; pipeline mặc định không bị đụng
  perform public.luu_pipeline(pg_temp.v('pl_q2'), 'Q2 riêng', (select jsonb_agg(x order by o) from (
    select jsonb_build_object('id', id, 'ten', ten, 'loai', loai, 'nhom', nhom, 'chuyen_sang', chuyen_sang) x, thu_tu * 10 o
    from public.module_buoc where pipeline_id = pg_temp.v('pl_q2') and dang_hoat_dong
    union all select '{"ten": "Khảo sát Q2", "loai": "thuong", "nhom": "lead", "ma_chuan": "khao_sat"}', 25
    union all select '{"ten": "Xong Q2", "loai": "thang", "nhom": "khach", "ma_chuan": "xong_q2"}', 1000) s));
  assert (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('pl_q2') and dang_hoat_dong) = 11, 'Q2 có 11 bước';
  assert (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('pl_md') and dang_hoat_dong) = 9, 'mặc định vẫn 9 bước';
  assert (select ten from public.module_pipeline where id = pg_temp.v('pl_q2')) = 'Q2 riêng', 'đổi tên pipeline';

  -- thẻ mới theo khu vực
  insert into t values ('moi_q2', public.tao_ban_ghi(c, pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Q2 mới', 'khu_vuc_id', q2)));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('moi_q2')) = pg_temp.b(pg_temp.v('pl_q2'), 'b1'), 'thẻ mới Q2 vào cột bắt đầu Q2';
  insert into t values ('moi_hcm', public.tao_ban_ghi(c, pg_temp.v('crm'), jsonb_build_object('tieu_de', 'HCM mới', 'khu_vuc_id', hcm)));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('moi_hcm')) = pg_temp.b(pg_temp.v('pl_md'), 'b1'), 'thẻ mới HCM vào mặc định';
  insert into t values ('moi_q2_cot', public.tao_ban_ghi(c, pg_temp.v('crm'),
    jsonb_build_object('tieu_de', 'Q2 tạo ở cột', 'khu_vuc_id', q2, 'buoc_id', pg_temp.b(pg_temp.v('pl_md'), 'b2'))));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('moi_q2_cot')) = pg_temp.b(pg_temp.v('pl_q2'), 'b2'), 'chọn cột pipeline khác → cột cùng mã Q2';

  -- không kéo sang bước của pipeline khác
  begin
    perform public.chuyen_buoc(pg_temp.v('moi_q2'), pg_temp.b(pg_temp.v('pl_md'), 'b2'));
    assert false, 'phải chặn kéo sang bước pipeline mặc định';
  exception when assert_failure then raise; when others then null;
  end;
  perform public.chuyen_buoc(pg_temp.v('moi_q2'), pg_temp.b(pg_temp.v('pl_q2'), 'khao_sat'));

  -- cờ chuyển Deal (056) đi trong pipeline Q2
  perform public.chuyen_buoc(pg_temp.v('moi_q2_cot'), pg_temp.b(pg_temp.v('pl_q2'), 'b3'));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('moi_q2_cot')) = pg_temp.b(pg_temp.v('pl_q2'), 'b5'), 'cờ → Deal của chính pipeline Q2';
  -- luồng: cạnh trỏ b5 MẶC ĐỊNH, thẻ Q2 vào b5 Q2 (cùng mã) → luồng chạy
  assert (select count(*) from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('moi_q2_cot') and nut_id = 'tb') = 1, 'luồng chạy từ bước Q2 cùng mã';

  -- đổi khu vực: theo mã; thiếu mã → cột bắt đầu; cùng mã → luồng không chạy lại
  perform public.sua_ban_ghi(pg_temp.v('moi_q2_cot'), jsonb_build_object('khu_vuc_id', hcm));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('moi_q2_cot')) = pg_temp.b(pg_temp.v('pl_md'), 'b5'), 'Q2 → HCM: b5 mặc định';
  assert (select count(*) from public.luong_nhat_ky where ban_ghi_id = pg_temp.v('moi_q2_cot') and nut_id = 'tb') = 1, 'đổi pipeline cùng mã: luồng không chạy lại';
  select count(*) into n from public.nhat_ky where ban_ghi_id = pg_temp.v('moi_q2_cot')::text and bang = 'ban_ghi' and hanh_dong = 'UPDATE'
    and truoc ->> 'buoc_id' = pg_temp.b(pg_temp.v('pl_q2'), 'b5')::text and sau ->> 'buoc_id' = pg_temp.b(pg_temp.v('pl_md'), 'b5')::text;
  assert n = 1, 'nhật ký ghi cả bước cũ lẫn bước mới';
  perform public.sua_ban_ghi(pg_temp.v('moi_q2'), jsonb_build_object('khu_vuc_id', hcm));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('moi_q2')) = pg_temp.b(pg_temp.v('pl_md'), 'b1'), 'bước chỉ Q2 có → về bắt đầu';
  perform public.sua_ban_ghi(pg_temp.v('the_hcm'), jsonb_build_object('khu_vuc_id', q2));
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('the_hcm')) = pg_temp.b(pg_temp.v('pl_q2'), 'b2'), 'HCM → Q2: b2 Q2';

  -- thẻ đã chốt: cùng mã thì sang, giữ ngày chốt; pipeline đích thiếu bước kết thúc cùng mã → chặn
  -- 369 (N2, PM chốt): GIỮ quy tắc 048 — thẻ đã kết thúc phải mở lại mới sửa, kể cả đổi khu vực, tới khi pkmax-bit nêu nhu cầu khác.
  -- 369: trên tổ hợp, B7 của main (048) cấm sua_ban_ghi với thẻ đã kết thúc → kiểm B7 chặn, rồi đổi khu vực bằng UPDATE trực tiếp (chủ CSDL) để vẫn kiểm trigger pipeline của #22
  begin
    perform public.sua_ban_ghi(pg_temp.v('the_dong'), jsonb_build_object('khu_vuc_id', hcm));
    assert false, 'B7: sua_ban_ghi phải chặn thẻ đã kết thúc';
  exception when assert_failure then raise; when others then
    assert sqlerrm like 'Thẻ đã kết thúc%', 'B7 báo sai: ' || sqlerrm;
  end;
  reset role;
  update public.ban_ghi set khu_vuc_id = hcm where id = pg_temp.v('the_dong');
  perform set_config('role', 'authenticated', true);
  select * into b from public.ban_ghi where id = pg_temp.v('the_dong');
  assert b.buoc_id = pg_temp.b(pg_temp.v('pl_md'), 'b8') and b.ket_thuc_luc = v_kt, 'thẻ đã chốt sang b8 mặc định, giữ ngày chốt';
  insert into t values ('the_xong', public.tao_ban_ghi(c, pg_temp.v('crm'), jsonb_build_object('tieu_de', 'Xong ở Q2', 'khu_vuc_id', q2)));
  perform public.chuyen_buoc(pg_temp.v('the_xong'), pg_temp.b(pg_temp.v('pl_q2'), 'xong_q2'));
  begin
    reset role;   -- 369: như trên (B7 chặn sua_ban_ghi); UPDATE trực tiếp để kiểm trigger của #22
    update public.ban_ghi set khu_vuc_id = hcm where id = pg_temp.v('the_xong');
    assert false, 'phải chặn đổi khu vực thẻ đã đóng khi đích thiếu bước kết thúc cùng mã';
  exception when assert_failure then raise; when others then
    assert sqlerrm like '%xong_q2%', 'báo đúng mã thiếu: ' || sqlerrm;
  end;
  assert (select buoc_id from public.ban_ghi where id = pg_temp.v('the_xong')) = pg_temp.b(pg_temp.v('pl_q2'), 'xong_q2'), 'thẻ đóng ở yên';

  -- chặn: khu vực của công ty khác, tạo trùng chỗ, mã chuẩn trùng
  begin
    perform public.tao_pipeline(pg_temp.v('crm'), c, '40000000-0000-0000-0000-000000110b03', null);
    assert false, 'phải chặn khu vực công ty khác';
  exception when assert_failure then raise; when others then
    assert sqlerrm like 'Khu vực không thuộc công ty này%', sqlerrm;
  end;
  begin
    perform public.tao_pipeline(pg_temp.v('crm'), c, q2, null);
    assert false, 'phải chặn tạo trùng';
  exception when assert_failure then raise; when others then null;
  end;
  begin
    perform public.luu_pipeline(pg_temp.v('pl_q2'), null, (select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai, 'nhom', nhom,
      'chuyen_sang', chuyen_sang, 'ma_chuan', case when ma_chuan = 'b2' then 'b1' else ma_chuan end) order by thu_tu)
      from public.module_buoc where pipeline_id = pg_temp.v('pl_q2') and dang_hoat_dong));
    assert false, 'phải chặn mã chuẩn trùng';
  exception when assert_failure then raise; when others then
    assert sqlerrm like 'Hai giai đoạn trùng mã chuẩn%', sqlerrm;
  end;
  -- đổi mã chéo trong một lần lưu (b1 ↔ khao_sat không trùng nhau sau khi lưu) vẫn được
  perform public.luu_pipeline(pg_temp.v('pl_q2'), null, (select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai, 'nhom', nhom,
    'chuyen_sang', chuyen_sang, 'ma_chuan', case ma_chuan when 'b2' then 'khao_sat' when 'khao_sat' then 'b2' else ma_chuan end) order by thu_tu)
    from public.module_buoc where pipeline_id = pg_temp.v('pl_q2') and dang_hoat_dong));
  assert (select ten from public.module_buoc where pipeline_id = pg_temp.v('pl_q2') and ma_chuan = 'khao_sat' and dang_hoat_dong) = 'Tư vấn – khảo sát', 'đổi mã chéo';

  -- luu_module (pipeline mặc định) không tắt bước của pipeline Q2
  perform public.luu_module('30000000-0000-0000-0000-000000110a01', pg_temp.v('crm'), 'CRM', null, null,
    (select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai) order by thu_tu) from public.module_buoc where pipeline_id = pg_temp.v('pl_md') and dang_hoat_dong));
  assert (select count(*) from public.module_buoc where pipeline_id = pg_temp.v('pl_q2') and dang_hoat_dong) = 11, 'luu_module không đụng Q2';
  -- công ty B vẫn dùng mặc định
  assert public.pipeline_cua(pg_temp.v('crm'), '10000000-0000-0000-0000-000000110c02', '40000000-0000-0000-0000-000000110b03') = pg_temp.v('pl_md'), 'công ty B dùng mặc định';
end $$;
reset role;

-- lưới an toàn (chạy như hàm SECURITY DEFINER): chèn thẳng vào bắt đầu mặc định → bắt đầu Q2; update thẳng sang bước pipeline khác → chặn
do $$ declare v uuid; begin
  insert into public.ban_ghi (he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, khu_vuc_id)
  values ('30000000-0000-0000-0000-000000110a01', '10000000-0000-0000-0000-000000110c01', pg_temp.v('crm'), pg_temp.b(pg_temp.v('pl_md'), 'b1'),
          999, 'chèn thẳng', '40000000-0000-0000-0000-000000110b02') returning id into v;
  assert (select buoc_id from public.ban_ghi where id = v) = pg_temp.b(pg_temp.v('pl_q2'), 'b1'), 'chèn thẳng → bắt đầu Q2';
  begin
    update public.ban_ghi set buoc_id = pg_temp.b(pg_temp.v('pl_md'), 'b3') where id = pg_temp.v('the_hcm');
    assert false, 'trigger phải chặn update thẳng sang pipeline khác';
  exception when assert_failure then raise; when others then
    assert sqlerrm like '%không thuộc pipeline của thẻ%', sqlerrm;
  end;
end $$;

-- người không phải quản trị HST: đọc được pipeline, không tạo được
select pg_temp.la('00000000-0000-0000-0000-000000110002');
do $$ begin
  assert (select count(*) from public.module_pipeline where module_id = pg_temp.v('crm')) = 2, 'thành viên đọc được pipeline của HST';
  begin
    perform public.tao_pipeline(pg_temp.v('crm'), '10000000-0000-0000-0000-000000110c01', '40000000-0000-0000-0000-000000110b01', null);
    assert false, 'chỉ quản trị HST tạo pipeline';
  exception when assert_failure then raise; when others then
    assert sqlstate = '42501', sqlstate;
  end;
end $$;
reset role;

rollback;
