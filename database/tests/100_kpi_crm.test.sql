-- Kiểm 100: KPI CRM — quy tắc theo sự kiện / giai đoạn; sổ điểm ghi ngay khi thẻ đổi (trigger trên nhật ký), không ghi trùng
-- khi đi Chốt → Khách mới; tính lại theo quy tắc mới; mục tiêu người / khu vực; xếp hạng, scorecard; chặn quyền. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001000' || x)::uuid, 'u100' || x || '@t.local' from unnest(array['01','02','03']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000100a01', 'h-100', 'H100'), ('30000000-0000-0000-0000-000000100a02', 'h-100b', 'H100b');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000100c01', '30000000-0000-0000-0000-000000100a01', 'ct100', 'Công ty 100');
insert into public.cong_ty_khoi (cong_ty_id, khoi_id, he_sinh_thai_id)
select '10000000-0000-0000-0000-000000100c01', k.id, k.he_sinh_thai_id from public.khoi k
where k.he_sinh_thai_id = '30000000-0000-0000-0000-000000100a01' and k.ma = 'kinh_doanh' on conflict do nothing;
insert into public.khu_vuc (id, cong_ty_id, ten) values ('40000000-0000-0000-0000-000000100001', '10000000-0000-0000-0000-000000100c01', 'Khu Bắc');
-- QT = quản trị HST + quản lý công ty · NV = nhân viên · NB = người HST khác
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('20000000-0000-0000-0000-000000100001', '30000000-0000-0000-0000-000000100a01', '00000000-0000-0000-0000-000000100001', 'Quản trị 100', '2024-01-01'),
  ('20000000-0000-0000-0000-000000100002', '30000000-0000-0000-0000-000000100a01', '00000000-0000-0000-0000-000000100002', 'NV 100', '2024-01-01'),
  ('20000000-0000-0000-0000-000000100003', '30000000-0000-0000-0000-000000100a02', '00000000-0000-0000-0000-000000100003', 'Người khác', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000100001', '10000000-0000-0000-0000-000000100c01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000100002', '10000000-0000-0000-0000-000000100c01', 'nhan_vien', '2024-01-01');
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000100a01', '20000000-0000-0000-0000-000000100001');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000100a01' and ma = 'crm';
insert into t select 'b_' || thu_tu, id from public.module_buoc where module_id = pg_temp.v('crm');
create function pg_temp.thang() returns date language sql as $$ select date_trunc('month', now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.thang() to authenticated;
create function pg_temp.diem(p_nv uuid) returns numeric language sql security definer as $$
  select coalesce(sum(diem), 0) from public.kpi_so_diem where nhan_vien_id = p_nv $$;
create function pg_temp.so_dong(p_the uuid, p_su_kien text) returns int language sql security definer as $$
  select count(*)::int from public.kpi_so_diem where ban_ghi_id = p_the and su_kien like p_su_kien $$;
grant execute on function pg_temp.so_dong(uuid, text) to authenticated;
grant execute on function pg_temp.diem(uuid) to authenticated;

-- CRM đang có trên DB đã có bộ quy tắc mặc định; HST mới thì chưa
do $$ begin
  assert not exists (select 1 from public.module m where m.ma = 'crm' and m.he_sinh_thai_id <> '30000000-0000-0000-0000-000000100a01'
    and m.he_sinh_thai_id <> '30000000-0000-0000-0000-000000100a02' and not exists (select 1 from public.kpi_quy_tac q where q.module_id = m.id)), 'CRM cũ có quy tắc';
  assert not exists (select 1 from public.kpi_quy_tac where module_id = pg_temp.v('crm')), 'HST mới chưa có quy tắc';
end $$;

-- ── Quy tắc: NV không lưu được; QT lưu được; giai đoạn lạ / trùng bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000100002');
do $$ begin
  begin perform public.luu_kpi_quy_tac(pg_temp.v('crm'), '[{"su_kien": "chot", "diem": 5}]'); raise exception 'LỖI: NV lưu được quy tắc';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000100001');
do $$ begin
  perform public.luu_kpi_quy_tac(pg_temp.v('crm'), jsonb_build_array(
    jsonb_build_object('su_kien', 'the_moi', 'diem', 1), jsonb_build_object('su_kien', 'chuyen_deal', 'diem', 3),
    jsonb_build_object('su_kien', 'chot', 'diem', 10), jsonb_build_object('su_kien', 'thua', 'diem', -1),
    jsonb_build_object('su_kien', 'vao_buoc', 'buoc_id', pg_temp.v('b_2'), 'diem', 0.5)));
  assert (select count(*) from public.kpi_quy_tac where module_id = pg_temp.v('crm')) = 5, '5 quy tắc';
  begin perform public.luu_kpi_quy_tac(pg_temp.v('crm'), '[{"su_kien": "chot", "diem": 1}, {"su_kien": "chot", "diem": 2}]'); raise exception 'LỖI: trùng lọt';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; assert sqlerrm like '%chỉ một quy tắc%', sqlerrm; end;
  begin perform public.luu_kpi_quy_tac(pg_temp.v('crm'), jsonb_build_array(jsonb_build_object('su_kien', 'vao_buoc', 'buoc_id', gen_random_uuid(), 'diem', 1)));
    raise exception 'LỖI: giai đoạn lạ lọt';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; assert sqlerrm like '%không thuộc%', sqlerrm; end;
  assert (select count(*) from public.kpi_quy_tac where module_id = pg_temp.v('crm')) = 5, 'lỗi không làm mất bộ cũ';
end $$;
reset role;

-- ── Sổ điểm ghi ngay: NV có thẻ đi trọn Lead → Deal → Chốt; thẻ thứ hai thua; thẻ chưa giao không ghi ──
select pg_temp.la('00000000-0000-0000-0000-000000100001');
do $$ begin
  insert into t values ('a', public.tao_ban_ghi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'),
    jsonb_build_object('tieu_de', 'Thẻ A', 'phu_trach_id', '20000000-0000-0000-0000-000000100002', 'khu_vuc_id', '40000000-0000-0000-0000-000000100001')));
  insert into t values ('b', public.tao_ban_ghi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'),
    jsonb_build_object('tieu_de', 'Thẻ B', 'phu_trach_id', '20000000-0000-0000-0000-000000100002')));
  insert into t values ('c', public.tao_ban_ghi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), '{"tieu_de": "Thẻ C chưa giao", "phu_trach_id": null}'));
  assert pg_temp.diem('20000000-0000-0000-0000-000000100002') = 2, 'hai thẻ mới = 2 điểm, được ' || pg_temp.diem('20000000-0000-0000-0000-000000100002');
  assert pg_temp.so_dong(pg_temp.v('c'), '%') = 0, 'thẻ chưa giao không ghi';
  perform public.chuyen_buoc(pg_temp.v('a'), pg_temp.v('b_2'));    -- vào Tư vấn: +0.5
  perform public.chuyen_buoc(pg_temp.v('a'), pg_temp.v('b_3'));    -- Chuyển Deal (cờ) → Deal: +3
  perform public.chuyen_buoc(pg_temp.v('a'), pg_temp.v('b_6'));    -- Chốt (cờ) → Khách mới: +10 một lần
  perform public.chuyen_buoc(pg_temp.v('b'), pg_temp.v('b_4'), 'Không có nhu cầu');   -- Lead không phù hợp: −1
  assert pg_temp.so_dong(pg_temp.v('a'), 'chot') = 1, 'chốt chỉ ghi một lần';
  assert pg_temp.diem('20000000-0000-0000-0000-000000100002') = 14.5, 'tổng 2 + 0.5 + 3 + 10 − 1 = 14.5, được ' || pg_temp.diem('20000000-0000-0000-0000-000000100002');
end $$;
reset role;

-- ── Mục tiêu: NV không đặt được; QT đặt cho người và khu vực; xoá bằng null ──
select pg_temp.la('00000000-0000-0000-0000-000000100002');
do $$ begin
  begin perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '20000000-0000-0000-0000-000000100002', null, 100, 2);
    raise exception 'LỖI: NV đặt được mục tiêu';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000100001');
do $$ declare kq jsonb; begin
  perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang() + 5, '20000000-0000-0000-0000-000000100002', null, 29, 2);
  perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '20000000-0000-0000-0000-000000100002', null, 29, 1);  -- ghi đè
  perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), null, '40000000-0000-0000-0000-000000100001', 50, null);
  perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '20000000-0000-0000-0000-000000100001', null, 10, null);
  perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '20000000-0000-0000-0000-000000100001', null, null, null);
  assert (public.kpi_xep_hang('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang()) -> 'nguoi') @> '[{"muc_tieu_diem": 29}]', 'mục tiêu người ghi đè';
  begin perform public.luu_kpi_muc_tieu('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '20000000-0000-0000-0000-000000100003', null, 1, null);
    raise exception 'LỖI: người công ty khác lọt';
  exception when others then if sqlerrm like 'LỖI:%' then raise; end if; assert sqlerrm like '%không thuộc công ty%', sqlerrm; end;

  -- xếp hạng
  kq := public.kpi_xep_hang('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang());
  assert (kq ->> 'quan_ly')::boolean and (kq ->> 'tong_diem')::numeric = 14.5, 'tổng 14.5: ' || kq;
  assert jsonb_array_length(kq -> 'nguoi') = 1 and kq -> 'nguoi' -> 0 ->> 'ten' = 'NV 100', 'một người: ' || (kq -> 'nguoi');
  assert (kq -> 'nguoi' -> 0 ->> 'ti_le')::int = 50 and (kq -> 'nguoi' -> 0 ->> 'so_chot')::int = 1
     and (kq -> 'nguoi' -> 0 ->> 'so_thua')::int = 1 and (kq -> 'nguoi' -> 0 ->> 'muc_tieu_chot')::int = 1, 'đạt 50% mục tiêu: ' || (kq -> 'nguoi');
  -- Khu Bắc: thẻ A (1 + 0.5 + 3 + 10 = 14.5); thẻ B (1 − 1 = 0) không khu vực
  assert jsonb_array_length(kq -> 'khu_vuc') = 2, 'Khu Bắc + Chưa gán: ' || (kq -> 'khu_vuc');
  assert (select (x ->> 'diem')::numeric from jsonb_array_elements(kq -> 'khu_vuc') x where x ->> 'ten' = 'Khu Bắc') = 14.5, 'Khu Bắc 14.5';
  -- lọc khu vực
  kq := public.kpi_xep_hang('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '40000000-0000-0000-0000-000000100001');
  assert (kq ->> 'tong_diem')::numeric = 14.5 and jsonb_array_length(kq -> 'khu_vuc') = 1, 'lọc Khu Bắc: ' || kq;
  -- tháng trước trống
  kq := public.kpi_xep_hang('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), (pg_temp.thang() - 1));
  assert (kq ->> 'tong_diem')::numeric = 0 and jsonb_array_length(kq -> 'nguoi') = 0, 'tháng trước trống';
end $$;
reset role;

-- ── Scorecard: NV xem của mình, thấy tên thẻ mình phụ trách; theo ngày đủ số ngày của tháng ──
select pg_temp.la('00000000-0000-0000-0000-000000100002');
do $$ declare kq jsonb; begin
  kq := public.kpi_scorecard('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang(), '20000000-0000-0000-0000-000000100002');
  assert (kq ->> 'diem')::numeric = 14.5 and (kq ->> 'so_chot')::int = 1 and (kq ->> 'muc_tieu_diem')::numeric = 29, 'scorecard: ' || kq;
  assert jsonb_array_length(kq -> 'dong') = 6 and kq -> 'dong' @> '[{"tieu_de": "Thẻ A"}]', 'dòng sổ có tên thẻ: ' || (kq -> 'dong');
  assert jsonb_array_length(kq -> 'theo_ngay') = extract(day from (pg_temp.thang() + interval '1 month' - interval '1 day'))::int, 'mỗi ngày một dòng';
  assert (select sum((x ->> 'diem')::numeric) from jsonb_array_elements(kq -> 'theo_ngay') x) = 14.5, 'theo ngày cộng đủ';
end $$;
reset role;
-- Người HST khác: không xem được
select pg_temp.la('00000000-0000-0000-0000-000000100003');
do $$ begin
  begin perform public.kpi_xep_hang('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang()); raise exception 'LỖI: người ngoài xem được';
  exception when insufficient_privilege then null; end;
  begin perform public.tinh_lai_kpi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang()); raise exception 'LỖI: người ngoài tính lại được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Tính lại: đổi điểm chốt 10 → 20, bỏ thẻ mới → tính lại tháng: 0.5 + 3 + 20 − 1 = 22.5; NV không tính lại được ──
select pg_temp.la('00000000-0000-0000-0000-000000100002');
do $$ begin
  begin perform public.tinh_lai_kpi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang()); raise exception 'LỖI: NV tính lại được';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000100001');
do $$ declare n int; begin
  perform public.luu_kpi_quy_tac(pg_temp.v('crm'), jsonb_build_array(
    jsonb_build_object('su_kien', 'chuyen_deal', 'diem', 3), jsonb_build_object('su_kien', 'chot', 'diem', 20),
    jsonb_build_object('su_kien', 'thua', 'diem', -1), jsonb_build_object('su_kien', 'vao_buoc', 'buoc_id', pg_temp.v('b_2'), 'diem', 0.5),
    jsonb_build_object('su_kien', 'the_moi', 'diem', 1, 'dang_dung', false)));
  assert pg_temp.diem('20000000-0000-0000-0000-000000100002') = 14.5, 'đổi quy tắc chưa đụng sổ cũ';
  n := public.tinh_lai_kpi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang() + 10);
  assert n = 4, '4 dòng sổ sau tính lại, được ' || n;
  assert pg_temp.diem('20000000-0000-0000-0000-000000100002') = 22.5, 'sau tính lại 22.5, được ' || pg_temp.diem('20000000-0000-0000-0000-000000100002');
  -- tính lại lần nữa không nhân đôi
  perform public.tinh_lai_kpi('10000000-0000-0000-0000-000000100c01', pg_temp.v('crm'), pg_temp.thang());
  assert pg_temp.diem('20000000-0000-0000-0000-000000100002') = 22.5, 'tính lại hai lần vẫn 22.5';
end $$;
reset role;

-- Bảng sổ / mục tiêu không đọc thẳng được
select pg_temp.la('00000000-0000-0000-0000-000000100001');
do $$ begin
  begin perform 1 from public.kpi_so_diem limit 1; raise exception 'LỖI: đọc thẳng sổ điểm';
  exception when insufficient_privilege then null; end;
  begin perform 1 from public.kpi_muc_tieu limit 1; raise exception 'LỖI: đọc thẳng mục tiêu';
  exception when insufficient_privilege then null; end;
end $$;
reset role;

rollback;
