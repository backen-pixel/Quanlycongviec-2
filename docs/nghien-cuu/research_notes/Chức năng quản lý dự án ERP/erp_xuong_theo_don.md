# ERP chuyên ngành cho xưởng làm theo đơn (tủ bếp, đồ gỗ, nhôm kính, cửa) có giao và lắp đặt — chức năng quản lý dự án

Ghi chú chung về nguồn (đọc trước):
- Phần lớn nguồn là trang marketing của chính hãng (Innergy, Cyncly/Soft Tech V6, FeneVision, A+W, Orgadata/Forterro, Allmoxy, Mozaik) và trang tổng hợp/so sánh bên thứ ba. Gần như không có tài liệu hướng dẫn sử dụng (user manual) công khai, nên "cơ chế" chỉ ở mức hãng mô tả.
- Nhiều trang không đọc được trong lần nghiên cứu này: innergy.com/project-management-and-scheduling (404), innergy.com/overview (404 khi fetch, chỉ có đoạn trích từ máy tìm kiếm), innergy.com/inventory-and-shop-floor (404), a-w.com (503), allmoxy.com trang phân khúc (chỉ có tiêu đề), PDF Soft Tech Dealer Module 2021 (không trích được chữ). Những chỗ dựa vào đoạn trích của máy tìm kiếm được ghi rõ "(đoạn trích tìm kiếm)".
- Không tìm được nguồn nào cho: ProjectMax, Cabnetware, WinDoor, Smart Glass (theo đúng tên). Cabinet Vision/Microvellum chỉ thấy qua trang tổng hợp.

## 1. Luồng đơn: báo giá → đơn → kỹ thuật/bản vẽ → lập lịch sản xuất → giao → lắp → bàn giao; ai điều khiển từng bước

### Takeaway
Các ERP chuyên ngành nối liền một mạch từ cấu hình/báo giá sản phẩm (configurator) sang dữ liệu sản xuất (BOM, cắt, CNC) không nhập lại tay — đó là khác biệt lớn nhất với ERP chung. Phần lắp đặt thường là add-on hoặc app riêng (Innergy Site Manager, V6 "installation" add-on), không phải lõi; không nguồn nào mô tả rõ "ai chịu trách nhiệm từng bước" theo vai trò.

### Cited Findings
- Innergy là ERP chạy trên trình duyệt cho xưởng đồ gỗ theo đơn/millwork; các phần gồm CRM, estimating, on-screen takeoff, proposals, project management, bills of material, purchasing, inventory, scheduling, manufacturing execution, time tracking, invoicing, job costing — [yespress.io/innergy](https://yespress.io/innergy)
- Một trang liệt kê bên thứ ba ghi Innergy có "installation management" cùng takeoff, inventory tracking, job costing; đối thủ được nêu: NetSuite, Dynamics 365, Asana, Cabinet Vision, Mozaik, TimberCloud — [kcma.org/insights/innergy](https://kcma.org/insights/innergy)
- Innergy tự mô tả là nối mọi quy trình vào một hệ thống (đoạn trích tìm kiếm) — [innergy.com/overview](https://www.innergy.com/overview)
- Soft Tech V6 Advantage ERP (Cyncly) xây trên Microsoft Dynamics 365 Business Central; đẩy chi tiết đơn từ V6 (thiết kế/báo giá cửa) sang sản xuất, giao hàng (fulfillment) và tài chính; có inventory, còn production scheduling, delivery scheduling, installation là add-on tuỳ chọn — [Cyncly V6 modules](https://www.cyncly.com/products/soft-tech-v6/modules)
- Module "Drawing" của V6 tạo shop drawings ngay trong V6 không cần CAD riêng, gắn bản vẽ với estimation và production; module "Automation" đẩy dữ liệu thiết kế thẳng sang máy CNC/phay/cưa (hãng nói giảm thời gian setup "tới 90%") — [Cyncly V6 modules](https://www.cyncly.com/products/soft-tech-v6/modules)
- V6 B2B eCommerce: "Automated order management" chuyển báo giá thành đơn với cập nhật thời gian thực — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- Orgadata LogiKal (nay thuộc Forterro): tính chi phí mua vật tư và giờ công từ thiết kế/thành phần đã chọn, kiểm tính hợp lý, kết cấu, tuân thủ tiêu chuẩn; có ERP interface đồng bộ dữ liệu dự án sang ERP ngoài (ERPlus, Proflex, A+W Cantor, IDA, ENBLAU); nối CAD (AutoCAD, HiCAD, Athena) và nhận dữ liệu Revit — [Orgadata LogiKal](https://www.orgadata.com/en/logikal-software); [module overview](https://www.orgadata.com/en/product/module-overview)
- Allmoxy: tích hợp với Cabinet Vision qua giải pháp của TekDMC để hoàn tất luồng đặt hàng online → dữ liệu sản xuất — [Woodworking Network: TekDMC](https://www.woodworkingnetwork.com/news/woodworking-industry-news/tekdmc-introduces-online-design-sales-software-seeks-beta-testers); [allmoxy.com/product-page/tek-dmc](https://allmoxy.com/product-page/tek-dmc)
- GlassTrax (theo trang liệt kê bên thứ ba): estimating, sales order, inventory, production tracking, scheduling, purchasing, accounting, barcode scanning, route planning; đơn có thể gửi thẳng sang phần mềm tối ưu cắt kính (optimizer) — [SourceForge GlassTrax](https://sourceforge.net/software/product/GlassTrax/); [techraisal](https://www.techraisal.com/software/glasstrax)
- Smart Glazier (phần mềm cho xưởng kính/lắp kính) được mô tả bao "từ yêu cầu đầu tiên tới lắp đặt và xuất hoá đơn" — [SourceForge Smart Glazier](https://sourceforge.net/software/product/GlaziersEdge)
- Mozaik Enterprise có "Job Dashboard" (xem toàn bộ một job ở một chỗ) và "Job Manager" (tìm, sắp xếp, tổ chức job) — [Mozaik Enterprise](https://www.mozaiksoftware.com/products/mozaik-enterprise)

### Inferences
- Mẫu chung: "configurator/estimating → BOM/cut list/CNC tự sinh" là trục chính; project management bọc quanh trục đó. Với QLCV-2, tương đương là: deal → báo giá → lệnh sản xuất sinh tự động từ báo giá, không nhập lại.
- Lắp đặt là phần mỏng nhất và hay tách thành app di động cho đội lắp; bàn giao (handover) gần như không được mô tả như một bước có điểm chốt riêng trong các nguồn tìm được.
- ERP cửa nhôm kính (V6, LogiKal) thường tách "phần mềm thiết kế/báo giá" và "ERP/MES" thành sản phẩm riêng nối qua interface; xưởng tủ bếp (Innergy) đi theo hướng một hệ duy nhất.

### Gaps
- Không tìm được mô tả vai trò (sale/PM/kỹ thuật/xưởng) điều khiển từng bước, hay cổng duyệt bản vẽ của khách (drawing approval) trong bất kỳ sản phẩm nào.
- Không có tài liệu ProjectMax, Cabnetware, Microvellum shop management, Cabinet Vision shop management.

## 2. Lập lịch sản xuất theo ngày lắp (lập lịch ngược), công suất, và khi ngày lắp đổi

### Takeaway
Các ERP cửa/kính nhấn mạnh finite-capacity scheduling và tự đặt ngày giao (delivery-date promising) theo công suất; ERP đồ gỗ nói về lịch, xung đột, quá hạn. Không nguồn nào nói rõ "lập lịch ngược từ ngày lắp" hay "tự dời lịch khi ngày lắp đổi" — đây là khoảng trống bằng chứng.

### Cited Findings
- V6 Advantage: "Capacity Group Scheduling" — chia việc thành capacity groups để tự lập lịch và lập lại lịch động; lập lịch theo nguồn lực sẵn có gồm nhân công và máy — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- V6 Advantage: "Delivery Scheduling" — "Interactive delivery board" kéo dòng sang ngày mới để đổi kế hoạch giao; tối ưu tuyến bằng Azure Maps; gán loại xe với số xe và tài xế — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- FeneVision ERP (Cyncly): tự động gán ngày giao cho đơn trong khi cân bằng công suất hữu hạn, tồn kho và lịch chạy xe giao cho khách — [Cyncly FeneVision capabilities](https://www.cyncly.com/sv/products/fenevision/capabilities)
- Infor (ERP cửa): constraint-based sequencing theo công suất và điểm nghẽn thật; tính lại kế hoạch khi có đơn gấp, đổi thiết kế, đổi ưu tiên; điều phối gia công thuê ngoài (glazing, hoàn thiện) cùng việc trong xưởng — [Infor windows & doors](https://www.infor.com/industries/industrial-manufacturing/windows-doors)
- Paradigm (ERP cửa): theo dõi backlog và lập lịch theo mẻ kiểu JIT; theo dõi công suất và điều chỉnh thời gian thực — [myparadigm.com/erp-software](https://myparadigm.com/erp-software/)
- Orgadata LogiKal: module "fabrication phases" gom vị trí hoặc cả dự án thành mẻ sản xuất (hữu ích cho dự án lớn) — [Orgadata module overview](https://www.orgadata.com/en/product/module-overview)
- Innergy: phần shop floor hiển thị lịch, xung đột (conflicts) và trạng thái quá hạn của mọi work order và dự án (đoạn trích tìm kiếm) — [innergy.com/overview](https://www.innergy.com/overview)
- Mozaik: một trang review nhận xét lập lịch xưởng chi tiết cần tích hợp công cụ khác (ý kiến bên thứ ba, không phải tài liệu hãng) — [wifitalents cabinet shop software](https://wifitalents.com/best/cabinet-shop-management-software/)

### Inferences
- Ngành cửa/kính coi "ngày giao hứa với khách" là đầu ra của bộ lập lịch công suất (lập lịch xuôi). Ngành tủ bếp/millwork theo đơn công trình thì ngày lắp do công trình áp, nên logic tự nhiên là lập lịch ngược — nhưng không tìm được sản phẩm nào chứng minh có làm tự động.
- Bảng giao hàng kéo-thả (V6) là mẫu UI cụ thể đáng tham khảo cho "dời ngày" — đổi bằng kéo dòng, không phải sửa form.

### Gaps
- Không có bằng chứng về: lập lịch ngược từ ngày lắp; tự động lan truyền khi ngày lắp đổi (dời các mốc sản xuất, báo cho người phụ trách); giữ "hạn gốc" song song "hạn hiện tại".

## 3. Sửa đổi sau khi đã sản xuất (làm lại, làm lại do lỗi, khách đổi), chi phí/tính tiền, lập lại lịch, mã lý do (khách vs lỗi nội bộ)

### Takeaway
Làm lại (remake) là tính năng rõ nhất ở ngành cửa/kính: A+W Cantor tạo đơn làm lại từ khiếu nại vài cú nhấp và giữ liên kết đơn gốc; V6 có RMA cho thu hồi, sửa, làm lại. Không tìm được tài liệu ngành nào mô tả cụ thể mã lý do (khách vs nội bộ) hay quy tắc tính tiền change order.

### Cited Findings
- A+W Cantor (ERP cửa của A+W): đơn làm lại (remake order) cho khiếu nại khách được tạo "vài cú nhấp", giữ tham chiếu tới đơn gốc (đoạn trích tìm kiếm, trang không tải được lúc nghiên cứu) — [A+W Cantor ERP+CIM](https://www.a-w.com/aw-cantor/aw-erpcim/)
- Trang giải pháp A+W nêu sai kích thước ở đơn làm lại là vấn đề phổ biến trong ngành (đoạn trích tìm kiếm) — [A+W solutions](https://www.a-w.com/en/?p=5949)
- Cyncly (V6, phân khúc nhà sản xuất cửa dân dụng): tính năng Return Material Authorization (RMA) đưa thu hồi (pickups), sửa (rework), làm lại (remakes) vào quy trình hằng ngày, có minh bạch với khách; cũng nói thiếu nền tảng thống nhất làm tăng rủi ro làm lại và trễ (đoạn trích tìm kiếm) — [Cyncly residential manufacturers](https://www.cyncly.com/industries/windows-doors-glass/residential-manufacturers)
- Infor: tính lại kế hoạch khi đổi thiết kế (design changes) — [Infor windows & doors](https://www.infor.com/industries/industrial-manufacturing/windows-doors)
- Ngoài ngành (để tham khảo mẫu): phần mềm kính mắt NextGen giữ danh mục "remake reasons" bắt buộc có mô tả, ví dụ "customer change", "not made as ordered" — tức tách lý do do khách và do làm sai — [NextGen remake reasons](https://docs.nextgen.com/en-US/file-maintenance-help-for-nextgenc2ae-enterprise-3270135/remake-reasons-291028)
- Trang tổng hợp nhận xét Microvellum ghi nhận cập nhật kích thước khi công việc tiến tới mốc lắp (nguồn tổng hợp, độ tin thấp) — [gitnux millwork PM software](https://gitnux.org/best/millwork-project-management-software/)

### Inferences
- Mẫu đáng lấy: đơn làm lại là bản ghi con có liên kết đơn gốc (không sửa đè đơn gốc), có lý do chọn từ danh mục, tách "khách đổi" (tính tiền) và "lỗi nội bộ" (chi phí chất lượng).
- Với Innergy/Mozaik không tìm được change order ở cấp xưởng; có thể nằm trong project management nhưng không có bằng chứng.

### Gaps
- Không có nguồn về: cách tính tiền change order cho khách, cách change order làm dời lịch sản xuất/lắp, báo cáo chi phí làm lại theo lý do trong ngành tủ bếp hay nhôm kính.
- GlassTrax remake reason codes: tìm không ra.

## 4. Giao việc cho trạm xưởng, đội lắp, đối tác thuê ngoài; phiếu việc; mã vạch theo dõi chi tiết/tấm

### Takeaway
Mã vạch theo dõi tấm/chi tiết từ xưởng tới xe giao là tính năng chuẩn (A+W Business, V6, GlassTrax, Innergy manufacturing execution). Giao việc cho đội lắp có ở V6 (Resource Scheduling Board) và Innergy Site Manager; điều phối thuê ngoài chỉ thấy ở Infor.

### Cited Findings
- A+W Business: theo dõi bằng mã vạch giúp cả xưởng và phần xử lý đơn thấy trạng thái gia công từng tấm kính; xác nhận giao hàng của tài xế chảy ngược về ERP (đoạn trích tìm kiếm) — [A+W Business](https://www.a-w.com/us/products/a-w-clarity-us/a-w-business/)
- A+W Cantor: theo dõi thời gian thực trạng thái đơn và vị trí từng cấu kiện trong sản xuất (đoạn trích tìm kiếm) — [A+W Cantor ERP+CIM](https://www.a-w.com/aw-cantor/aw-erpcim/)
- V6 Advantage: in nhãn cho mọi vật tư từ lúc nhận hàng tới lệnh xưởng tới giao; app kho di động quét vật tư để giảm nhập tay — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- V6 Advantage: "Resource Scheduling Board" tối ưu dùng kỹ thuật viên, thiết bị, nguồn lực hiện trường (đoạn trích tìm kiếm) — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- Innergy: tạo work order và định nghĩa workflow của chúng; manufacturing execution theo dõi chi tiết và sản phẩm hoàn thành trên xưởng; app chấm giờ (time tracking) thiết kế cho xưởng; màn ERP hợp desktop/tablet (đoạn trích tìm kiếm) — [innergy.com/overview](https://www.innergy.com/overview); [Innergy FAQ](https://www.innergy.com/faq/)
- Innergy Site Manager (app tablet/điện thoại, add-on): đội lắp theo dõi tiến độ, điều phối thời gian các đội khác theo từng phòng, chụp ảnh hiện trạng, ghi chú và việc cần làm, xem và ghi chú lên shop drawings, báo về văn phòng thời gian thực; phí theo quy mô đội lắp. Bài đăng 01/2022 (cũ hơn 2023) — [Woodshop News](https://www.woodshopnews.com/tools-machines/innergy-upgrades-with-site-manager-app)
- Infor: điều phối gia công thuê ngoài (glazing, hoàn thiện) cùng việc trong xưởng trong kế hoạch — [Infor windows & doors](https://www.infor.com/industries/industrial-manufacturing/windows-doors)
- LogiKal MES (Orgadata): sản phẩm riêng cho giám sát sản xuất trên xưởng — [Orgadata LogiKal MES](https://orgadata.com/global/en/solutions/logikal-mes.html)
- GlassTrax: shop floor data collection và barcode scanning (trang liệt kê bên thứ ba) — [SourceForge GlassTrax](https://sourceforge.net/software/product/GlassTrax/)

### Inferences
- Mã vạch là "nhịp tim" cập nhật trạng thái: mỗi lần quét tại trạm = một bước tiến độ tự động, không ai phải bấm "xong". Đây là thứ ERP chung thường thiếu.
- Đội lắp được giao việc theo "phòng/khu" (room by room) chứ không chỉ theo đơn — gợi ý chia việc lắp theo hạng mục trong dự án.

### Gaps
- Không có nguồn về phiếu việc (job ticket) in giấy, hay giao việc cho đối tác lắp thuê ngoài kèm quyền xem hạn chế.

## 5. Nhắc việc/cảnh báo: việc trễ, vật tư chưa về, cổng đặt cọc/thanh toán trước giao

### Takeaway
Cảnh báo quá hạn và xung đột lịch có ở Innergy; cảnh báo vật tư và cổng thanh toán trước giao không tìm được mô tả cụ thể ở sản phẩm nào.

### Cited Findings
- Innergy: hiển thị xung đột và trạng thái quá hạn của work order/dự án (đoạn trích tìm kiếm) — [innergy.com/overview](https://www.innergy.com/overview)
- V6 Delivery Scheduling: phân tích chủ động toàn bộ luồng sản phẩm để giao đúng hạn (đoạn trích tìm kiếm) — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- Infor: tính lại kế hoạch khi đổi ưu tiên/đơn gấp — [Infor windows & doors](https://www.infor.com/industries/industrial-manufacturing/windows-doors)

### Gaps
- Không tìm được: cảnh báo vật tư chưa về gắn với ngày sản xuất; khoá giao/lắp khi chưa thu cọc hoặc thanh toán đợt (deposit/payment gate). Có thể có trong sản phẩm nhưng không có trên trang công khai.

## 6. Theo dõi tiến độ: bảng trạng thái, % hoàn thành theo công đoạn, cổng khách hàng, ảnh lắp đặt, phiếu bảo hành/dịch vụ

### Takeaway
Cổng khách xem trạng thái đơn có ở Allmoxy; ảnh hiện trường và tiến độ lắp theo phòng có ở Innergy Site Manager; theo dõi lắp đặt và yêu cầu dịch vụ (service requests) có ở V6 cho nhà sản xuất thương mại. Không thấy "% hoàn thành theo công đoạn" được mô tả.

### Cited Findings
- Allmoxy customer portal: cấu hình tủ tương tác, khách tải file thiết kế/đính kèm, theo dõi trạng thái đơn thời gian thực — [allmoxy.com](https://allmoxy.com)
- Innergy Site Manager: ảnh hiện trạng, tiến độ theo phòng, ghi chú/việc, báo về văn phòng (2022) — [Woodshop News](https://www.woodshopnews.com/tools-machines/innergy-upgrades-with-site-manager-app)
- V6 cho nhà sản xuất thương mại: theo dõi tiến độ lắp đặt và quản lý service requests sau giao (đoạn trích tìm kiếm) — [Cyncly commercial manufacturers](https://cyncly.com/industries/windows-doors-glass/commercial-manufacturers)
- V6 RMA: minh bạch với khách khi xử lý thu hồi/làm lại (đoạn trích tìm kiếm) — [Cyncly residential manufacturers](https://www.cyncly.com/industries/windows-doors-glass/residential-manufacturers)
- Mozaik Job Dashboard: một màn xem toàn bộ job — [Mozaik Enterprise](https://www.mozaiksoftware.com/products/mozaik-enterprise)
- A+W Business: xác nhận giao của tài xế chảy về ERP (đoạn trích tìm kiếm) — [A+W Business](https://www.a-w.com/us/products/a-w-clarity-us/a-w-business/)

### Inferences
- Trạng thái thường được suy ra từ sự kiện thật (quét mã vạch, tài xế xác nhận, đội lắp chụp ảnh) chứ không do PM tự kéo thẻ — phù hợp hướng "deal điều khiển, mốc tự cập nhật".

### Gaps
- Không có nguồn về: tính % hoàn thành theo công đoạn; khách xem ảnh lắp/biên bản bàn giao trên cổng; quy trình bảo hành có SLA.

## 7. Mạng đại lý / nhiều cơ sở: đại lý bán, nhà máy sản xuất (công ty bán ≠ nhà máy), hiển thị và phân quyền

### Takeaway
Đây là chỗ ERP chuyên ngành mạnh rõ: Allmoxy cho hai site Allmoxy đặt hàng tự động với nhau (B2B ordering), V6 có B2B eCommerce cho đại lý tự báo giá với markup riêng và Deployment Platform nhân bản cấu hình cho đại lý/nhượng quyền. Cơ chế phân quyền chi tiết (đại lý thấy gì của nhà máy) không được mô tả công khai.

### Cited Findings
- Allmoxy B2B ordering: hai hoặc nhiều site Allmoxy tự động đặt sản phẩm của nhau; giá và tình trạng hàng chảy tới người thiết kế thời gian thực — [Woodworking Network](https://woodworkingnetwork.com/news/woodworking-industry-news/allmoxy-announces-new-training-facility-and-b2b-ordering)
- Allmoxy: tuỳ chọn và giá của nhà sản xuất/nhà cung cấp cập nhật thời gian thực, đặt hàng tự động, hỗ trợ drop-ship; có trang riêng cho dealers — [allmoxy.com](https://allmoxy.com); [allmoxy.com/dealers](https://www.allmoxy.com/dealers)
- V6 B2B eCommerce: "Independent quoting" — đại lý tự lập báo giá với markup, margin, chiết khấu riêng; báo giá chuyển thành đơn tự động — [Cyncly V6 capabilities](https://www.cyncly.com/products/soft-tech-v6/capabilities)
- V6 Deployment Platform: nhân bản bộ cài đặt V6 để phân phối cho xưởng gia công hoặc nhượng quyền, giữ cấu hình đồng nhất giữa các nơi — [Cyncly V6 modules](https://www.cyncly.com/products/soft-tech-v6/modules)
- Orgadata LogiKal ERP interface: đồng bộ dữ liệu dự án giữa phần mềm thiết kế/báo giá và ERP của bên khác — [Orgadata module overview](https://www.orgadata.com/en/product/module-overview)
- Soft Tech có tài liệu "Dealer Module – Dealer Benefits" (2021, cũ) nhưng không trích được nội dung — [GlassBuild America PDF](https://www.glassbuildamerica.com/sites/gba/files/product_downloads/2021-05/Soft%20Tech%20Dealer%20Module%20Dealer%20Benefits%20V3.pdf)

### Inferences
- Mẫu "công ty bán ≠ nhà máy": đại lý giữ giá bán và markup riêng (nhà máy không cần thấy), nhà máy giữ giá vốn/giá sỉ (đại lý thấy giá mua của mình), đơn đi qua cổng B2B thành đơn của nhà máy. Hai hệ là hai "site"/công ty tách dữ liệu, nối bằng đơn — gần với mô hình nhiều công ty + RLS của QLCV-2 (đơn liên công ty thay vì chia sẻ bảng).

### Gaps
- Không tìm được mô tả: đại lý thấy trạng thái sản xuất chi tiết tới mức nào; ai được dời ngày giao; luồng làm lại khi lỗi phát sinh tại đại lý vs nhà máy.
