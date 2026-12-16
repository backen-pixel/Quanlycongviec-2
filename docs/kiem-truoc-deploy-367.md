# Kiểm trước khi deploy 595 (cửa ghi chuẩn, T-454 K7 / K7b)

Hai cổng **không chặn gộp** nhưng **chặn deploy lên môi trường thật**. Chạy trên CSDL thử QLCV-2 (dữ liệu giả, không phải production)
hoặc Postgres tạm của CI (CI-PG). Ghi kết quả + SHA vào thân PR / `.team/van-hanh/`.
Ngoài hai cổng: 595 phải deploy CÙNG T-448 (giao diện gửi `request_id` + `version`); deploy riêng thì 4 nút lương + 4 nút ma trận nhận 400.

## Cổng 1 — Ghi đồng thời (đặc tả AC 7, 8): hai phiên psql

PGlite chỉ có một phiên nên chưa chạy được. Cần Postgres thật đã áp 001–595. Trên CI-PG (Postgres trơn) phải dựng lớp giả Supabase trước:
khối `LOP_GIA_SUPABASE` trong `scripts/test-sql-pglite.mjs` (role anon / authenticated, schema auth với `auth.uid()` đọc `request.jwt.claims`).

### 0. Dữ liệu giả (phiên quản trị, chạy một lần, COMMIT)
Nhật ký không xoá được (K5): các dòng thử sẽ ở lại CSDL thử. Trên CI-PG thì bỏ cả CSDL sau khi chạy.
```sql
begin;
insert into auth.users (id, email) values
  ('dd000000-0000-0000-0000-000000000001', 'k7-ns@thu.local'),   -- NS: nhân sự công ty A (luong.tinh)
  ('dd000000-0000-0000-0000-000000000003', 'k7-qh@thu.local');   -- QH: quản trị HST
insert into public.he_sinh_thai (id, ma, ten) values ('dd300000-0000-0000-0000-000000000001', 'k7-thu', 'K7 thử');
insert into public.cong_ty (id, he_sinh_thai_id, ma, ten, vung_luong)
  values ('dd100000-0000-0000-0000-000000000001', 'dd300000-0000-0000-0000-000000000001', 'K7A', 'K7 A', 1);
insert into public.nhan_vien (id, he_sinh_thai_id, auth_user_id, ho_ten, ngay_vao) values
  ('dd200000-0000-0000-0000-000000000001', 'dd300000-0000-0000-0000-000000000001', 'dd000000-0000-0000-0000-000000000001', 'K7 NS', '2020-01-01'),
  ('dd200000-0000-0000-0000-000000000002', 'dd300000-0000-0000-0000-000000000001', null, 'K7 X', '2020-01-01'),
  ('dd200000-0000-0000-0000-000000000003', 'dd300000-0000-0000-0000-000000000001', 'dd000000-0000-0000-0000-000000000003', 'K7 QH', '2026-11-01');
insert into public.quan_tri_he_sinh_thai values ('dd300000-0000-0000-0000-000000000001', 'dd200000-0000-0000-0000-000000000003');
insert into public.thanh_vien (nhan_vien_id, cong_ty_id, vai_tro, tu_ngay) values
  ('dd200000-0000-0000-0000-000000000001', 'dd100000-0000-0000-0000-000000000001', 'nhan_su', '2020-01-01'),
  ('dd200000-0000-0000-0000-000000000002', 'dd100000-0000-0000-0000-000000000001', 'nhan_vien', '2020-01-01');
commit;
-- tính kỳ 10/2026 bằng NS rồi lấy id kỳ / phiếu X / version
begin;
select set_config('request.jwt.claims', '{"sub":"dd000000-0000-0000-0000-000000000001","role":"authenticated"}', true), set_config('role', 'authenticated', true);
select public.tinh_ky_luong(gen_random_uuid(), 'dd100000-0000-0000-0000-000000000001', '2026-10-01', null);
commit;
select k.id as ky, k.version as v_ky, p.id as phieu_x, p.version as v_phieu
from public.ky_luong k join public.phieu_luong p on p.ky_luong_id = k.id and p.nhan_vien_id = 'dd200000-0000-0000-0000-000000000002'
where k.cong_ty_id = 'dd100000-0000-0000-0000-000000000001' and k.thang = '2026-10-01';
-- ghi lại <KY>, <PHIEU_X>, <VP> (version phiếu). Mỗi ca dưới đây đọc lại <VP> trước khi chạy.
```
Mở hai cửa sổ psql (A, B). Đầu mỗi phiên, làm người NS:
```sql
begin;
select set_config('request.jwt.claims', '{"sub":"dd000000-0000-0000-0000-000000000001","role":"authenticated"}', true), set_config('role', 'authenticated', true);
```

### Ca 1 (AC 7) — cùng request_id, cùng lúc → một lần ghi, hai bên cùng kết quả
- A: `select public.sua_phieu_luong('dd700000-0000-0000-0000-000000000001', '<PHIEU_X>', <VP>, '{"thuong": 111}');` (CHƯA commit)
- B: cùng câu y hệt → **B treo** (chờ khoá kỳ / khoá trùng của A).
- A: `commit;` → B trả **cùng** `{id, version, trang_thai}` với A, `lap_lai = true`. B: `commit;`
- Kiểm (phiên quản trị): `select count(*) from public.nhat_ky where request_id = 'dd700000-0000-0000-0000-000000000001';` = **1**;
  `select count(*) from public.yeu_cau_ghi where request_id = 'dd700000-0000-0000-0000-000000000001';` = **1**.

### Ca 2 (AC 8) — khác request_id, cùng version → một bên thắng, một bên PT409
- Đọc lại `<VP>`. A: `select public.sua_phieu_luong('dd700000-0000-0000-0000-000000000002', '<PHIEU_X>', <VP>, '{"thuong": 222}');`
- B: `select public.sua_phieu_luong('dd700000-0000-0000-0000-000000000003', '<PHIEU_X>', <VP>, '{"thuong": 333}');` → B treo.
- A: `commit;` → B lỗi **SQLSTATE PT409**, HINT `LECH_PHIEN_BAN` (psql: `\set VERBOSITY verbose` để thấy mã). B: `rollback;`
- Kiểm: `thuong` của phiếu = 222; `version` = `<VP>` + 1; không có dòng `yeu_cau_ghi` / `nhat_ky` nào của `...0003`.

### Ca 3 — tính kỳ và sửa phiếu cùng lúc
- Đọc lại `<VP>`, `<VK>` (version kỳ). A: `select public.tinh_ky_luong('dd700000-0000-0000-0000-000000000004', 'dd100000-0000-0000-0000-000000000001', '2026-10-01', <VK>);`
- B: `select public.sua_phieu_luong('dd700000-0000-0000-0000-000000000005', '<PHIEU_X>', <VP>, '{"thuong": 444}');` → B treo (khoá kỳ).
- A: `commit;` → B **PT409** (tính kỳ đã tăng version phiếu). B: `rollback;`

### Ca 4 — ma trận quyền (K7b): hai người quản trị cùng sửa
- Hai phiên làm người QH (`sub` = `dd000000-0000-0000-0000-000000000003`). Đọc `<VM>` = `select coalesce(max(so_phien_ban), 0) from public.ma_tran_phien_ban where he_sinh_thai_id = 'dd300000-0000-0000-0000-000000000001';`
- A: `select public.dat_quyen_vai_tro('dd700000-0000-0000-0000-000000000006', 'dd300000-0000-0000-0000-000000000001', <VM>, 'nhan_su', '{"nhan_vien.xem": "cong_ty"}', 'Thử ghi đồng thời K7b');`
- B: cùng hàm, request_id `...0007`, cùng `<VM>`, quyền `{"nhan_vien.xem": "phong_ban"}` → treo; A `commit;` → B **PT409**.

**Đạt** khi cả 4 ca đúng như trên, không có deadlock, không chờ quá vài giây sau khi bên kia commit.

## Cổng 2 — Phép thử PostgREST thật T0-a (đặc tả 12.5, ADR-0032 §5)

Mục tiêu: PostgREST thật trả `code: "PT409"`, HTTP 409, **đúng một lượt** (không tự thử lại như với 40001), dưới 5 giây.
Dùng dữ liệu giả của cổng 1 (tài khoản QH đặt mật khẩu thử trong Supabase Auth của CSDL thử; KHÔNG dùng tài khoản thật).
```bash
# biến: URL + khoá công khai (anon) của dự án THỬ; không chép khoá vào file / báo cáo
export SB_URL=https://<du-an-thu>.supabase.co SB_ANON=<khoa-anon-cua-du-an-thu>
TOKEN=$(curl -s "$SB_URL/auth/v1/token?grant_type=password" -H "apikey: $SB_ANON" -H 'content-type: application/json' \
  -d '{"email":"k7-qh@thu.local","password":"<mat-khau-thu>"}' | jq -r .access_token)
KY=<KY>   # id kỳ 10/2026 của công ty K7A
# đếm số lượt gọi trước (phiên quản trị; cần pg_stat_statements): select calls from pg_stat_statements where query ilike '%chot_ky_luong%';
time curl -s -o t0a.json -w 'HTTP %{http_code}\n' -X POST "$SB_URL/rest/v1/rpc/chot_ky_luong" \
  -H "apikey: $SB_ANON" -H "Authorization: Bearer $TOKEN" -H 'content-type: application/json' \
  -d "{\"p_request_id\":\"$(uuidgen)\",\"p_ky\":\"$KY\",\"p_version\":0}"
cat t0a.json
```
**Đạt** khi: in ra `HTTP 409`; `t0a.json` có `"code":"PT409"` và `"hint":"LECH_PHIEN_BAN"`, `details` rỗng / null; `time` < 5 giây;
số lượt `chot_ky_luong` trong `pg_stat_statements` tăng đúng 1 (hoặc log Postgres chỉ một câu gọi).
Qua backend (cách người dùng thật đi):
```bash
curl -s -w '\nHTTP %{http_code}\n' -X POST "$API/api/bang-luong/$KY/chot" -H "Authorization: Bearer $TOKEN" -H 'content-type: application/json' \
  -d "{\"request_id\":\"$(uuidgen)\",\"version\":0}"
# mong đợi: HTTP 409, {"loi":"Dữ liệu đã được người khác sửa — tải lại rồi lưu lại","ma":"LECH_PHIEN_BAN"}
```
**Trượt** (HTTP khác 409, lặp nhiều lượt, hoặc quá 5 giây): đổi hằng trong `public.nem_lech_phien_ban()` sang `TB409` (ADR-0032 §4.1) bằng migration mới
rồi chạy lại; backend đã ánh xạ sẵn `TB409` → 409 `LECH_PHIEN_BAN`.

## Cổng 3 — Trần thời gian của CSDL với tính kỳ lương (soát K7 K7-1)

Backend cho `tinh_ky_luong` chờ 60 giây (`helpers/cuaGhi.js`, `THOI_HAN_THEO_HAM`), nhưng Supabase thường đặt `statement_timeout` riêng cho role
`authenticated` (mặc định khoảng 8 giây). Nếu tính kỳ ở công ty đông vượt trần đó, CSDL tự cắt (SQLSTATE `57014`); giao dịch lui hết, backend
trả 503 `THU_LAI_SAU` (đã ánh xạ), nhưng người dùng không tính được kỳ.
```sql
-- 1. trần đang áp cho role authenticated (phiên quản trị, CSDL THỬ cùng cấu hình với thật)
select rolname, rolconfig from pg_roles where rolname in ('authenticated', 'authenticator', 'anon');
-- (rolconfig có dạng {statement_timeout=8s}; không có dòng statement_timeout = dùng mặc định CSDL: show statement_timeout;)
-- 2. đo tính kỳ ở công ty đông nhất (dữ liệu giả cùng cỡ; làm người có luong.tinh, trong giao dịch rồi rollback)
\timing on
begin;
select set_config('request.jwt.claims', '{"sub":"<auth người có luong.tinh>","role":"authenticated"}', true), set_config('role', 'authenticated', true);
select count(*) from public.thanh_vien where cong_ty_id = '<CONG_TY_DONG_NHAT>' and den_ngay is null;   -- số người
select public.tinh_ky_luong(gen_random_uuid(), '<CONG_TY_DONG_NHAT>', '2026-10-01',
  (select version from public.ky_luong where cong_ty_id = '<CONG_TY_DONG_NHAT>' and thang = '2026-10-01'));
rollback;
```
**Đạt** khi thời gian tính (dòng `Time:` của psql) nhỏ hơn rõ rệt cả trần `statement_timeout` của role và 60 giây của backend (đề xuất: dưới một nửa trần).
**Không đạt**: đặt `statement_timeout` trên chính hàm (`alter function ... set`) KHÔNG có tác dụng (trần tính từ đầu câu lệnh ngoài).
Cách đúng: nâng trần của role `authenticated` (đổi cấu hình CSDL / Supabase = hành động trình anh), hoặc tối ưu / chia lô `tinh_ky_luong`
(vd. tính theo nhóm người, mỗi lô một lần gọi). Không chỉ nâng hạn backend.

## Cổng 596 (K8, bảng luật) — AC 12 ghi đồng thời

Cùng cách và cùng điều kiện như Cổng 1 ở trên (hai phiên psql, CI-PG hoặc CSDL thử có dữ liệu giả; chặn deploy, không chặn gộp). Hai phiên cùng gọi
`luat_phat_hanh` (cùng `p_id`, cùng `p_version`) cho một bản nháp: khoá advisory `(HST, công ty, khoá)` + khoá dòng phải cho đúng một phiên thành công,
phiên kia nhận 409 (`PT409` / `LUAT_TRANG_THAI_SAI`), không có hai bản cùng `so_phien_ban`. Tương tự hai phiên cùng `luat_nhap` tạo nháp một khoá:
đúng một bản nháp. Ghi kết quả + SHA vào thân PR / `.team/van-hanh/`.
