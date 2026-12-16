-- Kiểm 050 (PII-1, LUONG-4): không tự ghi hồ sơ riêng / người phụ thuộc / phiếu lương của chính mình (trừ quản trị HST);
-- không tự đổi ngày vào / phép năm; nhật ký giá trị cũ / mới (nhat_ky_tien); tách nhiệm người sửa - người chốt kỳ. ROLLBACK.
begin;

-- 595 (K7): 4 cửa ghi lương đổi chữ ký (request_id + version, trả jsonb). Hàm bọc giữ chữ ký cũ cho test này:
-- mỗi lần gọi một request_id mới, version = bản hiện tại (đọc bỏ qua RLS). Luật cũ được kiểm y như trước.
create function pg_temp.k7_vk(p_ky uuid) returns int language sql security definer as $k7$ select version from public.ky_luong where id = p_ky $k7$;
create function pg_temp.k7_vkt(p_ct uuid, p_thang date) returns int language sql security definer as $k7$
  select version from public.ky_luong where cong_ty_id = p_ct and thang = date_trunc('month', p_thang)::date $k7$;
create function pg_temp.k7_vp(p_id uuid) returns int language sql security definer as $k7$ select version from public.phieu_luong where id = p_id $k7$;
create function pg_temp.tinh_ky_luong(p_ct uuid, p_thang date, p_lay boolean default false) returns uuid language sql as $k7$
  select (public.tinh_ky_luong(gen_random_uuid(), p_ct, p_thang, pg_temp.k7_vkt(p_ct, p_thang), p_lay) ->> 'id')::uuid $k7$;
create function pg_temp.sua_phieu_luong(p_id uuid, p_du jsonb) returns void language plpgsql as $k7$
begin perform public.sua_phieu_luong(gen_random_uuid(), p_id, pg_temp.k7_vp(p_id), p_du); end $k7$;
create function pg_temp.chot_ky_luong(p_ky uuid) returns void language plpgsql as $k7$
begin perform public.chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky)); end $k7$;
create function pg_temp.mo_chot_ky_luong(p_ky uuid, p_ly_do text) returns void language plpgsql as $k7$
begin perform public.mo_chot_ky_luong(gen_random_uuid(), p_ky, pg_temp.k7_vk(p_ky), p_ly_do); end $k7$;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- true nếu bị từ chối 42501 VÀ thông báo chứa p_doan
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
-- id phiếu lương của p_nv trong kỳ p_thang (người gọi phải có luong.tinh)
create function pg_temp.pl(p_thang date, p_nv uuid) returns uuid language sql as $$
  select (x ->> 'id')::uuid from jsonb_array_elements(public.xem_ky_luong('10000000-0000-0000-0000-000000050a01', p_thang) -> 'phieu') x
  where x ->> 'ma_nv' = (select ma_nv from public.nhan_vien where id = p_nv)
$$;

-- id / trạng thái kỳ lương (client không đọc thẳng ky_luong)
create function pg_temp.ky(p_thang date) returns uuid language sql as $$
  select (public.xem_ky_luong('10000000-0000-0000-0000-000000050a01', p_thang) -> 'ky' ->> 'id')::uuid
$$;
create function pg_temp.tt(p_thang date) returns text language sql as $$
  select public.xem_ky_luong('10000000-0000-0000-0000-000000050a01', p_thang) -> 'ky' ->> 'trang_thai'
$$;

-- 01 QH quản trị HST (và quản trị công ty A) · 02 NSA nhân sự A (có phiếu) · 03 NSB nhân sự A vào 01/11/2026 (KHÔNG có phiếu 09–10/2026)
-- 04 Y nhân viên A (có phiếu) · 05 NSC nhân sự A vào 01/11/2026 (người thứ hai thật sự: không phiếu, không sửa gì)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000050a' || lpad(n::text, 2, '0'))::uuid, 'u50' || n || '@t.local'
  from generate_series(1, 5) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000050a01', 'h-050', 'H50');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong) values
  ('10000000-0000-0000-0000-000000050a01', '30000000-0000-0000-0000-000000050a01', 'A50', 'A50', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
select ('20000000-0000-0000-0000-000000050a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000050a01',
       ('00000000-0000-0000-0000-000000050a' || lpad(n::text, 2, '0'))::uuid, '50-' || n, case when n in (3, 5) then date '2026-11-01' else date '2020-01-01' end
from generate_series(1, 5) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000050a01', '20000000-0000-0000-0000-000000050a01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('20000000-0000-0000-0000-000000050a01', '10000000-0000-0000-0000-000000050a01', 'quan_tri', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050a02', '10000000-0000-0000-0000-000000050a01', 'nhan_su', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050a03', '10000000-0000-0000-0000-000000050a01', 'nhan_su', '2026-11-01'),
  ('20000000-0000-0000-0000-000000050a04', '10000000-0000-0000-0000-000000050a01', 'nhan_vien', '2020-01-01'),
  ('20000000-0000-0000-0000-000000050a05', '10000000-0000-0000-0000-000000050a01', 'nhan_su', '2026-11-01');
insert into public.nhan_vien_rieng_tu (nhan_vien_id, luong, muc_dong_bhxh) values
  ('20000000-0000-0000-0000-000000050a01', 30000000, 30000000), ('20000000-0000-0000-0000-000000050a02', 20000000, 20000000),
  ('20000000-0000-0000-0000-000000050a04', 20000000, 20000000);

-- ═════════════ 1a. không tự ghi hồ sơ riêng / người phụ thuộc ═════════════
-- quản trị HST dựng sẵn một người phụ thuộc cho NSA (để NSA thử xoá) và tự sửa hồ sơ của mình (được phép)
select pg_temp.la('00000000-0000-0000-0000-000000050a01');
do $$ begin
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000050a01', '{"luong": 31000000}');   -- quản trị HST tự sửa: được
  perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000050a02', null,
    '{"ho_ten": "Con A", "quan_he": "con", "giam_tru_tu": "2026-01-01", "so_dinh_danh": "012345678901"}');
  perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000050a01', null, '{"ho_ten": "Con Q", "quan_he": "con", "giam_tru_tu": "2026-01-01"}');
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000050a02');
do $$ declare v_npt uuid; v_ky uuid; begin
  assert pg_temp.chan(format('select public.ghi_rieng_tu(%L, %L)', '20000000-0000-0000-0000-000000050a02', '{"luong": 90000000}'),
                      'Không tự sửa thông tin riêng'), '1a: nhân sự tự nâng lương mình';
  assert pg_temp.chan(format('select public.luu_nguoi_phu_thuoc(%L, null, %L)', '20000000-0000-0000-0000-000000050a02',
                      '{"ho_ten": "Giả", "quan_he": "con", "giam_tru_tu": "2026-01-01"}'), 'Không tự sửa người phụ thuộc'), '1a: tự thêm người phụ thuộc';
  select (x ->> 'id')::uuid into v_npt from jsonb_array_elements(public.xem_thue('20000000-0000-0000-0000-000000050a02') -> 'nguoi_phu_thuoc') x limit 1;
  assert v_npt is not null, '1a: nhân sự thấy người phụ thuộc của mình qua xem_thue';
  assert pg_temp.chan(format('select public.luu_nguoi_phu_thuoc(%L, %L, %L)', '20000000-0000-0000-0000-000000050a02', v_npt,
                      '{"ho_ten": "Con A", "quan_he": "con", "giam_tru_tu": "2026-01-01"}'), 'Không tự sửa người phụ thuộc'), '1a: tự sửa người phụ thuộc';
  assert pg_temp.chan(format('select public.xoa_nguoi_phu_thuoc(%L, %L)', '20000000-0000-0000-0000-000000050a02', v_npt),
                      'Không tự sửa người phụ thuộc'), '1a: tự xoá người phụ thuộc';
  -- chiều được phép: nhân sự sửa hồ sơ / người phụ thuộc của người khác
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000050a04', '{"luong": 25000000, "so_tai_khoan": "123456789012"}');
  perform public.luu_nguoi_phu_thuoc('20000000-0000-0000-0000-000000050a04', null, '{"ho_ten": "Con Y", "quan_he": "con", "giam_tru_tu": "2026-01-01"}');

  -- phiếu lương: tính kỳ 10/2026, tự sửa phiếu mình bị chặn, sửa phiếu người khác được
  v_ky := pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050a01', '2026-10-01');
  assert pg_temp.chan(format('select pg_temp.sua_phieu_luong(%L, %L)', pg_temp.pl('2026-10-01', '20000000-0000-0000-0000-000000050a02'),
                      '{"thuong": 50000000}'), 'Không tự sửa phiếu lương'), '1a: tự thưởng cho phiếu của mình';
  perform pg_temp.sua_phieu_luong(pg_temp.pl('2026-10-01', '20000000-0000-0000-0000-000000050a04'), '{"thuong": 2000000}');
end $$;
reset role;

-- quản trị HST sửa phiếu của chính mình: được
select pg_temp.la('00000000-0000-0000-0000-000000050a01');
do $$ begin
  perform pg_temp.sua_phieu_luong(pg_temp.pl('2026-10-01', '20000000-0000-0000-0000-000000050a01'), '{"thuong": 1000000}');
end $$;
reset role;

-- ═════════════ 1b. không tự đổi ngày vào / phép năm của chính mình ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000050a02');
do $$ begin
  assert pg_temp.chan(format('update public.nhan_vien set ngay_vao = %L where id = %L', '2010-01-01', '20000000-0000-0000-0000-000000050a02'),
                      'Không tự sửa ngày vào'), '1b: tự lùi ngày vào';
  assert pg_temp.chan(format('update public.nhan_vien set phep_nam_co_ban = 16 where id = %L', '20000000-0000-0000-0000-000000050a02'),
                      'Không tự sửa ngày vào'), '1b: tự tăng phép năm cơ bản';
  update public.nhan_vien set ho_ten = '50-2 đổi' where id = '20000000-0000-0000-0000-000000050a02';   -- cột khác vẫn sửa được
  assert (select ho_ten from public.nhan_vien where id = '20000000-0000-0000-0000-000000050a02') = '50-2 đổi', '1b: sửa họ tên mình vẫn được';
  update public.nhan_vien set ngay_vao = '2019-06-01', phep_nam_co_ban = 14 where id = '20000000-0000-0000-0000-000000050a04';   -- người khác: được
  assert (select phep_nam_co_ban from public.nhan_vien where id = '20000000-0000-0000-0000-000000050a04') = 14, '1b: nhân sự sửa phép của người khác';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000050a01');   -- quản trị HST tự sửa: được
do $$ begin
  update public.nhan_vien set phep_nam_co_ban = 14, ngay_vao = '2019-01-01' where id = '20000000-0000-0000-0000-000000050a01';
  assert (select phep_nam_co_ban from public.nhan_vien where id = '20000000-0000-0000-0000-000000050a01') = 14, '1b: quản trị HST tự sửa được';
end $$;
reset role;
do $$ begin   -- service_role / SQL (toi() null) không bị chặn
  update public.nhan_vien set ngay_vao = '2018-01-01' where id = '20000000-0000-0000-0000-000000050a02';
  assert (select ngay_vao from public.nhan_vien where id = '20000000-0000-0000-0000-000000050a02') = date '2018-01-01', '1b: service_role không bị chặn';
  update public.nhan_vien set ngay_vao = '2020-01-01' where id = '20000000-0000-0000-0000-000000050a02';
end $$;

-- ═════════════ 1c. nhật ký giá trị cũ / mới ═════════════
do $$ begin
  assert (select truoc || '>' || sau from public.nhat_ky_tien where nhan_vien_id = '20000000-0000-0000-0000-000000050a04' and bang = 'nhan_vien_rieng_tu'
          and cot = 'luong' and truoc is not null) = '20000000>25000000', '1c: lương cũ / mới';
  assert (select nguoi_nv from public.nhat_ky_tien where nhan_vien_id = '20000000-0000-0000-0000-000000050a04' and cot = 'luong' and truoc is not null)
           = '20000000-0000-0000-0000-000000050a02'
         and (select nguoi from public.nhat_ky_tien where nhan_vien_id = '20000000-0000-0000-0000-000000050a04' and cot = 'luong' and truoc is not null)
           = '00000000-0000-0000-0000-000000050a02',
         '1c: ghi người sửa';
  assert (select sau from public.nhat_ky_tien where nhan_vien_id = '20000000-0000-0000-0000-000000050a04' and cot = 'so_tai_khoan') = '****9012', '1c: số tài khoản che còn 4 số cuối';
  assert not exists (select 1 from public.nhat_ky_tien where coalesce(truoc, '') || coalesce(sau, '') like '%123456%'), '1c: không lộ số tài khoản đầy đủ';
  assert (select count(*) from public.nhat_ky_tien where bang = 'nguoi_phu_thuoc' and nhan_vien_id = '20000000-0000-0000-0000-000000050a04' and cot = '(thêm)') = 1, '1c: thêm người phụ thuộc';
  assert not exists (select 1 from public.nhat_ky_tien where bang = 'nguoi_phu_thuoc' and coalesce(sau, '') like '%Con%'), '1c: không chép họ tên người phụ thuộc';
  assert (select sau from public.nhat_ky_tien where bang = 'phieu_luong' and cot = 'thuong'
          and nhan_vien_id = '20000000-0000-0000-0000-000000050a04') = '2000000', '1c: thưởng phiếu lương';
  assert (select cong_ty_id from public.nhat_ky_tien where bang = 'phieu_luong' and cot = 'thuong' and nhan_vien_id = '20000000-0000-0000-0000-000000050a04')
         = '10000000-0000-0000-0000-000000050a01', '1c: phiếu có công ty';
  assert (select truoc || '>' || sau from public.nhat_ky_tien where bang = 'nhan_vien' and cot = 'phep_nam_co_ban'
          and nhan_vien_id = '20000000-0000-0000-0000-000000050a04') = '12>14', '1c: phép năm cũ / mới';
  assert not exists (select 1 from public.nhat_ky_tien where bang = 'phieu_luong' and cot in ('thuc_linh', 'bh_nld', 'thue_tncn')), '1c: chỉ cột nhập tay của phiếu';
end $$;
-- chỉ quản trị HST của HST đó đọc; client không ghi
select pg_temp.la('00000000-0000-0000-0000-000000050a02');
do $$ begin
  assert (select count(*) from public.nhat_ky_tien) = 0, '1c: nhân sự không đọc được nhat_ky_tien';
  assert pg_temp.chan('insert into public.nhat_ky_tien (he_sinh_thai_id, nhan_vien_id, bang, ban_ghi_id, cot) values (gen_random_uuid(), gen_random_uuid(), ''x'', ''x'', ''x'')',
                      'permission denied'), '1c: client ghi nhat_ky_tien';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000050a01');
do $$ begin
  assert (select count(*) from public.nhat_ky_tien) > 5, '1c: quản trị HST đọc được';
  assert pg_temp.chan('update public.nhat_ky_tien set sau = ''0''', 'permission denied'), '1c: quản trị HST sửa nhat_ky_tien';
  assert pg_temp.chan('delete from public.nhat_ky_tien', 'permission denied'), '1c: quản trị HST xoá nhat_ky_tien';
end $$;
reset role;

-- ═════════════ 1d. tách nhiệm người sửa - người chốt ═════════════
-- NSB (không có phiếu, chưa sửa gì) chốt kỳ 10/2026 sau khi NSA sửa phiếu / hồ sơ: được
select pg_temp.la('00000000-0000-0000-0000-000000050a03');
do $$ begin
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-10-01'));
  assert pg_temp.tt('2026-10-01') = 'da_chot', '1d: người thứ hai chốt được';
end $$;
reset role;

-- kỳ 09/2026: NSA tính; NSA tự chốt → chặn (có phiếu của mình)
select pg_temp.la('00000000-0000-0000-0000-000000050a02');
do $$ declare v_ky uuid; begin
  v_ky := pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050a01', '2026-09-01');
  assert pg_temp.chan(format('select pg_temp.chot_ky_luong(%L)', v_ky), 'Không tự chốt kỳ có phiếu lương của chính mình'), '1d: tự chốt kỳ có phiếu của mình';
end $$;
reset role;
-- NSB sửa phiếu của Y rồi tự chốt → chặn (người sửa = người chốt)
select pg_temp.la('00000000-0000-0000-0000-000000050a03');
do $$ declare v_ky uuid; begin
  v_ky := pg_temp.ky('2026-09-01');
  perform pg_temp.sua_phieu_luong(pg_temp.pl('2026-09-01', '20000000-0000-0000-0000-000000050a04'), '{"thuong": 500000}');
  assert pg_temp.chan(format('select pg_temp.chot_ky_luong(%L)', v_ky), 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ'), '1d: người sửa tự chốt';
end $$;
reset role;
-- quản trị HST được miễn
select pg_temp.la('00000000-0000-0000-0000-000000050a01');
do $$ declare v_ky uuid; begin
  v_ky := pg_temp.ky('2026-09-01');
  perform pg_temp.chot_ky_luong(v_ky);
  assert pg_temp.tt('2026-09-01') = 'da_chot', '1d: quản trị HST chốt được';
  perform pg_temp.mo_chot_ky_luong(v_ky, 'kiểm lại');
end $$;
reset role;
-- mở chốt KHÔNG đặt lại mốc: NSB vẫn bị chặn vì đã sửa phiếu trong kỳ
select pg_temp.la('00000000-0000-0000-0000-000000050a03');
do $$ begin
  assert pg_temp.chan(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-09-01')), 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ'),
         '1d: mở chốt xoá dấu vết người sửa';
end $$;
reset role;

-- mốc = chốt kỳ liền trước (hoặc đầu tháng trước kỳ): NSB sửa lương Y TRƯỚC khi tạo kỳ 08/2026, rồi Tính, rồi tự chốt → chặn;
-- NSC (không sửa gì, không có phiếu) chốt được
select pg_temp.la('00000000-0000-0000-0000-000000050a03');
do $$ begin
  perform public.ghi_rieng_tu('20000000-0000-0000-0000-000000050a04', '{"luong": 26000000}');
  perform pg_temp.tinh_ky_luong('10000000-0000-0000-0000-000000050a01', '2026-08-01');
  assert pg_temp.chan(format('select pg_temp.chot_ky_luong(%L)', pg_temp.ky('2026-08-01')), 'Người chốt phải khác người đã sửa lương / phiếu trong kỳ'),
         '1d: sửa lương trước khi tạo kỳ rồi tự chốt';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000050a05');
do $$ begin
  perform pg_temp.chot_ky_luong(pg_temp.ky('2026-08-01'));
  assert pg_temp.tt('2026-08-01') = 'da_chot', '1d: người thứ hai chốt được kỳ có sửa lương trước đó';
end $$;
reset role;

rollback;
