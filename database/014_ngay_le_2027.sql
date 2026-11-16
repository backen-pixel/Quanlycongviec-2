-- 014: Ngày lễ mẫu năm 2027 theo Thông báo 11483/TB-BNV ngày 09/10/2026 (lịch khu vực công, Bộ Nội vụ khuyến khích doanh nghiệp áp dụng).
-- Tết Đinh Mùi: mùng 1 = thứ Bảy 06/02/2027. Khu vực công nghỉ 04/02 (28 Chạp) → 10/02 (mùng 5), gồm 2 ngày nghỉ bù vì mùng 1, mùng 2 trùng thứ Bảy, Chủ nhật.
-- Doanh nghiệp được chọn 1 trong 3 phương án (03–09/02, 04–10/02, 05–11/02) và báo trước 30 ngày; công ty làm thứ Bảy chỉ được bù 1 ngày (cho Chủ nhật)
-- → chỉnh ở trang "Lịch làm việc & Ngày lễ". Công ty đã tự nhập lễ 2027 thì không bị ghi đè.
begin;

insert into public.ngay_le_mau (ngay, ten) values
  ('2027-01-01', 'Tết Dương lịch'),
  ('2027-02-04', 'Tết Nguyên đán (28 tháng Chạp)'), ('2027-02-05', 'Tết Nguyên đán (29 tháng Chạp – giao thừa)'),
  ('2027-02-06', 'Tết Nguyên đán (mùng 1)'), ('2027-02-07', 'Tết Nguyên đán (mùng 2)'), ('2027-02-08', 'Tết Nguyên đán (mùng 3)'),
  ('2027-02-09', 'Nghỉ bù Tết (mùng 1 trùng thứ Bảy)'), ('2027-02-10', 'Nghỉ bù Tết (mùng 2 trùng Chủ nhật)'),
  ('2027-04-16', 'Giỗ Tổ Hùng Vương (10/3 âm lịch)'),
  ('2027-04-30', 'Ngày Chiến thắng'), ('2027-05-01', 'Ngày Quốc tế Lao động'), ('2027-05-03', 'Nghỉ bù 1/5 (trùng thứ Bảy)'),
  ('2027-09-02', 'Quốc khánh'), ('2027-09-03', 'Quốc khánh (ngày liền kề)'),
  ('2027-11-24', 'Ngày Văn hóa Việt Nam (NQ 28/2026/QH16)')
on conflict (ngay) do nothing;

insert into public.ngay_le (cong_ty_id, ngay, ten)
select c.id, m.ngay, m.ten
from public.cong_ty c cross join public.ngay_le_mau m
where m.ngay between '2027-01-01' and '2027-12-31'
  and not exists (select 1 from public.ngay_le l where l.cong_ty_id = c.id and l.ngay between '2027-01-01' and '2027-12-31')
on conflict do nothing;

insert into public.schema_migrations (ten) values ('014_ngay_le_2027');
commit;
