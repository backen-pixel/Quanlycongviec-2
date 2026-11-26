# 06 — Quy tắc nhánh git và CI

Mục tiêu: repo sạch, nhìn danh sách nhánh là biết ai đang làm gì; giai đoạn phát triển đi nhanh, không bị CI làm chậm.

## Nhánh

- Repo có: **`main`** + nhánh làm việc của cộng tác viên (collaborator), tên **luôn bắt đầu bằng tài khoản GitHub**:
  `viec/<tai-khoan>` là nhánh chính của người đó (ví dụ `viec/pkmax-bit`).
- **Được mở thêm nhánh để chạy song song**: `viec/<tai-khoan>-<viec>` (ví dụ `viec/pkmax-bit-backend`,
  `viec/pkmax-bit-frontend`) — mỗi nhánh một PR, hai PR đi cùng lúc, không phải xếp hàng chờ nhau.
  Mọi nhánh của một người đều mang tên tài khoản người đó; không mở nhánh không mang tên mình.
- Nhánh phụ gộp xong thì xoá ngay; `viec/<tai-khoan>` giữ lâu dài.
- Không đẩy nhánh tạm / thử / backup lên GitHub. Cần cất tạm thì `git stash`, hoặc commit luôn vào nhánh của mình.
- Phiên AI / công cụ làm việc trong repo cũng theo luật này: làm trên nhánh mang tên tài khoản của người đang dùng.

## Vòng đời nhánh làm việc

Nhánh `viec/<tai-khoan>` dùng lâu dài:

```bash
git switch main && git pull                 # lần đầu: cắt từ main mới nhất
git switch -c viec/<tai-khoan>
# … commit … mở PR vào main → gộp
git fetch origin && git merge origin/main   # sau khi gộp: cập nhật nhánh từ main rồi làm tiếp
```

Không cần xoá rồi tạo lại sau mỗi lần gộp. Chỉ xoá khi người đó thôi tham gia repo.

**Gộp PR xong là dọn ngay, không để nhánh chết nằm lại.** Với nhánh phụ `viec/<tai-khoan>-<viec>`:

```bash
# trên GitHub: bấm Delete branch ngay sau khi gộp PR
git switch viec/<tai-khoan> && git fetch --prune && git merge origin/main
git branch -d viec/<tai-khoan>-<viec>       # -d: chỉ xoá được khi đã gộp — đúng ý
```

Người gộp PR chịu trách nhiệm dọn. Nhánh chính `viec/<tai-khoan>` thì không xoá, chỉ `merge origin/main` để bắt kịp.

## Dọn định kỳ

```bash
git fetch --prune
git branch -a                               # chỉ được thấy main + các nhánh viec/<tai-khoan>… của cộng tác viên
```

Nhánh nào không mang tên tài khoản ai, hoặc nhánh phụ đã gộp vào `main`, thì xoá; chưa gộp thì hỏi chủ nhánh trước.

## CI (GitHub Actions) — tạm TẮT trong giai đoạn phát triển

- Đang ở **giai đoạn dev: không bật CI của GitHub** (không thêm workflow trong `.github/workflows/`,
  không đặt kiểm tra bắt buộc trước khi gộp PR) — chạy CI ở mỗi lần đẩy làm chậm tiến độ.
- Thay vào đó, trước khi gộp tự chạy ở máy và ghi kết quả vào mô tả PR:
  - test SQL: dựng DB cục bộ từ `database/0*.sql` rồi chạy `database/tests/*.test.sql`;
  - backend: `cd backend && npm test`;
  - frontend: `cd frontend && npx vite build`.
- Migration DB: soát rủi ro trước, chỉ áp lên DB thật khi chủ dự án duyệt, áp **trước** khi gộp code gọi tới nó.
- **Bật lại CI khi dự án gần xong** (trước khi đưa vào dùng chính thức): thêm workflow chạy ba bước trên cho mỗi PR vào `main`.

## Dữ liệu test

Dự án đang phát triển: dữ liệu test (seed, hệ sinh thái thử, bản ghi nháp) thêm / xoá thoải mái,
không cần soát kỹ. Chỉ giữ nguyên tắc: không commit `.env`, `*.local.*`, `backup/`, và không đụng dữ liệu thật.
