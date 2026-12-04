-- Kiểm 048: (B1) người đã chuyển sang công ty khác cùng HST không còn nằm trong phạm vi quản lý công ty cũ;
--           (B2) quản trị công ty không "kéo" người đang làm ở công ty khác cùng HST sang mình;
--           (B7) thẻ module đã thắng / huỷ không sửa được, mở lại cần quyền chốt. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
-- true nếu câu lệnh bị từ chối đúng mã 42501 (không đủ quyền); lỗi khác thì cho nổ ra ngoài
create function pg_temp.chan(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false; exception when insufficient_privilege then return true; end $$;
-- true nếu bị từ chối vì thiếu quyền (42501) hoặc vì luật nghiệp vụ (raise exception thường)
create function pg_temp.tu_choi(p_sql text) returns boolean language plpgsql as $$
begin execute p_sql; return false; exception when insufficient_privilege or raise_exception then return true; end $$;

insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000034a' || lpad(n::text, 2, '0'))::uuid, 'u34' || n || '@t.local'
  from generate_series(1, 15) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000034a01', 'h-034', 'H34');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000034a01', '30000000-0000-0000-0000-000000034a01', 'A34', 'A34'),
  ('10000000-0000-0000-0000-000000034a02', '30000000-0000-0000-0000-000000034a01', 'B34', 'B34');

-- 01 QA quản trị A · 02 QB quản trị B · 03 QH quản trị HST · 04 X chuyển A→B · 05 N nghỉ hẳn (cuối ở A) · 06 N2 nghỉ hẳn (A rồi B)
-- 07 K kiêm nhiệm A+B · 08 Y làm ở A · 09 Y1 làm ở A · 10 QAB quản trị cả A và B · 11 P chưa thuộc công ty nào · 12 Z2 làm ở B
-- 13 NV1 (A, phụ trách thẻ) · 14 NV2 (A, tham gia thẻ) · 15 S sắp vào B (dòng A đóng hôm qua, dòng B bắt đầu ngày mai)
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-000000034a' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000034a01',
       case when n = 11 then null else ('00000000-0000-0000-0000-000000034a' || lpad(n::text, 2, '0'))::uuid end,
       '34-' || n, '2020-01-01', case when n in (5, 6) then 'nghi_viec' else 'thu_viec' end,
       case n when 5 then date '2021-01-01' when 6 then date '2022-01-01' end
from generate_series(1, 15) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000034a01', '20000000-0000-0000-0000-000000034a03');

insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000034a01', '10000000-0000-0000-0000-000000034a01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a02', '10000000-0000-0000-0000-000000034a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a04', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', current_date - 1),
  ('20000000-0000-0000-0000-000000034a04', '10000000-0000-0000-0000-000000034a02', 'nhan_vien', current_date, null),
  ('20000000-0000-0000-0000-000000034a05', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2020-01-01', '2021-01-01'),
  ('20000000-0000-0000-0000-000000034a06', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2020-01-01', '2021-01-01'),
  ('20000000-0000-0000-0000-000000034a06', '10000000-0000-0000-0000-000000034a02', 'nhan_vien', '2021-01-02', '2022-01-01'),
  ('20000000-0000-0000-0000-000000034a07', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a07', '10000000-0000-0000-0000-000000034a02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a08', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a09', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a10', '10000000-0000-0000-0000-000000034a01', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a10', '10000000-0000-0000-0000-000000034a02', 'quan_tri', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a12', '10000000-0000-0000-0000-000000034a02', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a13', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a14', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000034a15', '10000000-0000-0000-0000-000000034a01', 'nhan_vien', '2024-01-01', current_date - 1),
  ('20000000-0000-0000-0000-000000034a15', '10000000-0000-0000-0000-000000034a02', 'nhan_vien', current_date + 1, null);

create temp table t (k text primary key, v uuid);
grant all on t to authenticated;
insert into t select 'crm', id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-000000034a01' and ma = 'crm';

-- ═════════════ B1 — QA (quản trị công ty A, không phải quản trị HST) với X đã chuyển hẳn sang B ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ declare x constant uuid := '20000000-0000-0000-0000-000000034a04'; n int; begin
  assert not exists (select 1 from public.nhan_vien where id = x), 'B1: QA không còn thấy hồ sơ X (RLS nhan_vien)';
  update public.nhan_vien set ho_ten = 'QA sửa trộm' where id = x; get diagnostics n = row_count;
  assert n = 0, 'B1: QA không sửa được hồ sơ X';
  assert not public.co_quyen_tren_nv(x, 'nhan_vien.sua'), 'B1: co_quyen_tren_nv(X, sua) sai với QA';
  assert not public.co_quyen_tren_nv(x, 'nhan_vien.xem_rieng_tu'), 'B1: co_quyen_tren_nv(X, xem_rieng_tu) sai với QA';
  assert pg_temp.chan(format('select public.xem_rieng_tu(%L)', x)), 'B1: QA xem được hồ sơ riêng của X';
  assert pg_temp.chan(format('select public.cho_nghi_viec(%L)', x)), 'B1: QA cho X nghỉ việc';
  assert pg_temp.chan(format('select public.an_danh_hoa(%L, %L)', x, 'thử')), 'B1: QA ẩn danh hoá X';
  assert not public.co_the_quan_ly_tai_khoan(x), 'B1: QA đặt lại mật khẩu / khoá tài khoản X';
  assert (select count(*) from public.quyen_cua_toi_tren_nv(x)) = 0, 'B1: quyen_cua_toi_tren_nv(X) phải rỗng với QA';
  assert not exists (select 1 from public.nhat_ky where nhan_vien_id = x and cong_ty_id = '10000000-0000-0000-0000-000000034a02'),
    'B1: QA đọc được nhật ký công ty B của X';
  -- đối chứng: người nghỉ hẳn, công ty cuối là A → QA vẫn tra được (B8 của 001)
  assert exists (select 1 from public.nhan_vien where id = '20000000-0000-0000-0000-000000034a05'), 'B8: QA vẫn thấy N đã nghỉ hẳn';
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a05', 'nhan_vien.xem_rieng_tu'), 'B8: QA tra được N đã nghỉ hẳn';
  perform public.xem_rieng_tu('20000000-0000-0000-0000-000000034a05');
  -- N2 đã nghỉ hẳn, công ty cuối là B → QA (công ty cũ hơn) không còn
  assert not public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a06', 'nhan_vien.xem_rieng_tu'), 'B1: QA tra được N2 mà công ty cuối là B';
  -- kiêm nhiệm: QA vẫn có quyền ở công ty A của K, và chỉ ở A
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a07', 'nhan_vien.sua'), 'kiêm nhiệm: QA có quyền trên K';
  assert (select count(*) from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-000000034a07')) > 0
     and not exists (select 1 from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-000000034a07') where cong_ty_id <> '10000000-0000-0000-0000-000000034a01'),
    'kiêm nhiệm: quyền của QA trên K chỉ ở công ty A';
  assert public.co_the_quan_ly_tai_khoan('20000000-0000-0000-0000-000000034a07'), 'kiêm nhiệm: QA quản lý được tài khoản K';
end $$;
reset role;

-- QB (công ty B hiện tại của X): làm được
select pg_temp.la('00000000-0000-0000-0000-000000034a02');
do $$ declare x constant uuid := '20000000-0000-0000-0000-000000034a04'; begin
  assert exists (select 1 from public.nhan_vien where id = x), 'QB thấy hồ sơ X';
  assert public.co_quyen_tren_nv(x, 'nhan_vien.sua') and public.co_quyen_tren_nv(x, 'nhan_vien.xem_rieng_tu'), 'QB có quyền trên X';
  perform public.xem_rieng_tu(x);
  assert public.co_the_quan_ly_tai_khoan(x), 'QB quản lý được tài khoản X';
  assert (select count(*) from public.quyen_cua_toi_tren_nv(x)) > 0
     and not exists (select 1 from public.quyen_cua_toi_tren_nv(x) where cong_ty_id <> '10000000-0000-0000-0000-000000034a02'),
    'quyền của QB trên X chỉ ở công ty B';
  -- kiêm nhiệm: QB cũng có quyền trên K (công ty B của K)
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a07', 'nhan_vien.sua'), 'kiêm nhiệm: QB có quyền trên K';
  assert exists (select 1 from public.quyen_cua_toi_tren_nv('20000000-0000-0000-0000-000000034a07')
                 where cong_ty_id = '10000000-0000-0000-0000-000000034a02'), 'kiêm nhiệm: QB có quyền ở công ty B của K';
  -- N2 nghỉ hẳn, công ty cuối là B → QB tra được; N (chỉ từng ở A) thì không
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a06', 'nhan_vien.xem_rieng_tu'), 'B8: QB tra được N2 (công ty cuối là B)';
  assert not public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a05', 'nhan_vien.xem_rieng_tu'), 'QB không tra được N (chỉ từng ở A)';
  -- S sắp vào B (dòng B bắt đầu ngày mai): QB đã có quyền
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a15', 'nhan_vien.sua'), 'sắp vào: QB có quyền trên S';
end $$;
reset role;

-- QH (quản trị hệ sinh thái): làm được hết
select pg_temp.la('00000000-0000-0000-0000-000000034a03');
do $$ declare x constant uuid := '20000000-0000-0000-0000-000000034a04'; begin
  assert exists (select 1 from public.nhan_vien where id = x), 'QH thấy X';
  assert public.co_quyen_tren_nv(x, 'nhan_vien.sua') and public.co_quyen_tren_nv(x, 'nhan_vien.xem_rieng_tu'), 'QH có quyền trên X';
  assert public.co_the_quan_ly_tai_khoan(x), 'QH quản lý được tài khoản X';
  assert public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a05', 'nhan_vien.sua')
     and public.co_quyen_tren_nv('20000000-0000-0000-0000-000000034a06', 'nhan_vien.sua'), 'QH có quyền trên người đã nghỉ';
  perform public.xem_rieng_tu(x);
end $$;
reset role;

-- ═════════════ B2 — quản trị công ty B gọi chuyen_cong_tac kéo người đang làm ở A ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000034a02');
do $$ declare y constant uuid := '20000000-0000-0000-0000-000000034a08'; b constant uuid := '10000000-0000-0000-0000-000000034a02'; begin
  assert pg_temp.chan(format('select public.chuyen_cong_tac(%L, %L, null, null, null, %L, null, current_date)', y, b, 'nhan_vien')),
    'B2: QB kéo được Y (đang làm ở A) vào công ty B';
  assert not exists (select 1 from public.thanh_vien where nhan_vien_id = y and cong_ty_id = b), 'B2: không được có dòng thành viên Y@B';
  -- đối chứng: nhận người MỚI chưa thuộc công ty nào
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000034a11', b, null, null, null, 'nhan_vien', null, current_date);
  -- đối chứng: người đã nghỉ hẳn (mọi dòng đã đóng) nhận lại được
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000034a05', b, null, null, null, 'nhan_vien', null, current_date);
  -- đối chứng: chuyển trong nội bộ công ty như cũ
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000034a12', b, null, null, null, 'nhan_vien', null, current_date);
  -- đối chứng: người kiêm nhiệm A+B — QB đổi vị trí ở công ty B của K như cũ
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000034a07', b, null, null, null, 'nhan_vien', null, current_date);
end $$;
reset role;
do $$ begin
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000034a11'
                 and cong_ty_id = '10000000-0000-0000-0000-000000034a02'), 'người mới đã vào B';
end $$;

-- QA với S (dòng A đã đóng hôm qua, sắp vào B): không còn quyền, không kéo S về A được
select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ declare s constant uuid := '20000000-0000-0000-0000-000000034a15'; begin
  assert not public.co_quyen_tren_nv(s, 'nhan_vien.sua'), 'B1: QA còn quyền trên S (sắp vào B)';
  assert pg_temp.chan(format('select public.chuyen_cong_tac(%L, %L, null, null, null, %L, null, current_date)',
                             s, '10000000-0000-0000-0000-000000034a01', 'nhan_vien')), 'B2: QA kéo được S (sắp vào B) về A';
end $$;
reset role;

-- QAB (có quyền sửa ở cả hai công ty): chuyển Y1 từ A sang B được
select pg_temp.la('00000000-0000-0000-0000-000000034a10');
do $$ begin
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000034a09', '10000000-0000-0000-0000-000000034a02', null, null, null, 'nhan_vien', null, current_date);
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000034a09'
                 and cong_ty_id = '10000000-0000-0000-0000-000000034a02'), 'QAB chuyển được Y1 sang B';
end $$;
reset role;

-- QH (quản trị HST) chuyển Y sang B được
select pg_temp.la('00000000-0000-0000-0000-000000034a03');
do $$ begin
  perform public.chuyen_cong_tac('20000000-0000-0000-0000-000000034a08', '10000000-0000-0000-0000-000000034a02', null, null, null, 'nhan_vien', null, current_date);
  assert exists (select 1 from public.thanh_vien where nhan_vien_id = '20000000-0000-0000-0000-000000034a08'
                 and cong_ty_id = '10000000-0000-0000-0000-000000034a02'), 'QH chuyển được Y sang B';
end $$;
reset role;

-- ═════════════ B7 — thẻ module đã thắng / huỷ ═════════════
select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ declare v_id uuid; begin
  v_id := public.tao_ban_ghi('10000000-0000-0000-0000-000000034a01', (select v from t where k = 'crm'),
            '{"tieu_de": "Thẻ B7", "gia_tri": 1000, "phu_trach_id": "20000000-0000-0000-0000-000000034a13"}');
  insert into t values ('bg', v_id);
  perform public.dat_nguoi_ban_ghi(v_id, array['20000000-0000-0000-0000-000000034a14'::uuid]);
  insert into t select 'b2', id from public.module_buoc where module_id = (select v from t where k = 'crm') and thu_tu = 2;
  insert into t select 'thang', id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'thang' order by thu_tu limit 1;   -- 269: CRM ba pipeline có nhiều cột thắng / huỷ
  insert into t select 'huy', id from public.module_buoc where module_id = (select v from t where k = 'crm') and loai = 'huy' order by thu_tu limit 1;
end $$;
reset role;
-- 269: CRM QLCV2 chia ba pipeline — cột thắng đầu tiên có cờ tự sang Khách (056), mà thẻ ở pipeline Khách vẫn sửa được (269).
-- Bỏ cờ cho thẻ thắng nằm lại pipeline Deal để kiểm đúng luật khoá B7.
update public.module_buoc set chuyen_sang = null where id = (select v from t where k = 'thang');

-- NV2 (tham gia, không có quyền chốt): thẻ đang mở sửa / chuyển bước như cũ
select pg_temp.la('00000000-0000-0000-0000-000000034a14');
do $$ declare bg constant text := (select v::text from t where k = 'bg'); begin
  perform public.sua_ban_ghi(bg::uuid, '{"tieu_de": "Thẻ B7 (sửa khi đang mở)"}');
  perform public.chuyen_buoc(bg::uuid, (select v from t where k = 'b2'));
  assert (select ket_thuc_luc is null from public.ban_ghi where id = bg::uuid), 'thẻ đang mở';
end $$;
reset role;

-- QA chốt thắng
select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ begin
  perform public.chuyen_buoc((select v from t where k = 'bg'), (select v from t where k = 'thang'));
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = (select v from t where k = 'bg')), 'đã thắng';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000034a14');
do $$ declare bg constant uuid := (select v from t where k = 'bg'); begin
  assert pg_temp.tu_choi(format('select public.sua_ban_ghi(%L, %L)', bg, '{"tieu_de": "sửa thẻ đã thắng"}')), 'B7: NV2 sửa được thẻ đã thắng';
  assert pg_temp.tu_choi(format('select public.sua_ban_ghi(%L, %L)', bg, '{"gia_tri": 1}')), 'B7: sửa được giá trị thẻ đã thắng';
  assert pg_temp.chan(format('select public.chuyen_buoc(%L, %L)', bg, (select v from t where k = 'b2'))), 'B7: NV2 mở lại thẻ đã thắng mà không có quyền chốt';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ declare bg constant uuid := (select v from t where k = 'bg'); begin
  -- ngay cả người có mọi quyền cũng phải mở lại trước khi sửa
  assert pg_temp.tu_choi(format('select public.sua_ban_ghi(%L, %L)', bg, '{"tieu_de": "QA sửa thẻ đã thắng"}')), 'B7: QA sửa được thẻ đã thắng';
  assert pg_temp.tu_choi(format('select public.sua_ban_ghi(%L, %L)', bg, '{"gia_tri": 5}')), 'B7: QA sửa được giá trị thẻ đã thắng';
end $$;
reset role;
do $$ begin
  assert (select tieu_de from public.ban_ghi where id = (select v from t where k = 'bg')) = 'Thẻ B7 (sửa khi đang mở)', 'B7: tiêu đề thẻ đã thắng không đổi';
  assert (select gia_tri from public.ban_ghi_nhay_cam where ban_ghi_id = (select v from t where k = 'bg')) = 1000, 'B7: giá trị thẻ đã thắng không đổi';
end $$;

-- QA (có quyền chốt) mở lại được; thẻ mở lại sửa được; rồi huỷ → khoá lại
select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ declare bg constant uuid := (select v from t where k = 'bg'); begin
  perform public.chuyen_buoc(bg, (select v from t where k = 'b2'), 'Khách quay lại');   -- 486: mở lại cần lý do
  assert (select ket_thuc_luc is null from public.ban_ghi where id = bg), 'QA mở lại được thẻ đã thắng';
  perform public.sua_ban_ghi(bg, '{"tieu_de": "Thẻ B7 mở lại", "gia_tri": 2000}');
  perform public.chuyen_buoc(bg, (select v from t where k = 'huy'), 'khách từ chối');
  assert (select ket_thuc_luc is not null from public.ban_ghi where id = bg), 'đã huỷ';
  -- người có quyền chốt đổi thẳng huỷ → thắng → huỷ được, thẻ vẫn khoá
  perform public.chuyen_buoc(bg, (select v from t where k = 'thang'));
  assert (select buoc_id = (select v from t where k = 'thang') and ket_thuc_luc is not null from public.ban_ghi where id = bg), 'QA đổi huỷ → thắng được';
  perform public.chuyen_buoc(bg, (select v from t where k = 'huy'), 'khách từ chối lần hai');
  assert (select buoc_id = (select v from t where k = 'huy') and ket_thuc_luc is not null from public.ban_ghi where id = bg), 'QA đổi thắng → huỷ được';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000034a14');
do $$ declare bg constant uuid := (select v from t where k = 'bg'); begin
  assert pg_temp.tu_choi(format('select public.sua_ban_ghi(%L, %L)', bg, '{"tieu_de": "sửa thẻ đã huỷ"}')), 'B7: sửa được thẻ đã huỷ';
  assert pg_temp.chan(format('select public.chuyen_buoc(%L, %L)', bg, (select v from t where k = 'b2'))), 'B7: NV2 mở lại thẻ đã huỷ mà không có quyền chốt';
  assert pg_temp.chan(format('select public.chuyen_buoc(%L, %L)', bg, (select v from t where k = 'thang'))), 'B7: NV2 đổi huỷ → thắng mà không có quyền chốt';
end $$;
reset role;

select pg_temp.la('00000000-0000-0000-0000-000000034a01');
do $$ declare bg constant uuid := (select v from t where k = 'bg'); begin
  assert pg_temp.tu_choi(format('select public.sua_ban_ghi(%L, %L)', bg, '{"gia_tri": 7}')), 'B7: QA sửa được giá trị thẻ đã huỷ';
  perform public.chuyen_buoc(bg, (select v from t where k = 'b2'), 'Khách quay lại');   -- 486: mở lại cần lý do
  assert (select ket_thuc_luc is null from public.ban_ghi where id = bg), 'QA mở lại được thẻ đã huỷ';
end $$;
reset role;

do $$ begin
  assert (select gia_tri from public.ban_ghi_nhay_cam where ban_ghi_id = (select v from t where k = 'bg')) = 2000, 'B7: giá trị sau khi mở lại đúng 2000';
  -- hàm nội bộ không gọi được từ client (Supabase thật mặc định cấp EXECUTE cho anon / authenticated → 048 phải revoke tường minh)
  assert not has_function_privilege('authenticated', 'public.cong_ty_xet_quyen_cua_nv(uuid)', 'execute'), 'authenticated gọi được cong_ty_xet_quyen_cua_nv';
  assert not has_function_privilege('anon', 'public.cong_ty_xet_quyen_cua_nv(uuid)', 'execute'), 'anon gọi được cong_ty_xet_quyen_cua_nv';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
