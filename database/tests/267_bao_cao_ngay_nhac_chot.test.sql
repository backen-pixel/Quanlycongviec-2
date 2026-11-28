-- Kiểm 267: nhắc chưa nộp (một lần mỗi mẫu mỗi ngày, đã nộp không nhắc), chốt số CRM cuối ngày (tạo phiếu người CRM, chạy lại không chốt nữa,
-- người không CRM không có phiếu), ma trận một người (chính mình được, người ngoài phạm vi bị chặn). Người dùng không gọi được hàm thợ. ROLLBACK.
-- Lưu ý: phần nhắc đặt giờ chốt 00:01 nên chạy trong 00:00–00:16 giờ VN sẽ chưa tới giờ nhắc.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị A · QL = quản lý phòng KD · N1 (KD, làm CRM) · N2 (KD, không làm CRM) · N3 (phòng SX, làm CRM)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000002670' || x)::uuid, 'u267' || x || '@t.local'
from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000267a01', 'h-267', 'H267');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000267a01', '30000000-0000-0000-0000-000000267a01', 'A267', 'A267');
delete from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000267a01';
insert into public.lich_lam_viec (cong_ty_id, cong_ngay, gio_vao, gio_ra, nghi_trua_phut) values ('10000000-0000-0000-0000-000000267a01', '{1,1,1,1,1,1,1}', '08:00', '14:00', 0);
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000267a01', '10000000-0000-0000-0000-000000267a01', 'KD267'),
  ('40000000-0000-0000-0000-000000267a02', '10000000-0000-0000-0000-000000267a01', 'SX267');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000002670' || x)::uuid, '30000000-0000-0000-0000-000000267a01', ('00000000-0000-0000-0000-0000002670' || x)::uuid, '267-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000267001', '10000000-0000-0000-0000-000000267a01', null, 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000267002', '10000000-0000-0000-0000-000000267a01', '40000000-0000-0000-0000-000000267a01', 'quan_ly_phong_ban', '2024-01-01'),
  ('20000000-0000-0000-0000-000000267003', '10000000-0000-0000-0000-000000267a01', '40000000-0000-0000-0000-000000267a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000267004', '10000000-0000-0000-0000-000000267a01', '40000000-0000-0000-0000-000000267a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000267005', '10000000-0000-0000-0000-000000267a01', '40000000-0000-0000-0000-000000267a02', 'nhan_vien', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000267a01';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.hn() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.hn() to authenticated;

-- Mẫu cho nhân viên: một dòng tay
select pg_temp.la('00000000-0000-0000-0000-000000267001');
do $$ begin
  perform public.bcn_luu_mau('10000000-0000-0000-0000-000000267a01', null, jsonb_build_object('ten', 'NV', 'vai_tro', '["nhan_vien"]'::jsonb,
    'muc', jsonb_build_array(jsonb_build_object('phan', 'cong_viec', 'nhan', 'Gọi điện'))));
end $$;

-- N1 tạo 2 thẻ CRM, N3 tạo 1 → cả hai là người làm CRM; N2 không
select pg_temp.la('00000000-0000-0000-0000-000000267003');
do $$ begin
  perform public.tao_ban_ghi('10000000-0000-0000-0000-000000267a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'A267'));
  perform public.tao_ban_ghi('10000000-0000-0000-0000-000000267a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'B267'));
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000267005');
do $$ begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000267a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'C267')); end $$;
-- N2 nộp phiếu hôm nay
select pg_temp.la('00000000-0000-0000-0000-000000267004');
do $$ declare p jsonb; begin
  p := public.bcn_cua_toi('10000000-0000-0000-0000-000000267a01', pg_temp.hn());
  perform public.bcn_luu((p ->> 'id')::uuid, '[]', null, true);
end $$;

-- ── Người dùng không gọi được hàm thợ ──
do $$ begin
  begin perform public.bcn_nhac_chua_nop(); raise exception 'LỖI: người dùng gọi nhắc'; exception when insufficient_privilege then null; end;
  begin perform public.bcn_chot_crm_cuoi_ngay(); raise exception 'LỖI: người dùng gọi chốt CRM'; exception when insufficient_privilege then null; end;
end $$;
reset role;

-- ── Nhắc chưa nộp: N1, N3 được nhắc (có mẫu, chưa nộp); N2 đã nộp không nhắc; QT / QL không có mẫu; chạy lại không nhắc nữa ──
update public.bcn_mau set gio_ke_hoach = '00:00', gio_ket_qua = '00:01' where cong_ty_id = '10000000-0000-0000-0000-000000267a01';
do $$ declare n int; begin
  n := public.bcn_nhac_chua_nop();
  assert n = 2, format('nhắc 2 người, được %s', n);
  assert (select count(*) from public.thong_bao where nhan_vien_id in ('20000000-0000-0000-0000-000000267003', '20000000-0000-0000-0000-000000267005')
          and noi_dung like 'Bạn chưa nộp báo cáo ngày ' || to_char(pg_temp.hn(), 'DD/MM/YYYY') || '%') = 2, 'thông báo tới N1, N3';
  assert not exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000267004' and noi_dung like 'Bạn chưa nộp%'), 'N2 đã nộp không nhắc';
  assert public.bcn_nhac_chua_nop() = 0, 'chạy lại không nhắc nữa';
  assert (select so_phieu from public.bcn_chot where ngay = pg_temp.hn() and phan = 'nhac'
          and mau_id = (select id from public.bcn_mau where cong_ty_id = '10000000-0000-0000-0000-000000267a01')) = 2, 'ghi số người đã nhắc';
end $$;

-- ── Chốt CRM cuối ngày: dời thao tác của công ty về hôm qua → N1 có 2 lead mới hôm qua ──
-- 369 v2: 359 chặn sửa nhật ký; bài kiểm lùi ngày bằng lối ngoại lệ (chỉ quanh câu này, người chạy là chủ CSDL)
insert into public._cho_sua_nhat_ky (txid) values (pg_catalog.txid_current()) on conflict do nothing;
update public.nhat_ky set luc = luc - interval '1 day' where cong_ty_id = '10000000-0000-0000-0000-000000267a01';
delete from public._cho_sua_nhat_ky where txid = pg_catalog.txid_current();
do $$ declare n int; c jsonb; begin
  n := public.bcn_chot_crm_cuoi_ngay(); -- chốt mọi công ty có CRM trong DB (kể cả dữ liệu seed) nên chỉ đếm công ty A
  assert n >= 2 and (select count(*) from public.bcn where cong_ty_id = '10000000-0000-0000-0000-000000267a01' and ngay = pg_temp.hn() - 1 and crm is not null) = 2,
    format('chốt 2 phiếu (N1, N3) hôm qua ở A, tổng %s', n);
  select crm into c from public.bcn where nhan_vien_id = '20000000-0000-0000-0000-000000267003' and ngay = pg_temp.hn() - 1;
  assert c is not null and (c ->> 'lead_moi')::int = 2, format('N1 hôm qua đã chốt 2 lead mới: %s', c);
  assert exists (select 1 from public.bcn where nhan_vien_id = '20000000-0000-0000-0000-000000267005' and ngay = pg_temp.hn() - 1 and crm is not null), 'N3 có phiếu đã chốt';
  assert not exists (select 1 from public.bcn where nhan_vien_id = '20000000-0000-0000-0000-000000267004' and ngay = pg_temp.hn() - 1), 'N2 không CRM: không tạo phiếu';
  assert not exists (select 1 from public.bcn where cong_ty_id = '10000000-0000-0000-0000-000000267a01' and ngay = pg_temp.hn() and crm is not null), 'hôm nay chưa chốt';
  assert (select count(*) from public.bcn_chot_crm where cong_ty_id = '10000000-0000-0000-0000-000000267a01') = 7, '7 ngày đã qua ghi khoá';
  assert public.bcn_chot_crm_cuoi_ngay() = 0, 'chạy lại không chốt nữa';
end $$;

-- ── Ma trận: QL thấy ô hôm qua của N1 đã chốt, ô hôm nay tạm tính; p_nv ngoài phạm vi bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000267002');
do $$ declare g jsonb; o jsonb; begin
  g := public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 6, pg_temp.hn());
  assert jsonb_array_length(g) = 1 and g -> 0 ->> 'ho_ten' = '267-03', format('QL thấy N1: %s', g);
  o := g -> 0 -> 'ngay' -> 5;
  assert not (o ->> 'tam_tinh')::boolean and (o -> 'so' ->> 'lead_moi')::int = 2 and o ->> 'trang_thai' = 'nhap', format('ô hôm qua đã chốt, chưa nộp: %s', o);
  o := g -> 0 -> 'ngay' -> 6;
  assert (o ->> 'tam_tinh')::boolean and (o -> 'so' ->> 'lead_moi')::int = 0, format('ô hôm nay tạm tính: %s', o);
  g := public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 6, pg_temp.hn(), '20000000-0000-0000-0000-000000267003');
  assert jsonb_array_length(g) = 1, 'QL xem riêng N1';
  begin perform public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 6, pg_temp.hn(), '20000000-0000-0000-0000-000000267005');
    raise exception 'LỖI: QL xem N3 phòng khác'; exception when insufficient_privilege then null; end;
end $$;

-- ── Tuần của tôi: N1 xem chính mình (một dòng); N1 xem N3 bị chặn; N2 không CRM thì rỗng ──
select pg_temp.la('00000000-0000-0000-0000-000000267003');
do $$ declare g jsonb; p jsonb; begin
  g := public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 6, pg_temp.hn(), '20000000-0000-0000-0000-000000267003');
  assert jsonb_array_length(g) = 1 and g -> 0 ->> 'ho_ten' = '267-03' and jsonb_array_length(g -> 0 -> 'ngay') = 7, format('N1 thấy tuần của mình: %s', g);
  begin perform public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 6, pg_temp.hn(), '20000000-0000-0000-0000-000000267005');
    raise exception 'LỖI: N1 xem N3'; exception when insufficient_privilege then null; end;
  p := public.bcn_cua_toi('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 1);
  assert not (p -> 'crm' ->> 'tam_tinh')::boolean and (p -> 'crm' ->> 'lead_moi')::int = 2, 'phiếu hôm qua hiện số đã chốt cuối ngày';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000267004');
do $$ begin
  assert jsonb_array_length(public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000267a01', pg_temp.hn() - 6, pg_temp.hn(), '20000000-0000-0000-0000-000000267004')) = 0, 'N2 không CRM: rỗng';
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
