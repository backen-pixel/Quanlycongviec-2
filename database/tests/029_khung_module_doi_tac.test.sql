-- Kiểm 029: module Marketing có sẵn (quyền, không tự bật cho công ty cũ), bật/tắt khối, khách (tạo, xem, gắn thẻ, khác công ty). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;

-- QH = quản trị HST · QT = quản lý công ty A · N1, N2 = nhân viên A · QB = quản lý công ty B
insert into auth.users (id, email) select ('00000000-0000-0000-0000-0000000290' || x)::uuid, 'u29' || x || '@t.local'
from unnest(array['01','02','03','04','05']) x;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000029a01', 'h-029', 'H29');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000029a01', '30000000-0000-0000-0000-000000029a01', 'A29', 'A29'),
  ('10000000-0000-0000-0000-000000029b01', '30000000-0000-0000-0000-000000029a01', 'B29', 'B29');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-0000000290' || x)::uuid, '30000000-0000-0000-0000-000000029a01', ('00000000-0000-0000-0000-0000000290' || x)::uuid, '29-' || x, '2024-01-01'
from unnest(array['01','02','03','04','05']) x;
insert into public.quan_tri_he_sinh_thai (he_sinh_thai_id, nhan_vien_id) values ('30000000-0000-0000-0000-000000029a01', '20000000-0000-0000-0000-000000029001');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000029002', '10000000-0000-0000-0000-000000029a01', 'quan_tri', '2024-01-01'),
  ('20000000-0000-0000-0000-000000029003', '10000000-0000-0000-0000-000000029a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000029004', '10000000-0000-0000-0000-000000029a01', 'nhan_vien', '2024-01-01'),
  ('20000000-0000-0000-0000-000000029005', '10000000-0000-0000-0000-000000029b01', 'quan_tri', '2024-01-01');

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'mkt', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000029a01' and ma = 'marketing';
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
grant execute on function pg_temp.v(text) to authenticated;

-- ── Module Marketing có sẵn ở HST mới, đủ giai đoạn, quyền, khối; công ty tạo sau 029 được bật sẵn ──
do $$ begin
  assert pg_temp.v('mkt') is not null, 'HST mới có module marketing';
  assert (select count(*) from public.module_buoc where module_id = pg_temp.v('mkt')) = 4, '4 giai đoạn';
  assert (select chuc_nang from public.module where id = pg_temp.v('mkt')) = '{"doi_tac": true, "hoi_thoai": true}', 'khối mặc định';
  assert exists (select 1 from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000029a01'
                 and vai_tro = 'nhan_vien' and quyen = 'marketing.xem' and pham_vi = 'tham_gia'), 'nhân viên xem thẻ mình tham gia';
  -- 031: Marketing là khối chung — công ty thường không tự có, đơn vị "Marketing chung" của HST có
  assert not exists (select 1 from public.cong_ty_module where module_id = pg_temp.v('mkt') and cong_ty_id = '10000000-0000-0000-0000-000000029a01'),
    'công ty thường không tự có Marketing';
  assert exists (select 1 from public.cong_ty_module cm join public.cong_ty c on c.id = cm.cong_ty_id
                 where cm.module_id = pg_temp.v('mkt') and c.he_sinh_thai_id = '30000000-0000-0000-0000-000000029a01' and c.loai = 'chung'),
    'đơn vị Marketing chung có Marketing';
end $$;
-- Kịch bản test này viết trước 031 (thẻ Marketing ở công ty A): cho A vào khối Marketing bằng tay. Luồng thật: test 031.
insert into public.cong_ty_khoi select '10000000-0000-0000-0000-000000029a01', id, he_sinh_thai_id from public.khoi
where he_sinh_thai_id = '30000000-0000-0000-0000-000000029a01' and ma = 'marketing';

-- ── Bật / tắt khối: chỉ quản trị HST, chỉ khoá đã có ──
select pg_temp.la('00000000-0000-0000-0000-000000029002');
do $$ begin
  begin perform public.dat_chuc_nang_module(pg_temp.v('mkt'), '{"hoi_thoai": false}');
    raise exception 'LỖI: quản lý công ty đổi được khối'; exception when insufficient_privilege then null; end;
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000029001');
do $$ begin
  perform public.dat_chuc_nang_module(pg_temp.v('mkt'), '{"hoi_thoai": false}');
  assert (select chuc_nang from public.module where id = pg_temp.v('mkt')) = '{"doi_tac": true, "hoi_thoai": false}', 'gộp, giữ khoá khác';
  begin perform public.dat_chuc_nang_module(pg_temp.v('mkt'), '{"khong_co": true}');
    raise exception 'LỖI: nhận khối chưa có'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
  begin perform public.dat_chuc_nang_module(pg_temp.v('mkt'), '{"doi_tac": "co"}');
    raise exception 'LỖI: nhận giá trị không phải boolean'; exception when raise_exception then if sqlerrm like 'LỖI%' then raise; end if; end;
end $$;

-- ── Khách: N1 tạo (SĐT chuẩn hoá), N2 không thấy; N1 không tạo được ở công ty B ──
select pg_temp.la('00000000-0000-0000-0000-000000029003');
do $$ declare v uuid; begin
  v := public.luu_doi_tac('10000000-0000-0000-0000-000000029a01', null, '{"ten": "Anh Nam", "sdt": "0903 123.456"}');
  insert into t values ('kh1', v);
  assert (select sdt from public.doi_tac where id = v) = '0903123456', 'SĐT chuẩn hoá';
  assert (select nguon from public.doi_tac where id = v) = 'nhap_tay', 'nguồn mặc định';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000029b01', null, '{"ten": "X"}');
    raise exception 'LỖI: tạo khách ở công ty không thuộc'; exception when insufficient_privilege then null; end;
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000029a01', null, '{"ten": "Y", "sdt": "abc"}');
    raise exception 'LỖI: nhận SĐT rác'; exception when check_violation then null; end;
  v := public.tao_ban_ghi('10000000-0000-0000-0000-000000029a01', pg_temp.v('mkt'), '{"tieu_de": "Hỏi giá tủ bếp"}');
  insert into t values ('the1', v);
  perform public.gan_doi_tac(v, pg_temp.v('kh1'));
  assert (select doi_tac_id from public.ban_ghi where id = v) = pg_temp.v('kh1'), 'gắn khách vào thẻ';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000029004');
do $$ begin
  assert not exists (select 1 from public.doi_tac where id = pg_temp.v('kh1')), 'N2 không thấy khách của N1';
  assert jsonb_array_length(public.tim_doi_tac('10000000-0000-0000-0000-000000029a01', 'nam')) = 0, 'N2 tìm không ra';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000029a01', pg_temp.v('kh1'), '{"ten": "Đổi"}');
    raise exception 'LỖI: N2 sửa khách của N1'; exception when insufficient_privilege then null; end;
end $$;

-- ── QT công ty A thấy khách qua thẻ; QB công ty B không thấy, không gắn được khách B vào thẻ A ──
select pg_temp.la('00000000-0000-0000-0000-000000029002');
do $$ begin
  assert exists (select 1 from public.doi_tac where id = pg_temp.v('kh1')), 'QT thấy khách qua thẻ';
  assert jsonb_array_length(public.tim_doi_tac('10000000-0000-0000-0000-000000029a01', '0903')) = 1, 'QT tìm theo SĐT';
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000029005');
do $$ declare v uuid; begin
  assert not exists (select 1 from public.doi_tac where id = pg_temp.v('kh1')), 'QB không thấy khách công ty A';
  v := public.luu_doi_tac('10000000-0000-0000-0000-000000029b01', null, '{"ten": "Khách B"}');
  insert into t values ('khb', v);
end $$;
select pg_temp.la('00000000-0000-0000-0000-000000029001');
do $$ begin
  begin perform public.gan_doi_tac(pg_temp.v('the1'), pg_temp.v('khb'));
    raise exception 'LỖI: gắn khách công ty B vào thẻ công ty A'; exception when foreign_key_violation then null; end;
  perform public.gan_doi_tac(pg_temp.v('the1'), null);
  assert (select doi_tac_id from public.ban_ghi where id = pg_temp.v('the1')) is null, 'gỡ khách';
end $$;

-- ── Chỉ XEM thẻ thì không sửa được khách; nhật ký khách không chứa SĐT; người tạo rời công ty thì hết thấy ──
reset role;
update public.ban_ghi set doi_tac_id = (select v from t where k = 'kh1') where id = (select v from t where k = 'the1');
insert into public.ban_ghi_nguoi values ((select v from t where k = 'the1'), '20000000-0000-0000-0000-000000029004', 'tham_gia');
delete from public.vai_tro_quyen where he_sinh_thai_id = '30000000-0000-0000-0000-000000029a01' and vai_tro = 'nhan_vien' and quyen = 'marketing.sua';
select pg_temp.la('00000000-0000-0000-0000-000000029004');
do $$ begin
  assert exists (select 1 from public.doi_tac where id = pg_temp.v('kh1')), 'N2 tham gia thẻ thì xem được khách';
  begin perform public.luu_doi_tac('10000000-0000-0000-0000-000000029a01', pg_temp.v('kh1'), '{"sdt": "0999999999"}');
    raise exception 'LỖI: chỉ xem thẻ mà sửa được khách'; exception when insufficient_privilege then null; end;
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.nhat_ky where bang = 'doi_tac' and (coalesce(sau::text, '') || coalesce(truoc::text, '')) like '%0903123456%'),
    'nhật ký khách không ghi SĐT';
  assert exists (select 1 from public.nhat_ky where bang = 'doi_tac' and sau -> 'cot_doi' ? 'sdt'), 'nhật ký ghi cột đã đổi';
end $$;
update public.ban_ghi set doi_tac_id = null where id = (select v from t where k = 'the1');
update public.thanh_vien set den_ngay = current_date - 1, tu_ngay = least(tu_ngay, current_date - 1)
where nhan_vien_id = '20000000-0000-0000-0000-000000029003';
select pg_temp.la('00000000-0000-0000-0000-000000029003');
do $$ begin
  assert not exists (select 1 from public.doi_tac where id = pg_temp.v('kh1')), 'người tạo đã rời công ty thì không thấy khách';
end $$;

-- ── Đọc thẳng / ghi thẳng bảng bị chặn ──
select pg_temp.la('00000000-0000-0000-0000-000000029003');
do $$ begin
  begin insert into public.doi_tac (he_sinh_thai_id, cong_ty_id, ten) values ('30000000-0000-0000-0000-000000029a01', '10000000-0000-0000-0000-000000029a01', 'Z');
    raise exception 'LỖI: ghi thẳng bảng doi_tac'; exception when insufficient_privilege then null; end;
end $$;

reset role;
rollback;
