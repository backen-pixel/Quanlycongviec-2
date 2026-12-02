# Chức năng PM trong phần mềm xây dựng / sửa nhà / dịch vụ hiện trường (Procore, Buildertrend, JobTread, Jobber, ServiceTitan, Housecall Pro)

Ghi chú nghiên cứu, 02/12/2026. Nguồn chủ yếu là trang trợ giúp và trang tính năng chính thức. CoConstruct đã nhập vào Buildertrend nên không tìm riêng. Fieldwire: không tìm được nguồn trong lượt này (xem Gaps).

## 1. Change orders: tạo, định giá, khách ký điện tử, ảnh hưởng tiến độ và ngân sách, ai tạo/duyệt, CO chủ đầu tư và CO thầu phụ

### Takeaway
Procore tách rõ hai dòng: CO với chủ đầu tư (Prime Contract) và CO với thầu phụ (Commitment). Cả hai đi qua "Change Event", có 1–3 tầng (tier), có người duyệt chỉ định (Designated Reviewer) và ký DocuSign. Buildertrend và JobTread đơn giản hơn, hợp với nhà thầu nhỏ: báo giá CO lấy từ ngân sách hoặc mã chi phí, khách ký qua email hoặc cổng khách, có **hạn duyệt (Approval Deadline)**, có duyệt thay khách kèm lý do, và tự lập hoá đơn khi khách duyệt. Không nguồn nào trong lượt này xác nhận CO tự đẩy lịch thi công.

### Cited Findings
**Procore**
- Khi bật Change Events, "phải tạo change event" trước rồi mới tạo CO. Tắt thì chỉ tạo CO. Thường do Procore Admin hoặc PM/Project Engineer quyết bật hay tắt — [Procore Change Orders](https://support.procore.com/products/online/user-guide/project-level/change-orders)
- Số tầng CO đặt theo từng công cụ hợp đồng. Hai tầng: Potential Change Order (PCO) → Prime Contract Change Order. Ba tầng: PCO → Change Order Request (COR) → CO. Commitment cũng có cấu hình tầng riêng — [Create a Prime PCO from a Change Event](https://support.procore.com/products/online/user-guide/project-level/change-events/tutorials/create-a-prime-potential-change-order-from-a-change-event); [Create a Commitment PCO](https://support.procore.com/products/online/user-guide/project-level/commitments/tutorials/create-a-commitment-potential-change-order)
- Ai tạo gì: Tổng thầu tạo Prime Contract CO; chủ đầu tư tạo Prime PCO và duyệt PCCO; Commitment CO do tổng thầu, chủ đầu tư tạo, thầu chuyên ngành tạo cho hợp đồng thầu phụ; thầu chuyên ngành tạo Client Contract CO; chủ đầu tư tạo Funding CO — [Procore Change Orders](https://support.procore.com/products/online/user-guide/project-level/change-orders)
- Quyền: Read Only xem và xuất PDF. Standard chuyển tiếp email, và duyệt hoặc từ chối Commitment CO **chỉ khi là Designated Reviewer**. Admin sửa CO (phải có cả Admin trên Commitments/Prime Contracts) và cấu hình. Có tutorial "Set a Designated Reviewer on a Potential Change Order" — [Procore Change Orders](https://support.procore.com/products/online/user-guide/project-level/change-orders)
- Giao diện CO mới (Modernized Change Orders): chọn các dòng của Change Event rồi tạo hàng loạt PCO cho prime hoặc commitment. Procore điền sẵn tiêu đề, lý do thay đổi, mô tả, tệp đính kèm, dòng Schedule of Values. Có markup ngang (trên từng dòng) và dọc (trên tổng). Nút "Create & Complete with DocuSign". Chỉ CO ở trạng thái Approved mới gửi được sang ERP. CO đang nằm trong COR hoặc package thì không xoá được — [About the Modernized Change Orders Experience](https://v2.support.procore.com/product-manuals/change-orders-project/tutorials/about-the-modernized-change-orders-experience/)
- DocuSign: Procore khuyên chuyển trạng thái sang "Out for Signature" trước khi bấm Complete with DocuSign. Ký đủ chữ ký thì mặc định chuyển sang "Approved", trừ khi có workflow tuỳ biến — [Complete a Prime Contract CO with DocuSign](https://support.procore.com/products/online/user-guide/project-level/prime-contracts/tutorials/complete-a-prime-contract-change-order-with-docusign); [Commitment CO with DocuSign](https://support.procore.com/products/online/user-guide/project-level/commitments/tutorials/complete-a-commitment-change-order-cco-with-docusign)
- Cột "Signature Required" hiện tên người ký khi đã nối DocuSign (thêm 12/05/2025). Trạng thái "Pending - billable" (10/11/2025) cho Claimable Variations: nhà thầu ghi CO chưa duyệt lên hoá đơn — [Procore Change Orders](https://support.procore.com/products/online/user-guide/project-level/change-orders)
- Ghi chú lệch nguồn: một connector DocuSign bên thứ ba nói Commitment CO 3 tầng không hỗ trợ. Đó là giới hạn của connector, không phải tích hợp gốc của Procore — [Fluidlabs Procore for Docusign](https://fluidlabs.com/documentation/procore-for-docusign)

**Buildertrend**
- Có **Approval Deadline**: ngày khách phải duyệt hoặc từ chối, "giúp giữ tiến độ" — [Change Order Overview](https://buildertrend.com/help-article/change-order-overview/); [Change Orders on Mobile](https://buildertrend.com/help-article/change-orders-on-mobile/)
- Khách duyệt qua email, hoặc qua cổng khách nếu đã được mời vào job. Builder duyệt thay khách được (thoả thuận trực tiếp, bằng lời): bấm Approve, ký điện tử, ghi lý do. Hệ thống lưu ai duyệt, lúc nào — [Change Order Overview](https://buildertrend.com/help-article/change-order-overview/)
- Ghi chú ba mức: Internal Notes (nội bộ), Client Notes, Sub/Vendor Notes. Có Client Preview trước khi gửi. Thầu phụ/nhà cung cấp được chọn **tự nhận thông báo khi CO được duyệt**, và chỉ thấy CO trên cổng thầu phụ sau khi duyệt — [Change Order Overview](https://buildertrend.com/help-article/change-order-overview/)
- Dòng CO gắn mã chi phí (cost code) trên budget. Buildertrend khuyên không dùng flat fee vì làm sai job costing. Có lợi nhuận và thuế. Tuỳ chọn "Invoice upon client approval" tự lập và gửi hoá đơn khi khách duyệt — [Change Order Overview](https://buildertrend.com/help-article/change-order-overview/)
- Khách tự gửi "Change Order Requests" từ cổng nếu bật quyền này trong Client Permissions — [Change Order Overview](https://buildertrend.com/help-article/change-order-overview/)
- Hạn CO và hạn lựa chọn (selection) hiện trên Schedule của khách (xem theo tháng, danh sách, Gantt) — [Buildertrend Owner Help Document (tài liệu bên thứ ba dựa trên Buildertrend)](https://cdn.prod.website-files.com/6284db99ad28025f031157dd/629764592c75bb5502a07acc_Buildertrend%20Owner%20Help%20Document%20RFS.pdf)

**JobTread**
- Mọi dòng chi phí của CO lấy thẳng từ budget, không nhập lại. Có thể tự gửi email kèm link CO bản số cho khách. Khách duyệt hoặc từ chối ngay, hệ thống tự ghi lại — [JobTread Change Orders](https://www.jobtread.com/change-orders)
- Duyệt thủ công thì PM bắt buộc ghi lý do và được đính kèm tệp làm bằng chứng — [JobTread Support: Change Orders](https://support.jobtread.com/change-orders)
- Cổng khách có lịch sử thay đổi của tài liệu (CO…) — [JobTread Customer Portals](https://www.jobtread.com/customer-portals)

### Inferences
- Với công ty tủ bếp / nhôm kính, "CO với khách" giống Prime CO, còn "CO với xưởng gia công ngoài hoặc đội lắp thuê" giống Commitment CO. Procore dùng một Change Event làm gốc rồi tách ra hai phía, nhờ vậy giá bán thêm cho khách và chi phí trả thêm cho thầu phụ đi cùng nhau, xem được biên lãi trên từng thay đổi.
- Ba mẫu chung, đáng học: (a) hạn duyệt CO hiện trên lịch; (b) duyệt thay khách phải kèm lý do và bằng chứng (hợp với văn hoá chốt qua Zalo/điện thoại); (c) CO duyệt xong thì tự báo thầu phụ và tự lập hoá đơn.

### Gaps
- Không nguồn nào trong lượt này xác nhận trường "schedule impact (số ngày)" trên CO của Procore, hay việc CO đã duyệt tự đẩy lịch. Trang tổng quan Procore không nói tới. Buildertrend và JobTread cũng không nói.
- Variance tracking riêng cho CO (variance code, so dự toán và thực tế): chưa thấy tài liệu cụ thể trong lượt này.
- Gói giá (premium) của từng công cụ CO: chưa xác minh.

## 2. Selections / allowances và ảnh hưởng của lựa chọn trễ tới hạn

### Takeaway
Buildertrend có quy trình chọn vật liệu đầy đủ nhất: các phương án (Option) có hạn (Due Date), khách chọn và ký điện tử trên cổng, allowance tự cập nhật vào budget. Theo trang tính năng, lựa chọn có thể nối với hạng mục lịch để chọn xong mới làm việc phụ thuộc. Tài liệu trợ giúp không mô tả chuyện gì xảy ra khi khách chọn trễ (không thấy cờ quá hạn hay tự dời lịch). JobTread cũng có lựa chọn kèm ảnh và giá.

### Cited Findings
- Option mới lưu ở trạng thái **Draft** (chỉ nội bộ thấy). Bấm **Send** thì chuyển sang **Pending** và hiện trên cổng khách. **Recall** đưa về Draft. Option đã Approved hoặc Declined không chuyển nhóm được — [Selections & Allowances Overview](https://buildertrend.com/help-article/selections-and-allowances-overview/)
- Mỗi Option có **Due Date** hiện trên thẻ Gallery, sửa hàng loạt được — [Selections & Allowances Overview](https://buildertrend.com/help-article/selections-and-allowances-overview/)
- Khách chọn hoặc từ chối trên cổng, xem lại ở màn "Needs confirmation", rồi "Confirm and sign". Một chữ ký duyệt được nhiều Option. Chữ ký và lịch sử ghi vào Activity Log — [Selections & Allowances Overview](https://buildertrend.com/help-article/selections-and-allowances-overview/)
- Duyệt Option thì Allowance cập nhật trong Selections và Job Costing Budget (chi phí đã sửa, số còn lại, allowance gốc). Vượt allowance thì phần vượt hiện trong revised cost. Thấp hơn thì builder đánh dấu allowance "complete" để chốt giá cuối. Option đã duyệt giữ giá có thuế dù thuế suất job đổi sau đó — [Selections & Allowances Overview](https://buildertrend.com/help-article/selections-and-allowances-overview/)
- Allowance tạo từ CO ở trạng thái "Pending Change Order" tới khi CO được duyệt hoặc từ chối. Từ chối thì allowance bị gỡ khỏi Selections — [Selections & Allowances Overview](https://buildertrend.com/help-article/selections-and-allowances-overview/)
- Option đã duyệt đưa thẳng vào Purchase Order được. Thầu phụ/nhà cung cấp không thấy luồng bình luận của Option — [Selections & Allowances Overview](https://buildertrend.com/help-article/selections-and-allowances-overview/)
- Trang tính năng: selection nối với schedule item để xong trước khi việc phụ thuộc bắt đầu — [Construction Selections Software](https://buildertrend.com/project-management/construction-selections-software/)
- JobTread: khách chọn trong các phương án nhà thầu đưa ra, mỗi phương án có ảnh, mô tả, giá — [JobTread Change Orders](https://www.jobtread.com/change-orders)

### Inferences
- Với tủ bếp và nhôm kính, "selection" tương ứng việc chốt màu cánh, mặt đá, phụ kiện, hệ nhôm, loại kính. Chốt trễ thì xưởng không ra lệnh sản xuất được. Mẫu đáng làm: hạn chốt của mỗi lựa chọn tính lùi từ ngày bắt đầu sản xuất, hiện trên lịch, quá hạn thì ghi chậm do khách (nối với mục 7).
- Mẫu "Option duyệt → PO" khớp luồng chốt vật tư → đặt hàng nhà cung cấp.

### Gaps
- Tài liệu trợ giúp Buildertrend không mô tả cờ quá hạn, nhắc tự động, hay tự dời lịch khi khách chọn trễ. Câu "nối với schedule item" chỉ có ở trang marketing.
- Chưa tìm được tài liệu selections của Procore (Procore không nhắm mảng nhà ở).

## 3. Lập lịch: Gantt, baseline và thực tế, dời lịch, phụ thuộc, báo thầu phụ/đội khi lịch đổi, bảng điều phối, lịch lắp đặt

### Takeaway
Buildertrend và JobTread có Gantt kèm phụ thuộc, baseline, và cơ chế "soạn riêng rồi công bố" (Offline/Online, auto-publish) để không gửi thông báo lung tung khi đang sửa. Buildertrend ghi mỗi lần dời lịch kèm **Shift Reason / Shift Notes**. ServiceTitan và Jobber thiên về điều phối kỹ thuật viên theo ngày: dispatch board, khung giờ đến (arrival window), lý do tạm giữ (hold reason).

### Cited Findings
**Buildertrend**
- Gantt: kéo nối predecessor. Hỗ trợ Finish-to-Start và Start-to-Start, lead/lag (ví dụ lag −1 ngày). Predecessor dời thì successor tự dời — [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/)
- Baseline: bấm "Set Baseline" khi lịch ban đầu xong. Sau đó thấy ngày bắt đầu dự kiến và thực tế, thời lượng, độ trượt (slip) — [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/); [Advanced Scheduling Overview](https://buildertrend.com/help-article/advanced-schedule-overview/)
- Thay đổi sau baseline ghi thành **shift**. Ở chế độ Online thì báo được cho người được giao, ghi "Shift Reason" và "Shift Notes". Mỗi hạng mục có tab Shifts lưu lịch sử. Schedule history ghi ai đổi, khi nào, vì sao, và ảnh hưởng tới việc liên quan — [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/)
- Offline ẩn lịch với khách, thầu phụ và tắt thông báo. Online thì người có quyền thấy và nhận thông báo. Ghi chú có bốn mức: All, Internal, Sub, Client — [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/)
- Workday Exception: ngày lễ, nghỉ, làm bù. Đổi tuần làm việc của job đang chạy có thể dời các hạng mục — [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/); [Project Management Settings](https://helpcenter.buildertrend.net/s/article/Project-Management-Settings)
- Confirmation request: gửi email cho thầu phụ/nhà cung cấp để nhận hoặc từ chối hạng mục được giao, theo dõi ở tab Confirmations của schedule item. Thầu phụ bật được thông báo xung đột lịch (schedule conflict) trên thẻ liên hệ — [Schedule Overview (help center)](https://helpcenter.buildertrend.net/s/article/Schedule-Overview) (theo tóm tắt kết quả tìm kiếm; trang buildertrend.com tải về không thấy đoạn này)
- Nhận xét bên thứ ba: thầu phụ có thể nhận nhiều thông báo với ngày khác nhau khi các việc nối nhau dời lúc đang sửa. Lời khuyên là chuyển Offline khi sửa. Help center không mô tả lookahead 2–3 tuần hay cảnh báo trùng lịch — [ProjectManager: Buildertrend alternatives (đối thủ, có thiên lệch)](https://www.projectmanager.com/blog/buildertrend-alternatives-scheduling)

**JobTread**
- Lên lịch thẳng trên Gantt, kéo để đổi thời lượng. Có dependency/predecessor. Nhân bản job thì copy lịch, thời lượng, phụ thuộc. Bản 2025 thêm "Lock All New Dependencies" để giữ khoảng đệm — [JobTread Tasks & Scheduling](https://www.jobtread.com/tasks-and-scheduling); [Product Updates](https://www.jobtread.com/product-updates-3)
- Thông báo lịch theo yêu cầu (19/09/2024): nút chuông gửi một tin gom các thay đổi cho người được giao sau khi lưu, có nút "notify assignees". Gửi qua email hoặc push tuỳ cài đặt từng người — [On-demand schedule notifications](https://www.jobtread.com/product-updates/2024-09-19-on-demand-schedule-notifications)
- Tắt auto-publish để soạn lịch riêng. Bấm publish thì vừa báo người được giao vừa **đặt baseline** — [JobTread Product Updates](https://www.jobtread.com/product-updates-3)
- Kéo thả trên lịch (calendar) — cập nhật 19/01/2026 — [Drag & drop on calendar](https://jobtread.com/product-updates/2026-01-19-drag-drop-on-calendar)
- Critical path: một bài cũ của JobTread ghi là "sẽ có". Trang so sánh của TeamGantt (đối thủ) nói chưa có. Chưa xác nhận được — [JobTread Tasks & Scheduling blog](https://www.jobtread.com/blog/tasks-and-scheduling); [TeamGantt vs JobTread](https://www.teamgantt.com/compare/jobtread)

**ServiceTitan (dịch vụ hiện trường)**
- Dispatch board theo ngày và tuần. Màu và biểu tượng cho trạng thái Confirmed, Dispatched, Working (Arrived), Done — [Dispatching icon and alert glossary](https://help.servicetitan.com/v1/docs/dispatching-icon-and-alert-glossary.md); [Use the new daily and weekly dispatch board](https://help.servicetitan.com/v1/docs/use-the-new-daily-and-weekly-dispatch-board)
- Arrival window cài sẵn để đặt lịch nhanh. Arrival window không đổi vị trí job trên board (xếp theo giờ bắt đầu) — [Dispatch & Track Your Technicians](https://help.servicetitan.com/docs/dispatch-track-your-technicians)
- Tạm giữ job phải chọn hold reason (cấu hình ở Settings > Operations > Cancel and Hold Reasons). Job chuyển sang tab Hold trong Jobs Tray. Bản phát hành gần đây hiện lý do và bình luận trên lịch hẹn — [Dispatch & Track Your Technicians](https://help.servicetitan.com/docs/dispatch-track-your-technicians); [ST-76.1 Release Notes](https://help.servicetitan.com/release-hub/docs/st-76-1-commercial-service-and-replacement-release-notes)
- Lập đội (crew) cho dự án dài: vai Foreman/Apprentice, thấy chỗ trống và chồng lịch theo tuần. Lịch hẹn dài hơn 30 ngày không hiện ổn định trên board, nên đặt mỗi ngày một lịch hẹn — [Dispatch & Track Your Technicians](https://help.servicetitan.com/docs/dispatch-track-your-technicians)

### Inferences
- Lịch lắp đặt tủ bếp / nhôm kính nằm giữa hai kiểu: cần Gantt mức dự án (đo → thiết kế → sản xuất → giao → lắp), và cần bảng điều phối theo ngày cho đội lắp (kiểu ServiceTitan). Mẫu "lịch hẹn nhiều ngày thì tách mỗi ngày một lịch" của ServiceTitan hợp với lắp nhiều ngày.
- "Shift reason" bắt buộc khi dời lịch sau baseline là cách rẻ nhất để có dữ liệu nguyên nhân chậm (nối với mục 7).
- Cơ chế "soạn riêng rồi công bố" tránh spam thông báo cho đội lắp và khách.

### Gaps
- Procore Schedule tool (Gantt, lookahead, nhập từ MS Project/P6): lượt tìm này không trả về tài liệu.
- Fieldwire: không có nguồn.
- Jobber dispatch / route optimization: kết quả không nói rõ.

## 4. Giao việc cho nhân viên và thầu phụ (cổng thầu phụ), to-do có checklist, daily log, punch list, RFI

### Takeaway
Cả ba phần mềm xây dựng đều có to-do kèm checklist, daily log, và cách cho thầu phụ thấy phần việc của mình. Procore làm punch list chặt nhất: có người giữ bóng (Ball in Court), hạn phản hồi mặc định, và trạng thái "Ready for Review" trước khi đóng.

### Cited Findings
- Buildertrend To-do: tiêu đề, mô tả, checklist (việc con), hạn, độ ưu tiên, đính kèm — [Navigating Project Management](https://buildertrend.com/help-article/navigating-project-management/)
- Buildertrend Daily Log để báo tiến độ công trường. Sau khi lưu thì gắn to-do, bình luận hoặc RFI vào log — [Navigating Project Management](https://buildertrend.com/help-article/navigating-project-management/)
- Cổng thầu phụ Buildertrend: thầu phụ thấy CO sau khi duyệt, thấy bảo hành được giao và nhập lịch hẹn. Ghi chú lịch có mức "Sub" — [Change Order Overview](https://buildertrend.com/help-article/change-order-overview/); [Warranty Overview](https://buildertrend.com/help-article/warranty-overview/); [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/)
- Procore Punch List: phần Item Workflow hiện Creator, Punch Manager, Ball in Court. Email viền cam nghĩa là "đang ở bạn, cần xử lý" — [About Punch List Emails](https://support.procore.com/products/online/user-guide/project-level/punch-list/tutorials/about-punch-list-emails)
- Procore Punch: item quá hạn khi việc chưa xong lúc đang ở trạng thái Work Required hoặc Work Not Accepted. Item vẫn quá hạn tới khi mọi người được giao đánh dấu "Ready for Review" — [What is the Punch List Workflow?](https://support.procore.com/faq/what-is-the-punch-list-work-flow)
- Procore Daily Log: Collaborator (thầu phụ) tạo được mục "pending" nếu có quyền "Collaborator Entry Only", tổng thầu duyệt sau — [Create Delay Entries](https://support.procore.com/products/online/user-guide/project-level/daily-log/tutorials/create-delay-entries)
- JobTread: xem việc được giao cho mình hoặc người khác trên mọi job. Có To-Do Lists (06/09/2024). Có Recurring Tasks & To-Dos (08/2025, chưa xem được chi tiết). Cổng khách chỉ hiện được các task giao cho khách — [JobTread Tasks & Scheduling](https://www.jobtread.com/tasks-and-scheduling); [To-Do Lists](https://www.jobtread.com/product-updates/2024-09-06-to-do-lists); [JobTread Customer Portals](https://www.jobtread.com/customer-portals)
- Housecall Pro Notification Center (nội bộ): báo task được giao, task sắp đến hạn — [Notification Center](https://help.housecallpro.com/en/articles/9270072-notification-center)

### Inferences
- "Ball in Court" (đang chờ ai) là khái niệm gọn để biết việc kẹt ở đâu. Với lắp đặt, một lỗi sau lắp (cánh lệch, kính nứt) cần biết đang chờ xưởng, đội lắp hay khách.
- Thầu phụ ghi daily log ở trạng thái "pending" chờ duyệt là mẫu tốt cho đội lắp thuê ngoài.

### Gaps
- RFI của Procore và Buildertrend: không có tài liệu chi tiết trong lượt này (chỉ biết Buildertrend gắn RFI vào daily log).
- Daily log của JobTread: chỉ có mô tả của bên thứ ba và đối thủ.

## 5. Nhắc việc và thông báo: to-do quá hạn, xác nhận lịch với thầu phụ, nhắc lịch hẹn cho khách (SMS), leo thang

### Takeaway
Nhóm dịch vụ hiện trường (Jobber, Housecall Pro, ServiceTitan) mạnh ở nhắc khách qua SMS/email: nhắc lịch, tin "On my way", tự nhắc duyệt báo giá. Nhóm xây dựng mạnh ở xác nhận lịch với thầu phụ (Buildertrend Confirmation) và email quá hạn (Procore Punch). Không nguồn nào mô tả leo thang nhiều cấp tự động.

### Cited Findings
- Jobber: nhắc lịch qua SMS, email hoặc cả hai, **chỉ có ở một số gói**. SMS chỉ ở Mỹ, Anh, Canada. Nhắc tự động theo lịch hoặc gửi tay. Cần tới 1 giờ để xếp hàng gửi. Lịch "cả ngày" không có giờ nên không gửi SMS nhắc — [Jobber Help: reminders](https://help.getjobber.com/hc/en-us/articles/360033608974); [Customer communication](https://www.getjobber.com/features/customer-communication/)
- Jobber "On my way": mở lịch hẹn, bấm On my way, chọn người nhận và số phút. Tin có link xem chi tiết trong Client Hub, kèm tên thợ được giao. Có xem trước nội dung — [Jobber Help](https://help.getjobber.com/hc/en-us/articles/7297135528855)
- Jobber Client Hub: khách duyệt hoặc yêu cầu sửa báo giá online. Jobber tự gửi email/SMS nhắc khách duyệt báo giá (quote follow-ups) — [Client Hub](https://www.getjobber.com/client-hub/); [Customer communication management](https://getjobber.com/features/customer-communication-management/)
- Housecall Pro: nhắc job qua email và SMS là hai công tắc riêng, mỗi cái có thời điểm riêng (ví dụ SMS trước 1 ngày, email trước 1 tuần). Bài này ghi "early alpha". Có sáu loại thông báo tự động gửi khách — [Job reminders by email on your schedule](https://help.housecallpro.com/en/articles/16546734-job-reminders-by-email-on-your-schedule); [What job notifications will my customers receive](https://help.housecallpro.com/notifications/what-job-notifications-will-my-customers-receive)
- ServiceTitan: có thông báo điều phối tự động (dispatch notifications), cấu hình cạnh hold/cancel reasons — [Dispatch & Track Your Technicians](https://help.servicetitan.com/docs/dispatch-track-your-technicians)
- Buildertrend: confirmation request gửi thầu phụ để nhận hoặc từ chối hạng mục lịch. Thông báo lịch chỉ gửi khi lịch Online — [Schedule Overview (help center)](https://helpcenter.buildertrend.net/s/article/Schedule-Overview); [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/)
- Procore Punch: hạn phản hồi mặc định 3 ngày. Bật được email quá hạn cho người được giao. Có email gom nhiều item quá hạn — [About Punch List Emails](https://support.procore.com/products/online/user-guide/project-level/punch-list/tutorials/about-punch-list-emails); [Punch List process (mẫu cấu hình của khách hàng Procore)](https://support.procore.com/tc/Demo_Construction/Procore_Process_Database/Punch_List)
- Procore Daily Log có "action-oriented emails". Admin của Directory bật được email báo Delay cho người khác — [Why Do I Receive Action-Oriented Emails for Daily Logs?](https://support.procore.com/faq/why-do-i-receive-action-oriented-emails-for-daily-logs); [Create Delay Entries](https://support.procore.com/products/online/user-guide/project-level/daily-log/tutorials/create-delay-entries)
- JobTread: thông báo tuỳ biến và nhắc theo thời gian, gửi In-App, Email hoặc Push — [On-demand schedule notifications](https://www.jobtread.com/product-updates/2024-09-19-on-demand-schedule-notifications)

### Inferences
- Ở Việt Nam, kênh tương đương SMS là Zalo (repo đã nối Zalo thật). Theo CLAUDE.md, AI gửi tin cho khách phải trình anh, nên nhắc khách tự động cần quyết định riêng.
- Nhắc "On my way" kèm link xem tên thợ là tính năng rẻ, khách thấy rõ, hợp với đội lắp.

### Gaps
- Leo thang (escalation) khi to-do quá hạn mà không ai xử lý: không nguồn nào mô tả.
- Chi tiết nhắc lịch hẹn qua SMS của ServiceTitan (thời điểm, mẫu tin): không tìm được.
- Gói nào của Buildertrend/JobTread có SMS: chưa xác minh.

## 6. Tiến độ và minh bạch: dashboard, % hoàn thành, ảnh, cổng khách, bảo hành / phiếu dịch vụ sau bàn giao, ký bàn giao

### Takeaway
Cổng khách là điểm chung: khách xem lịch, duyệt CO, chọn vật liệu, gửi yêu cầu bảo hành. Buildertrend làm bảo hành kỹ: phiếu có Service Coordinator, lịch hẹn mà thầu phụ và khách cùng xác nhận, và phản hồi của khách sau khi sửa (đây là hình thức "ký nghiệm thu" của bảo hành).

### Cited Findings
- Buildertrend Warranty: nhân viên tạo phiếu trên web hoặc app. Khách gửi qua cổng, hoặc builder gửi thay. Thầu phụ không tạo phiếu, chỉ cập nhật phiếu được giao và nhập lịch — [Warranty Overview](https://buildertrend.com/help-article/warranty-overview/)
- Trường của phiếu: Claim #, Title, Category, Priority, Problem Description, Internal Comments, Service Coordinator, Classification (loại bảo hành), Added Cost, Show Client, Orig. Item/User (ai làm hạng mục gốc), Follow-Up Date, Attachments — [Warranty Overview](https://buildertrend.com/help-article/warranty-overview/)
- Lịch hẹn bảo hành giao cho nhân viên hoặc thầu phụ, hiện trạng thái chấp nhận của từng bên. Khách được yêu cầu xác nhận nếu bật Show Client. Sau hẹn, phản hồi và bình luận của khách hiện kèm ngày. Builder nhập thay được (Builder Override) — [Warranty Overview](https://buildertrend.com/help-article/warranty-overview/); [Warranty on Mobile](https://buildertrend.com/help-article/warranty-on-mobile/)
- JobTread Customer Portal: khách thấy toàn bộ lịch, chỉ các phase, hoặc chỉ task giao cho họ. Có lịch sử thay đổi tài liệu. Theo một trang so sánh bên thứ ba, không giới hạn người dùng cổng — [JobTread Customer Portals](https://www.jobtread.com/customer-portals); [Support: Customer Portals](https://support.jobtread.com/customer-portals)
- Buildertrend cổng khách: xem lịch, duyệt CO, chọn vật liệu, gửi bảo hành — [Construction Client Portal](https://buildertrend.com/communication/construction-client-portal/); [Client Portal FAQs](https://buildertrend.com/help-article/client-portal-faqs/)
- Jobber Client Hub: khách xem chi tiết lịch hẹn kèm thợ, duyệt báo giá — [Client Hub](https://www.getjobber.com/client-hub/)

### Inferences
- Trường "Orig. Item/User" trong phiếu bảo hành Buildertrend (ai làm hạng mục gốc) giúp truy trách nhiệm về xưởng hoặc đội lắp cụ thể. Hợp với tủ bếp / nhôm kính, nơi lỗi có thể từ sản xuất hoặc từ lắp.

### Gaps
- Dashboard % hoàn thành theo job, và ký bàn giao cuối công trình (handover sign-off): không có tài liệu cụ thể trong lượt này cho cả 6 sản phẩm.
- Ảnh tiến độ (photo timeline) của Procore/Buildertrend: chưa tìm.

## 7. Theo dõi chậm trễ: lý do, bên gây chậm (khách / nội bộ / bên thứ ba), yêu cầu gia hạn

### Takeaway
Không sản phẩm nào trong lượt này có trường "bên chịu trách nhiệm chậm" dựng sẵn. Procore có Delay Log trong Daily Log, với loại chậm (Delay Type) tuỳ biến và trường Company. Buildertrend có Shift Reason khi dời lịch. ServiceTitan có Hold Reason. Phần lớn nhà thầu tự mã hoá bên chịu trách nhiệm qua danh mục loại chậm.

### Cited Findings
- Procore Delay entry: Company, Delay Type (tuỳ biến, bật/tắt được), Start/End Time, Duration (giờ, tự tính), Location (nhiều tầng), Comments (bắt buộc hay không tuỳ cài đặt), Attachments. Không giới hạn số mục mỗi ngày. Chậm quá 24 giờ phải nhập riêng cho từng ngày — [Create Delay Entries](https://support.procore.com/products/online/user-guide/project-level/daily-log/tutorials/create-delay-entries)
- Báo cáo Delay Log làm được bằng custom report ở cấp dự án và công ty. Nhật ký thay đổi dữ liệu 360 Reporting có trường "Daily Log Delay: Cost Code" — [Procore Community: Delays report](https://community.procore.com/s/question/0D58V00007r6EUFSA2/how-to-generate-a-delays-report); [360 Reporting Data Change Log](https://support.procore.com/products/online/user-guide/project-level/reports/360-reporting-data-change-log). Trang Create Delay Entries không nhắc cost code, nên hai nguồn lệch nhau.
- Một bài trên cộng đồng Procore (khoảng 2024) nói không có báo cáo chậm dựng sẵn nối với lịch. Nhà thầu theo dõi ở nơi khác rồi gõ vào daily log. Có thể đã cũ — [Procore Community](https://community.procore.com/s/question/0D58V00007r6EUFSA2/how-to-generate-a-delays-report)
- Buildertrend: mỗi lần dời lịch sau baseline ghi "Shift Reason" và "Shift Notes", có tab Shifts và lịch sử ai đổi, vì sao — [Schedule Overview](https://buildertrend.com/help-article/schedule-overview/)
- ServiceTitan: tạm giữ job bắt buộc chọn hold reason (danh mục do công ty cấu hình), hiện lý do và bình luận trên lịch hẹn — [Dispatch & Track Your Technicians](https://help.servicetitan.com/docs/dispatch-track-your-technicians); [ST-76.1 Release Notes](https://help.servicetitan.com/release-hub/docs/st-76-1-commercial-service-and-replacement-release-notes)
- Ví dụ quy trình nội bộ của một nhà thầu: chỉ huy trưởng ghi hạng mục đường găng bị ảnh hưởng vào phần comment của mục chậm do thời tiết (cách làm tay khi không có trường riêng) — [Weather Delays policy](http://www.carter-carter-manuals.net/polproc/1/en/topic/weather-delay)

### Inferences
- Mẫu tối thiểu, rẻ: danh mục lý do chậm có cột "bên chịu" (khách / nội bộ / nhà cung cấp / thời tiết). Bắt chọn khi dời mốc sau baseline (kiểu Shift Reason) hoặc khi tạm giữ việc (kiểu Hold Reason). Số ngày chậm tính từ baseline. Theo CLAUDE.md, hạn gốc là bất biến, nên mẫu "baseline + shift có lý do" khớp.
- Gia hạn (extension of time) có thể làm như một loại CO có trường số ngày, cần khách ký.

### Gaps
- Extension of Time claim dựng sẵn: không thấy ở cả 6 sản phẩm trong lượt này. Procore có thể có qua Change Events hoặc custom field, nhưng chưa xác minh.
- Trường "responsible party" gốc trên delay của Procore: không xác nhận được.
