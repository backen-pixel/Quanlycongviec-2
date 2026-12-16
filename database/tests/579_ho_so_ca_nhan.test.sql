-- Kiểm 351 (PII-2): dan_toc / ngay_sinh / gioi_tinh / quoc_tich / email_ca_nhan không đọc được qua SELECT bảng bởi authenticated;
-- cột còn lại vẫn đọc; xem_ho_so_ca_nhan: chính mình / có xem_rieng_tu / quản trị HST, ghi nhật ký XEM (trừ tự xem); đồng nghiệp 42501;
-- ghi vẫn qua UPDATE (người không được xem: giữ lặng lẽ giá trị cũ, không báo lỗi theo giá trị); nhật ký không lộ 5 cột (nhat_ky_ca_nhan,
-- chuyển dữ liệu cũ, ẩn danh xoá); v_nhan_vien không lộ lại 5 cột. ROLLBACK.
begin;

create function pg_temp.la(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true),
         set_config('role', 'authenticated', true);
$$;
create function pg_temp.chan(p_sql text, p_doan text) returns boolean language plpgsql as $$
begin execute p_sql; return false;
exception when insufficient_privilege then
  if sqlerrm not like '%' || p_doan || '%' then raise exception 'chặn sai chỗ: % (mong đợi: %)', sqlerrm, p_doan; end if;
  return true;
end $$;

-- 01 NS nhân sự A · 02 C đồng nghiệp thường A · 03 Z nhân viên (người được xem) A · 04 QH quản trị HST (có dòng ở A)
insert into auth.users (id, email) select ('00000000-0000-0000-0000-000000051b' || lpad(n::text, 2, '0'))::uuid, 'u51b' || n || '@t.local'
  from generate_series(1, 4) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000051b01', 'h-351b', 'H51B');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-000000051b01', '30000000-0000-0000-0000-000000051b01', 'A51B', 'A51B');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, dan_toc, ngay_sinh, gioi_tinh, quoc_tich, email_ca_nhan)
select ('20000000-0000-0000-0000-000000051b' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-000000051b01',
       ('00000000-0000-0000-0000-000000051b' || lpad(n::text, 2, '0'))::uuid, '51b-' || n, '2020-01-01', 'thu_viec',
       'Tay', '1990-05-05', 'nu', 'Việt Nam', 'rieng' || n || '@mail.local'
from generate_series(1, 4) n;
insert into public.quan_tri_he_sinh_thai values ('30000000-0000-0000-0000-000000051b01', '20000000-0000-0000-0000-000000051b04');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000051b01', '10000000-0000-0000-0000-000000051b01', 'nhan_su', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051b02', '10000000-0000-0000-0000-000000051b01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051b03', '10000000-0000-0000-0000-000000051b01', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-000000051b04', '10000000-0000-0000-0000-000000051b01', 'nhan_vien', '2024-01-01', null);

-- quyền cấp cột: đúng 5 cột bị thu SELECT (vẫn UPDATE được), cột khác giữ nguyên
do $$ declare c text; begin
  foreach c in array array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'] loop
    assert not has_column_privilege('authenticated', 'public.nhan_vien', c, 'select'), 'authenticated còn SELECT cột ' || c;
    assert has_column_privilege('authenticated', 'public.nhan_vien', c, 'update'), 'authenticated mất UPDATE cột ' || c;
  end loop;
  assert not exists (select 1 from pg_attribute a where a.attrelid = 'public.nhan_vien'::regclass and a.attnum > 0 and not a.attisdropped
    and a.attname not in ('dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan')
    and not has_column_privilege('authenticated', 'public.nhan_vien', a.attname, 'select')), 'có cột khác bị mất SELECT';
  assert not exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'v_nhan_vien'
    and column_name in ('dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan')), 'v_nhan_vien lộ lại cột nhạy cảm';
end $$;

-- đồng nghiệp thường (C)
select pg_temp.la('00000000-0000-0000-0000-000000051b02');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; n int; begin
  assert pg_temp.chan('select dan_toc from public.nhan_vien', 'permission denied'), 'C đọc dan_toc qua bảng';
  assert pg_temp.chan('select ngay_sinh from public.nhan_vien', 'permission denied'), 'C đọc ngay_sinh qua bảng';
  assert pg_temp.chan('select * from public.nhan_vien', 'permission denied'), 'C select * qua bảng';
  assert pg_temp.chan(format('select email_ca_nhan from public.nhan_vien where id = %L', z), 'permission denied'), 'C đọc email_ca_nhan có lọc';
  select count(*) into n from public.nhan_vien where ho_ten like '51b-%';
  assert n = 4, 'C vẫn đọc được họ tên đồng nghiệp (thấy ' || n || ')';
  select count(*) into n from public.v_nhan_vien where ho_ten like '51b-%';
  assert n >= 1, 'C vẫn đọc v_nhan_vien';
  assert pg_temp.chan(format('select public.xem_ho_so_ca_nhan(%L)', z), 'Không có quyền xem thông tin cá nhân'), 'C xem_ho_so_ca_nhan Z';
  -- chính mình: được, không ghi nhật ký
  assert (public.xem_ho_so_ca_nhan('20000000-0000-0000-0000-000000051b02') ->> 'dan_toc') = 'Tay', 'C xem mình';
end $$;
reset role;
do $$ begin
  assert not exists (select 1 from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b02'), 'tự xem mình không ghi nhật ký';
  assert not exists (select 1 from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03'), 'C bị chặn nên không có XEM';
end $$;

-- nhân sự A (xem_rieng_tu): đọc được, có nhật ký XEM; ghi vẫn qua UPDATE
select pg_temp.la('00000000-0000-0000-0000-000000051b01');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; v jsonb; begin
  v := public.xem_ho_so_ca_nhan(z);
  assert v ->> 'dan_toc' = 'Tay' and v ->> 'ngay_sinh' = '1990-05-05' and v ->> 'gioi_tinh' = 'nu'
     and v ->> 'quoc_tich' = 'Việt Nam' and v ->> 'email_ca_nhan' = 'rieng3@mail.local', 'NS đọc đủ 5 cột';
  update public.nhan_vien set dan_toc = 'Kinh', gioi_tinh = 'nam' where id = z;
  assert (public.xem_ho_so_ca_nhan(z) ->> 'dan_toc') = 'Kinh', 'ghi qua UPDATE vẫn chạy';
  assert pg_temp.chan(format('select dan_toc from public.nhan_vien where id = %L', z), 'permission denied'), 'NS vẫn không SELECT cột qua bảng';
  assert pg_temp.chan(format('select public.xem_ho_so_ca_nhan(%L)', gen_random_uuid()), 'Không có quyền'), 'người lạ';
end $$;
reset role;
do $$ begin
  assert (select count(*) from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03'
          and nguoi = '00000000-0000-0000-0000-000000051b01' and bang = 'nhan_vien') = 2, 'có dòng nhật ký XEM của NS (2 lần xem)';
  assert (select he_sinh_thai_id from public.nhat_ky where hanh_dong = 'XEM' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03' limit 1)
         = '30000000-0000-0000-0000-000000051b01', 'nhật ký XEM có hệ sinh thái';
end $$;

-- quản trị HST (không có vai trò đặc biệt trong công ty): đọc được
select pg_temp.la('00000000-0000-0000-0000-000000051b04');
do $$ begin
  assert (public.xem_ho_so_ca_nhan('20000000-0000-0000-0000-000000051b03') ->> 'quoc_tich') = 'Việt Nam', 'quản trị HST đọc được';
end $$;
reset role;

-- ═════════════ ghi 5 cột: người có nhan_vien.sua nhưng KHÔNG có xem_rieng_tu (SK) ═════════════
-- không đè được bằng null / rỗng (form không thấy giá trị nên gửi trống), không đổi được sang giá trị khác; cột khác vẫn đổi
insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000051b05', 'u51b5@t.local');
insert into public.vai_tro (he_sinh_thai_id, ma, ten) values ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'Sửa không xem riêng tư');
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen) values
  ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'nhan_vien.sua'),
  ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'nhan_vien.xem');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai)
  values ('20000000-0000-0000-0000-000000051b05', '30000000-0000-0000-0000-000000051b01', '00000000-0000-0000-0000-000000051b05', 'SK', '2020-01-01', 'thu_viec');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-000000051b05', '10000000-0000-0000-0000-000000051b01', 'sua_khong_xem', '2024-01-01', null);
select pg_temp.la('00000000-0000-0000-0000-000000051b05');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; n int; begin
  assert not public.co_quyen_tren_nv(z, 'nhan_vien.xem_rieng_tu') and public.co_quyen_tren_nv(z, 'nhan_vien.sua'), 'SK: có sua, không có xem_rieng_tu';
  -- cập nhật cả bản ghi, 5 cột null / rỗng: giữ giá trị cũ, cột khác đổi
  update public.nhan_vien set ho_ten = 'Z moi', so_dien_thoai = '0955', dan_toc = null, ngay_sinh = null, gioi_tinh = null,
    quoc_tich = '', email_ca_nhan = null where id = z;
  get diagnostics n = row_count;
  assert n = 1, 'SK: UPDATE bị lọc mất dòng';
  -- gửi giá trị khác (đoán sai) hoặc đúng giá trị thật: KHÔNG lỗi, kết quả như nhau, 5 cột không đổi (không có oracle)
  update public.nhan_vien set dan_toc = 'Hoa', ngay_sinh = '2000-01-01', gioi_tinh = 'khac', quoc_tich = 'Lao', email_ca_nhan = 'x@y.z' where id = z;
  get diagnostics n = row_count;
  assert n = 1, 'SK: gửi giá trị sai bị lỗi / lọc dòng';
  update public.nhan_vien set dan_toc = 'Kinh', ngay_sinh = '1990-05-05', gioi_tinh = 'nam', quoc_tich = 'Việt Nam', email_ca_nhan = 'rieng3@mail.local' where id = z;
  get diagnostics n = row_count;
  assert n = 1, 'SK: gửi giá trị ĐÚNG cho kết quả khác gửi sai (oracle)';
  update public.nhan_vien set gioi_tinh = 'khac', ho_ten = 'Z moi2' where id = z;
  get diagnostics n = row_count;
  assert n = 1 and (select ho_ten from public.nhan_vien where id = z) = 'Z moi2', 'SK: cột thường vẫn đổi khi kèm cột bị giữ';
  update public.nhan_vien set ho_ten = 'Z moi' where id = z;
end $$;
reset role;
do $$ declare r public.nhan_vien; begin
  select * into r from public.nhan_vien where id = '20000000-0000-0000-0000-000000051b03';
  assert r.dan_toc = 'Kinh' and r.ngay_sinh = '1990-05-05' and r.gioi_tinh = 'nam' and r.quoc_tich = 'Việt Nam' and r.email_ca_nhan = 'rieng3@mail.local',
    '5 cột cũ còn nguyên sau khi SK gửi null (thấy ' || coalesce(r.dan_toc, '-') || '/' || coalesce(r.gioi_tinh, '-') || '/' || coalesce(r.quoc_tich, '-') || ')';
  assert r.ho_ten = 'Z moi' and r.so_dien_thoai = '0955', 'cột khác vẫn đổi được';
end $$;
-- nhân sự A (có xem_rieng_tu): đổi và xoá về null được
select pg_temp.la('00000000-0000-0000-0000-000000051b01');
do $$ declare z constant uuid := '20000000-0000-0000-0000-000000051b03'; begin
  update public.nhan_vien set dan_toc = 'Hoa', ngay_sinh = null, quoc_tich = 'Lao', email_ca_nhan = null where id = z;
end $$;
reset role;
do $$ declare r public.nhan_vien; begin
  select * into r from public.nhan_vien where id = '20000000-0000-0000-0000-000000051b03';
  assert r.dan_toc = 'Hoa' and r.ngay_sinh is null and r.quoc_tich = 'Lao' and r.email_ca_nhan is null and r.gioi_tinh = 'nam', 'NS đổi / xoá được 5 cột';
end $$;

-- ═════════════ nhật ký: 5 khoá không còn trong nhat_ky.truoc/sau (người có nhat_ky.xem không thấy); quản trị HST đọc ở nhat_ky_ca_nhan ═════════════
insert into public.vai_tro_quyen (he_sinh_thai_id, vai_tro, quyen) values ('30000000-0000-0000-0000-000000051b01', 'sua_khong_xem', 'nhat_ky.xem');
-- dòng nhật ký CŨ (dựng như trước 351: 5 khoá nằm trong truoc/sau) rồi chạy lại đúng khối chuyển của migration
insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, nhan_vien_id, he_sinh_thai_id) values
  (null, 'nhan_vien', '20000000-0000-0000-0000-000000051b03', 'UPDATE',
   '{"ho_ten": "Cu", "dan_toc": "Cu", "ngay_sinh": "1980-01-01", "gioi_tinh": "nu", "quoc_tich": "Cu", "email_ca_nhan": "cu@mail.local"}',
   '{"ho_ten": "Moi", "dan_toc": "Moi", "ngay_sinh": "1981-01-01", "gioi_tinh": "nam", "quoc_tich": "Moi", "email_ca_nhan": "moi@mail.local"}',
   '20000000-0000-0000-0000-000000051b03', '30000000-0000-0000-0000-000000051b01');
do $$ declare n bigint; begin
  n := public.chuyen_nhat_ky_ca_nhan_cu();
  assert n = 1, 'chuyển nhật ký cũ: số dòng ' || n;
  assert not exists (select 1 from public.nhat_ky where bang = 'nhan_vien' and (truoc ?| array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan']
                                                                          or sau ?| array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'])),
    'nhat_ky bang nhan_vien còn 5 khoá';
  assert exists (select 1 from public.nhat_ky where ban_ghi_id = '20000000-0000-0000-0000-000000051b03' and truoc ->> 'ho_ten' = 'Cu' and sau ->> 'ho_ten' = 'Moi'),
    'các khoá khác của dòng cũ còn nguyên';
  assert exists (select 1 from public.nhat_ky_ca_nhan c where c.truoc ->> 'dan_toc' = 'Cu' and c.sau ->> 'dan_toc' = 'Moi'
                 and c.sau ->> 'email_ca_nhan' = 'moi@mail.local' and c.nhan_vien_id = '20000000-0000-0000-0000-000000051b03'),
    'giá trị cũ đã chuyển sang nhat_ky_ca_nhan';
  assert public.chuyen_nhat_ky_ca_nhan_cu() = 0, 'chạy lại không chuyển thêm';
  -- dòng ghi bằng trigger: tạo hồ sơ (INSERT) và các UPDATE ở trên
  assert exists (select 1 from public.nhat_ky_ca_nhan where nhan_vien_id = '20000000-0000-0000-0000-000000051b03' and truoc is null and sau ->> 'dan_toc' = 'Tay'),
    'INSERT nhan_vien: 5 khoá vào nhat_ky_ca_nhan';
  assert exists (select 1 from public.nhat_ky_ca_nhan where nhan_vien_id = '20000000-0000-0000-0000-000000051b03' and truoc ->> 'dan_toc' = 'Kinh' and sau ->> 'dan_toc' = 'Hoa'),
    'UPDATE của nhân sự A: giá trị trước / sau trong nhat_ky_ca_nhan';
  assert exists (select 1 from public.nhat_ky where nhan_vien_id = '20000000-0000-0000-0000-000000051b03' and bang = 'nhan_vien' and hanh_dong = 'UPDATE'
                 and sau -> 'cot_doi_ca_nhan' ? 'dan_toc'), 'nhat_ky vẫn ghi TÊN cột cá nhân đã đổi';
  assert exists (select 1 from public.nhat_ky where bang = 'nhan_vien' and nhan_vien_id = '20000000-0000-0000-0000-000000051b03'
                     and hanh_dong = 'UPDATE' and sau ->> 'ho_ten' = 'Z moi'), 'cột thường vẫn có trong nhat_ky';
  -- UPDATE không đổi 5 cột (SĐT / họ tên): không sinh thêm dòng nhat_ky_ca_nhan
  assert (select count(*) from public.nhat_ky_ca_nhan where nhan_vien_id = '20000000-0000-0000-0000-000000051b03') = 4,
    'số dòng nhat_ky_ca_nhan (INSERT + chuyển cũ + SK không đổi gì + NS đổi) thấy ' || (select count(*) from public.nhat_ky_ca_nhan where nhan_vien_id = '20000000-0000-0000-0000-000000051b03');
end $$;
-- người có nhat_ky.xem (SK, không phải quản trị HST): thấy nhật ký của Z nhưng không thấy 5 khoá, không đọc được nhat_ky_ca_nhan
select pg_temp.la('00000000-0000-0000-0000-000000051b05');
do $$ declare n int; begin
  select count(*) into n from public.nhat_ky where nhan_vien_id = '20000000-0000-0000-0000-000000051b03' and bang = 'nhan_vien';
  assert n >= 3, 'SK đọc được nhật ký của Z (thấy ' || n || ')';
  assert not exists (select 1 from public.nhat_ky where bang = 'nhan_vien' and (truoc ?| array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan']
                                                                          or sau ?| array['dan_toc', 'ngay_sinh', 'gioi_tinh', 'quoc_tich', 'email_ca_nhan'])),
    'SK thấy 5 khoá trong nhat_ky';
  assert (select count(*) from public.nhat_ky_ca_nhan) = 0, 'SK đọc được nhat_ky_ca_nhan';
end $$;
reset role;
-- quản trị HST: đọc được ở nhat_ky_ca_nhan; người ngoài HST không thấy
update public.nhan_vien set trang_thai = 'nghi_viec', ngay_nghi = current_date where id = '20000000-0000-0000-0000-000000051b03';
select pg_temp.la('00000000-0000-0000-0000-000000051b04');
do $$ begin
  assert exists (select 1 from public.nhat_ky_ca_nhan where truoc ->> 'dan_toc' = 'Kinh' and sau ->> 'dan_toc' = 'Hoa'), 'quản trị HST đọc nhat_ky_ca_nhan';
  assert not has_table_privilege('authenticated', 'public.nhat_ky_ca_nhan', 'insert') and not has_table_privilege('authenticated', 'public.nhat_ky_ca_nhan', 'update')
    and not has_table_privilege('authenticated', 'public.nhat_ky_ca_nhan', 'delete'), 'client ghi được nhat_ky_ca_nhan';
  -- ẩn danh hoá Z (đã nghỉ việc): bản chép 5 khoá trong nhat_ky_ca_nhan bị xoá luôn
  perform public.an_danh_hoa('20000000-0000-0000-0000-000000051b03', 'kiểm 351');
  assert not exists (select 1 from public.nhat_ky_ca_nhan where nhan_vien_id = '20000000-0000-0000-0000-000000051b03'), 'ẩn danh: nhat_ky_ca_nhan còn dòng của người đó';
end $$;
reset role;

-- quyền thực thi
do $$ begin
  assert not has_function_privilege('anon', 'public.xem_ho_so_ca_nhan(uuid)', 'execute'), 'anon gọi được xem_ho_so_ca_nhan';
  assert has_function_privilege('authenticated', 'public.xem_ho_so_ca_nhan(uuid)', 'execute'), 'authenticated mất xem_ho_so_ca_nhan';
  assert not has_function_privilege('authenticated', 'public.du_quyen_moi_cong_ty_cua_nv(uuid, text)', 'execute'), 'hàm nội bộ mở cho authenticated';
  raise notice 'TAT CA KIEM DAT';
end $$;
rollback;
