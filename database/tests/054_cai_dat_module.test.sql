-- Kiểm 054: nguồn module (HST mới có sẵn 4, chỉ quản trị HST lưu, mã trùng / mã sai bị chặn, thay cả danh sách),
-- hạn theo giai đoạn (chỉ quản trị HST đặt; tạo thẻ / chuyển giai đoạn tự đặt han_chot, thẻ đã có hạn thì giữ). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · QT = quản lý công ty 54
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000540' || x)::uuid, 'u54' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000054a01', 'h-054', 'H54'), ('30000000-0000-0000-0000-000000054a02', 'h-054b', 'H54b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000054c01', '30000000-0000-0000-0000-000000054a01', 'ct54', 'Công ty 54');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000054c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000054a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000054001', '30000000-0000-0000-0000-000000054a01', '00000000-0000-0000-0000-000000054001', 'QH 54', '2024-01-01'),
  ('20000000-0000-0000-0000-000000054002', '30000000-0000-0000-0000-000000054a01', '00000000-0000-0000-0000-000000054002', 'QT 54', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000054a01', '20000000-0000-0000-0000-000000054001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000054001', '10000000-0000-0000-0000-000000054c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000054002', '10000000-0000-0000-0000-000000054c01', 'quan_tri', '2024-01-01');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000054a01' and ma = 'crm';
insert into t select 'b' || thu_tu, id from public.module_buoc where module_id = (select v from t where k = 'crm');
insert into t select 'crm_khac', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000054a02' and ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- ── HST mới có sẵn 4 nguồn cho CRM ──
do $$ begin
  assert (select array_agg(ma order by thu_tu) from public.module_nguon where module_id = pg_temp.v('crm')) = array['facebook', 'zalo', 'nhap_tay', 'khac'], '4 nguồn sẵn';
end $$;

-- ── QT (quản lý công ty, không phải quản trị HST) không lưu được nguồn / hạn ──
select pg_temp.la('00000000-0000-0000-0000-000000054002');
do $$ begin
  begin perform public.luu_module_nguon(pg_temp.v('crm'), '[{"ma": "tiktok", "ten": "TikTok"}]'); raise exception 'LỖI: QT lưu được nguồn';
    exception when insufficient_privilege then null; end;
  begin perform public.dat_han_buoc(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('b1'), 'han_ngay', 3))); raise exception 'LỖI: QT đặt được hạn';
    exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── QH lưu nguồn: thay cả danh sách, mã trùng / mã sai bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000054001');
do $$ begin
  perform public.luu_module_nguon(pg_temp.v('crm'),
    '[{"ma": "zalo", "ten": "Zalo OA", "dang_dung": false}, {"ma": "tiktok", "ten": "TikTok"}, {"ma": "facebook", "ten": "Facebook"}]');
  assert (select array_agg(ma order by thu_tu) from public.module_nguon where module_id = pg_temp.v('crm')) = array['zalo', 'tiktok', 'facebook'], 'thay cả danh sách theo thứ tự';
  assert (select ten || ':' || dang_dung from public.module_nguon where module_id = pg_temp.v('crm') and ma = 'zalo') = 'Zalo OA:false', 'sửa tên + tắt';
  begin perform public.luu_module_nguon(pg_temp.v('crm'), '[{"ma": "zalo", "ten": "A"}, {"ma": "zalo", "ten": "B"}]'); raise exception 'LỖI: mã trùng lọt';
    exception when raise_exception then assert sqlerrm like '%trùng%', sqlerrm; end;
  begin perform public.luu_module_nguon(pg_temp.v('crm'), '[{"ma": "Tik-Tok", "ten": "A"}]'); raise exception 'LỖI: mã sai lọt';
    exception when check_violation then null; end;
  begin perform public.luu_module_nguon(pg_temp.v('crm_khac'), '[]');
    raise exception 'LỖI: lưu được module HST khác'; exception when insufficient_privilege then null; end;
end $$;

-- ── QH đặt hạn: Tiếp nhận 3 ngày, giai đoạn 2 là 7 ngày; thẻ mới tự có hạn, thẻ đưa sẵn hạn thì giữ ──
do $$ declare v_a uuid; v_b uuid; v_c uuid; v_nay date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  perform public.dat_han_buoc(pg_temp.v('crm'), jsonb_build_array(
    jsonb_build_object('buoc_id', pg_temp.v('b1'), 'han_ngay', 3), jsonb_build_object('buoc_id', pg_temp.v('b2'), 'han_ngay', 7)));
  assert (select han_ngay from public.module_buoc where id = pg_temp.v('b1')) = 3, 'han_ngay b1';
  begin perform public.dat_han_buoc(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('b1'), 'han_ngay', 400)));
    raise exception 'LỖI: quá 365 lọt'; exception when check_violation then null; end;

  v_a := public.tao_ban_ghi('10000000-0000-0000-0000-000000054c01', pg_temp.v('crm'), '{"tieu_de": "A"}');
  assert (select han_chot from public.ban_ghi where id = v_a) = v_nay + 3, 'thẻ mới vào Tiếp nhận: hạn = hôm nay + 3';
  v_b := public.tao_ban_ghi('10000000-0000-0000-0000-000000054c01', pg_temp.v('crm'), '{"tieu_de": "B", "han_chot": "2030-01-01"}');
  assert (select han_chot from public.ban_ghi where id = v_b) = '2030-01-01', 'thẻ đưa sẵn hạn thì giữ';
  -- A đã có hạn → chuyển sang giai đoạn 2 vẫn giữ hạn cũ
  perform public.chuyen_buoc(v_a, pg_temp.v('b2'));
  assert (select han_chot from public.ban_ghi where id = v_a) = v_nay + 3, 'chuyển giai đoạn: thẻ đã có hạn thì giữ';
  -- bỏ hạn Tiếp nhận → C tạo ra không có hạn; chuyển sang giai đoạn 2 → hạn = hôm nay + 7
  perform public.dat_han_buoc(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', pg_temp.v('b1'), 'han_ngay', null)));
  v_c := public.tao_ban_ghi('10000000-0000-0000-0000-000000054c01', pg_temp.v('crm'), '{"tieu_de": "C"}');
  assert (select han_chot from public.ban_ghi where id = v_c) is null, 'bỏ hạn giai đoạn → thẻ mới không hạn';
  perform public.chuyen_buoc(v_c, pg_temp.v('b2'));
  assert (select han_chot from public.ban_ghi where id = v_c) = v_nay + 7, 'chuyển vào giai đoạn có hạn: hạn = hôm nay + 7';
  -- giai đoạn không thuộc module → lỗi
  begin perform public.dat_han_buoc(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('buoc_id', gen_random_uuid(), 'han_ngay', 1)));
    raise exception 'LỖI: giai đoạn lạ lọt'; exception when raise_exception then assert sqlerrm like '%không thuộc%', sqlerrm; end;
end $$;
reset role;

-- ── luu_module (sửa giai đoạn ở trang Quy trình) không xoá han_ngay ──
select pg_temp.la('00000000-0000-0000-0000-000000054001');
do $$ begin
  perform public.luu_module('30000000-0000-0000-0000-000000054a01', pg_temp.v('crm'), 'CRM', null, null,
    (select jsonb_agg(jsonb_build_object('id', id, 'ten', ten, 'loai', loai) order by thu_tu) from public.module_buoc where module_id = pg_temp.v('crm')));
  assert (select han_ngay from public.module_buoc where id = pg_temp.v('b2')) = 7, 'sửa module giữ han_ngay';
end $$;
reset role;
rollback;
