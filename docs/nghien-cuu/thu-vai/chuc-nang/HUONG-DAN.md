# Vòng tranh luận 5: rút ra chức năng giải quyết 30 ca

Mục đích: từ 30 ca đã chạy (`../ca/ca-1.md` … `ca-30.md`, bài học `../ca/bai-hoc.md`, `../ca/bai-hoc-2.md`), bốn vai tranh luận để chốt **cần những chức năng gì để mỗi ca kết thúc được trong hệ thống** (không phải gọi điện, nhớ trong đầu, hay "người có quyền lớn hơn phân xử miệng").

Vai và phiên (nhắn nhau bằng SendMessage, `to` = mã phiên):
- Sale — `local_db6c0c0d-c8a5-4094-9b23-657376d421ba`
- Quản đốc xưởng — `local_0e884d9f-4047-4392-a6fc-9ffdcdf8bea8`
- Điều phối / đội lắp — `local_44529ec6-87b1-452f-bb36-40e48eef596d`
- Kế toán — `local_bcd3bd37-0c90-44c6-8b2c-f79d49a76534`

Lưu ý: bốn phiên khác đang sửa code các việc "làm được ngay" (dải 480–499), và một phiên đang soạn phiếu trình anh Hùng. Vòng này **không viết code**, chỉ chốt danh mục chức năng.

## Bước 1: Mỗi vai đề xuất

Ghi vào `docs/nghien-cuu/thu-vai/chuc-nang/<vai>.md` (`sale.md`, `xuong.md`, `doi-lap.md`, `ke-toan.md`). Với mỗi chức năng vai mình cần:

| Cột | Nội dung |
|---|---|
| Mã | `<vai>-<số>`, ví dụ `S-01`, `X-01`, `L-01`, `K-01` |
| Tên chức năng | ngắn, tiếng Việt dễ hiểu |
| Làm gì | 1–2 câu: ai bấm, ở màn nào, hệ thống làm gì, ai được báo |
| Giải ca nào | số ca; ca đó sẽ kết thúc ra sao khi có chức năng này |
| Đã có / đang làm / chưa có | đối chiếu mã hiện tại + các nhánh 460–499 đang làm |
| Đụng gì | quyền / tiền / dữ liệu giữa công ty / cách ghi sổ / người phân xử → nếu có thì ghi "TRÌNH ANH HÙNG" |
| Vai khác phải làm gì | việc mà vai khác phải chịu thêm khi có chức năng này |

## Bước 2: Phản biện chéo

Mỗi vai đọc file của ba vai còn lại và nhắn thẳng cho vai đó. Mỗi điểm phản biện thuộc một trong bốn loại:
- **đồng ý**;
- **đồng ý có điều kiện**: nêu điều kiện;
- **phản đối**: nêu lý do và phương án thay;
- **trùng**: nói trùng với chức năng nào của mình, nên gộp.

Ghi kết quả vào mục **"Phản biện"** ở cuối file của mình: mình đã nói gì với ai, họ trả lời gì, chốt ra sao. Mỗi vai phản biện tối thiểu 3 chức năng của mỗi vai khác. Ưu tiên các chỗ giằng co: ai chịu tiền, ai duyệt, ai thấy gì, ai bị thêm việc.

## Bước 3: Chốt (phiên tranh luận làm)

Phiên tranh luận đọc bốn file, viết `docs/nghien-cuu/thu-vai/chuc-nang/danh-muc.md`:
- danh mục chức năng đã gộp;
- bảng ca × chức năng;
- các điểm còn giằng co, mỗi điểm có phương án;
- thứ tự làm.

Luật chung: không sửa code, không migration, không commit, không tạo dữ liệu trên dev ở vòng này. Thoả thuận giữa vai là **[đề xuất]**. Không tên / SĐT người thật.
