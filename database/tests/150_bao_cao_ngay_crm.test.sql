-- Kiểm 150: số liệu CRM trên báo cáo ngày (tạm tính → chốt khi nộp, nộp lại chốt lại), người không làm CRM không có phần CRM,
-- ma trận người × ngày theo phạm vi bao_cao_ngay.xem, dòng thời gian việc trong ngày (quyền, công ty khác bị chặn). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;

-- QT = quản trị A · QL = quản lý phòng KD · N1 (KD, làm CRM) · N2 (KD, không làm CRM) · N3 (phòng SX, làm CRM) · QB = quản trị công ty B
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000001500' || x)::uuid, 'u150' || x || '@t.local'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000150a01', 'h-150', 'H150');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000150a01', '30000000-0000-0000-0000-000000150a01', 'A150', 'A150'),
  ('10000000-0000-0000-0000-000000150b01', '30000000-0000-0000-0000-000000150a01', 'B150', 'B150');
delete from public.ngay_le where cong_ty_id = '10000000-0000-0000-0000-000000150a01';
insert into public.lich_lam_viec (cong_ty_id, cong_ngay, gio_vao, gio_ra, nghi_trua_phut) values ('10000000-0000-0000-0000-000000150a01', '{1,1,1,1,1,1,1}', '08:00', '14:00', 0);
insert into public.phong_ban (id, cong_ty_id, ten) values
  ('40000000-0000-0000-0000-000000150a01', '10000000-0000-0000-0000-000000150a01', 'KD150'),
  ('40000000-0000-0000-0000-000000150a02', '10000000-0000-0000-0000-000000150a01', 'SX150');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000001500' || x)::uuid, '30000000-0000-0000-0000-000000150a01', ('00000000-0000-0000-0000-0000001500' || x)::uuid, '150-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05','06']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, phong_ban_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000150001', '10000000-0000-0000-0000-000000150a01', null, 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000150002', '10000000-0000-0000-0000-000000150a01', '40000000-0000-0000-0000-000000150a01', 'quan_ly_phong_ban', '2024-01-01'),
  ('20000000-0000-0000-0000-000000150003', '10000000-0000-0000-0000-000000150a01', '40000000-0000-0000-0000-000000150a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000150004', '10000000-0000-0000-0000-000000150a01', '40000000-0000-0000-0000-000000150a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000150005', '10000000-0000-0000-0000-000000150a01', '40000000-0000-0000-0000-000000150a02', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000150006', '10000000-0000-0000-0000-000000150b01', null, 'quan_tri', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000150a01';
insert into t select 'b_' || b.ten, b.id from public.module_buoc b join public.module m on m.id = b.module_id
where m.he_sinh_thai_id = '30000000-0000-0000-0000-000000150a01' and m.ma = 'crm';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;
create function pg_temp.hn() returns date language sql as $$ select (now() at time zone 'Asia/Ho_Chi_Minh')::date $$;
grant execute on function pg_temp.hn() to authenticated;

-- ── Mẫu cho nhân viên (một dòng tay, không gắn module: N2 không thành người làm CRM vì mẫu) ──
select pg_temp.la('00000000-0000-0000-0000-000000150001');
do $$ begin
  perform public.bcn_luu_mau('10000000-0000-0000-0000-000000150a01', null, jsonb_build_object('ten', 'NV', 'vai_tro', '["nhan_vien"]'::jsonb,
    'muc', jsonb_build_array(jsonb_build_object('phan', 'cong_viec', 'nhan', 'Gọi điện'))));
end $$;

-- ── N1 làm CRM: 2 lead mới, A sang Deal rồi chốt, bình luận B, xong 1 việc, 1 việc quá hạn ──
select pg_temp.la('00000000-0000-0000-0000-000000150003');
do $$ declare a uuid; b uuid; begin
  a := public.tao_ban_ghi('10000000-0000-0000-0000-000000150a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'A150'));
  b := public.tao_ban_ghi('10000000-0000-0000-0000-000000150a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'B150'));
  insert into t values ('a', a), ('b', b);
  perform public.chuyen_buoc(a, pg_temp.v('b_Chuyển Deal'));
  perform public.chuyen_buoc(a, pg_temp.v('b_Chốt hợp đồng'));
  perform public.binh_luan_ban_ghi(b, 'Đã gọi khách');
  perform public.luu_viec_ban_ghi(b, null, jsonb_build_object('tieu_de', 'Gọi lại', 'nguoi_lam_id', '20000000-0000-0000-0000-000000150003', 'xong', true));
  perform public.luu_viec_ban_ghi(b, null, jsonb_build_object('tieu_de', 'Gửi báo giá', 'nguoi_lam_id', '20000000-0000-0000-0000-000000150003', 'han', pg_temp.hn() - 2));
end $$;
-- N3 (phòng SX) cũng làm CRM
select pg_temp.la('00000000-0000-0000-0000-000000150005');
do $$ begin perform public.tao_ban_ghi('10000000-0000-0000-0000-000000150a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'C150')); end $$;
-- N1 trả lời khách trên hội thoại của thẻ B
reset role;
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000150a01', '30000000-0000-0000-0000-000000150a01', '10000000-0000-0000-0000-000000150a01', 'facebook', '150150', 'Trang 150', pg_temp.v('m_crm'));
insert into public.doi_tac (id, he_sinh_thai_id, cong_ty_id, loai, ten, sdt)
values ('72000000-0000-0000-0000-000000150a01', '30000000-0000-0000-0000-000000150a01', '10000000-0000-0000-0000-000000150a01', 'khach', 'Khách 150', '0915150150');
insert into public.kh_hoi_thoai (id, he_sinh_thai_id, cong_ty_id, ket_noi_id, doi_tac_id, ban_ghi_id)
values ('71000000-0000-0000-0000-000000150a01', '30000000-0000-0000-0000-000000150a01', '10000000-0000-0000-0000-000000150a01', '70000000-0000-0000-0000-000000150a01',
        '72000000-0000-0000-0000-000000150a01', pg_temp.v('b'));
insert into public.kh_tin_nhan (hoi_thoai_id, ban_ghi_id, chieu, ma_tin, noi_dung, nguoi_gui, luc) values
  ('71000000-0000-0000-0000-000000150a01', pg_temp.v('b'), 'vao', 'm1', 'Giá bao nhiêu?', null, now()),
  ('71000000-0000-0000-0000-000000150a01', pg_temp.v('b'), 'ra', 'm2', 'Dạ em gửi báo giá', '20000000-0000-0000-0000-000000150003', now()),
  ('71000000-0000-0000-0000-000000150a01', pg_temp.v('b'), 'ra', 'm3', 'Anh xem giúp em', '20000000-0000-0000-0000-000000150003', now());

-- ── Phiếu N1: số CRM tạm tính đúng; nộp thì chốt; làm thêm sau nộp không đổi số; nộp lại thì chốt lại ──
select pg_temp.la('00000000-0000-0000-0000-000000150003');
do $$ declare p jsonb; c jsonb; begin
  p := public.bcn_cua_toi('10000000-0000-0000-0000-000000150a01', pg_temp.hn());
  insert into t values ('p1', (p ->> 'id')::uuid);
  c := p -> 'crm';
  assert c is not null and (c ->> 'tam_tinh')::boolean, 'có phần CRM, tạm tính';
  assert (c ->> 'lead_moi')::int = 2, format('lead mới 2, được %s', c ->> 'lead_moi');
  assert (c ->> 'chuyen_giai_doan')::int = 1, format('chuyển giai đoạn 1 thẻ, được %s', c ->> 'chuyen_giai_doan');
  assert (c ->> 'chuyen_deal')::int = 1 and (c ->> 'chot')::int = 1, format('chuyển Deal 1, chốt 1: %s', c);
  assert (c ->> 'viec_xong')::int = 1 and (c ->> 'viec_qua_han')::int = 1, format('việc xong 1, quá hạn 1: %s', c);
  assert (c ->> 'tin_tra_loi')::int = 1, format('1 hội thoại đã trả lời (2 tin): %s', c ->> 'tin_tra_loi');
  assert (c ->> 'so_the')::int = 2 and jsonb_array_length(c -> 'the') = 2, 'đụng 2 thẻ';
  p := public.bcn_luu((p ->> 'id')::uuid, '[]', null, true);
  assert not (p -> 'crm' ->> 'tam_tinh')::boolean and (p -> 'crm' ->> 'lead_moi')::int = 2, 'nộp thì chốt số CRM';
  perform public.tao_ban_ghi('10000000-0000-0000-0000-000000150a01', pg_temp.v('m_crm'), jsonb_build_object('tieu_de', 'D150'));
  assert (public.bcn_cua_toi('10000000-0000-0000-0000-000000150a01', pg_temp.hn()) -> 'crm' ->> 'lead_moi')::int = 2, 'đã chốt: làm thêm không đổi số';
  p := public.bcn_luu((p ->> 'id')::uuid, '[]', null, true);
  assert (p -> 'crm' ->> 'lead_moi')::int = 3, 'nộp lại thì chốt lại';
  begin perform public.bcn_crm_so('20000000-0000-0000-0000-000000150003', '10000000-0000-0000-0000-000000150a01', pg_temp.hn(), now());
    raise exception 'LỖI: người dùng gọi thẳng hàm tính'; exception when insufficient_privilege then null; end;
end $$;

-- ── N2 không làm CRM: phiếu không có phần CRM; không xem được ma trận / lịch sử của N1 ──
select pg_temp.la('00000000-0000-0000-0000-000000150004');
do $$ begin
  assert public.bcn_cua_toi('10000000-0000-0000-0000-000000150a01', pg_temp.hn()) -> 'crm' = 'null'::jsonb
      or public.bcn_cua_toi('10000000-0000-0000-0000-000000150a01', pg_temp.hn()) -> 'crm' is null, 'N2 không có phần CRM';
  assert jsonb_array_length(public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000150a01', pg_temp.hn() - 6, pg_temp.hn())) = 0, 'N2 không thấy ai';
  begin perform public.bcn_crm_lich_su('10000000-0000-0000-0000-000000150a01', '20000000-0000-0000-0000-000000150003', pg_temp.hn());
    raise exception 'LỖI: N2 xem lịch sử N1'; exception when insufficient_privilege then null; end;
end $$;

-- ── QB (công ty B) bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000150006');
do $$ begin
  begin perform public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000150a01', pg_temp.hn(), pg_temp.hn());
    raise exception 'LỖI: QB xem ma trận A'; exception when insufficient_privilege then null; end;
  begin perform public.bcn_crm_lich_su('10000000-0000-0000-0000-000000150a01', '20000000-0000-0000-0000-000000150003', pg_temp.hn());
    raise exception 'LỖI: QB xem lịch sử A'; exception when insufficient_privilege then null; end;
end $$;

-- ── QL phòng KD: ma trận có N1 (đã nộp, số đã chốt), không có N2 (không CRM), N3 (phòng khác); lịch sử của N1 ──
select pg_temp.la('00000000-0000-0000-0000-000000150002');
do $$ declare g jsonb; o jsonb; ls jsonb; begin
  g := public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000150a01', pg_temp.hn() - 6, pg_temp.hn());
  assert jsonb_array_length(g) = 1 and g -> 0 ->> 'ho_ten' = '150-03', format('QL chỉ thấy N1: %s', g);
  assert jsonb_array_length(g -> 0 -> 'ngay') = 7, '7 ngày';
  o := g -> 0 -> 'ngay' -> 6;
  assert o ->> 'trang_thai' = 'da_nop' and not (o ->> 'tam_tinh')::boolean and (o -> 'so' ->> 'lead_moi')::int = 3 and not (o -> 'so' ? 'the'), format('ô hôm nay: %s', o);
  assert (g -> 0 -> 'ngay' -> 0 ->> 'trang_thai') = 'chua_co' and (g -> 0 -> 'ngay' -> 0 -> 'so' ->> 'lead_moi')::int = 0, 'ngày trước chưa có phiếu, số 0';
  begin perform public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000150a01', pg_temp.hn() - 40, pg_temp.hn());
    raise exception 'LỖI: nhận khoảng 41 ngày'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  ls := public.bcn_crm_lich_su('10000000-0000-0000-0000-000000150a01', '20000000-0000-0000-0000-000000150003', pg_temp.hn());
  assert ls ->> 'bcn_id' = pg_temp.v('p1')::text, 'lịch sử trỏ về phiếu';
  assert (select count(*) from jsonb_array_elements(ls -> 'su_kien') x where x ->> 'loai' = 'tao') = 3, 'tạo 3 thẻ';
  assert exists (select 1 from jsonb_array_elements(ls -> 'su_kien') x where x ->> 'loai' = 'chuyen' and x -> 'ct' ->> 'den' = 'Chốt hợp đồng'), 'có chuyển giai đoạn';
  assert (select count(*) from jsonb_array_elements(ls -> 'su_kien') x where x ->> 'loai' in ('binh_luan', 'viec_xong', 'viec_giao', 'tin_ra')) = 6,
    'bình luận 1, việc xong 1, giao việc 2, tin 2';
  assert not exists (select 1 from jsonb_array_elements(ls -> 'su_kien') x where x ->> 'loai' = 'tin_ra' and x -> 'ct' ? 'noi_dung'), 'không lộ nội dung tin khách';
end $$;
-- QT thấy cả N1 và N3
select pg_temp.la('00000000-0000-0000-0000-000000150001');
do $$ declare g jsonb; begin
  g := public.bcn_crm_ma_tran('10000000-0000-0000-0000-000000150a01', pg_temp.hn(), pg_temp.hn());
  assert (select count(*) from jsonb_array_elements(g) x where x ->> 'ho_ten' in ('150-03', '150-05')) = 2
     and not exists (select 1 from jsonb_array_elements(g) x where x ->> 'ho_ten' = '150-04'), format('QT thấy N1, N3: %s', g);
end $$;

reset role;
select 'TAT CA KIEM DAT' as ket_qua;
rollback;
