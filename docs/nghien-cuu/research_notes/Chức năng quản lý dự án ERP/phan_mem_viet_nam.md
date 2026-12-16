# Chức năng quản lý dự án / Sale-PM trong phần mềm Việt Nam (Base, MISA AMIS, 1Office, FastWork, Getfly, Bizfly)

Ghi chú chung về độ phủ nguồn:
- Đã đọc được tài liệu chính thức của: Base (help.base.vn), MISA AMIS (helpamis.misa.vn, amis.misa.vn), 1Office (trang sản phẩm 1office.vn/en/cong-viec), FastWork (help.fastwork.vn), Getfly (helpdesk.getfly.vn).
- **Bizfly CRM, Lark, Odoo đối tác VN, Fast ERP: không tìm được nguồn chính thức trong lượt này** (tìm Bizfly chỉ ra trang Bitrix24 và blog Lark). Không có dữ liệu về các sản phẩm này bên dưới.
- Nhiều trang help của Base là bản tiếng Anh, không có ngày đăng rõ. Trang 1Office là trang tiếp thị, không phải hướng dẫn thao tác.
- Đã giới hạn khoảng 18 lượt tìm/đọc, nên nhiều mục ghi "chưa thấy" nghĩa là chưa tìm ra, không có nghĩa là sản phẩm không có.

## 1. Giao việc: người / nhóm, phối hợp, theo dõi, việc con, checklist, mẫu theo quy trình, liên phòng ban / liên công ty

### Takeaway
Cả bốn sản phẩm chính (Base Wework, AMIS Công việc, 1Office, FastWork) đều có: người thực hiện, người theo dõi, việc con, checklist, và giao việc tự động theo quy trình (bước quy trình xong → tự tạo việc cho bước sau). Điểm khác: Base tách rõ "to-do trong checklist" (không có hạn, không có chủ riêng) với "việc con" (có người, có hạn); FastWork và AMIS có luồng "quy trình tự giao việc" gắn với phần Quy trình riêng.

### Cited Findings
- **Base Wework – checklist vs việc con:** checklist tạo trong màn chi tiết công việc, mỗi to-do giao được cho một người; nếu cần giao cho người cụ thể **kèm hạn chót** thì nên tạo **sub-task** thay vì to-do — [Base Help: Create checklist in a task](https://help.base.vn/support/solutions/articles/63000268640-base-wework-create-checklist-in-a-task)
- **Base Wework – danh mục tính năng giao việc:** có các bài "Create tasks for multi people" (giao một việc cho nhiều người), "Assign task to external person" (giao cho người ngoài), "Delegate Tasks to Others", "Create a subtask", "Add Followers / Remove a Follower", "Create repeated tasks" (việc lặp), "Create Dependency Task / Set up Dependency" (việc phụ thuộc), "Set milestones" (mốc), tasklist (nhóm việc trong dự án). Mẫu chỉ có ở mức dự án/nhóm ("Create team/project from template on Base Template"), không thấy mẫu công việc lẻ — [Base Help: Introduction about Base Wework](https://help.base.vn/support/solutions/articles/63000284686-base-wework-introduction-about-base-wework)
- **Base Wework – nhân bản việc** giữ lại người được giao, sub-task, checklist và to-do; có thể nhân bản sang dự án/nhóm khác — [Base Help: Duplicate a task](https://help.base.vn/support/solutions/articles/63000268643-base-wework-duplicate-a-task); [Duplicate a task into a different project/team](https://help.base.vn/support/solutions/articles/63000268644-base-wework-duplicate-a-task-into-a-different-project)
- **Base Request → Wework:** công ty dùng cả hai sản phẩm có thể **tạo đầu việc ngay trong một đề xuất**; mỗi đầu việc chỉ giao được **một người thực hiện** — [Base Help: Create tasks in the request](https://help.base.vn/support/solutions/articles/63000284949-base-request-create-tasks-in-the-request)
- **AMIS Quy trình → AMIS Công việc:** "Tự động giao việc khi hoàn thành quy trình/bước quy trình" (bài 02/10/2024) — [MISA AMIS: Tính năng AMIS Công việc](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/)
- **AMIS Công việc – thiết lập tự động** có hành động "Thêm checklist" và "Thời hạn hoàn thành" (tự gắn checklist và hạn khi việc vào một cột/trạng thái) — [helpamis: Bổ sung thiết lập tự động "Thêm checklist" và "Thời hạn hoàn thành"](https://helpamis.misa.vn/kb/bo-sung-thiet-lap-tu-dong-them-checklist-va-thoi-han-hoan-thanh/)
- **AMIS Công việc – tạo việc từ tin nhắn AMIS Chat**, AI gợi ý tiêu đề và mô tả — [MISA AMIS: Tính năng AMIS Công việc](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/)
- **1Office:** mỗi việc trong dự án có hạn và người phụ trách; chia việc theo giai đoạn và mốc chính; bình luận, chia sẻ tài liệu, checklist ngay trên việc; **bàn giao việc khi nhân viên nghỉ phép hoặc nghỉ việc**; cảnh báo khi một người bị giao quá nhiều việc hoặc trùng lịch; AI gợi ý người nhận việc theo khối lượng và năng lực, giao việc từ biên bản họp — [1Office: Project and task management](https://1office.vn/en/cong-viec)
- **FastWork:** bốn màn theo vai trò: "Công việc của tôi", "Công việc tôi giao", "Công việc tôi theo dõi" (việc do người hoặc phòng ban khác làm), "Công việc nhân viên của tôi"; việc trong dự án có quan hệ phụ thuộc hoặc cha – con; **CheckFlow / WorkFlow** tự giao việc cho nhân viên ở từng bước, tự đặt thời gian thực hiện, tự chuyển bước khi đánh giá hoặc hoàn thành việc — [FastWork Help: Tổng quan quản lý công việc](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work+/fastwork-workplace/tong-quan-quan-ly-cong-viec-tren-fastwork)
- **Getfly:** app di động liệt kê việc cần làm trong một khoảng thời gian, kèm hạn từng việc (nguồn là trang review, không phải tài liệu chính thức) — [Thegioididong: Getfly CRM](https://www.thegioididong.com/game-app/getfly-crm-quan-ly-nhan-vien-va-cham-soc-khach-hang-224178)

### Inferences
- Mô hình vai trò phổ biến ở VN: **người giao – người thực hiện – người theo dõi – quản lý trực tiếp**; "người phối hợp" không thấy là vai riêng trong tài liệu Base/FastWork đã đọc (Base dùng "giao cho nhiều người").
- "Quy trình tự sinh việc ở bước sau" (AMIS Quy trình, FastWork WorkFlow, 1Office process node) là cách các phần mềm VN làm "mẫu công việc theo quy trình" — gần với nhu cầu Sale/PM ngành nội thất, nhôm kính (deal chốt → tạo chuỗi việc đo, thiết kế, sản xuất, lắp).
- Phân biệt checklist (không hạn) và việc con (có người, có hạn) của Base là mẫu đáng tham khảo khi thiết kế.

### Gaps
- Chưa thấy tài liệu về giao việc **liên công ty** (nhiều pháp nhân trong một hệ sinh thái) ở bất kỳ sản phẩm nào. Base có "giao cho người ngoài" nhưng chưa đọc chi tiết.
- Vai "người phối hợp" của 1Office và AMIS: trang đã đọc không ghi rõ.

## 2. Gia hạn / đổi deadline: xin gia hạn có duyệt, lý do, lịch sử đổi hạn, đúng hạn / trễ hạn vào KPI

### Takeaway
**Không tìm thấy tài liệu chính thức nào của Base, AMIS, 1Office, FastWork mô tả luồng "nhân viên xin gia hạn → người giao duyệt/từ chối".** Tài liệu cho thấy hạn được sửa trực tiếp (Base "Edit task deadlines", AMIS sửa ô hạn trong danh sách). Luồng xin gia hạn có duyệt chỉ thấy rõ ở các phần mềm VN nhỏ hơn (CoDX, WorkIT). Phần "đúng hạn / trễ hạn vào KPI" có ở 1Office và FastWork.

### Cited Findings
- **Base Wework:** có bài "Edit task deadlines" và "Set up work completion time in hours" (đổi hạn trực tiếp, đặt thời gian hoàn thành theo giờ); không thấy bài về xin gia hạn có duyệt — [Base Help: Introduction about Base Wework](https://help.base.vn/support/solutions/articles/63000284686-base-wework-introduction-about-base-wework)
- **AMIS Công việc:** ở dạng Danh sách, bấm thẳng vào ô "Hạn hoàn thành" để sửa nhanh — [helpamis: Theo dõi công việc dạng Danh sách](https://helpamis.misa.vn/amis-cong-viec/kb/quan-ly-cong-viec-dang-danh-sach/)
- **AMIS Công việc:** thiết lập tự động có thể đổi hạn hoàn thành khi việc chuyển cột — [helpamis: Bổ sung thiết lập tự động](https://helpamis.misa.vn/kb/bo-sung-thiet-lap-tu-dong-them-checklist-va-thoi-han-hoan-thanh/)
- **AMIS Công việc – phê duyệt kết quả việc (không phải duyệt gia hạn):** dự án có thể bắt buộc việc làm xong phải được duyệt mới sang "Hoàn thành"; có tuỳ chọn tự gán **người giao việc làm người duyệt**; phê duyệt nhiều cấp tối đa **5 cấp**, mỗi cấp có hạn duyệt riêng, cấp sau hạn lớn hơn cấp trước; có bài mẹo tránh việc bị tính quá hạn do duyệt chậm — [helpamis: Thiết lập phê duyệt cho một Dự án](https://helpamis.misa.vn/amis-cong-viec/kb/cong-viec-da-thuc-hien-xong-phai-duoc-phe-duyet-thi-moi-duoc-chuyen-sang-trang-thai-hoan-thanh/); [Thiết lập phê duyệt (phê duyệt nhiều cấp)](https://helpamis.misa.vn/amis-cong-viec/kb/ap-dung-phe-duyet-nhieu-cap/); [Thiết lập hạn cho mỗi cấp phê duyệt](https://helpamis.misa.vn/amis-cong-viec/kb/thiet-lap-han-cho-moi-cap-phe-duyet/); [Mẹo tránh công việc bị hoàn thành quá hạn do chậm trễ phê duyệt](https://helpamis.misa.vn/amis-cong-viec/kb/thiet-lap-phe-duyet-tips/)
- **CoDX Task (phần mềm VN khác, để đối chiếu):** người giao vào màn "Xét duyệt" → tab "Duyệt gia hạn" → chọn việc; "Duyệt" thì ngày hết hạn được dời, "Từ chối" thì giữ nguyên — [CoDX: Hướng dẫn sử dụng CoDX Task cho người quản lý](https://www.codx.vn/huong-dan-su-dung-codx-task-cho-nguoi-quan-ly/)
- **WorkIT (phần mềm VN khác):** chỉ người tạo việc được duyệt/từ chối đề nghị gia hạn; hệ thống báo người giao khi có đề nghị chờ duyệt (theo tóm tắt kết quả tìm kiếm; PDF chưa đọc trực tiếp) — [WorkIT: Hướng dẫn sử dụng Quản lý công việc (PDF)](https://app.workit.vn/Upload/Documents/Helps/Huong_dan_su_dung_WorkIT_Quan_ly_Cong_viec.pdf)
- **1Office – KPI:** mỗi việc và dự án gắn được với KPI cá nhân và phòng ban; hệ thống tự cập nhật KPI nhân viên, không cần nhập tay; tự cập nhật tiến độ OKR khi việc hoàn thành — [1Office: Project and task management](https://1office.vn/en/cong-viec)
- **FastWork Project – KPI dự án:** Dự án/nhóm → Thiết lập → tab KPI, tích chọn chỉ tiêu; có sẵn bốn bộ: theo tiến độ, theo nợ, theo số dư kế hoạch, theo số dư thực tế. Trang không nêu công thức đúng hạn / trễ hạn — [FastWork Help: Cấu hình chỉ tiêu đánh giá KPI dự án](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work/fastwork-project/thao-tac-nguoi-dung/huong-dan-cau-hinh-chi-tieu-danh-gia-kpi-du-an)
- **Getfly** có trang thiết lập KPI cá nhân (chưa đọc chi tiết, không rõ có chỉ tiêu đúng hạn việc) — [Getfly: Set and Track Individual KPIs](https://getfly.vn/en/page/thiet-lap-chi-tieu-kpi-ca-nhan-don-gian-voi-getfly-crm.html)

### Inferences
- Các bộ lớn (Base, AMIS) thiên về "người có quyền sửa hạn thì sửa thẳng" + nhật ký hoạt động; luồng "xin gia hạn có duyệt, có lý do" là điểm khác biệt mà QLCV-2 có thể làm tốt hơn, khớp luật "hạn gốc bất biến" của dự án (giữ hạn gốc, ghi hạn mới kèm lý do và người duyệt).
- Cách AMIS dùng "người giao việc làm người duyệt" và "hạn riêng mỗi cấp duyệt" có thể tái dùng cho luồng duyệt gia hạn.

### Gaps
- Không xác nhận được Base/AMIS/1Office/FastWork có màn **lịch sử đổi hạn** riêng; khả năng nằm trong nhật ký hoạt động của việc nhưng chưa thấy nguồn.
- Không có công thức "tỷ lệ đúng hạn" cụ thể của sản phẩm nào.

## 3. Nhắc việc: tự động trước hạn / quá hạn, thủ công, báo cáo quá hạn cho quản lý, kênh Zalo / email / app

### Takeaway
Nhắc việc ở các sản phẩm VN chủ yếu qua thông báo trong app/di động và email; Base có mục Reminders gom việc sắp đến hạn và quá hạn theo cửa sổ 7 ngày. **Không tìm thấy sản phẩm nào xác nhận nhắc việc nội bộ qua Zalo ZNS**; Getfly dùng ZNS cho khách hàng (marketing automation), không phải nhắc việc nhân viên.

### Cited Findings
- **Base Reminders:** tab "Important" = việc có hạn trong 7 ngày trước/sau hôm nay; "Today" = đến hạn hôm nay; "Late" = quá hạn chưa xong; "Schedule" = lịch. Chỉ hiện việc giao cho mình; việc phải có hạn hoặc SLA mới được nhắc; số trên biểu tượng = số trong tab Important — [Base Help: Reminders](https://help.base.vn/support/solutions/articles/63000284687-reminders-reminders-of-tasks-to-be-completed)
- **Base Wework:** có cấu hình thông báo email theo dự án/nhóm ("Set up email notifications in projects/teams"); có màn theo dõi tiến độ của nhân viên trực tiếp — [Base Help: Introduction about Base Wework](https://help.base.vn/support/solutions/articles/63000284686-base-wework-introduction-about-base-wework); [How to track the work progress of your direct employees](https://help.base.vn/support/solutions/articles/63000284708-base-wework-how-to-track-the-work-progress-of-your-direct-employees)
- **1Office:** theo dõi tiến độ thời gian thực và **cảnh báo việc/dự án có nguy cơ quá hạn**; AI dự báo rủi ro trễ; cảnh báo khi chi phí vượt ngân sách — [1Office: Project and task management](https://1office.vn/en/cong-viec)
- **FastWork:** app di động có "thông báo, nhắc nhở lịch thực hiện và hoàn thành công việc"; trang không mô tả cơ chế cảnh báo quá hạn cụ thể — [FastWork Help: Tổng quan quản lý công việc](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work+/fastwork-workplace/tong-quan-quan-ly-cong-viec-tren-fastwork)
- **AMIS Công việc:** gửi email công việc theo mẫu tạo sẵn (02/10/2024) — [MISA AMIS: Tính năng AMIS Công việc](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/)
- **Getfly – ZNS:** automation chọn sự kiện kích hoạt (vd. khách vào CRM lần đầu, tạo đơn mới) → "Gửi ZNS" → gửi qua Zalo OA → chọn mẫu — [Getfly Helpdesk: Questions about Automation](https://helpdesk.getfly.vn/web-version/interactive-blocks/questions-about-marketing/questions-about-automation)
- **Getfly:** kết nối Facebook Fanpage và Zalo OA là **tính năng mở rộng, không có trong gói CRM cơ bản** — [Getfly Helpdesk: Questions about Facebook and Zalo](https://helpdesk.getfly.vn/web-version/interactive-blocks/questions-about-facebook-and-zalo)

### Inferences
- Zalo ở các CRM VN là kênh **tới khách** (OA, ZNS theo mẫu duyệt), không phải kênh nhắc việc nội bộ; nhắc nội bộ dựa vào app riêng + email. QLCV-2 có kênh Zalo đã nối thật nên cần tách bạch: nhắc nhân viên khác gửi khách (gửi khách phải trình anh theo CLAUDE.md 2.8).
- Cửa sổ "7 ngày trước/sau" của Base là thiết kế đơn giản cho màn "Cần xử lý".

### Gaps
- Không rõ sản phẩm nào gửi **báo cáo việc quá hạn định kỳ cho quản lý** (email tổng hợp ngày/tuần); chưa thấy nguồn.
- Không rõ có cho đặt mốc nhắc tuỳ chọn (vd. trước 1 ngày, 2 giờ) ở từng việc hay không.

## 4. Phát sinh / yêu cầu thay đổi: đề xuất, phê duyệt nhiều cấp, gắn với đơn hàng / hợp đồng

### Takeaway
Base Request và AMIS Quy trình là hai bộ "đề xuất – phê duyệt" điển hình: nhóm đề xuất có luồng duyệt cấu hình được (thứ tự, theo điều kiện, linh hoạt, quản lý trực tiếp), duyệt/chuyển tiếp/từ chối/trả lại, uỷ quyền khi vắng. Cả hai nối sang phần Công việc (tạo việc trong đề xuất; gửi duyệt từ việc). Chưa thấy nguồn nối đề xuất với **đơn hàng / hợp đồng** cụ thể.

### Cited Findings
- **Base Request – xử lý:** ba cách: Duyệt, Chuyển tiếp, Từ chối — [Base Help: How to solve a request](https://help.base.vn/support/solutions/articles/63000284948-base-request-how-to-solve-a-request); có thêm Trả lại — [Return a request](https://help.base.vn/support/solutions/articles/63000284950-base-request-return-a-request)
- **Base Request – luồng duyệt:** cấu hình theo nhóm đề xuất: thứ tự người duyệt, người duyệt theo điều kiện (cùng nhóm đề xuất nhưng trường hợp khác cần người duyệt khác), người duyệt linh hoạt, quản lý trực tiếp làm người duyệt, đổi luồng duyệt — [Set the order of approvers](https://help.base.vn/support/solutions/articles/63000284890-base-request-how-to-set-the-order-of-approvers-in-a-request-group); [Conditional approvers](https://help.base.vn/support/solutions/articles/63000284880-base-request-how-to-set-up-conditional-approvers); [Flexible approvers](https://help.base.vn/support/solutions/articles/63000284884-base-request-how-to-set-up-flexible-approvers); [Direct manager as approver](https://help.base.vn/support/solutions/articles/63000268684-base-request-how-to-set-up-direct-manager-as-approver); [Change the approval flow](https://help.base.vn/support/solutions/articles/63000284885-base-request-change-the-approval-flow-in-the-request-group)
- **Base Request – uỷ quyền duyệt:** chỉ uỷ quyền cho **một** người; gắn nhiều người thì hệ thống vẫn báo lưu thành công nhưng thực tế không ghi nhận — [Base Help: Delegate request approval](https://help.base.vn/support/solutions/articles/63000284958-base-request-how-to-delegate-request-approval)
- **Base Request – khác:** chuyển nội dung đề xuất sang đề xuất khác; thêm người theo dõi hàng loạt; tạo nhóm đề xuất bằng Excel — [Forward content to another request](https://help.base.vn/support/solutions/articles/63000284945-base-request-forward-the-content-of-this-request-to-another-request); [Add mass followers](https://help.base.vn/support/solutions/articles/63000285777-base-request-add-mass-followers); [Create request group with Excel](https://help.base.vn/support/solutions/articles/63000268678-base-request-create-a-new-request-group-with-excel)
- **AMIS Công việc ↔ AMIS Quy trình (07/01/2025):** gửi duyệt mọi quy trình **trực tiếp từ việc**, không phải mở AMIS Quy trình và nhập lại; dữ liệu việc tự đồng bộ sang lượt chạy quy trình. Bài không mô tả duyệt nhiều cấp — [MISA AMIS: AMIS Công việc kết nối với AMIS Quy trình](https://amis.misa.vn/?p=190169)
- **AMIS – ví dụ gần ngành sản xuất/xây dựng (13/09/2024):** "Quản lý nguồn lực dự án … kết hợp luồng kết nối AMIS Quy trình, gửi duyệt đề xuất cấp – hoàn vật liệu" — [MISA AMIS: Tính năng AMIS Công việc](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/)
- **AMIS Quy trình:** đặt thời hạn xử lý cho từng bước; ghi người duyệt, thời gian, ghi chú cho mỗi thao tác (theo tóm tắt kết quả tìm kiếm trang tính năng AMIS Quy trình) — [MISA AMIS: Tính năng AMIS Quy trình](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-quy-trinh/)

### Inferences
- Mẫu chung: **phát sinh = một loại đề xuất** đi luồng duyệt chung, rồi sinh việc ở phần Công việc. Đề xuất cấp – hoàn vật liệu của AMIS là ví dụ gần nhất với "phát sinh" ở nội thất/nhôm kính.
- Bẫy của Base (gắn nhiều người uỷ quyền vẫn báo thành công) là bài học: kiểm dữ liệu đầu vào, không báo thành công giả.

### Gaps
- Không thấy nguồn mô tả đề xuất phát sinh **gắn với đơn hàng / hợp đồng / báo giá** và tự cập nhật giá trị hợp đồng ở bất kỳ sản phẩm nào.
- Không đọc được chi tiết các "loại luồng duyệt" của Base (bài liệt kê không hiện chi tiết).

## 5. Theo dõi tiến độ: Kanban, Gantt, % hoàn thành, báo cáo tiến độ dự án, dashboard, "việc của tôi"

### Takeaway
Kanban + Gantt + Danh sách + "Việc của tôi" là chuẩn chung. Base có My Tasks, Reminders, tiến độ theo tasklist, mốc, việc phụ thuộc, xuất Gantt ra Excel; FastWork có Board thống kê theo trạng thái (có "chờ đánh giá") và Gantt; 1Office có Gantt tự sinh, Kanban, Listview, dashboard; AMIS có dashboard báo cáo tự tạo.

### Cited Findings
- **Base Wework – My Tasks:** mục "Đang theo dõi" liệt kê việc mình theo dõi, không gồm việc mình giao hoặc được giao — [Base Help: My Tasks](https://help.base.vn/support/solutions/articles/63000284731-base-wework-my-tasks-)
- **Base Wework:** theo dõi tiến độ theo tasklist (cho dự án); báo cáo thành viên, báo cáo hệ thống; xuất Gantt ra Excel; mốc; việc phụ thuộc — [Track work progress by tasklist](https://help.base.vn/support/solutions/articles/63000284707-base-wework-how-to-track-work-progress-by-tasklist-for-projects-); [Introduction about Base Wework](https://help.base.vn/support/solutions/articles/63000284686-base-wework-introduction-about-base-wework); [Setup milestones](https://help.base.vn/support/solutions/articles/63000268595-base-wework-setup-milestones); [Create Dependency Task](https://help.base.vn/support/solutions/articles/63000284695-base-wework-create-dependency-task)
- **1Office:** Gantt, Kanban, Listview; hỗ trợ mô hình Waterfall đến Agile; mỗi việc có chủ, hạn, tiến độ; dashboard và báo cáo tự động; ghi dự toán và chi phí theo hạng mục — [1Office: Project and task management](https://1office.vn/en/cong-viec)
- **1Office – Gantt tự động:** dự án có nhiều việc con, tiến độ hiển thị khi việc đạt tiêu chí; "process node" tự chuyển sang quy trình kế khi việc trước xong (theo tóm tắt kết quả tìm kiếm blog 1Office) — [1Office blog](https://1office.vn/?p=60569)
- **FastWork:** Board thống kê số việc chưa làm, đang làm, **chờ đánh giá**, hoàn thành, tạm dừng, đã huỷ; Gantt hiển thị tên việc, người làm, bắt đầu – kết thúc, tiến độ; tiến độ dự án đánh giá theo thực tế và mốc theo khối lượng; lịch cá nhân theo tháng/tuần/ngày — [FastWork Help: Tổng quan quản lý công việc](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work+/fastwork-workplace/tong-quan-quan-ly-cong-viec-tren-fastwork)
- **AMIS Công việc:** "Dashboard báo cáo tự tạo" – tự dựng dashboard đa chiều từ dữ liệu việc; giao diện mới (13/09/2024) giao việc nhanh, cá nhân hoá màn — [MISA AMIS: Tính năng AMIS Công việc](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/)

### Inferences
- Trạng thái "chờ đánh giá / chờ duyệt kết quả" (FastWork, AMIS) là bước chuẩn giữa "đang làm" và "hoàn thành" — hữu ích cho nghiệm thu lắp đặt.

### Gaps
- Cách tính **% hoàn thành dự án** (theo số việc, theo trọng số, hay nhập tay) không có ở nguồn đã đọc.

## 6. Tích hợp CRM → dự án → sản xuất / kho; quyền xem giữa công ty / chi nhánh

### Takeaway
Nguồn chính thức đã đọc cho thấy tích hợp mạnh nhất là **Công việc ↔ Quy trình / Đề xuất**; còn luồng **CRM (deal) → dự án → sản xuất / kho** tự động thì **không tìm thấy mô tả cụ thể** ở Base, AMIS, 1Office, FastWork, Getfly trong lượt này.

### Cited Findings
- **AMIS Công việc** nối với AMIS Quy trình (gửi duyệt từ việc; quy trình xong tự giao việc), AMIS Văn thư, AMIS Ghi chép (10/09/2024), AMIS Chat — [MISA AMIS: Tính năng AMIS Công việc](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/); [AMIS Công việc kết nối với AMIS Quy trình](https://amis.misa.vn/?p=190169)
- **Base:** Base Request tạo việc trong Wework; Base Office tích hợp Wework — [Create tasks in the request](https://help.base.vn/support/solutions/articles/63000284949-base-request-create-tasks-in-the-request); [Base Office: Integrate Base Wework](https://help.base.vn/support/solutions/articles/63000274814-base-office-integrate-base-wework-tasks-)
- **1Office:** trang Công việc không nhắc tích hợp CRM; có liên kết KPI, OKR, chi phí dự án — [1Office: Project and task management](https://1office.vn/en/cong-viec)
- **Getfly:** quảng bá "12 module mở rộng" (chưa đọc chi tiết) — [Getfly: 12 module mở rộng](https://getfly.vn/en/product/quan-ly-doanh-nghiep-toan-dien-voi-12-module-mo-rong-cua-getfly-crm.html)

### Inferences
- Khoảng trống thị trường (theo nguồn đã đọc): một thẻ đi từ deal sang dự án sang sản xuất/lắp đặt — đúng hướng QLCV-2 đang làm ("một thẻ đi suốt", Sale/PM điều khiển từ deal).

### Gaps
- Quyền xem **giữa công ty / chi nhánh** (đa pháp nhân): không tìm được nguồn ở bất kỳ sản phẩm nào.
- Chưa đọc trang AMIS CRM, Base CRM, Getfly đơn hàng → kho; cần lượt tìm riêng.

## 7. Đặc thù thị trường Việt: Zalo OA / ZNS, ký duyệt điện tử, báo cáo ngày

### Takeaway
Zalo OA/ZNS có mặt ở CRM (Getfly, dạng tính năng mở rộng trả thêm; Bitrix24 có app Zalo OA) để gửi tin cho khách theo sự kiện. Ký duyệt điện tử và báo cáo ngày: không tìm được nguồn chính thức trong lượt này.

### Cited Findings
- **Getfly:** gửi ZNS qua Zalo OA theo mẫu, kích hoạt bởi sự kiện CRM (khách mới, đơn mới) — [Getfly Helpdesk: Automation](https://helpdesk.getfly.vn/web-version/interactive-blocks/questions-about-marketing/questions-about-automation); Zalo OA là tính năng mở rộng ngoài gói cơ bản — [Getfly Helpdesk: Facebook và Zalo](https://helpdesk.getfly.vn/web-version/interactive-blocks/questions-about-facebook-and-zalo)
- **Odoo App Store** có module "Zalo ZNS connector send CRM" cho Odoo 17 (bên thứ ba, chưa đọc) — [Odoo Apps: zalo_zns_connector_send_crm](https://apps.odoo.com/apps/modules/17.0/zalo_zns_connector_send_crm)
- **1Office:** báo cáo tiến độ bằng giọng nói (AI) — [1Office: Project and task management](https://1office.vn/en/cong-viec)

### Inferences
- ZNS cần mẫu đăng ký trước và gắn sự kiện; phù hợp thông báo cho khách (lịch đo, lịch lắp), không phải nhắc nội bộ.

### Gaps
- Ký duyệt điện tử (chữ ký số trong luồng duyệt) ở AMIS/1Office/Base: chưa tìm.
- Báo cáo ngày (daily report) của nhân viên: chưa tìm nguồn chính thức.
- Lark tại VN, Bizfly CRM, Fast ERP, đối tác Odoo VN: không có dữ liệu.
