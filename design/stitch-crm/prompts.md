# Prompt Stitch — CRM đầy đủ (25/11/2026)

Khối `nen` dán trước mọi màn (rút từ docs/13 phần A). Mỗi khối `## <tên>` là phần B của một màn;
tên kết thúc bằng `-375` sinh ở chế độ MOBILE. Sinh bằng `python -I scripts/stitch_crm.py gen <tên…>`.

## nen
```
Web app quản trị nội bộ (ERP) cho công ty nội thất Việt Nam. Toàn bộ chữ tiếng Việt có dấu, không chen tiếng Anh.
PHONG CÁCH: bảng điều khiển SaaS gọn, nhiều dữ liệu, sạch, điềm đạm (Linear, Notion). Không ảnh minh hoạ, không emoji, không icon 3D, không hình nền trang trí.
MÀU (chỉ các mã này): nền trang #f5f7fb, thẻ trắng #ffffff. Chữ chính và nút chính navy #0f172a. Chữ phụ #64748b. Viền #e2e8f0, vạch chia #f1f5f9. Nhấn xanh #2563eb (liên kết, mục đang chọn, số nổi bật, cột biểu đồ). Chàm #6366f1 chỉ trong gradient đi cặp #2563eb (tối đa 1 nút gradient mỗi màn). Màu trạng thái luôn kèm chữ: xanh lá #10b981 (xong), hổ phách #f59e0b (chờ/sắp hạn), đỏ #ef4444 (lỗi/quá hạn), xám #64748b (ngừng).
CHỮ Inter: thân 14px, tiêu đề trang 30px semibold, tiêu đề thẻ 18px semibold, phụ 13px, ghi chú 12px, nhãn trường và đầu cột bảng 11px IN HOA giãn chữ. Số, tiền, ngày dùng tabular-nums, căn phải trong bảng.
HÌNH: thẻ bo 16px, hộp thoại 20px, khối nhỏ trong thẻ 12px, nút và ô nhập bo 10px cao 40px, huy hiệu/avatar tròn. Bóng rất nhẹ ngả navy. Lề trang 32px, giữa các khối 24px.
THANH BÊN trái 260px nền navy #0f172a: trên cùng ô chọn công ty "Bếp Vạn Phú Thành"; mục Trang chủ, Nhân sự, CRM (đang mở) có mục con thụt vào: Kanban, Khách hàng, Hàng hoá, Chứng từ, Theo dõi hạn, Báo cáo ngày, KPI, Báo cáo, Cài đặt (mục con đang chọn nền #2563eb bo 10px); rồi Sản xuất, Marketing, Quy trình. Dưới cùng "Hoàng Tiến · Trưởng nhóm KD" + Đăng xuất.
NÚT: tối đa 1 nút chính navy mỗi vùng; còn lại nút viền trắng. Nút nguy hiểm nền đỏ nhạt chữ đỏ. Chữ nút là động từ + đối tượng.
BỘ LỌC: chỉ một nút "Bộ lọc" kèm số đang áp dụng, chip bấm-để-bỏ cạnh nút. KHÔNG trải hàng dropdown lọc trên trang. Ô tìm kiếm để riêng, luôn hiện.
Ngày dd/mm/yyyy, giờ HH:mm, tháng mm/yyyy, tiền 12.500.000 ₫.
CẤM: không tự thêm trường, nút, menu, thẻ KPI, biểu đồ, "quick actions", chữ Lorem, số bịa đẹp kiểu "99,9%", ảnh người thật, AI gợi ý. Chỉ vẽ đúng những gì mô tả liệt kê. Hãy tạo màn hình ngay, không hỏi lại.
```

## 01-kanban
```
MÀN "CRM — Kanban ba pipeline". Desktop 1440px. Mục con "Kanban" đang chọn.
Thanh đầu: chấm xanh + chữ "CRM", nhóm tab kiểu xem: Tổng quan | Kanban (đang chọn, nền #2563eb) | Danh sách | Hoạt động; ô tìm "Tìm tên, SĐT, #số, người phụ trách"; nút navy "+ Tạo thẻ".
Hàng hai: tab pipeline dạng phân đoạn: "Lead 42" (đang chọn) | "Deal 17" | "Khách hàng 63"; nút "Bộ lọc 2" với chip "Nguồn: Facebook ×", "Khu vực: Hà Nội ×", liên kết "Xoá tất cả", chữ đỏ "4 quá hạn"; bên phải "Tổng đang lọc: 486.000.000 ₫".
Kanban 4 cột: "Mới 8", "Đang tư vấn 5", "Hẹn khảo sát 4", "Đủ điều kiện 3". Đầu mỗi cột: chấm màu, tên, số đếm tròn, tổng tiền nhỏ, nút ba chấm. Cột "Đủ điều kiện" có huy hiệu xanh dương "→ Deal" cạnh tên và ghi chú 12px "Thả thẻ vào đây để chuyển sang Deal". Cột Mới có ô nét đứt "+ Tạo nhanh".
Mỗi thẻ (trắng bo 12px): biểu tượng kênh tròn (Facebook hoặc Zalo) có chấm đỏ số tin chưa đọc; tên "Chị Lan — Bếp chữ L"; SĐT "0901 234 567"; dòng nhỏ IN HOA tên Trang/OA nguồn "BẾP VẠN PHÚ THÀNH"; biểu tượng ghim ở góc phải trên với thẻ được ghim; nhãn "MỚI" nền xanh nhạt chữ xanh trên thẻ vừa vào; hàng chip nhãn nhỏ ("Khách VIP", "Cần gọi lại"); số tiền đậm "48.000.000 ₫" hoặc chữ nghiêng "Chưa báo giá"; vạch chia; chân thẻ: hạn (nền hổ phách nhạt "Hôm nay", nền đỏ nhạt "21/11/2026" khi quá hạn, xám khi còn xa), biểu tượng bình luận + số, biểu tượng vị trí + "Hà Nội", avatar chữ cái người phụ trách. 2–3 thẻ mỗi cột, tên khách Việt khác nhau, sản phẩm nội thất.
KHÔNG có: biểu đồ, thẻ số liệu, avatar đồng nghiệp ở đầu trang, nút Xuất Excel.
```

## 02-chi-tiet-the
```
MÀN "Chi tiết thẻ CRM" (trang đầy đủ). Desktop 1440px. Mục con "Kanban" đang chọn.
Đầu trang: đường dẫn "CRM › Lead › #L0142", H1 "Anh Dũng — Tủ áo phòng ngủ", dưới H1 các chip: "Lead" xanh, nhãn "Khách VIP", nhãn "MỚI", biểu tượng ghim "Đã ghim"; bên phải 3 nút: "Ghim" (viền), "Chuyển sang Deal" (gradient xanh→chàm), "⋯" (viền).
Thanh giai đoạn ngang kiểu chevron: Mới ✓ | Đang tư vấn ✓ | Hẹn khảo sát (đang ở, xanh đậm) | Đủ điều kiện (ghi chú nhỏ "→ Deal"); bên phải "Hạn giai đoạn: 27/11/2026 · còn 2 ngày".
Bố cục 2 cột: cột chính và cột phải 380px.
Cột chính, các thẻ trắng xếp dọc, tiêu đề 18px kèm biểu tượng:
1) "Thông tin": lưới 2 cột nhãn IN HOA + giá trị: Giá trị dự kiến 28.000.000 ₫, Nguồn Facebook · Trang Nội thất VPT Hà Nội, Khu vực Hà Nội, Loại lead Khách lẻ, Người giới thiệu —, Ngày tạo 20/11/2026. Dưới vạch chia nhãn "TRƯỜNG TỰ THÊM": Diện tích phòng 18 m², Màu gỗ Óc chó, Ngân sách Dưới 30 triệu; liên kết "+ Thêm trường".
2) "Hội thoại": 3 tin gần nhất dạng bong bóng (khách trái, nhân viên phải) có giờ; ô nhập trả lời + nút "Gửi".
3) "Việc 2/4": danh sách việc có ô tích, avatar chữ người làm, hạn; một việc mở checklist con 3 mục có ô tích và tiến độ "2/3"; nút "+ Thêm việc".
4) "Tệp": lưới 3 ô tệp (bản vẽ PDF, ảnh khảo sát JPG, báo giá XLSX) tên + dung lượng + ngày; vùng nét đứt "Kéo tệp vào đây hoặc chọn tệp".
5) "Dòng hàng": bảng Hàng hoá | SL | Đơn giá | CK | Thành tiền (căn phải), 3 dòng (Tủ áo cánh lùa MDF chống ẩm, Bản lề giảm chấn Blum, Công lắp đặt); dòng "Tổng 28.000.000 ₫"; nút "+ Thêm dòng hàng" và nút viền "Tạo báo giá".
Cột phải: a) "Khách": avatar chữ, "Nguyễn Văn Dũng", SĐT, địa chỉ ngắn, liên kết "Xem hồ sơ khách", ghi chú "3 thẻ khác". b) "Người tham gia": người phụ trách (avatar + tên + nhãn "Phụ trách"), 2 người theo dõi, nút "+ Thêm người". c) "Dòng thời gian": ô nhập bình luận trên cùng; danh sách dọc có chấm và đường nối: chuyển giai đoạn, bình luận, gọi điện, tạo việc — mỗi dòng có "14:30 24/11/2026" và tên người.
KHÔNG có: biểu đồ, thẻ số liệu tổng.
```

## 03-danh-sach
```
MÀN "CRM — Danh sách thẻ, đang chọn nhiều để phân công". Desktop 1440px. Mục con "Kanban" đang chọn.
Thanh đầu: chữ "CRM", tab kiểu xem Tổng quan | Kanban | Danh sách (chọn) | Hoạt động; ô tìm "Tìm tên, SĐT, #số"; nút navy "+ Tạo thẻ".
Hàng hai: tab pipeline "Lead 42" (chọn) | "Deal 17" | "Khách hàng 63"; nút "Bộ lọc 3" với chip "Giai đoạn: Mới ×", "Nguồn: Zalo ×", "Chưa phân công ×".
Hộp lọc đang mở: hộp nổi nhỏ 340px bo 20px bóng nổi, nằm lệch phải phía trên bảng, KHÔNG có nền mờ, bảng phía sau vẫn thấy rõ. Thanh tiêu đề: biểu tượng kéo 6 chấm + "Bộ lọc" + nút ✕. Bên trong các ô chọn có nhãn IN HOA: Giai đoạn, Nguồn, Trang/OA, Người phụ trách, Khu vực, Nhãn, Hạn (Quá hạn / Hôm nay / Tuần này), Đã ghim. Chân: liên kết "Xoá bộ lọc" và nút navy "Xong".
Thanh hành động hàng loạt dính trên đầu bảng (nền navy, chữ trắng, bo 12px): "Đã chọn 4 thẻ" · nút "Phân công cho…" · nút "Đổi giai đoạn" · nút "Gắn nhãn" · nút "Bỏ chọn".
Bảng trong thẻ trắng: ô chọn | Tên thẻ (tên + dòng nhỏ #số · SĐT) | Giai đoạn (chip) | Nguồn (biểu tượng kênh + tên Trang) | Khu vực | Nhãn | Phụ trách (avatar chữ + tên, hoặc chữ hổ phách "Chưa phân công") | Hạn (chip) | Giá trị (căn phải). 10 dòng, 4 dòng đầu đã tích (nền xanh rất nhạt). Dòng ghim có biểu tượng ghim cạnh tên; dòng mới có nhãn "MỚI".
Chân bảng: "1–10 trong 42" và phân trang.
KHÔNG có: biểu đồ, thẻ số liệu, nút Xuất Excel.
```

## 05-bao-cao
```
MÀN "CRM — Báo cáo". Desktop 1440px. Mục con "Báo cáo" đang chọn.
Đầu trang: đường dẫn "CRM › Báo cáo", H1 "Báo cáo CRM", mô tả "Số liệu theo nhân viên, khu vực và nguồn trong kỳ đã chọn.", bên phải ô chọn kỳ "Tháng 11/2026" và nút viền "Xuất CSV".
Hàng tab phân đoạn: Nhân viên (chọn) | Khu vực | Nguồn | Rủi ro. Cạnh đó nút "Bộ lọc 1" chip "Pipeline: Lead ×".
Thẻ trắng "Theo nhân viên": biểu đồ thanh ngang một màu #2563eb (doanh số chốt theo nhân viên, 6 người, số tiền ở cuối thanh).
Bảng bên dưới: Nhân viên (avatar chữ + tên) | Lead nhận | Đã liên hệ | Deal | Chốt | Tỉ lệ chốt | Doanh số | Quá hạn (đỏ khi >0) | Thời gian phản hồi TB. 6 dòng, dòng cuối "Tổng" đậm. Mỗi tên là liên kết mở danh sách thẻ của người đó.
Chú thích nhỏ dưới bảng: "Số liệu tính đến 14:30 25/11/2026".
KHÔNG có: biểu đồ tròn, biểu đồ hai trục, thẻ KPI phía trên, bản đồ.
```

## 06-cai-dat
```
MÀN "CRM — Cài đặt, tab Pipeline & cờ". Desktop 1440px. Mục con "Cài đặt" đang chọn.
Đầu trang: đường dẫn "CRM › Cài đặt", H1 "Cài đặt CRM", mô tả "Giai đoạn, nguồn, hạn và trường dùng chung cho cả ba pipeline."
Hàng tab gạch chân: Pipeline & cờ (chọn) | Nguồn lead | Hạn | Trường | Nhãn | Số chặn | Mẫu việc.
Nội dung 3 thẻ trắng cạnh nhau, mỗi thẻ một pipeline: "Lead", "Deal", "Khách hàng". Tiêu đề thẻ + số giai đoạn + nút viền nhỏ "+ Thêm giai đoạn".
Trong thẻ: danh sách giai đoạn có tay nắm kéo (6 chấm), chấm màu, tên giai đoạn, nút sửa (bút chì). Lead: Mới, Đang tư vấn, Hẹn khảo sát, Đủ điều kiện (huy hiệu xanh "→ Deal"), Không tiềm năng (nhãn xám "Đóng"). Deal: Khảo sát, Thiết kế, Báo giá, Thương lượng, Chốt (huy hiệu xanh "→ Khách hàng"), Thua (nhãn xám "Đóng"). Khách hàng: Ký hợp đồng, Sản xuất, Lắp đặt, Bàn giao, Chăm sóc sau bán.
Một giai đoạn "Đủ điều kiện" đang mở hộp sửa ngay dưới nó (khối nền #f8fafc bo 12px): ô "Tên giai đoạn", ô chọn màu (6 chấm màu), công tắc "Cờ chuyển đổi" đang bật, ô chọn "Chuyển sang pipeline: Deal", ô chọn "Vào giai đoạn: Khảo sát", ô "Người phụ trách mặc định", nút "Huỷ" và nút navy "Lưu giai đoạn".
Chú thích dưới cùng 13px: "Thẻ thả vào giai đoạn có cờ sẽ tự chuyển sang pipeline đích, giữ nguyên lịch sử."
KHÔNG có: biểu đồ, số liệu, nút Xoá pipeline.
```

## 06b-cai-dat-tab-khac
```
MÀN "CRM — Cài đặt, các tab Trường / Nhãn / Số chặn / Mẫu việc" vẽ thành một trang ghép 2x2 để làm bản tham khảo. Desktop 1440px. Mục con "Cài đặt" đang chọn.
Đầu trang: đường dẫn "CRM › Cài đặt", H1 "Cài đặt CRM", hàng tab gạch chân: Pipeline & cờ | Nguồn lead | Hạn | Trường | Nhãn | Số chặn | Mẫu việc (tab "Trường" đang chọn).
Lưới 2x2 thẻ trắng, mỗi thẻ có tiêu đề là tên tab:
1) "Trường tự thêm": bảng Tên trường | Kiểu (Chữ / Số / Ngày / Chọn một / Chọn nhiều) | Bắt buộc (công tắc) | Hiện trên thẻ Kanban (công tắc) | tay nắm kéo. 5 dòng: Diện tích phòng (Số, m²), Màu gỗ (Chọn một), Ngân sách (Chọn một), Ngày dự kiến lắp (Ngày), Người giới thiệu (Chữ). Nút "+ Thêm trường".
2) "Nhãn": danh sách chip nhãn với chấm màu và số thẻ đang dùng: Khách VIP 12, Cần gọi lại 8, Khách sỉ 3, Đã đặt cọc 5; mỗi nhãn có nút sửa; ô nhập "Tên nhãn mới" + chọn màu + nút "Thêm nhãn".
3) "Số chặn": ô nhập "Số điện thoại" + ô "Lý do" + nút "Chặn số"; bảng Số điện thoại | Lý do | Người chặn | Ngày chặn | nút "Bỏ chặn" (đỏ nhạt). 3 dòng. Ghi chú: "Lead từ số bị chặn sẽ không tự tạo thẻ."
4) "Mẫu việc theo giai đoạn": ô chọn "Giai đoạn: Hẹn khảo sát"; danh sách mẫu việc: "Gọi xác nhận lịch khảo sát · hạn +1 ngày · Phụ trách", "Chuẩn bị bản đo · hạn +2 ngày · Kỹ thuật", mỗi mẫu có checklist con 2–3 mục; nút "+ Thêm mẫu việc". Ghi chú: "Thẻ vào giai đoạn này sẽ tự sinh các việc trên."
KHÔNG có: biểu đồ, số liệu tổng.
```

## 07-khach-hang
```
MÀN "CRM — Khách hàng (danh sách)". Desktop 1440px. Mục con "Khách hàng" đang chọn.
Đầu trang: đường dẫn "CRM › Khách hàng", H1 "Khách hàng", mô tả "Mỗi khách gom mọi thẻ Lead, Deal, Khách hàng đã có.", bên phải nút viền "Gộp trùng SĐT" và nút navy "+ Thêm khách".
Hàng: ô tìm "Tìm tên, SĐT, địa chỉ" + nút "Bộ lọc 1" chip "Khu vực: Hà Nội ×".
Dải thông báo vàng nhạt có biểu tượng: "Có 3 cặp khách trùng số điện thoại." liên kết "Xem và gộp".
Bảng trong thẻ trắng: Khách (avatar chữ + tên + dòng nhỏ mã KH) | Số điện thoại | Khu vực | Số thẻ (chip "2 Lead · 1 Deal · 1 Khách") | Tổng đã mua (căn phải) | Công nợ (căn phải, đỏ khi >0) | Lần liên hệ cuối | Phụ trách. 10 dòng tên Việt.
Chân bảng: "1–10 trong 218" và phân trang.
KHÔNG có: biểu đồ, thẻ số liệu, cột thao tác ba chấm.
```

## 07b-chi-tiet-khach
```
MÀN "CRM — Chi tiết khách hàng". Desktop 1440px. Mục con "Khách hàng" đang chọn.
Đầu trang: đường dẫn "CRM › Khách hàng › KH0218", H1 "Nguyễn Văn Dũng", dưới là chip "Khách hàng" xanh lá, nhãn "Khách VIP"; bên phải nút viền "Sửa thông tin" và nút navy "+ Tạo thẻ cho khách".
Hàng 4 ô số: "Tổng đã mua 156.000.000 ₫", "Đã thu 120.000.000 ₫", "Công nợ 36.000.000 ₫" (đỏ), "Số thẻ 4".
2 cột: trái (chính) — thẻ "Các thẻ của khách": bảng Thẻ | Pipeline (chip Lead/Deal/Khách hàng) | Giai đoạn | Giá trị | Phụ trách | Ngày tạo, 4 dòng; thẻ "Chứng từ": danh sách báo giá / đơn hàng / hoá đơn với số, ngày, tổng tiền, trạng thái (chip "Đã gửi", "Đã xác nhận", "Thu một phần"); thẻ "Dòng thời gian" gộp hoạt động mọi thẻ.
Phải 360px: thẻ "Thông tin liên hệ" (nhãn IN HOA + giá trị: Số điện thoại, Số phụ, Email, Địa chỉ, Khu vực, Nguồn đầu tiên, Ngày trở thành khách); thẻ "Hội thoại" (Facebook, Zalo với số tin, liên kết "Mở hộp thư").
KHÔNG có: biểu đồ, ảnh người thật.
```

## 08-hang-hoa
```
MÀN "CRM — Hàng hoá". Desktop 1440px. Mục con "Hàng hoá" đang chọn.
Đầu trang: đường dẫn "CRM › Hàng hoá", H1 "Hàng hoá", mô tả "Danh mục dùng cho dòng hàng, báo giá và đơn hàng.", bên phải nút viền "Nhập Excel", nút viền "Xuất Excel", nút navy "+ Thêm hàng hoá".
Bố cục 2 cột: trái 240px thẻ "Nhóm hàng" danh sách cây: Tất cả (312), Tủ bếp (84), Tủ áo (56), Phụ kiện (120) có con Bản lề, Ray trượt, Tay nắm; Công dịch vụ (12); nút "+ Thêm nhóm".
Phải: ô tìm "Tìm mã, tên hàng" + nút "Bộ lọc 1" chip "Đang bán ×". Bảng: Mã | Tên hàng (tên + dòng nhỏ quy cách) | Nhóm | Đơn vị | Giá bán (căn phải) | Giá vốn (căn phải) | Thuế | Trạng thái (chip "Đang bán" xanh lá / "Ngừng bán" xám). 10 dòng: Tủ bếp Acrylic bóng gương, Bản lề giảm chấn Blum, Ray hộp Hafele, Tủ áo cánh lùa MDF chống ẩm, Công lắp đặt…
Chân: "1–10 trong 312" và phân trang.
KHÔNG có: ảnh sản phẩm, biểu đồ, thẻ số liệu.
```

## 09-theo-doi-han
```
MÀN "CRM — Theo dõi hạn". Desktop 1440px. Mục con "Theo dõi hạn" đang chọn.
Đầu trang: đường dẫn "CRM › Theo dõi hạn", H1 "Theo dõi hạn", mô tả "Thẻ sắp quá hạn giai đoạn và khách cần chăm sóc sau bán."
Hàng tab phân đoạn: Hạn giai đoạn (chọn, số 23) | Chăm sóc sau bán (số 11). Cạnh đó nút "Bộ lọc 1" chip "Phụ trách: Tôi ×".
Hàng 4 ô số: "Quá hạn 4" (đỏ), "Hôm nay 6" (hổ phách), "Trong 3 ngày 9", "Đã ghim 4".
Ba nhóm xếp dọc, mỗi nhóm là thẻ trắng có tiêu đề kèm số: "Quá hạn" (viền trái đỏ), "Hôm nay" (viền trái hổ phách), "Sắp tới". Mỗi dòng: biểu tượng ghim nếu ghim, tên thẻ + SĐT, chip pipeline + giai đoạn, "Vào giai đoạn 18/11/2026", hạn (chip đỏ "Quá 2 ngày" / hổ phách "Còn 5 giờ"), avatar phụ trách, nút viền nhỏ "Mở thẻ".
KHÔNG có: biểu đồ.
```

## 09b-cham-soc
```
MÀN "CRM — Chăm sóc sau bán". Desktop 1440px. Mục con "Theo dõi hạn" đang chọn.
Đầu trang: đường dẫn "CRM › Theo dõi hạn", H1 "Theo dõi hạn", hàng tab phân đoạn: Hạn giai đoạn (23) | Chăm sóc sau bán (chọn, 11). Nút "Bộ lọc" không chip.
Bảng trong thẻ trắng: Khách (tên + SĐT) | Đã bàn giao (ngày) | Mốc chăm sóc (chip "7 ngày", "30 ngày", "6 tháng", "Bảo hành 12 tháng") | Hạn gọi | Lần gọi cuối + kết quả ngắn | Phụ trách | nút navy nhỏ "Ghi lần gọi". 8 dòng; dòng quá hạn chữ hạn đỏ.
Hộp thoại nhỏ đang mở giữa trang (bo 20px, nền mờ nhẹ phía sau): tiêu đề "Ghi lần chăm sóc — Chị Hương", các ô: Kết quả (chọn: Hài lòng / Cần bảo hành / Không nghe máy), Ghi chú (ô nhiều dòng), Hẹn lần sau (ô ngày dd/mm/yyyy); chân: "Huỷ" và nút navy "Lưu lần gọi".
KHÔNG có: biểu đồ, thẻ số liệu.
```

## 10-bao-gia
```
MÀN "CRM — Chứng từ, danh sách báo giá". Desktop 1440px. Mục con "Chứng từ" đang chọn.
Đầu trang: đường dẫn "CRM › Chứng từ", H1 "Chứng từ bán hàng", bên phải nút navy "+ Tạo báo giá".
Hàng tab gạch chân: Báo giá (chọn, 24) | Đơn hàng (12) | Hoá đơn (9) | Công nợ.
Hàng: ô tìm "Tìm số chứng từ, khách" + nút "Bộ lọc 1" chip "Trạng thái: Đã gửi ×".
Bảng: Số (BG-2026-0142) | Khách | Thẻ CRM (liên kết) | Ngày lập | Hiệu lực đến | Tổng tiền (căn phải) | Trạng thái (chip: Nháp xám, Đã gửi xanh dương, Khách đồng ý xanh lá, Hết hạn đỏ) | Người lập. 10 dòng.
Chân: phân trang.
KHÔNG có: biểu đồ, thẻ số liệu.
```

## 10b-soan-bao-gia
```
MÀN "CRM — Soạn báo giá theo dòng hàng". Desktop 1440px. Mục con "Chứng từ" đang chọn.
Đầu trang: đường dẫn "CRM › Chứng từ › BG-2026-0142", H1 "Báo giá BG-2026-0142", chip "Nháp"; bên phải nút viền "Xem bản in PDF", nút viền "Lưu nháp", nút navy "Gửi báo giá".
2 cột. Trái (chính): thẻ "Khách và thẻ" (Khách: Nguyễn Văn Dũng · 0912 884 990, Thẻ CRM: Anh Dũng — Tủ áo phòng ngủ, Ngày lập 25/11/2026, Hiệu lực đến 10/12/2026). Thẻ "Dòng hàng": bảng sửa trực tiếp: # | Hàng hoá (ô chọn có tìm) | Quy cách | ĐVT | SL | Đơn giá | CK % | Thành tiền (căn phải) | nút xoá dòng (biểu tượng thùng rác). 5 dòng; dòng cuối là ô trống "+ Thêm dòng hàng" với gợi ý "Gõ mã hoặc tên hàng". Thẻ "Điều khoản": ô nhiều dòng ghi chú thanh toán và bảo hành.
Phải 360px: thẻ "Tổng cộng": Tạm tính, Chiết khấu, Thuế VAT 8%, đường kẻ, "Tổng thanh toán 30.240.000 ₫" số lớn; dưới là "Đợt thanh toán": 3 dòng Đặt cọc 30% · Giao hàng 60% · Nghiệm thu 10% với số tiền; nút viền "Sửa đợt".
Thẻ phải thứ hai: "Chuyển tiếp": nút viền "Tạo đơn hàng từ báo giá" (mờ, chú thích "Cần khách đồng ý trước").
KHÔNG có: biểu đồ, ảnh sản phẩm.
```

## 10c-don-hang
```
MÀN "CRM — Chứng từ, chi tiết đơn hàng". Desktop 1440px. Mục con "Chứng từ" đang chọn.
Đầu trang: đường dẫn "CRM › Chứng từ › DH-2026-0057", H1 "Đơn hàng DH-2026-0057", chip "Đã xác nhận" xanh lá; bên phải nút viền "In đơn", nút navy "Tạo hoá đơn".
Thanh trạng thái chevron: Mới ✓ | Đã xác nhận (hiện tại) | Đang sản xuất | Đã giao | Hoàn tất.
2 cột. Trái: thẻ "Thông tin" (Khách, Thẻ CRM, Từ báo giá BG-2026-0142 (liên kết), Ngày đặt, Ngày giao dự kiến, Địa chỉ giao); thẻ "Dòng hàng" bảng chỉ đọc: Hàng hoá | SL | Đơn giá | CK | Thành tiền, 5 dòng, dòng tổng.
Phải 360px: thẻ "Thanh toán": Tổng 30.240.000 ₫, Đã thu 9.072.000 ₫ (xanh lá), Còn lại 21.168.000 ₫ (đỏ); thanh tiến độ 30%; danh sách đợt (Đặt cọc — Đã thu 20/11/2026; Giao hàng — Chưa đến hạn; Nghiệm thu — Chưa đến hạn). Thẻ "Hoá đơn liên quan": "Chưa có hoá đơn nào. Bấm Tạo hoá đơn khi giao hàng."
KHÔNG có: biểu đồ.
```

## 10d-hoa-don-cong-no
```
MÀN "CRM — Chứng từ, hoá đơn và thu tiền". Desktop 1440px. Mục con "Chứng từ" đang chọn.
Đầu trang: đường dẫn "CRM › Chứng từ", H1 "Chứng từ bán hàng", bên phải nút navy "Ghi thu tiền".
Hàng tab gạch chân: Báo giá (24) | Đơn hàng (12) | Hoá đơn (9) | Công nợ (chọn).
Hàng 4 ô số: "Tổng phải thu 412.000.000 ₫", "Đã thu trong tháng 186.000.000 ₫" (xanh lá), "Quá hạn 58.000.000 ₫" (đỏ), "Khách còn nợ 14".
Ô tìm "Tìm khách, số hoá đơn" + nút "Bộ lọc 1" chip "Tuổi nợ: >30 ngày ×".
Bảng công nợ: Khách | Số hoá đơn | Ngày hoá đơn | Hạn thanh toán | Tổng (căn phải) | Đã thu | Còn nợ (đỏ, căn phải) | Tuổi nợ (chip "Trong hạn" xanh lá / "1–30 ngày" hổ phách / ">30 ngày" đỏ) | nút viền nhỏ "Thu tiền". 8 dòng, dòng tổng cuối.
Hộp thoại "Ghi thu tiền — HD-2026-0031" đang mở (bo 20px, nền mờ nhẹ): ô Số tiền (căn phải) với gợi ý "Còn nợ 21.168.000 ₫", Ngày thu (dd/mm/yyyy), Hình thức (Chuyển khoản / Tiền mặt), Ghi chú; chân "Huỷ" và nút navy "Lưu phiếu thu".
KHÔNG có: biểu đồ.
```

## 11-bao-cao-ngay
```
MÀN "CRM — Báo cáo ngày của nhân viên". Desktop 1440px. Mục con "Báo cáo ngày" đang chọn.
Đầu trang: đường dẫn "CRM › Báo cáo ngày", H1 "Báo cáo ngày", mô tả "Tự gom việc trong ngày từ thẻ CRM; bổ sung ghi chú rồi gửi trưởng nhóm.", bên phải ô chọn ngày "25/11/2026" (có mũi tên trước/sau) và nút navy "Gửi báo cáo".
2 cột. Trái (chính): thẻ "Tự động ghi nhận hôm nay": 4 ô số nhỏ trong thẻ (Lead mới nhận 5, Cuộc gọi 12, Thẻ chuyển giai đoạn 4, Báo giá đã gửi 2); dưới là danh sách dòng thời gian theo giờ trong ngày: "08:45 Gọi Chị Lan — Bếp chữ L · Hẹn khảo sát", "10:20 Chuyển Anh Dũng sang Hẹn khảo sát", "14:00 Gửi báo giá BG-2026-0142"… mỗi dòng có liên kết thẻ. Thẻ "Ghi chú của tôi": 3 ô nhiều dòng có nhãn: "Kết quả nổi bật", "Khó khăn", "Kế hoạch ngày mai".
Phải 360px: thẻ "Nhóm của tôi hôm nay": danh sách 6 nhân viên (avatar chữ + tên) với trạng thái chip "Đã gửi 17:32" xanh lá / "Chưa gửi" hổ phách; thẻ "Lịch sử": 7 ngày gần nhất mỗi ngày một dòng dd/mm/yyyy + "Đã gửi"/"Thiếu" và liên kết "Xem".
KHÔNG có: biểu đồ, bảng xếp hạng.
```

## 12-kpi
```
MÀN "CRM — KPI". Desktop 1440px. Mục con "KPI" đang chọn.
Đầu trang: đường dẫn "CRM › KPI", H1 "KPI kinh doanh", mô tả "Điểm tính từ lịch sử giai đoạn của thẻ.", bên phải ô chọn tháng "11/2026", nút viền "Cài đặt KPI".
Hàng tab phân đoạn: Bảng xếp hạng (chọn) | Phiếu điểm tháng.
2 cột. Trái (chính): thẻ "Bảng xếp hạng tháng 11/2026": bảng Hạng (số 1–8, ba hạng đầu chữ đậm xanh) | Nhân viên (avatar chữ + tên + nhóm) | Lead xử lý | Deal tạo | Chốt | Doanh số (căn phải) | Điểm (số đậm + thanh ngang mỏng xanh tỉ lệ) | So tháng trước (mũi tên lên xanh lá "+12" / xuống đỏ "−5").
Phải 380px: thẻ "Phiếu điểm — Hoàng Tiến" (người đang chọn ở bảng, dòng được tô xanh nhạt): danh sách chỉ tiêu, mỗi dòng: tên chỉ tiêu, trọng số "30%", thực tế / mục tiêu "9 / 12 chốt", thanh tiến độ, điểm "22,5". Chỉ tiêu: Doanh số chốt, Số deal chốt, Lead phản hồi trong 15 phút, Báo giá gửi đúng hạn, Thẻ quá hạn (trừ điểm, chữ đỏ). Dòng tổng "Tổng điểm 78,4 / 100".
KHÔNG có: biểu đồ tròn, cúp, huy chương, emoji.
```

## m1-kanban-375
```
MÀN ĐIỆN THOẠI 375px "CRM — Kanban". Không có thanh bên; thay bằng thanh điều hướng đáy: Trang chủ, CRM (chọn), nút tròn gradient xanh→chàm "Thêm" ở giữa, Thông báo, Thêm.
Đầu: "CRM" + nút biểu tượng tìm kiếm; hàng tab phân đoạn cuộn ngang: Lead 42 (chọn) | Deal 17 | Khách hàng 63; nút "Bộ lọc 2" + chip "Facebook ×" cuộn ngang.
Một cột chiếm gần hết chiều ngang, lộ mép cột kế bên để biết vuốt ngang; trên cùng hàng chấm chỉ số cột. Đầu cột: "Mới 8", tổng tiền, huy hiệu không có cờ; cột kế bên "Đủ điều kiện" thấy chữ "→ Deal".
Thẻ (đủ thông tin như desktop): biểu tượng kênh có chấm số tin chưa đọc, tên "Chị Lan — Bếp chữ L", SĐT, tên Trang nguồn IN HOA nhỏ, ghim, nhãn "MỚI", chip nhãn, số tiền, chân: hạn (chip hổ phách/đỏ), khu vực, avatar phụ trách. 3 thẻ.
KHÔNG có: biểu đồ, thẻ số liệu.
```

## m2-chi-tiet-375
```
MÀN ĐIỆN THOẠI 375px "Chi tiết thẻ CRM". Thanh trên: nút quay lại, "#L0142", nút ba chấm.
Đầu: tên "Anh Dũng — Tủ áo phòng ngủ", chip "Lead", "MỚI", nhãn "Khách VIP"; thanh giai đoạn rút gọn: "Hẹn khảo sát · 3/4" với 4 đoạn tiến độ; dòng "Hạn 27/11/2026 · còn 2 ngày".
Hàng nút: "Gọi", "Nhắn Zalo" (viền) và nút gradient "Chuyển sang Deal".
Hàng tab gạch chân cuộn ngang: Thông tin (chọn) | Hội thoại | Việc 2/4 | Tệp 3 | Dòng hàng | Lịch sử.
Nội dung tab Thông tin: các khối thu gọn có tiêu đề: "Thông tin" (nhãn IN HOA + giá trị xếp dọc: Giá trị dự kiến, Nguồn, Khu vực, Loại lead), "Trường tự thêm" (Diện tích phòng, Màu gỗ, Ngân sách), "Khách" (tên, SĐT, liên kết Xem hồ sơ), "Người tham gia" (avatar chữ xếp chồng + "Phụ trách: Hoàng Tiến").
Thanh đáy cố định: ô nhập "Viết bình luận…" + nút gửi.
KHÔNG có: biểu đồ, ảnh.
```

## m3-danh-sach-375
```
MÀN ĐIỆN THOẠI 375px "CRM — Danh sách thẻ, đang chọn nhiều". Thanh điều hướng đáy: Trang chủ, CRM (chọn), nút tròn "Thêm" giữa, Thông báo, Thêm.
Đầu: "CRM", ô tìm "Tìm tên, SĐT"; tab phân đoạn Lead (chọn) | Deal | Khách hàng; nút "Bộ lọc 2" + chip "Mới ×", "Chưa phân công ×".
Danh sách thẻ dạng dòng (không bảng): ô chọn bên trái, tên + #số, SĐT, chip giai đoạn, nguồn, hạn (chip), avatar phụ trách hoặc chữ hổ phách "Chưa phân công". 3 dòng đầu đã chọn (nền xanh rất nhạt).
Thanh hành động hàng loạt trượt lên từ đáy, nằm trên thanh điều hướng: "Đã chọn 3" · nút navy "Phân công" · nút viền "Đổi giai đoạn" · nút biểu tượng ✕.
KHÔNG có: biểu đồ, thẻ số liệu.
```

## 13-chi-tiet-diem-nhan
```
MÀN "Chi tiết thẻ CRM — ngăn trượt từ phải, có điểm nhấn màu". Desktop 1440px; ngăn chi tiết rộng 1150px nằm phải, phía sau là Kanban mờ.
NGOẠI LỆ VỀ MÀU cho màn này: giữ navy #0f172a, xanh #2563eb và màu trạng thái, NHƯNG hãy tự chọn thêm 2–3 màu nhấn phụ hài hoà (ví dụ chàm, ngọc lam, cam đào) để tạo điểm nhấn: dải màu mảnh trên đầu ngăn, ô biểu tượng tròn tô nhạt cho từng mục, vạch màu bên trái mục đang chọn, nền gradient rất nhạt cho khối tiến trình. Ghi rõ các mã màu đã chọn trong một chú thích nhỏ ở cuối màn. Vẫn gọn, điềm đạm, không loè loẹt.
Đầu ngăn: đường dẫn "CRM — Kinh doanh › Deal › #12", H1 "Anh Dũng — Tủ áo phòng ngủ", chip giai đoạn "Đang tư vấn". Góc phải: nút tròn "Thao tác 5" (nền xanh), biểu tượng ghim, nút ✕.
Khối "Tiến trình Deal" rộng hết ngăn: 7 vòng tròn nối bằng vạch (2 vòng đầu đã xong dấu ✓ xanh lá, vòng 3 đang ở tô đậm có vòng sáng, còn lại viền xám có số), tên giai đoạn dưới mỗi vòng: Deal mới, Chờ khảo sát, Đã khảo sát, Đã cọc thiết kế, Đang trao đổi thiết kế, Báo giá, Đã ký hợp đồng (biểu tượng cờ, ghi chú "→ Khách hàng"); góc phải 2 chip hạn "Hạn giai đoạn: 28/11/2026 · còn 2 ngày", "Hạn thẻ: 30/11/2026".
Dưới: 2 cột. Cột trái 300px "thông tin để xem" có nút thu gọn (biểu tượng mũi tên « ở góc trên phải cột): mục KHÁCH HÀNG (tên "Nguyễn Văn Dũng", SĐT 0901 234 567, chip "Facebook", liên kết Hồ sơ / Sửa), mục THÔNG TIN (Phụ trách avatar chữ + tên, Hạn chót, Ưu tiên, Giá trị 28.000.000 ₫, Khu vực), mục THÔNG TIN THÊM (2 trường tự thêm), chân "Tạo bởi Hoàng Tiến · 09:20 19/11/2026". Mỗi tiêu đề mục có ô biểu tượng tròn tô màu nhấn phụ khác nhau.
Cột phải: thanh tab dạng viên thuốc: Công việc (chọn) · Phát sinh · Tài liệu · Bán hàng · Hội thoại · Thành viên · Bình luận · Lịch sử. Thẻ "Việc 2/3": thanh tiến độ 67%, tab con Giai đoạn | Theo hạn | Theo người | Lịch tháng; nhóm "Đang tư vấn 2/3" có 3 dòng việc: ô tích, tên việc, dòng phụ hạn/người; bên phải mỗi dòng cụm nút nhỏ: "Tải tệp" (kẹp giấy), checklist "1/3", ghi chú, mũi tên mở.
KHÔNG có: biểu đồ, thẻ số liệu tổng.
```

## 13b-chi-tiet-thu-gon
```
MÀN giống hệt "Chi tiết thẻ CRM — ngăn trượt từ phải, có điểm nhấn màu" (cùng màu nhấn phụ, cùng đầu ngăn, cùng khối Tiến trình Deal, cùng cột phải Việc), NHƯNG cột thông tin bên trái đang THU GỌN: chỉ còn dải dọc 72px dính trái, trên cùng nút mở rộng (mũi tên »), dưới là các thông tin cơ bản nhất xếp dọc dạng biểu tượng tròn tô màu có chữ nhỏ bên dưới: avatar chữ khách "ND" (tooltip tên khách), biểu tượng điện thoại, avatar chữ người phụ trách "HT", chip hạn "28/11", số tiền gọn "28tr". Cột phải (Việc) vì vậy rộng gần hết ngăn.
NGOẠI LỆ VỀ MÀU: như màn trước — được dùng 2–3 màu nhấn phụ hài hoà, ghi mã màu ở chú thích cuối màn.
KHÔNG có: biểu đồ, thẻ số liệu tổng.
```
