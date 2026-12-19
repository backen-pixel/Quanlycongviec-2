-- Kiểm 636: có chỉ mục nhat_ky (hanh_dong, luc desc) và Postgres DÙNG nó cho các câu của Trang chủ / trang Nhật ký,
--   chạy bằng role authenticated có RLS (vai quản lý công ty), trên ~20.000 dòng nhật ký giả phân bố như CSDL dev
--   (XEM / INSERT / UPDATE chiếm gần hết, đăng nhập ~1%, trải 33 ngày nên đa số không phải hôm nay). ROLLBACK.
begin;

insert into auth.users (id, email) values ('00000000-0000-0000-0000-000000624001', 'u624@t.local');
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-000000624a01', 'h-624', 'H624');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values ('10000000-0000-0000-0000-000000624c01', '30000000-0000-0000-0000-000000624a01', 'ct624', 'Công ty 624');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao)
values ('20000000-0000-0000-0000-000000624001', '30000000-0000-0000-0000-000000624a01', '00000000-0000-0000-0000-000000624001', 'NV 624', '2024-01-01');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay)
values ('20000000-0000-0000-0000-000000624001', '10000000-0000-0000-0000-000000624c01', 'quan_tri', '2024-01-01');

-- 20.000 dòng: mỗi 100 dòng có 41 XEM, 30 INSERT, 24 UPDATE, 3 DELETE, 1 DANG_NHAP, 1 dòng luân phiên DANG_NHAP_SAI / DELETE.
-- Dòng đăng nhập như dev: không có cong_ty_id, có nhan_vien_id. 'x_624' không phải tên bảng nên trigger bat_cong_ty_nhat_ky bỏ qua.
insert into public.nhat_ky (luc, nguoi, bang, ban_ghi_id, hanh_dong, cong_ty_id, nhan_vien_id, he_sinh_thai_id)
select now() - (g * interval '33 days' / 20000), '00000000-0000-0000-0000-000000624001', 'x_624', g::text, x.hd,
       case when x.hd like 'DANG_NHAP%' then null else '10000000-0000-0000-0000-000000624c01'::uuid end,
       case when x.hd like 'DANG_NHAP%' then '20000000-0000-0000-0000-000000624001'::uuid end,
       '30000000-0000-0000-0000-000000624a01'
from generate_series(1, 20000) g
cross join lateral (select case when g % 100 < 41 then 'XEM' when g % 100 < 71 then 'INSERT' when g % 100 < 95 then 'UPDATE' when g % 100 < 98 then 'DELETE'
                                when g % 100 = 98 then 'DANG_NHAP' when g % 500 = 99 then 'DANG_NHAP_SAI' else 'DELETE' end as hd) x;
analyze public.nhat_ky;

-- ── KIỂM ── (dòng này là mốc cho script đo trước / sau: phần trên là dữ liệu, phần dưới là kiểm)
do $$
declare
  -- mốc thời gian là hằng timestamptz, như tham số PostgREST gửi
  v_hom_nay text := quote_literal(date_trunc('day', now())) || '::timestamptz';
  v_14_ngay text := quote_literal(now() - interval '14 days') || '::timestamptz';
  c_cau text[] := array[
    -- Trang chủ: đếm đăng nhập / đăng nhập sai hôm nay, danh sách đăng nhập 14 ngày
    'select count(*) from public.nhat_ky where hanh_dong = ''DANG_NHAP'' and luc >= ' || v_hom_nay,
    'select count(*) from public.nhat_ky where hanh_dong = ''DANG_NHAP_SAI'' and luc >= ' || v_hom_nay,
    'select luc from public.nhat_ky where hanh_dong = ''DANG_NHAP'' and luc >= ' || v_14_ngay || ' limit 5000',
    -- trang Nhật ký truy cập, lọc loại
    'select id, luc from public.nhat_ky where hanh_dong = ''DANG_NHAP'' order by luc desc limit 30',
    'select id, luc from public.nhat_ky where hanh_dong = ''DANG_NHAP_SAI'' order by luc desc limit 30'];
  v_cau text; v_kh text; r record; v_so bigint;
begin
  assert exists (select 1 from pg_indexes where schemaname = 'public' and tablename = 'nhat_ky' and indexname = 'nhat_ky_hanh_dong_luc_idx'
                 and indexdef ~ '\(hanh_dong, luc DESC\)'), 'có chỉ mục nhat_ky (hanh_dong, luc desc)';

  perform set_config('request.jwt.claims', json_build_object('sub', '00000000-0000-0000-0000-000000624001', 'role', 'authenticated')::text, true),
          set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000624001', true),
          set_config('role', 'authenticated', true);
  foreach v_cau in array c_cau loop
    v_kh := '';
    for r in execute 'explain (costs off) ' || v_cau loop v_kh := v_kh || r."QUERY PLAN" || E'\n'; end loop;
    -- (câu ít dòng khớp có thể đi Bitmap rồi sắp lại vài chục dòng — vẫn là đi chỉ mục)
    assert v_kh ~ 'nhat_ky_hanh_dong_luc_idx' and v_kh !~ 'Seq Scan on nhat_ky' and v_kh !~ 'nhat_ky_luc_idx',
      'phải đi chỉ mục 636, không quét bảng, không dò nhat_ky_luc_idx: ' || v_cau || E'\n' || v_kh;
    assert v_kh ~ 'co_quyen', 'kế hoạch có điều kiện RLS (đang chạy bằng authenticated): ' || v_kh;
  end loop;

  -- chỉ mục không đổi kết quả: người có nhat_ky.xem ở công ty vẫn thấy đủ 200 lần đăng nhập đã tạo
  select count(*) into v_so from public.nhat_ky where hanh_dong = 'DANG_NHAP' and bang = 'x_624';
  assert v_so = 200, 'đếm qua RLS: ' || v_so;
  perform set_config('role', 'none', true);
end $$;

rollback;
