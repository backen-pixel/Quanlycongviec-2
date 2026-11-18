-- Kiểm 027: báo cáo hằng ngày — mẫu (quyền, kiểm module / giai đoạn), số tự động tạm tính, khoá sửa số tự động, dòng riêng, nộp,
-- phạm vi xem + nhận xét, chốt theo giờ (một lần), ngày không phải báo cáo, khoá phiếu cũ. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- QT = quản lý công ty · QL = quản lý phòng KD · N1 (KD), N2 (KD), N3 (phòng khác) = nhân viên · QB = quản lý công ty B (cùng HST)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000270' || x)::uuid, 'u27' || x || '@t.local'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000027a01', 'h-027', 'H27');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000027a01', '30000000-0000-0000-0000-000000027a01', 'A27', 'A27'),
  ('10000000-0000-0000-0000-000000027b01', '30000000-0000-0000-0000-000000027a01', 'B27', 'B27');
delete from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000027a01'; -- test chạy ngày nào cũng được
insert into public.lich_lam_viec (cong_ty_id, cong_ngay, gio_vao, gio_ra, nghi_trua_phut) values ('10000000-0000-0000-0000-000000027a01', '{1,1,1,1,1,1,1}', '08:00', '14:00', 0); -- 6 giờ × 7 ngày ≤ 48 giờ/tuần
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000027a01', '10000000-0000-0000-0000-000000027a01', 'KD27'),
  ('40000000-0000-0000-0000-000000027a02', '10000000-0000-0000-0000-000000027a01', 'SX27');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000270' || x)::uuid, '30000000-0000-0000-0000-000000027a01', ('00000000-0000-0000-0000-0000000270' || x)::uuid, '27-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000027001', '10000000-0000-0000-0000-000000027a01', null, 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000027002', '10000000-0000-0000-0000-000000027a01', '40000000-0000-0000-0000-000000027a01', 'quan_ly_phong_ban', '2024-01-01'),
  ('20000000-0000-0000-0000-000000027003', '10000000-0000-0000-0000-000000027a01', '40000000-0000-0000-0000-000000027a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000027004', '10000000-0000-0000-0000-000000027a01', '40000000-0000-0000-0000-000000027a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000027005', '10000000-0000-0000-0000-000000027a01', '40000000-0000-0000-0000-000000027a02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000027006', '10000000-0000-0000-0000-000000027b01', null, 'quan_tri', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000027a01';
insert into t select 'b_' || m.ma || '_' || b.loai || '_' || b.thu_tu, b.id
from public.module_buoc b join public.module m on m.id = b.module_id where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000027a01';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.hn() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.hn() to authenticated;
create function pg_temp.dong(p jsonb, p_nhan text) returns jsonb language sql as $$
  select x from jsonb_array_elements(p -> 'dong') x where x ->> 'nhan' = p_nhan $$;
grant execute on function pg_temp.dong(jsonb, text) to authenticated;

-- ── Mẫu: nhân viên không tạo được; QT tạo; giai đoạn sai module bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000027003');
do $$ begin
  begin perform public.bcn_luu_mau('10000000-0000-0000-0000-000000027a01', null, '{"ten": "x", "muc": []}');
    raise exception 'LỖI: nhân viên tạo được mẫu'; exception when insufficient_privilege then null; end;
  assert (public.bcn_cua_toi('10000000-0000-0000-0000-000000027a01', pg_temp.hn()) ->> 'phai_bao_cao')::boolean = false, 'chưa có mẫu → không phải báo cáo';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000027001');
do $$ declare v uuid; begin
  begin perform public.bcn_luu_mau('10000000-0000-0000-0000-000000027a01', null, jsonb_build_object('ten', 'x', 'vai_tro', '["nhan_vien"]'::jsonb,
      'muc', jsonb_build_array(jsonb_build_object('phan', 'cong_viec', 'nhan', 'Sai', 'module_id', pg_temp.v('m_crm'), 'buoc_id', pg_temp.v('b_san_xuat_bat_dau_1')))));
    raise exception 'LỖI: nhận giai đoạn của module khác'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  v := public.bcn_luu_mau('10000000-0000-0000-0000-000000027a01', null, jsonb_build_object('ten', 'Kinh doanh', 'vai_tro', '["nhan_vien"]'::jsonb, 'gio_ket_qua', '23:59:59', -- kết quả chỉ tính tới giờ chốt: test chạy giờ nào cũng được
    'muc', jsonb_build_array(
      jsonb_build_object('phan', 'cong_viec', 'nhan', 'Tư vấn', 'module_id', pg_temp.v('m_crm'), 'buoc_id', pg_temp.v('b_crm_thuong_2'), 'kieu_ket_qua', 'vao_buoc'),
      jsonb_build_object('phan', 'cong_viec', 'nhan', 'Khách mới', 'module_id', pg_temp.v('m_crm'), 'kieu_ket_qua', 'tao_moi'),
      jsonb_build_object('phan', 'cong_viec', 'nhan', 'Chăm sóc', 'module_id', pg_temp.v('m_crm'), 'kieu_ket_qua', 'tuong_tac'),
      jsonb_build_object('phan', 'cong_viec', 'nhan', 'Gọi điện'),
      jsonb_build_object('phan', 'mai_dao', 'nhan', 'Học sản phẩm'),
      jsonb_build_object('phan', 'de_xuat', 'nhan', 'Về nguồn lực'))));
  insert into t values ('mau', v);
  assert jsonb_array_length(public.bcn_ds_mau('10000000-0000-0000-0000-000000027a01') -> 0 -> 'muc') = 6, 'mẫu có 6 mục';
end $$;

-- ── N1 làm việc CRM hôm nay: tạo 2 việc (hạn hôm nay), chuyển 1 sang Tư vấn, bình luận 1 ──
select pg_temp.la('00000000-0000-0000-0000-000000027003');
do $$ declare a uuid; b uuid; begin
  a := public.tao_ban_ghi('10000000-0000-0000-0000-000000027a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'A', 'han_chot', pg_temp.hn()));
  b := public.tao_ban_ghi('10000000-0000-0000-0000-000000027a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'B', 'han_chot', pg_temp.hn() - 3));
  perform public.chuyen_buoc(a, pg_temp.v('b_crm_thuong_2'));
  perform public.binh_luan_ban_ghi(b, 'Đã gọi khách');
end $$;

-- ── Phiếu của N1: số tự động tạm tính; không sửa tay số tự động; dòng riêng; nộp ──
do $$ declare p jsonb; begin
  p := public.bcn_cua_toi('10000000-0000-0000-0000-000000027a01', pg_temp.hn());
  insert into t values ('p1', (p ->> 'id')::uuid);
  assert (p ->> 'phai_bao_cao')::boolean and jsonb_array_length(p -> 'dong') = 6, 'có phiếu 6 dòng';
  assert (pg_temp.dong(p, 'Tư vấn') ->> 'ke_hoach')::int = 1 and (pg_temp.dong(p, 'Tư vấn') ->> 'tam_tinh_kh')::boolean, 'kế hoạch Tư vấn: 1 việc tới hạn (tạm tính)';
  assert (pg_temp.dong(p, 'Khách mới') ->> 'ke_hoach')::int = 2, 'kế hoạch không chọn giai đoạn: 2 việc tới hạn / quá hạn';
  assert (pg_temp.dong(p, 'Tư vấn') ->> 'ket_qua')::int = 1, 'kết quả: 1 việc chuyển vào Tư vấn';
  assert (pg_temp.dong(p, 'Khách mới') ->> 'ket_qua')::int = 2, 'kết quả: tạo mới 2';
  assert (pg_temp.dong(p, 'Chăm sóc') ->> 'ket_qua')::int = 2, 'tương tác: 2 việc (tạo / chuyển / bình luận)';
  assert pg_temp.dong(p, 'Gọi điện') ->> 'ke_hoach' is null and not (pg_temp.dong(p, 'Gọi điện') ->> 'tu_dong_kh')::boolean, 'dòng tay';
  begin perform public.bcn_luu((p ->> 'id')::uuid, jsonb_build_array(jsonb_build_object('id', pg_temp.dong(p, 'Tư vấn') ->> 'id', 'ke_hoach', 9)));
    raise exception 'LỖI: sửa tay số tự động'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  p := public.bcn_luu((p ->> 'id')::uuid, jsonb_build_array(
    jsonb_build_object('id', pg_temp.dong(p, 'Gọi điện') ->> 'id', 'ke_hoach', 20, 'ket_qua', 18),
    jsonb_build_object('id', pg_temp.dong(p, 'Tư vấn') ->> 'id', 'ket_qua_ghi_chu', 'Khách hẹn thứ Sáu'),
    jsonb_build_object('id', pg_temp.dong(p, 'Học sản phẩm') ->> 'id', 'ke_hoach_ghi_chu', 'Đọc catalogue inox'),
    jsonb_build_object('phan', 'cong_viec', 'nhan', 'Đi khảo sát', 'ke_hoach', 1, 'ket_qua', 1)), 'Ngày tốt', true);
  assert p ->> 'trang_thai' = 'da_nop' and p ->> 'nop_luc' is not null and p ->> 'ghi_chu' = 'Ngày tốt', 'đã nộp';
  assert (pg_temp.dong(p, 'Gọi điện') ->> 'ket_qua')::int = 18 and (pg_temp.dong(p, 'Đi khảo sát') ->> 'rieng')::boolean, 'số tay + dòng riêng';
  begin perform public.bcn_luu((p ->> 'id')::uuid, jsonb_build_array(jsonb_build_object('id', pg_temp.dong(p, 'Gọi điện') ->> 'id', 'xoa', true)));
    raise exception 'LỖI: xoá dòng của mẫu'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;

-- ── N2 (cùng phòng, nhân viên) không xem được phiếu N1; QL phòng xem, thấy cả nhóm, nhận xét; N1 không tự nhận xét ──
select pg_temp.la('00000000-0000-0000-0000-000000027004');
do $$ begin
  begin perform public.bcn_xem(pg_temp.v('p1')); raise exception 'LỖI: N2 xem phiếu N1'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.bcn; raise exception 'LỖI: đọc thẳng bảng bcn'; exception when insufficient_privilege then null; end;
end $$;
-- ── QB (quản lý công ty B, cùng HST) không xem được phiếu / nhóm / mẫu của công ty A ──
select pg_temp.la('00000000-0000-0000-0000-000000027006');
do $$ begin
  begin perform public.bcn_xem(pg_temp.v('p1')); raise exception 'LỖI: QB xem phiếu công ty A'; exception when insufficient_privilege then null; end;
  assert jsonb_array_length(public.bcn_nhom('10000000-0000-0000-0000-000000027a01', pg_temp.hn())) = 0, 'QB không thấy ai của công ty A';
  begin
    assert coalesce(jsonb_array_length(public.bcn_ds_mau('10000000-0000-0000-0000-000000027a01')), 0) = 0, 'QB không thấy mẫu công ty A';
  exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000027002');
do $$ declare g jsonb; begin
  assert public.bcn_xem(pg_temp.v('p1')) ->> 'ho_ten' = '27-03', 'QL xem phiếu N1';
  g := public.bcn_nhom('10000000-0000-0000-0000-000000027a01', pg_temp.hn());
  assert (select count(*) from jsonb_array_elements(g) x where x ->> 'ho_ten' in ('27-03', '27-04')) = 2, 'QL thấy N1, N2';
  assert not exists (select 1 from jsonb_array_elements(g) x where x ->> 'ho_ten' = '27-05'), 'QL phòng KD không thấy N3 phòng SX';
  assert (select x ->> 'trang_thai' from jsonb_array_elements(g) x where x ->> 'ho_ten' = '27-04') = 'chua_co', 'N2 chưa có phiếu';
  perform public.bcn_nhan_xet(pg_temp.v('p1'), 'Tốt, giữ nhịp');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000027003');
do $$ begin
  begin perform public.bcn_nhan_xet(pg_temp.v('p1'), 'tự khen'); raise exception 'LỖI: tự nhận xét'; exception when insufficient_privilege then null; end;
  assert public.bcn_cua_toi('10000000-0000-0000-0000-000000027a01', pg_temp.hn()) ->> 'nhan_xet' = 'Tốt, giữ nhịp', 'N1 thấy nhận xét';
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000027003' and noi_dung like 'Quản lý đã nhận xét%'), 'báo N1';
end $$;

-- ── Chốt theo giờ: người dùng không gọi được; chốt điền số + tạo phiếu cho N2, N3; chạy lại không chốt nữa ──
select pg_temp.la('00000000-0000-0000-0000-000000027001');
do $$ begin
  begin perform public.bcn_chot_den_han(); raise exception 'LỖI: người dùng gọi chốt'; exception when insufficient_privilege then null; end;
end $$;
reset role;
update public.bcn_mau set gio_ke_hoach = '00:00', gio_ket_qua = '00:01' where id = pg_temp.v('mau');
do $$ declare n int; r public.bcn; begin
  n := public.bcn_chot_den_han();
  assert n = 6, format('chốt 3 người × 2 phần, được %s', n);
  assert public.bcn_chot_den_han() = 0, 'chạy lại không chốt nữa';
  select * into r from public.bcn where id = pg_temp.v('p1');
  assert r.kh_chot_luc is not null and r.kq_chot_luc is not null, 'phiếu N1 đã chốt';
  assert (select ke_hoach from public.bcn_dong where bcn_id = r.id and nhan = 'Tư vấn') = 1, 'kế hoạch đã lưu';
  assert (select count(*) from public.bcn where cong_ty_id = '10000000-0000-0000-0000-000000027a01' and ngay = pg_temp.hn()) = 3, 'tạo phiếu cho N2, N3';
  assert not exists (select 1 from public.bcn where nhan_vien_id in ('20000000-0000-0000-0000-000000027001', '20000000-0000-0000-0000-000000027002')), 'QT / QL không theo mẫu nhân viên';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000027003');
do $$ declare p jsonb; begin
  p := public.bcn_cua_toi('10000000-0000-0000-0000-000000027a01', pg_temp.hn());
  assert not (pg_temp.dong(p, 'Tư vấn') ->> 'tam_tinh_kh')::boolean and not (pg_temp.dong(p, 'Tư vấn') ->> 'tam_tinh_kq')::boolean, 'hết tạm tính sau chốt';
end $$;
reset role;

-- ── Ngày không phải báo cáo: lễ, nghỉ phép cả ngày đã duyệt, nghỉ tuần; phiếu cũ hơn hôm qua bị khoá ──
do $$ declare v uuid; begin
  insert into public.ngay_le values ('10000000-0000-0000-0000-000000027a01', pg_temp.hn() + 1, 'Lễ thử');
  assert not public.bcn_phai_bao_cao('20000000-0000-0000-0000-000000027003', '10000000-0000-0000-0000-000000027a01', pg_temp.hn() + 1), 'ngày lễ';
  insert into public.don_nghi (nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, so_ngay, trang_thai)
  values ('20000000-0000-0000-0000-000000027004', '10000000-0000-0000-0000-000000027a01', 'phep_nam', pg_temp.hn() + 2, pg_temp.hn() + 2, 1, 'da_duyet');
  assert not public.bcn_phai_bao_cao('20000000-0000-0000-0000-000000027004', '10000000-0000-0000-0000-000000027a01', pg_temp.hn() + 2), 'nghỉ phép đã duyệt';
  update public.lich_lam_viec set cong_ngay = '{0,1,1,1,1,1,0}' where cong_ty_id = '10000000-0000-0000-0000-000000027a01';
  assert not public.bcn_phai_bao_cao('20000000-0000-0000-0000-000000027003', '10000000-0000-0000-0000-000000027a01',
    pg_temp.hn() + ((7 - extract(dow from pg_temp.hn())::int) % 7)), 'chủ nhật nghỉ';
  update public.bcn set ngay = pg_temp.hn() - 3 where id = pg_temp.v('p1');
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000027003');
do $$ begin
  begin perform public.bcn_luu(pg_temp.v('p1'), '[]', 'sửa lại', false); raise exception 'LỖI: sửa phiếu cũ';
  exception when raise_exception then if sqlerrm like 'LỖI%' or sqlerrm not like '%đã khoá%' then raise; end if; end;
  assert not (public.bcn_xem(pg_temp.v('p1')) ->> 'sua_duoc')::boolean, 'web biết phiếu đã khoá';
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
