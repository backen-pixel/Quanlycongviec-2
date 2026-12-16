-- Kiểm 584 (PII-4, bản che — PM duyệt 16/12): tin gắn thẻ gửi người NGOÀI công ty của thẻ.
--   · còn đi làm + còn vai trên chính thẻ (phụ trách / ban_ghi_nguoi) hoặc trên deal gốc (ban_ghi_lien_ket) → đúng MỘT dòng 'Có cập nhật mới ở <mã thẻ>' + gói realtime cũng chỉ mã
--     (so nguyên nội dung, không tên / SĐT khách);
--   · đã nghỉ việc, hoặc không còn vai nào → KHÔNG dòng, KHÔNG gói realtime;
--   · người cùng công ty của thẻ, xem được thẻ → tin đầy đủ như cũ. ROLLBACK.
begin;

-- 01 S Sale công ty Bán, phụ trách DEAL gốc (vai trên deal) · 02 P công ty Bán, người tham gia THẺ SX (vai trên thẻ) · 03 N đã nghỉ việc, còn ghi tên tham gia thẻ
-- 04 X công ty Bán, không vai nào · 05 Q quản đốc Xưởng (cùng công ty của thẻ SX), phụ trách thẻ SX
insert into auth.users (id, email) select ('00000000-0000-0000-0000-00000056c0' || lpad(n::text, 2, '0'))::uuid, 'u56c' || n || '@t.local' from generate_series(1, 6) n;
insert into public.he_sinh_thai (id, ma, ten) values ('30000000-0000-0000-0000-00000056c001', 'h-56c', 'H56c');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten) values
  ('10000000-0000-0000-0000-00000056c001', '30000000-0000-0000-0000-00000056c001', 'Ban56c', 'Ban56c'),
  ('10000000-0000-0000-0000-00000056c002', '30000000-0000-0000-0000-00000056c001', 'Xuong56c', 'Xuong56c');
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao, trang_thai, ngay_nghi)
select ('20000000-0000-0000-0000-00000056c0' || lpad(n::text, 2, '0'))::uuid, '30000000-0000-0000-0000-00000056c001',
       ('00000000-0000-0000-0000-00000056c0' || lpad(n::text, 2, '0'))::uuid, '56c-' || n, '2024-01-01',
       case when n = 3 then 'nghi_viec' else 'thu_viec' end, case when n = 3 then date '2025-06-30' end from generate_series(1, 6) n;
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay, den_ngay) values
  ('20000000-0000-0000-0000-00000056c001', '10000000-0000-0000-0000-00000056c001', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-00000056c002', '10000000-0000-0000-0000-00000056c001', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-00000056c003', '10000000-0000-0000-0000-00000056c001', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-00000056c004', '10000000-0000-0000-0000-00000056c001', 'nhan_vien', '2024-01-01', null),
  ('20000000-0000-0000-0000-00000056c005', '10000000-0000-0000-0000-00000056c002', 'quan_tri', '2024-01-01', null),
  -- 06 Z: hồ sơ vẫn đang làm (thu_viec) nhưng HẾT HẠN mọi vị trí, còn tên tham gia thẻ SX (soát vòng 1)
  ('20000000-0000-0000-0000-00000056c006', '10000000-0000-0000-0000-00000056c001', 'nhan_vien', '2024-01-01', current_date - 1);

create temp table t (k text primary key, v uuid);
create function pg_temp.v(k text) returns uuid language sql as $$ select v from t where t.k = $1 $$;
insert into t select 'm_' || ma, id from public.module where he_sinh_thai_id = '30000000-0000-0000-0000-00000056c001';
insert into t select 'b_' || m.ma || '_' || b.loai || '_' || b.thu_tu, b.id
from public.module_buoc b join public.module m on m.id = b.module_id where m.he_sinh_thai_id = '30000000-0000-0000-0000-00000056c001';
do $$ begin assert pg_temp.v('m_crm') is not null and pg_temp.v('m_san_xuat') is not null and pg_temp.v('b_crm_bat_dau_1') is not null and pg_temp.v('b_san_xuat_bat_dau_1') is not null,
  'thiếu module / giai đoạn mẫu để dựng test'; end $$;

-- Deal gốc ở công ty Bán (S phụ trách); thẻ SX ở Xưởng (Q phụ trách) nối từ deal; P và N là người tham gia thẻ SX
insert into public.ban_ghi (id, he_sinh_thai_id, cong_ty_id, module_id, buoc_id, so, tieu_de, phu_trach_id) values
  ('90000000-0000-0000-0000-00000056c001', '30000000-0000-0000-0000-00000056c001', '10000000-0000-0000-0000-00000056c001', pg_temp.v('m_crm'),
   pg_temp.v('b_crm_bat_dau_1'), 1, 'Chị Mận 0987654321', '20000000-0000-0000-0000-00000056c001'),
  ('90000000-0000-0000-0000-00000056c002', '30000000-0000-0000-0000-00000056c001', '10000000-0000-0000-0000-00000056c002', pg_temp.v('m_san_xuat'),
   pg_temp.v('b_san_xuat_bat_dau_1'), 1, 'Tủ bếp chị Mận 0987654321', '20000000-0000-0000-0000-00000056c005');
insert into public.ban_ghi_lien_ket (nguon_id, dich_id, canh_id, luong_phien_ban_id, nguon_duoc_xem) values
  ('90000000-0000-0000-0000-00000056c001', '90000000-0000-0000-0000-00000056c002', 'tay:san_xuat', null, 'tom_tat');
insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values
  ('90000000-0000-0000-0000-00000056c002', '20000000-0000-0000-0000-00000056c002', 'tham_gia'),
  ('90000000-0000-0000-0000-00000056c002', '20000000-0000-0000-0000-00000056c003', 'tham_gia'),
  ('90000000-0000-0000-0000-00000056c002', '20000000-0000-0000-0000-00000056c006', 'tham_gia');
delete from public.thong_bao;
delete from realtime.messages;

do $$
declare v_h constant uuid := '30000000-0000-0000-0000-00000056c001'; v_the constant uuid := '90000000-0000-0000-0000-00000056c002';
        v_nd constant text := 'Tin nhắn mới: Chị Mận hỏi giá'; v_che constant text := 'Có cập nhật mới ở [Sản xuất #1]'; v_s uuid; v_n int;
begin
  -- một tin cho mỗi người
  for v_s in select ('20000000-0000-0000-0000-00000056c0' || lpad(n::text, 2, '0'))::uuid from generate_series(1, 6) n loop
    perform public.gui_thong_bao(v_h, v_s, v_nd, v_the);
  end loop;

  -- S (vai trên deal gốc) và P (vai trên thẻ): ngoài công ty của thẻ → đúng một dòng bản che + gói realtime bản che
  foreach v_s in array array['20000000-0000-0000-0000-00000056c001', '20000000-0000-0000-0000-00000056c002']::uuid[] loop
    assert (select count(*) from public.thong_bao where nhan_vien_id = v_s) = 1, 'người ngoài công ty có vai: đúng một dòng ' || v_s;
    assert (select noi_dung from public.thong_bao where nhan_vien_id = v_s) = v_che, 'người ngoài công ty có vai: nội dung dòng = bản che, được: ' || (select noi_dung from public.thong_bao where nhan_vien_id = v_s);
    assert (select ban_ghi_id from public.thong_bao where nhan_vien_id = v_s) = v_the, 'dòng gắn đúng thẻ';
    assert (select count(*) from realtime.messages where topic = 'nv:' || v_s) = 1, 'người ngoài công ty có vai: đúng một gói realtime';
    assert (select payload ->> 'noi_dung' from realtime.messages where topic = 'nv:' || v_s) = v_che, 'gói realtime = bản che, được: ' || (select payload::text from realtime.messages where topic = 'nv:' || v_s);
    assert (select payload ->> 'ban_ghi_id' from realtime.messages where topic = 'nv:' || v_s) = v_the::text, 'gói realtime mang mã thẻ';
    assert not exists (select 1 from realtime.messages where topic = 'nv:' || v_s and (payload::text like '%Chị Mận%' or payload::text like '%0987654321%')), 'gói realtime lộ tên / SĐT khách';
  end loop;

  -- N (đã nghỉ việc, còn tên trên thẻ), X (không vai nào), Z (hồ sơ còn đi làm nhưng hết hạn mọi vị trí, còn tên trên thẻ): không dòng, không gói
  foreach v_s in array array['20000000-0000-0000-0000-00000056c003', '20000000-0000-0000-0000-00000056c004', '20000000-0000-0000-0000-00000056c006']::uuid[] loop
    assert not exists (select 1 from public.thong_bao where nhan_vien_id = v_s), 'đã nghỉ / không vai: không được có dòng ' || v_s;
    assert not exists (select 1 from realtime.messages where topic = 'nv:' || v_s), 'đã nghỉ / không vai: không được có gói realtime ' || v_s;
  end loop;

  -- Q (cùng công ty của thẻ, phụ trách thẻ): tin đầy đủ như cũ
  assert (select noi_dung from public.thong_bao where nhan_vien_id = '20000000-0000-0000-0000-00000056c005') = v_nd, 'người cùng công ty xem được thẻ: nội dung đầy đủ';
  assert (select payload ->> 'noi_dung' from realtime.messages where topic = 'nv:20000000-0000-0000-0000-00000056c005') = v_nd, 'gói realtime đầy đủ cho người cùng công ty';

  -- tổng: 3 dòng (S, P, Q), 3 gói
  select count(*) into v_n from public.thong_bao; assert v_n = 3, 'tổng dòng = 3, được ' || v_n;
  select count(*) into v_n from realtime.messages where topic like 'nv:%'; assert v_n = 3, 'tổng gói realtime = 3, được ' || v_n;
end $$;
rollback;
