-- Kiểm 033: hộp thư (quyền xem, chưa đọc, tìm), trả lời khách (quyền sửa, khung 24 giờ, kết nối hỏng), hàng đợi gửi
-- (thợ nhặt có id khách + token, xong → mã thật, echo không nhân đôi, echo đến trước vẫn khớp, lỗi 3 lần → báo người gửi). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', p_uid::text, true), set_config('role', 'authenticated', true);
$$;
create function pg_temp.may() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "service_role"}', true), set_config('request.jwt.claim.sub', '', true),
         set_config('role', 'service_role', true);
$$;

-- QT = quản lý đơn vị Marketing chung · N1 = nhân viên Marketing (chưa được giao thẻ)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000330' || x)::uuid, 'u33' || x || '@t.local' from unnest(array['01','02']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000033a01', 'h-033', 'H33');
create temp table t (k text primary key, v uuid);
grant all on t to authenticated, service_role;
insert into t select 'mkt_ct', id from public.cong_ty where he_sinh_thai_id = '30000000-0000-0000-0000-000000033a01' and loai = 'chung';
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000033a01' and ma = 'marketing';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated, service_role;
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000330' || x)::uuid, '30000000-0000-0000-0000-000000033a01', ('00000000-0000-0000-0000-0000000330' || x)::uuid, '33-' || x, '2024-01-01'
from unnest(array['01','02']) x;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000033001', (select v from t where k = 'mkt_ct'), 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000033002', (select v from t where k = 'mkt_ct'), 'nhan_vien', '2024-01-01');
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000033a01', '30000000-0000-0000-0000-000000033a01', (select v from t where k = 'mkt_ct'), 'facebook', '333333', 'Trang 33',
        (select v from t where k = 'mkt'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000033a01', 'v1:token-ma-hoa');

-- khách nhắn tới Trang
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '333333', 'psid-33', 'Anh Tuấn', 'vao', 'm.1', 'Báo giá cửa nhôm', '[]', now() - interval '1 hour');
  insert into t values ('ht', (r ->> 'hoi_thoai_id')::uuid), ('the', (r ->> 'ban_ghi_id')::uuid);
end $$;

-- ── Hộp thư: QT thấy, chưa đọc; tìm theo tên; đánh dấu đã đọc. N1 (chưa giao thẻ) không thấy ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ declare r jsonb; begin
  r := public.hop_thu(pg_temp.v('mkt_ct'));
  assert jsonb_array_length(r) = 1 and (r -> 0 ->> 'chua_doc')::boolean, 'QT thấy 1 hội thoại chưa đọc';
  assert (r -> 0 -> 'tin_cuoi' ->> 'noi_dung') = 'Báo giá cửa nhôm', 'tin cuối';
  assert (r -> 0 ->> 'het_han_tra_loi')::timestamptz > now(), 'còn trong 24 giờ';
  assert jsonb_array_length(public.hop_thu(pg_temp.v('mkt_ct'), 'tuấn')) = 1 and jsonb_array_length(public.hop_thu(pg_temp.v('mkt_ct'), 'xyz')) = 0, 'tìm theo tên';
  perform public.hop_thu_da_doc(pg_temp.v('ht'));
  assert jsonb_array_length(public.hop_thu(pg_temp.v('mkt_ct'), null, true)) = 0, 'đã đọc thì không còn trong lọc chưa đọc';
  assert (public.hop_thu_chi_tiet(pg_temp.v('ht')) ->> 'duoc_tra_loi')::boolean, 'QT được trả lời';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000033002');
do $$ begin
  assert jsonb_array_length(public.hop_thu(pg_temp.v('mkt_ct'))) = 0, 'N1 chưa giao thẻ thì không thấy';
  begin perform public.hop_thu_chi_tiet(pg_temp.v('ht')); raise exception 'LỖI: N1 đọc hội thoại'; exception when insufficient_privilege then null; end;
  begin perform public.gui_tin_khach(pg_temp.v('ht'), 'Chào anh'); raise exception 'LỖI: N1 trả lời'; exception when insufficient_privilege then null; end;
end $$;

-- ── QT trả lời: tin "đang gửi"; người dùng không gọi được hàm của thợ ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ declare v uuid; begin
  begin perform public.gui_tin_khach(pg_temp.v('ht'), '   '); raise exception 'LỖI: gửi tin rỗng';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  v := public.gui_tin_khach(pg_temp.v('ht'), 'Dạ em gửi báo giá ạ');
  insert into t values ('tin1', v);
  assert (select trang_thai = 'dang_gui' and nguoi_gui = '20000000-0000-0000-0000-000000033001' from public.kh_tin_nhan where id = v), 'đang gửi';
  begin perform public.tin_ra_nhat(5); raise exception 'LỖI: người dùng nhặt tin gửi'; exception when insufficient_privilege then null; end;
end $$;

-- ── Thợ: nhặt có id khách + token; xong → mã thật; echo đến sau không nhân đôi ──
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.tin_ra_nhat(5);
  assert jsonb_array_length(r) = 1 and r -> 0 ->> 'ma_khach' = 'psid-33' and r -> 0 ->> 'token' = 'v1:token-ma-hoa', 'nhặt đủ thông tin';
  assert jsonb_array_length(public.tin_ra_nhat(5)) = 0, 'không nhặt lại ngay';
  perform public.tin_ra_xong(pg_temp.v('tin1'), 'mid.ra.1', null);
  r := public.ghi_tin_khach('facebook', '333333', 'psid-33', null, 'ra', 'mid.ra.1', 'Dạ em gửi báo giá ạ', '[]', now());
  assert not (r ->> 'tin_moi')::boolean, 'echo sau khi xong: không thêm';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht') and chieu = 'ra') = 1, 'chỉ một tin ra';
end $$;

-- ── Echo đến TRƯỚC khi thợ báo xong: khớp theo nội dung, gắn mã thật vào đúng tin ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin insert into t values ('tin2', public.gui_tin_khach(pg_temp.v('ht'), 'Anh cần mấy bộ ạ?')); end $$;
select pg_temp.may();
do $$ declare r jsonb; begin
  perform public.tin_ra_nhat(5);
  r := public.ghi_tin_khach('facebook', '333333', 'psid-33', null, 'ra', 'mid.ra.2', 'Anh cần mấy bộ ạ?', '[]', now());
  assert not (r ->> 'tin_moi')::boolean and (select ma_tin from public.kh_tin_nhan where id = pg_temp.v('tin2')) = 'mid.ra.2', 'echo trước: gắn vào tin đã gửi';
  perform public.tin_ra_xong(pg_temp.v('tin2'), 'mid.ra.2', null);
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht') and chieu = 'ra') = 2 and
         (select trang_thai from public.kh_tin_nhan where id = pg_temp.v('tin2')) = 'da_gui', 'không nhân đôi, đã gửi';
end $$;

-- ── Lỗi gửi 3 lần → "lỗi" + báo người gửi ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin insert into t values ('tin3', public.gui_tin_khach(pg_temp.v('ht'), 'Tin sẽ lỗi')); end $$;
select pg_temp.may();
do $$ begin
  perform public.tin_ra_nhat(5);
  perform public.tin_ra_xong(pg_temp.v('tin3'), null, 'lỗi 1');
  assert (select trang_thai from public.kh_tin_nhan where id = pg_temp.v('tin3')) = 'dang_gui', 'lần 1: hẹn lại';
end $$;
reset role;
update public.kh_tin_nhan set so_lan_thu = 3 where id = (select v from t where k = 'tin3');
select pg_temp.may();
do $$ begin perform public.tin_ra_xong(pg_temp.v('tin3'), null, '(#10) Ngoài khung 24 giờ'); end $$;
reset role;
do $$ begin
  assert (select trang_thai = 'loi' and loi like '(#10)%' from public.kh_tin_nhan where id = (select v from t where k = 'tin3')), 'lỗi hẳn';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000033001' and noi_dung like 'Không gửi được tin cho khách:%'), 'báo người gửi';
end $$;

-- ── Quá 24 giờ / kết nối hỏng → chặn gửi ──
update public.kh_hoi_thoai set tin_cuoi_khach = now() - interval '25 hours' where id = (select v from t where k = 'ht');
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin
  begin perform public.gui_tin_khach(pg_temp.v('ht'), 'Muộn'); raise exception 'LỖI: gửi khi quá 24 giờ';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; assert sqlerrm like '%24 giờ%', 'câu báo 24 giờ'; end;
end $$;
reset role;
update public.kh_hoi_thoai set tin_cuoi_khach = now() where id = (select v from t where k = 'ht');
update public.ket_noi_kenh set trang_thai = 'can_ket_noi_lai' where id = '70000000-0000-0000-0000-000000033a01';
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin
  assert not (public.hop_thu_chi_tiet(pg_temp.v('ht')) ->> 'duoc_tra_loi')::boolean, 'kết nối hỏng: khoá ô gửi';
  begin perform public.gui_tin_khach(pg_temp.v('ht'), 'x'); raise exception 'LỖI: gửi khi kết nối hỏng';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;
update public.ket_noi_kenh set trang_thai = 'tot' where id = '70000000-0000-0000-0000-000000033a01';

-- ── Danh bạ: QT thấy khách đã nhắn; N1 chưa giao thẻ thì không ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ declare r jsonb; begin
  r := public.danh_ba_kenh(pg_temp.v('mkt_ct'), 'facebook');
  assert jsonb_array_length(r -> 'ds') = 1 and r -> 'ds' -> 0 ->> 'ten' = 'Anh Tuấn' and not (r ->> 'co_them')::boolean, 'danh bạ 1 khách';
  assert (r -> 'ds' -> 0 ->> 'hoi_thoai_id')::uuid = pg_temp.v('ht') and r -> 'ds' -> 0 ->> 'trang' = 'Trang 33', 'kèm hội thoại + Trang';
  assert jsonb_array_length(public.danh_ba_kenh(pg_temp.v('mkt_ct'), 'zalo') -> 'ds') = 0, 'lọc theo kênh';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000033002');
do $$ begin
  assert jsonb_array_length(public.danh_ba_kenh(pg_temp.v('mkt_ct'), 'facebook') -> 'ds') = 0, 'N1 không thấy';
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000033a01', '{}'); raise exception 'LỖI: N1 đổi tự động';
    exception when insufficient_privilege then null; end;
end $$;

-- ── Tự động: kiểm cấu hình; khách MỚI → giao N1 (ít việc nhất vai nhân viên), điền SĐT từ tin, trả lời tin đầu, báo lead mới ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000033a01', '{"la": true}'); raise exception 'LỖI: nhận mục lạ';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000033a01', '{"tra_loi_tin_dau": {"bat": true, "noi_dung": ""}}');
    raise exception 'LỖI: bật trả lời tự động mà không có nội dung'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000033a01', '{"giao_nguoi": {"bat": true, "vai_tro": "khong_co"}}');
    raise exception 'LỖI: giao cho vai trò không có'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  perform public.dat_tu_dong_ket_noi('70000000-0000-0000-0000-000000033a01', '{"tra_loi_tin_dau": {"bat": true, "noi_dung": "Cảm ơn anh/chị, em sẽ phản hồi ngay ạ"},
    "giao_nguoi": {"bat": true, "vai_tro": "nhan_vien"}, "bao_lead_moi": true, "tim_sdt": true}');
end $$;
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('facebook', '333333', 'psid-44', 'Chị Mai', 'vao', 'm.44.1', 'Số em là 0903 111 222 nhé', '[]', now());
  insert into t values ('ht44', (r ->> 'hoi_thoai_id')::uuid), ('the44', (r ->> 'ban_ghi_id')::uuid);
  perform public.ghi_tin_khach('facebook', '333333', 'psid-44', null, 'vao', 'm.44.2', 'Còn hàng không ạ', '[]', now());
end $$;
reset role;
do $$ begin
  assert (select phu_trach_id from public.ban_ghi where id = (select v from t where k = 'the44')) = '20000000-0000-0000-0000-000000033002', 'giao N1';
  assert (select d.sdt from public.ban_ghi b join public.doi_tac d on d.id = b.doi_tac_id where b.id = (select v from t where k = 'the44')) = '0903111222', 'điền SĐT';
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = (select v from t where k = 'ht44') and chieu = 'ra' and trang_thai = 'dang_gui'
          and noi_dung like 'Cảm ơn anh/chị%') = 1, 'trả lời tin đầu đúng một lần';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000033002' and noi_dung like 'Lead mới từ Facebook:%'), 'báo lead mới cho người được giao';
  assert exists (select 1 from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-000000033002' and noi_dung like 'Tin nhắn mới: Còn hàng%'), 'tin sau: báo tin mới';
end $$;
-- ── Zalo: khung trả lời 7 ngày (Facebook 24 giờ); lọc hộp thư theo kênh; token làm mới kiểu so-rồi-đổi ──
reset role;
insert into public.ket_noi_kenh (id, he_sinh_thai_id, cong_ty_id, kenh, tai_khoan, ten, module_id)
values ('70000000-0000-0000-0000-000000033a02', '30000000-0000-0000-0000-000000033a01', (select v from t where k = 'mkt_ct'), 'zalo', '4433221100', 'OA 33',
        (select v from t where k = 'mkt'));
insert into public.ket_noi_bi_mat values ('70000000-0000-0000-0000-000000033a02', 'v1:zalo-cu');
select pg_temp.may();
do $$ declare r jsonb; begin
  r := public.ghi_tin_khach('zalo', '4433221100', 'zalo-user-1', null, 'vao', 'z.1', 'Xin báo giá', '[]', now() - interval '3 days');
  insert into t values ('htz', (r ->> 'hoi_thoai_id')::uuid);
  assert not public.ket_noi_cap_token('zalo', '4433221100', 'v1:sai', 'v1:zalo-moi'), 'token cũ không khớp → không ghi';
  assert public.ket_noi_cap_token('zalo', '4433221100', 'v1:zalo-cu', 'v1:zalo-moi'), 'khớp → ghi';
  assert public.lay_token_kenh('zalo', '4433221100') = 'v1:zalo-moi', 'token mới';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin
  assert jsonb_array_length(public.hop_thu(pg_temp.v('mkt_ct'), null, false, 'zalo')) = 1, 'lọc kênh Zalo';
  assert (select count(*) from jsonb_array_elements(public.hop_thu(pg_temp.v('mkt_ct'), null, false, 'facebook')) x where x ->> 'kenh' = 'zalo') = 0, 'lọc kênh Facebook';
  perform public.gui_tin_khach(pg_temp.v('htz'), 'Dạ em gửi báo giá');   -- 3 ngày: Zalo vẫn được
end $$;
reset role;
update public.kh_hoi_thoai set tin_cuoi_khach = now() - interval '8 days' where id = (select v from t where k = 'htz');
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin
  begin perform public.gui_tin_khach(pg_temp.v('htz'), 'Muộn'); raise exception 'LỖI: Zalo gửi khi quá 7 ngày';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; assert sqlerrm like '%7 ngày%', 'câu báo 7 ngày'; end;
end $$;

-- khách cũ (Anh Tuấn) nhắn tiếp: không trả lời tự động lại
select pg_temp.may();
do $$ begin perform public.ghi_tin_khach('facebook', '333333', 'psid-33', null, 'vao', 'm.33.9', 'Alo', '[]', now()); end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.kh_tin_nhan where hoi_thoai_id = (select v from t where k = 'ht') and noi_dung like 'Cảm ơn anh/chị%'), 'khách cũ không nhận tin tự động';
end $$;

-- ── Tìm SĐT: chỉ số di động 10 số đứng riêng; tin đầu đã quá khung thì không tự trả lời ──
select pg_temp.may();
do $$ begin
  perform public.ghi_tin_khach('facebook', '333333', 'psid-r1', 'R1', 'vao', 'r.1', 'Giá 1.000.000.000 đồng được không', '[]', now());
  perform public.ghi_tin_khach('facebook', '333333', 'psid-r2', 'R2', 'vao', 'r.2', '0912345678 lấy 2 cái', '[]', now());
  perform public.ghi_tin_khach('facebook', '333333', 'psid-r3', 'R3', 'vao', 'r.3', 'Mã đơn 1234567890123', '[]', now());
  perform public.ghi_tin_khach('facebook', '333333', 'psid-r4', 'R4', 'vao', 'r.4', 'Tin cũ chạy lại', '[]', now() - interval '2 days');
end $$;
reset role;
do $$ begin
  assert (select sdt from public.doi_tac where ten = 'R1' and cong_ty_id = pg_temp.v('mkt_ct')) is null, 'số tiền không thành SĐT';
  assert (select sdt from public.doi_tac where ten = 'R2' and cong_ty_id = pg_temp.v('mkt_ct')) = '0912345678', 'SĐT không dính số sau';
  assert (select sdt from public.doi_tac where ten = 'R3' and cong_ty_id = pg_temp.v('mkt_ct')) is null, 'mã dài không thành SĐT';
  assert not exists (select 1 from public.kh_tin_nhan m join public.kh_hoi_thoai h on h.id = m.hoi_thoai_id join public.doi_tac d on d.id = h.doi_tac_id
                     where d.ten = 'R4' and m.chieu = 'ra'), 'tin quá 24 giờ: không tự trả lời';
end $$;

-- ── Danh bạ: khách xem được nhưng hội thoại đang gắn thẻ mình không xem → không lộ thẻ / hội thoại ──
update public.kh_hoi_thoai set ban_ghi_id = pg_temp.v('the') where id = pg_temp.v('ht44');
select pg_temp.la('00000000-0000-0000-0000-000000033002');
do $$ declare r jsonb; begin
  r := public.danh_ba_kenh(pg_temp.v('mkt_ct'), 'facebook') -> 'ds';
  assert (select count(*) from jsonb_array_elements(r) x where x ->> 'ten' = 'Chị Mai' and x -> 'hoi_thoai_id' = 'null' and x -> 'the_id' = 'null') = 1, 'Chị Mai không kèm thẻ lạ';
  assert (select count(*) from jsonb_array_elements(r) x where x ->> 'ten' = 'Anh Tuấn') = 0, 'không thấy khách của người khác';
end $$;
reset role;
update public.kh_hoi_thoai set ban_ghi_id = pg_temp.v('the44') where id = pg_temp.v('ht44');

-- ── Gửi trùng trong 10 giây bị chặn; kết nối tắt → tin chờ gửi thành lỗi, không nhặt ──
select pg_temp.la('00000000-0000-0000-0000-000000033001');
do $$ begin
  perform public.gui_tin_khach(pg_temp.v('ht44'), 'Dạ em gọi lại ngay');
  begin perform public.gui_tin_khach(pg_temp.v('ht44'), 'Dạ em gọi lại ngay'); raise exception 'LỖI: gửi trùng';
    exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;
reset role;
update public.ket_noi_kenh set dang_bat = false where id = '70000000-0000-0000-0000-000000033a01';
select pg_temp.may();
do $$ begin
  assert (select count(*) from jsonb_array_elements(public.tin_ra_nhat(50)) x where x ->> 'kenh' = 'facebook') = 0, 'kết nối tắt: không nhặt';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.kh_tin_nhan where hoi_thoai_id = pg_temp.v('ht44') and chieu = 'ra' and trang_thai = 'loi'
          and loi like 'Kết nối đã tắt%') >= 2, 'tin chờ thành lỗi rõ lý do';
end $$;

reset role;
rollback;
