-- Kiểm 049 (ISO-1): cho_nghi_viec chỉ đóng vị trí ở công ty người gọi có quyền; không vô hiệu hoá quản trị HST / quản trị công ty;
-- chỉ đặt "nghỉ việc" khi hết vị trí; ngày nghỉ không sau hôm nay, không vào tháng đã chốt lương; vị trí sắp bắt đầu không gây
-- lỗi check; an_danh_hoa đòi quyền ở mọi công ty người đó từng thuộc (hoặc quản trị HST). ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- true nếu bị từ chối 42501 VÀ thông báo chứa p_doan (để chắc bị chặn đúng ở khối kiểm mong đợi)
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;
-- true nếu bị từ chối vì luật nghiệp vụ (raise exception thường) VÀ thông báo chứa p_doan
create function pg_temp.loi(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when raise_exception then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'lỗi sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;

-- 01 QA quản trị A · 02 NSA nhân sự A · 03 QH quản trị HST (có dòng nhân viên ở A) · 04 K kiêm nhiệm (A nhân viên, B quản trị)
-- 05 Y nhân viên chỉ ở A · 06 QB quản trị B · 07 K2 đã nghỉ hẳn (từng ở B, dòng cuối ở A) · 08 Y2 nhân viên chỉ ở A
-- 09 F đang làm ở A, sắp vào B (từ +30 ngày) · 10 G nhân viên cả A và B · 11 QAB quản trị cả A và B
-- 12 H ở A, đã xếp vị trí mới ở A từ +10 ngày · 13 Z nhân viên công ty C (C đã chốt lương tháng này)
-- 14 W nhân viên chỉ ở A (ca múi giờ)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000049a' || lpad(n::text, 2, '0'))::uuid, 'u49' || n || '@t.local'
  from generate_series(1, 14) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000049a01', 'h-049', 'H49');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000049a01', '30000000-0000-0000-0000-000000049a01', 'A49', 'A49'),
  ('10000000-0000-0000-0000-000000049a02', '30000000-0000-0000-0000-000000049a01', 'B49', 'B49'),
  ('10000000-0000-0000-0000-000000049a03', '30000000-0000-0000-0000-000000049a01', 'C49', 'C49');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000049a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000049a01',
       ('00000000-0000-0000-0000-000000049a' || lpad(n::text, 2, '0'))::uuid,
       '49-' || n, '2020-01-01', case when n = 7 then 'nghi_viec' else 'thu_viec' end, case when n = 7 then date '2025-06-30' end
from generate_series(1, 14) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000049a01', '20000000-0000-0000-0000-000000049a03');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000049a01', '10000000-0000-0000-0000-000000049a01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a02', '10000000-0000-0000-0000-000000049a01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a03', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a04', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a04', '10000000-0000-0000-0000-000000049a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a05', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a06', '10000000-0000-0000-0000-000000049a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a07', '10000000-0000-0000-0000-000000049a02', 'nhan_vien', '2020-01-01', '2025-06-01'),
  ('20000000-0000-0000-0000-000000049a07', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2020-01-01', '2025-06-30'),
  ('20000000-0000-0000-0000-000000049a08', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a09', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a09', '10000000-0000-0000-0000-000000049a02', 'nhan_vien', current_date + 30, null),
  ('20000000-0000-0000-0000-000000049a10', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a10', '10000000-0000-0000-0000-000000049a02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a11', '10000000-0000-0000-0000-000000049a01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a11', '10000000-0000-0000-0000-000000049a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a12', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', current_date + 9),
  ('20000000-0000-0000-0000-000000049a12', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', current_date + 10, null),
  ('20000000-0000-0000-0000-000000049a13', '10000000-0000-0000-0000-000000049a03', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000049a14', '10000000-0000-0000-0000-000000049a01', 'nhan_vien', '2024-01-01', null);
insert into public.ky_luong (cong_ty_id, thang, trang_thai, cong_chuan)
  values ('10000000-0000-0000-0000-000000049a03', date_trunc('month', current_date)::date, 'da_chot', 26);

-- ═════════════ nhân sự công ty A (NSA) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000049a02');
do $$ begin
  -- ca 2: quản trị HST có dòng ở A
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a03'),
                      'Chỉ quản trị hệ sinh thái mới cho quản trị hệ sinh thái nghỉ việc'), 'ISO-1: nhân sự A cho quản trị HST nghỉ việc';
  -- ca 3: quản trị công ty A
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a01'),
                      'Không có quyền cho quản trị công ty nghỉ việc'), 'ISO-1: nhân sự A cho quản trị công ty A nghỉ việc';
  -- ca 1: K kiêm nhiệm, không chỉ định công ty → chỉ đóng dòng ở A
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a04');
  -- nhân viên chỉ ở A: như cũ
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a05');
end $$;
reset role;
do $$ declare k constant uuid := '20000000-0000-0000-0000-000000049a04'; begin
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = k and cong_ty_id = '10000000-0000-0000-0000-000000049a02'
                 and den_ngay is null), 'ISO-1: dòng quản trị B của K bị đóng theo';
  assert (select trang_thai from public.nhan_vien where id = k) <> 'nghi_viec', 'ISO-1: K (còn làm ở B) bị đặt nghỉ việc toàn hồ sơ';
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = k and cong_ty_id = '10000000-0000-0000-0000-000000049a01'
                 and den_ngay = current_date), 'dòng A của K đã đóng';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a03') <> 'nghi_viec', 'ISO-1: quản trị HST bị đặt nghỉ';
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a03' and den_ngay is null),
    'ISO-1: dòng của quản trị HST bị đóng';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a01') <> 'nghi_viec', 'ISO-1: quản trị A bị đặt nghỉ';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a05') = 'nghi_viec', 'Y (chỉ ở A) đã nghỉ';
end $$;

-- K vẫn là quản trị B, vẫn có danh tính; quản trị HST vẫn là quản trị HST
select pg_temp.la('00000000-0000-0000-0000-000000049a04');
do $$ begin
  assert public.toi() is not null and public.co_quyen('10000000-0000-0000-0000-000000049a02', 'to_chuc.sua'), 'ISO-1: K mất quyền quản trị B';
end $$;
reset role;
select pg_temp.la('00000000-0000-0000-0000-000000049a03');
do $$ begin
  assert '30000000-0000-0000-0000-000000049a01' in (select public.hst_toi_quan_tri()), 'ISO-1: mất quản trị HST';
end $$;
reset role;

-- NSA chỉ định công ty B (không có quyền ở B) → từ chối
select pg_temp.la('00000000-0000-0000-0000-000000049a02');
do $$ begin
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L, current_date, %L)', '20000000-0000-0000-0000-000000049a10',
                             '10000000-0000-0000-0000-000000049a02'), 'Không có quyền ở công ty này'), 'ISO-1: nhân sự A đóng vị trí của G ở công ty B';
end $$;
reset role;

-- ═════════════ quản trị công ty A (QA) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000049a01');
do $$ begin
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a01'), 'Không tự cho mình nghỉ việc'),
    'ISO-1: tự cho mình nghỉ việc';
  -- ngày nghỉ sau hôm nay → từ chối (trước đây "nghỉ việc" đặt ngay, mất danh tính sớm)
  assert pg_temp.loi(format('select public.cho_nghi_viec(%L, current_date + 5)', '20000000-0000-0000-0000-000000049a08'),
                     'không được sau hôm nay'), 'ngày nghỉ tương lai được nhận';
  -- H có vị trí mới ở A từ +10 ngày → báo rõ, không lỗi check 23514
  assert pg_temp.loi(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a12'), 'sắp bắt đầu'),
    'vị trí sắp bắt đầu cùng công ty không được báo rõ';
  -- chỉ định đúng công ty A
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a08', current_date, '10000000-0000-0000-0000-000000049a01');
  -- an_danh_hoa: K2 từng ở cả B, dòng cuối ở A → quản trị A không đủ quyền (không có quyền ở B)
  assert pg_temp.chan(format('select public.an_danh_hoa(%L, %L)', '20000000-0000-0000-0000-000000049a07', 'Đơn yêu cầu xoá'),
                      'cần quản trị hệ sinh thái'), 'ISO-1: quản trị A ẩn danh hoá người từng ở công ty B';
  -- người chỉ từng ở A: như cũ
  perform public.an_danh_hoa('20000000-0000-0000-0000-000000049a08', 'Đơn yêu cầu xoá dữ liệu');
end $$;
reset role;
do $$ begin
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a08') = 'nghi_viec', 'Y2 đã nghỉ';
  assert (select da_an_danh_luc is not null from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a08'), 'Y2 đã ẩn danh';
  assert (select da_an_danh_luc is null from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a07'), 'K2 chưa bị ẩn danh';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a12') <> 'nghi_viec', 'H vẫn đang làm';
end $$;

-- ═════════════ múi giờ (soát V1): máy chủ chạy giờ trễ hơn VN, web gửi "hôm nay" theo giờ VN → vẫn nhận ═════════════
-- Đặt múi giờ phiên UTC-12: current_date của phiên trễ hơn ngày VN (19 giờ). Bản dùng current_date sẽ từ chối khi giờ VN < 19:00.
select pg_temp.la('00000000-0000-0000-0000-000000049a01');
set local timezone = 'Etc/GMT+12';
do $$ declare v_vn constant date := (now() at time zone 'Asia/Ho_Chi_Minh')::date; begin
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a14', v_vn, '10000000-0000-0000-0000-000000049a01');
  assert (select ngay_nghi from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a14') = v_vn, 'W nghỉ đúng ngày VN';
end $$;
reset timezone;
reset role;

-- ═════════════ quản trị cả A và B (QAB): G làm ở cả hai → đóng cả hai, nghỉ việc ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000049a11');
do $$ begin perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a10'); end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a10'
                     and (den_ngay is null or den_ngay > current_date)), 'QAB đóng hết vị trí của G';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a10') = 'nghi_viec', 'G đã nghỉ';
end $$;

-- ═════════════ quản trị HST (QH) ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000049a03');
do $$ begin
  -- F đang làm ở A, sắp vào B: không chỉ định → đóng A, giữ vị trí sắp vào ở B, chưa "nghỉ việc" (trước đây: lỗi check 23514)
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a09');
  -- chỉ định công ty B (chỉ có vị trí sắp vào) → báo rõ
  assert pg_temp.loi(format('select public.cho_nghi_viec(%L, current_date, %L)', '20000000-0000-0000-0000-000000049a09',
                            '10000000-0000-0000-0000-000000049a02'), 'không có vị trí đang làm'), 'F: chỉ định công ty chỉ có vị trí sắp vào';
  -- công ty C đã chốt lương tháng này → không cho nghỉ vào tháng đó
  assert pg_temp.loi(format('select public.cho_nghi_viec(%L)', '20000000-0000-0000-0000-000000049a13'), 'Đã chốt lương'),
    'cho nghỉ vào tháng đã chốt lương';
  -- K: không chỉ định → đóng vị trí còn lại ở B (quản trị HST có to_chuc.sua) → nghỉ việc; ẩn danh K2 được
  perform public.cho_nghi_viec('20000000-0000-0000-0000-000000049a04');
  perform public.an_danh_hoa('20000000-0000-0000-0000-000000049a07', 'Đơn yêu cầu xoá dữ liệu');
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a09'
                 and cong_ty_id = '10000000-0000-0000-0000-000000049a02' and den_ngay is null), 'F: vị trí sắp vào ở B còn nguyên';
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a09'
                 and cong_ty_id = '10000000-0000-0000-0000-000000049a01' and den_ngay = current_date), 'F: dòng A đã đóng';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a09') <> 'nghi_viec', 'F chưa nghỉ việc';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a13') <> 'nghi_viec', 'Z chưa nghỉ';
  assert not exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000049a04'
                     and (den_ngay is null or den_ngay > current_date)), 'quản trị HST đóng hết vị trí của K';
  assert (select trang_thai from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a04') = 'nghi_viec', 'K đã nghỉ';
  assert (select da_an_danh_luc is not null from public.nhan_vien where id = '20000000-0000-0000-0000-000000049a07'), 'quản trị HST ẩn danh được K2';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
