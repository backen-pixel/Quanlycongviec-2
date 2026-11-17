# 06 — Quy tắc nhánh git

Mục tiêu: repo sạch, nhìn danh sách nhánh là biết ai đang làm gì.

## Luật

- Chỉ **một nhánh chung: `main`**. Mỗi tài khoản giữ **đúng một nhánh làm việc**, tên đặt theo tài khoản
  GitHub: `viec/<tai-khoan>`. Không mở nhánh thứ hai để làm song song việc khác.
- Không đẩy nhánh tạm / thử / backup lên remote. Cần cất tạm thì `git stash`, hoặc commit luôn vào nhánh của mình.

## Vòng đời một nhánh

```bash
git switch main && git pull            # luôn cắt từ main mới nhất
git switch -c viec/<tai-khoan>         # làm việc
# … commit … rồi mở PR vào main, gộp xong:
git switch main && git pull
git branch -d viec/<tai-khoan>         # xoá ở máy
git push origin --delete viec/<tai-khoan>   # xoá trên GitHub
```

Lần sau tạo lại **cùng tên đó**, không đặt tên mới theo từng việc.

## Dọn định kỳ

```bash
git fetch --prune
git branch --merged main               # nhánh nào đã gộp thì xoá
```

## Dữ liệu test

Dự án đang phát triển: dữ liệu test (seed, hệ sinh thái thử, bản ghi nháp) thêm / xoá thoải mái,
không cần soát kỹ. Chỉ giữ nguyên tắc: không commit `.env`, `*.local.*`, `backup/`, và không đụng dữ liệu thật.
