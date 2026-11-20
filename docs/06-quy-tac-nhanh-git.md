# 06 — Quy tắc nhánh git và CI

Mục tiêu: repo sạch, nhìn danh sách nhánh là biết ai đang làm gì; giai đoạn phát triển đi nhanh, không bị CI làm chậm.

## Nhánh

- Repo chỉ có: **`main`** + **mỗi người được mời làm cộng tác viên (collaborator) của repo đúng một nhánh**,
  tên theo tài khoản GitHub: `viec/<tai-khoan>` (ví dụ `viec/pkmax-bit`).
- **Không rẽ nhánh**: không mở nhánh theo tính năng / theo việc, không mở nhánh thứ hai để làm song song.
  Mọi việc của một người đi trên nhánh của chính người đó.
- Không đẩy nhánh tạm / thử / backup lên GitHub. Cần cất tạm thì `git stash`, hoặc commit luôn vào nhánh của mình.
- Phiên AI / công cụ làm việc trong repo cũng theo luật này: làm trên nhánh của người đang dùng, không tự tạo nhánh mới.

## Vòng đời nhánh làm việc

Nhánh `viec/<tai-khoan>` dùng lâu dài:

```bash
git switch main && git pull                 # lần đầu: cắt từ main mới nhất
git switch -c viec/<tai-khoan>
# … commit … mở PR vào main → gộp
git fetch origin && git merge origin/main   # sau khi gộp: cập nhật nhánh từ main rồi làm tiếp
```

Không cần xoá rồi tạo lại sau mỗi lần gộp. Chỉ xoá khi người đó thôi tham gia repo.

## Dọn định kỳ

```bash
git fetch --prune
git branch -a                               # chỉ được thấy main + viec/<tai-khoan> của cộng tác viên
```

Nhánh nào khác (nhánh tạm, nhánh theo việc cũ) đã gộp vào `main` thì xoá; chưa gộp thì hỏi chủ nhánh trước.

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
