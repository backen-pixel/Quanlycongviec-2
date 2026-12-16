# 06 — Quy tắc nhánh git và CI

Mục tiêu: repo sạch, nhìn danh sách nhánh là biết ai đang làm gì; giai đoạn phát triển đi nhanh, không bị CI làm chậm.

## Nhánh

- Repo có: **`main`** + nhánh làm việc của cộng tác viên (collaborator), tên **luôn bắt đầu bằng tài khoản GitHub**:
  `viec/<tai-khoan>` là nhánh chính của người đó (ví dụ `viec/pkmax-bit`).
- **Mỗi tài khoản tham gia đúng một nhánh trên GitHub: `viec/<tai-khoan>`.** Không mở nhánh phụ
  `viec/<tai-khoan>-<viec>`, kể cả nhánh tạm cho tài liệu, bản nối hay bản sửa gấp; không có ngoại lệ
  [pkmax-bit 04/12, người phụ trách giai đoạn phát triển; thay luật "được mở thêm nhánh để chạy song song" và các ngoại lệ 26/11].
  Việc song song chạy ở worktree / nhánh **trong máy**, gộp vào `viec/<tai-khoan>` rồi mới đẩy.
  Các PR của một tài khoản đi lần lượt từ nhánh đó.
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

Nhánh trong máy (worktree của phiên AI, nhánh thử) gộp vào `viec/<tai-khoan>` xong thì xoá bằng `git branch -d`.
Nhánh `viec/<tai-khoan>` thì không xoá, chỉ `merge origin/main` để bắt kịp.

## Dọn định kỳ

```bash
git fetch --prune
git branch -r                               # chỉ được thấy main + đúng một viec/<tai-khoan> cho mỗi người
```

Nhánh remote thứ hai của một tài khoản: đã gộp hết vào `main` thì xoá; chưa gộp thì dồn vào `viec/<tai-khoan>` của người đó
(không làm phình PR đang mở: chờ PR đó gộp rồi mới dồn), hỏi chủ nhánh trước khi xoá.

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
