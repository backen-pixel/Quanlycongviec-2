# Chức năng quản lý dự án (PM) trong các ERP lớn: Odoo, ERPNext, D365 Project Operations, SAP Business One, Acumatica

Phạm vi: dự án làm theo đơn và lắp tại công trình (tủ bếp, nhôm kính, nội thất). Ghi chú ngày 02/12/2026. Tên chức năng giữ nguyên tiếng Anh như trong sản phẩm.
Ghi chú chung về nguồn: tài liệu chính hãng (odoo.com/documentation 19.0, docs.frappe.io, learn.microsoft.com, help.sap.com) được ưu tiên. Chỗ nào chỉ có blog hoặc diễn đàn thì ghi rõ. Nhiều trang tài liệu Odoo 19 dài hơn 100.000 ký tự nên công cụ đọc bị cắt đuôi; phần bị cắt được ghi ở mục Gaps.

## 1. Giao việc (tạo, giao người, mẫu theo giai đoạn, việc con, giao hàng loạt, giao cho người ngoài công ty)

### Takeaway
Odoo có bộ giao việc đầy đủ nhất: nhiều người nhận một việc, việc con, việc lặp, mẫu dự án có "Project Roles" để chia việc theo vai khi tạo dự án, và cho người ngoài (portal) sửa việc họ theo dõi. ERPNext có Task với việc cha–con (Is Group / Parent Task) và Project Template. D365 giao việc cho nhà thầu phụ bằng cách biến họ thành "bookable resource". SAP B1 chia dự án thành dự án con và giai đoạn.

### Cited Findings
**Odoo 19 (Project)**
- Tạo việc: nút + trên Kanban (vào cột đầu hoặc đúng cột giai đoạn), nút New ở list/Gantt; tạo từ email qua "Create tasks by sending an email to" (người gửi thành Customer, lọc người gửi bằng "Accept Emails From"); có cả tạo từ form website. — [Odoo 19: Task creation](https://www.odoo.com/documentation/19.0/applications/services/project/tasks/task_creation.html)
- Trường của việc: "Assignees" (nhiều người), Tags, Priority (ngôi sao), Deadline, "Allocated Time" (giờ dự kiến, đối chiếu timesheet), Customer và "Sales Order Item" (chỉ ở dự án tính tiền). Gõ nhanh trong tiêu đề: `#tag`, `@user`, `!` ưu tiên cao, `5h` giờ dự kiến. — [Odoo 19: Task creation](https://www.odoo.com/documentation/19.0/applications/services/project/tasks/task_creation.html)
- Có các trang riêng: Task stages and statuses, Recurring tasks, Sub-tasks, Task dependencies. — [Odoo 19: Task management](https://www.odoo.com/documentation/19.0/applications/services/project/tasks.html)
- Project templates: biến một dự án thành mẫu sẽ chép giai đoạn, việc, việc con và cấu hình (trạng thái, người nhận); KHÔNG chép ngày kế hoạch. Dự án gốc bị lưu trữ khi chuyển thành mẫu. Sửa mẫu không ảnh hưởng dự án đã tạo. — [Odoo 19: Project templates](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_templates.html)
- "Project Roles" trên việc của mẫu: khi tạo dự án từ mẫu, gán người cho từng vai thì các việc tương ứng tự giao cho họ (giao hàng loạt theo vai). Mẫu lưu độ lệch từ ngày bắt đầu dự án tới việc đầu; ngày kết thúc việc tính bằng thuật toán lập lịch có xét phụ thuộc, lịch rảnh và nghỉ phép. — [Odoo 19: Project templates](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_templates.html)
- Người ngoài công ty (portal): ba mức quyền cho collaborator: "Read", "Edit with limited access" (chỉ sửa việc mình theo dõi), "Edit" (sửa mọi việc). Phải chọn visibility "Invited portal users and all internal users (public)" rồi bấm "Share Project"; thu hồi bằng biểu tượng thùng rác. Mặc định portal user chỉ thấy việc mình follow. — [Odoo 19: Project management](https://www.odoo.com/documentation/19.0/applications/services/project/project_management.html)
- Diễn đàn Odoo (17.4) khuyên: muốn cho người ngoài truy cập đúng vài việc thì thêm họ làm follower của các việc đó. — [Odoo forum](https://www.odoo.com/forum/help-1/how-can-i-share-my-projects-with-portal-users-odoo-174-258703)

**ERPNext / Frappe (Projects)**
- Task có: Subject, Project, Status (Open, Working, Overdue, Pending Review, Completed, Cancelled), Priority (Low/Medium/High/Urgent), Expected Start Date, Expected End Date, Expected Time, Progress (%), "Is Group" (việc cha), "Parent Task" (việc con), "Dependent Tasks", "Is Milestone", "Weight". — [ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)
- Project Template: "chuỗi việc định sẵn theo lịch", tự đổ vào dự án mới; với việc từ mẫu, Begin + Duration tính ngày bắt đầu/kết thúc và bỏ qua ngày nghỉ công ty. — [ERPNext v13: Project Template](https://docs.frappe.io/erpnext/v13/user/manual/en/projects/project-template); [ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)
- Dự án tạo được từ Sales Order; từ dashboard dự án tạo Task, Timesheet, Purchase Order vật tư. — [Frappe: Projects getting started](https://docs.frappe.io/erpnext/projects/introduction/getting-started)

**D365 Project Operations**
- Nhà thầu phụ: tạo "Subcontract lines for time" để mua giờ của nhà cung cấp; số lượng đặt dùng để cảnh báo khi PM dùng quá công suất; ngày kết thúc yêu cầu cũng sinh cảnh báo. — [MS Learn: Subcontract lines for time](https://learn.microsoft.com/en-us/dynamics365/project-operations/pro/subcontracting/subcontract-line-time)
- Giao thành viên đội cho nhà thầu phụ: cả thành viên chưa có người (generic resource) và đã có người (named resource). — [MS Learn: Subcontracting project team members](https://learn.microsoft.com/en-us/dynamics365/project-operations/pro/subcontracting/subcontracting-project-team-members)
- Người của nhà thầu phụ thành "bookable resource" kiểu contact gắn tài khoản nhà cung cấp; kiểu user cần license nếu phải tự nhập giờ. — [MS Learn: Subcontractors as bookable resources](https://learn.microsoft.com/id-id/dynamics365/project-operations/pro/subcontracting/subcontractors-as-bookable-resources)

**SAP Business One (Project Management)**
- Dự án chia nhiều cấp dự án con (subproject) lồng nhau; 5 giai đoạn mặc định (Conception/Initiation, Definition/Planning, Launch/Execution, Performance and Control, Finishing), đổi tên/thêm/bớt được. — [Innormax/SAP guide: How to Work with Project Management in SAP B1 9.3 (PDF)](https://innormax.com/wp-content/uploads/2021/11/How_to_Work_with_Project_Management_in_SAP_Business_One_9.3.pdf); [SAP SDK Help: ProjectManagementService](https://help.sap.com/doc/089315d8d0f8475a9fc84fb919b501a3/10.0/en-US/SDKHelp/SAPbobsCOM~ProjectManagementService.html)

### Inferences
- Mẫu Odoo "Project Roles" khớp nhất với nhu cầu "mỗi giai đoạn có bộ việc mẫu, giao theo vai (đo, thiết kế, sản xuất, lắp)". QLCV-2 nên giao theo vai, không theo người cố định trong mẫu.
- Cả Odoo lẫn D365 đều coi người ngoài công ty là "người được mời vào dự án" (portal/collaborator hoặc bookable resource), không phải nhân viên. Quyền mặc định hẹp (chỉ việc mình theo dõi).

### Gaps
- Không đọc được phần Odoo về followers trên việc, giao hàng loạt từ list view (Odoo cho sửa hàng loạt trong list, nhưng chưa có nguồn trong lượt này).
- ERPNext: trang Task không nói "Assigned To"/Assignment Rule; chưa có nguồn cho giao việc tự động (Assignment Rule) và cho portal user của Project.
- SAP B1: chưa có nguồn chi tiết về giao việc cho người (Owner/Responsible trên stage).

## 2. Phát sinh (change order / variation)

### Takeaway
Chỉ Acumatica (Construction) có quy trình phát sinh hoàn chỉnh: Change Request → Change Order, ảnh hưởng ngân sách doanh thu, ngân sách chi phí và hợp đồng thầu phụ. D365 Project Operations mới có "Change Order Management" (preview công bố từ 30/09/2026). Odoo, ERPNext, SAP B1 không có đối tượng phát sinh riêng; làm bằng sửa/thêm dòng đơn bán hoặc đơn bán mới.

### Cited Findings
- Acumatica: Change Request (có tab Estimate) được duyệt rồi gom vào Change Order; Change Order có tab Commitments để chọn subcontract và nhập số tăng/giảm, rồi bỏ hold và release. — [Acumatica Community](https://community.acumatica.com/construction-120/change-requests-added-to-subcontract-commitment-7640)
- Acumatica: Change Order là tài liệu để phân tích lãi và lưu vết thay đổi ngân sách doanh thu, cam kết (commitments) và chi phí ngân sách; giảm cam kết với nhà cung cấp bằng change order âm. — [Acumatica: Construction change management](https://www.acumatica.com/acumatica-construction-change-management/); [Acumatica Construction datasheet (PDF)](https://cdn.acumatica.com/media/2018/01/Acumatica_Construction_Subcontractor-Specialty-Contractor_Datasheet_220831.pdf)
- Acumatica: Change Request dùng để theo dõi thay đổi trong dự báo ngân sách (budget forecast). — [MYOB Acumatica help: Change Requests](https://help.myob.com.au/advanced/Docs/Published/UserGuide/Construction_Change_Management_Process_Activity_Forecast.html)
- Acumatica 2026 R1: "Streamlined Change Order Processing" cho phép release thay đổi chi phí độc lập với thay đổi doanh thu. — [MYOB Acumatica 2026.1 release notes](https://help.myob.com.au/advanced/Docs/Published/ReleaseNotes/RN_2026_R1_ProjectsConstr_Streamlined_Change_Order_Workflow.html)
- D365 Project Operations: thông báo Message Center MC1472214 "Enable Change Order Management" — tạo, xem xét, duyệt cập nhật hợp đồng có cấu trúc; public preview 30/09/2026. — [MC1472214 (bản sao Message Center)](https://mc.merill.net/message/MC1472214)
- Blog tóm tắt: change order ghi lý do, tác động tài chính, lịch sử duyệt; cập nhật lịch xuất hoá đơn, ngân sách, lịch dự án. Blog ghi GA tháng 9/2027 — lệch với nguồn khác, cần kiểm. — [handsontek blog](https://m365admin.handsontek.net/dynamics-365-project-operations-enable-change-order-management/)
- Kế hoạch phát hành 2026 wave 1 của Microsoft liệt kê hỗ trợ change order trong kiến trúc mới của Project Operations. — [MS Learn: 2026 wave 1 Project Operations](https://learn.microsoft.com/bg-bg/dynamics365/release-plan/2026wave1/enterprise-resource-planning/dynamics365-project-operations/)
- Trước đó D365 không có đối tượng phát sinh; hướng dẫn cũ của Project Service: khách muốn đổi thì tạo hợp đồng mới. Contract trong Project Operations xây trên Order của D365 Sales nhưng có form và luật riêng. — [MS Learn: Concepts unique to project-based contracts](https://learn.microsoft.com/en-us/dynamics365/project-operations/sales/contracts-key-concepts); [MS Learn: Negotiate project contracts](https://learn.microsoft.com/en-us/dynamics365/guidance/business-processes/project-to-profit-negotiate-project-contracts)

### Inferences
- Mẫu chung đáng học: tách hai bước "đề nghị phát sinh" (Change Request, chưa ảnh hưởng tiền) và "phát sinh chốt" (Change Order, đã duyệt, mới đụng ngân sách/hợp đồng/hoá đơn). Lưu lý do, tác động tiền, lịch sử duyệt.
- Phát sinh giảm (âm) phải là một loại phát sinh, không phải xoá dòng.
- Với Odoo/ERPNext, người dùng thường thêm dòng vào Sales Order đã xác nhận hoặc tạo Sales Order bổ sung gắn dự án — đây là suy luận, chưa có nguồn chính hãng trong lượt này.

### Gaps
- Không mở được trang MS Learn chính thức về Change Order Management (URL đoán bị 404); chưa xác nhận luồng duyệt khách hàng.
- Chưa có nguồn về chữ ký khách duyệt phát sinh trong bất kỳ sản phẩm nào (Odoo có ký báo giá online, nhưng chưa kiểm cho phát sinh).
- Chưa kiểm phát sinh có tự sinh lệnh sản xuất (MO/Work Order) bổ sung không.

## 3. Hạn (kế hoạch vs thực tế, baseline, đổi hạn có lý do, phụ thuộc, dời lịch, truyền ngược từ ngày lắp về ngày sản xuất)

### Takeaway
Odoo và ERPNext có phụ thuộc việc (Blocked by / Dependent Tasks) và Gantt; Odoo khoá việc sau ở trạng thái "Waiting" tới khi việc trước xong, và mẫu dự án tính lịch theo phụ thuộc + lịch rảnh. D365 nói tới baseline. Không sản phẩm nào trong nguồn đã đọc có "đổi hạn phải kèm lý do + duyệt" như một chức năng có sẵn. Truyền ngược từ ngày lắp về sản xuất chỉ có gián tiếp qua MTO/lập lịch sản xuất.

### Cited Findings
- Odoo: bật "Task Dependencies" trong cài đặt dự án; trên việc sau dùng tab "Blocked by", việc trước có nút "Blocked Tasks"; trên Gantt kéo nối hai việc. Việc sau ở trạng thái "Waiting", không chuyển "In Progress" được tới khi mọi việc trước là "Approved", "Cancelled" hoặc "Done". Trang này không nói về tự dời lịch. — [Odoo 19: Task dependencies](https://www.odoo.com/documentation/19.0/applications/services/project/tasks/task_dependencies.html)
- Odoo: tạo dự án từ mẫu thì ngày kết thúc việc do thuật toán lập lịch tính, có xét phụ thuộc, lịch rảnh và nghỉ phép. — [Odoo 19: Project templates](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_templates.html)
- Odoo: Milestone có deadline tuỳ chọn; trên Gantt là đường dọc có hình thoi, đỏ khi quá hạn chưa đạt. — [Odoo 19: Project milestones](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_milestones.html)
- ERPNext: Expected Start/End Date trên Task; "Dependent Tasks" — việc phụ thuộc không hoàn thành được trước việc nó phụ thuộc. Trang Task không mô tả tự dời ngày. — [ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)
- SAP B1 10.0: Gantt cho dự án con, kéo dời việc trên trục thời gian. — [Vision33: SAP B1 10 Project Management spotlight](https://blog.vision33.com/sap-business-one-version-10-project-management-feature-spotlight); [SAP blog: Update your project via Gantt chart](https://blogs.sap.com/2022/08/15/update-your-project-via-gantt-chart/)
- D365: hướng dẫn quy trình — đặt baseline đầu dự án, rồi tinh chỉnh bằng estimate-to-complete (điều chỉnh nguồn lực và lịch). — [MS Learn: Manage project scope and schedule](https://learn.microsoft.com/ko-kr/dynamics365/guidance/business-processes/project-to-profit-manage-project-scope-schedule-overview)
- Odoo MTO: route "Replenish on Order (MTO)" bị lưu trữ mặc định, phải kèm route Manufacture hoặc Buy; xác nhận Sales Order sinh lệnh sản xuất, liên kết qua trường Origin (tên SO) — diễn đàn có báo cáo trái ngược về liên kết. — [Odoo 19: Replenish on order (MTO)](https://www.odoo.com/documentation/19.0/applications/inventory_and_mrp/inventory/warehouses_storage/replenishment/mto.html); [Odoo forum](https://odoo.com/es_ES/forum/ayuda-1/how-to-find-saleorder-from-the-manufacturing-orders-mrpproduction-created-by-mto-285306)
- Một module bên thứ ba ghi: trong Odoo chuẩn, MO sinh từ MTO "không hiện cho nhân viên bán hàng". — [Odoo Apps: sale_reference_management](https://apps.odoo.com/apps/modules/19.0/sale_reference_management)

### Inferences
- "Hạn gốc bất biến + hạn hiện hành + lý do đổi" (luật của QLCV-2) mạnh hơn các ERP phổ biến; ERP thường chỉ có baseline (D365) hoặc chỉ có một deadline (Odoo). Đây là điểm khác biệt nên giữ.
- Truyền ngược từ ngày lắp về ngày sản xuất: ERP làm qua lập lịch ngược của MRP (ngày giao của SO → ngày bắt đầu MO), không qua module dự án. QLCV-2 phải tự làm nếu muốn ở cấp dự án.

### Gaps
- Chưa xác nhận Odoo 19 có tự dời việc sau khi kéo việc trước trên Gantt hay không (trang dependencies không nói).
- Chưa có nguồn về ERPNext tự dời Task phụ thuộc, hay ghi lý do đổi ngày.
- Chưa có nguồn về baseline trong Odoo/ERPNext/SAP B1 (theo hiểu biết chung thì không có sẵn, nhưng chưa kiểm).

## 4. Nhắc việc và thông báo (quá hạn, sắp tới hạn, leo thang, activities, digest, push)

### Takeaway
Odoo dùng "activities": mỗi bản ghi có việc nhắc với loại, ngày hạn, người nhận, màu xanh/cam/đỏ theo hạn. Leo thang tự động cần cấu hình thêm (automation), không phải mặc định. Các sản phẩm khác chưa có nguồn chi tiết trong lượt này.

### Cited Findings
- Odoo activities: lên lịch từ nút Activity ở chatter, biểu tượng đồng hồ ở Kanban/list, hoặc Activity view. Loại: To-Do, Email, Call, Meeting, Do Stuff, Document, Signature, Grant Approval. Form có Summary, Due Date, "Assigned to" (mặc định là mình), ghi chú. "Mark Done" ghi vào chatter. — [Odoo 19: Activities](https://www.odoo.com/documentation/19.0/applications/essentials/activities.html)
- Màu: xanh = hạn tương lai, cam = hôm nay, đỏ = quá hạn; thống nhất mọi màn. Loại activity cấu hình được Action, Folder, "Default User" (giao tự động). — [Odoo 19: Activities](https://www.odoo.com/documentation/19.0/applications/essentials/activities.html)
- Odoo Planning: "Publish & Save" gửi email lịch cho nhân viên được giao. — [Odoo 19: Planning](https://www.odoo.com/documentation/19.0/applications/services/planning.html)
- D365 nhà thầu phụ: cảnh báo khi dùng quá số giờ đã đặt hoặc vượt ngày kết thúc. — [MS Learn: Subcontract lines for time](https://learn.microsoft.com/en-us/dynamics365/project-operations/pro/subcontracting/subcontract-line-time)

### Inferences
- Quy ước màu xanh/cam/đỏ theo hạn của Odoo dễ dùng, nên áp cho "Cần xử lý hôm nay".
- Mỗi việc nhắc là một bản ghi có người nhận và ngày hạn (không chỉ là thông báo) — để đếm được việc quá hạn theo người.

### Gaps
- Không đọc được phần chuỗi activity (Trigger Next Activity / Suggest Next Activity), activity plans, nhắc email tự động — trang bị cắt.
- Chưa có nguồn về: ERPNext Notification / Assignment Rule / Auto Repeat; D365 email/Teams nhắc; SAP B1 Alerts Management; push mobile của bất kỳ sản phẩm nào; email digest.

## 5. Theo dõi tiến độ (giai đoạn dự án, giai đoạn việc, mốc, % hoàn thành, dashboard, danh sách ngoại lệ)

### Takeaway
SAP B1 tính % hoàn thành theo giai đoạn (tổng 100%) và có báo cáo Stage Analysis / Open Issues / Resources. ERPNext có Weight trên Task cho cách tính % theo việc. Odoo có milestone tự "Reached" khi việc gắn đã xong, có Project dashboard và Project profitability.

### Cited Findings
- SAP B1: mỗi giai đoạn có % hoàn thành, tổng mọi giai đoạn = 100%; mỗi giai đoạn chứa open issues, tài liệu liên quan, A/R invoice đã ghi. Báo cáo: Stage Analysis, Open Issues, Resources. — [Innormax/SAP guide (PDF)](https://innormax.com/wp-content/uploads/2021/11/How_to_Work_with_Project_Management_in_SAP_Business_One_9.3.pdf); [Firebear: SAP B1 Project Management review](https://firebearstudio.com/blog/sap-business-one-project-management.html)
- ERPNext: Progress (%) trên Task; "Weight" dùng cho "Percentage Task Completion Method" của Project; "Is Milestone". — [ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)
- Odoo: Milestone "Reached" tự động khi mọi việc gắn là Done/Cancelled, hoặc tick tay (không đổi việc). Tạo/sửa/đánh dấu mốc ngay trên Project dashboard. — [Odoo 19: Project milestones](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_milestones.html)
- Odoo có trang Project dashboard và Project profitability; trang Task stages and statuses. — [Odoo 19: Task management](https://www.odoo.com/documentation/19.0/applications/services/project/tasks.html)

### Inferences
- Ba cách tính % đáng tham khảo: theo giai đoạn có trọng số (SAP B1), theo trọng số việc (ERPNext Weight), theo mốc đạt (Odoo milestone).
- "Open issues" gắn theo giai đoạn (SAP B1) gần với "việc bị chặn / vướng" của QLCV-2.

### Gaps
- Chưa đọc trang Odoo Project dashboard và "Project Updates" (trạng thái On Track / At Risk / Off Track) — trang milestone bị cắt trước phần này.
- Chưa có nguồn về burndown, "My Projects" và danh sách ngoại lệ có sẵn trong các sản phẩm.

## 6. Nhiều công ty / liên công ty (công ty bán khác xưởng hoặc đội lắp)

### Takeaway
Odoo có "inter-company rules": một bên tạo PO/SO thì bên kia tự sinh chứng từ đối ứng; đồng bộ ngược không đầy đủ. D365 có giao dịch liên công ty cho giờ và chi phí khi pháp nhân cấp người khác pháp nhân ký hợp đồng.

### Cited Findings
- Odoo: khi một công ty trong nhóm tạo đơn mua/bán, chứng từ tương ứng tự tạo ở công ty kia để xem và xác nhận; có thể tự động xác nhận, hoặc chỉ đồng bộ hoá đơn/hoàn tiền. Người cấu hình cần quyền quản lý công ty. — [Odoo 13: Multi-company sale/purchase flow](https://www.odoo.com/documentation/13.0/applications/inventory_and_mrp/purchase/replenishment/multicompany/setup.html)
- Module OCA `purchase_sale_inter_company`: PO ở A sinh SO ở B, đồng bộ phiếu giao/nhận kể cả backorder; KHÔNG đồng bộ ngược từ SO về PO; không chắc chắn với nhận/giao nhiều bước. — [PyPI: odoo-addon-purchase-sale-inter-company](https://pypi.org/project/odoo-addon-purchase-sale-inter-company)
- OCA cảnh báo không dùng admin làm "inter-company user" vì admin bỏ qua record rules; dùng user thường chỉ gắn công ty đích. — [OCA inter_company_rules README](https://github.com/OCA/multi-company/blob/58a02de20ba93843c39bfa9c1fcb2dd8ae9459a4/inter_company_rules/README.rst)
- D365: giao dịch liên công ty phát sinh khi pháp nhân cấp nhân sự khác pháp nhân ký hợp đồng; giờ do PM duyệt; giá vốn và giá bán đặt theo từng công ty. — [MS Learn: Create intercompany transactions](https://learn.microsoft.com/ar-sa/dynamics365/project-operations/project-accounting/create-intercompany-transactions)

### Inferences
- Bài học cho QLCV-2: chứng từ đối ứng giữa công ty bán và xưởng nên là hai bản ghi riêng mỗi bên (mỗi bên chỉ thấy của mình), nối nhau bằng tham chiếu; người hệ thống tạo chứng từ không được là siêu quyền (giống cảnh báo OCA). Phù hợp luật RLS + test chéo công ty.

### Gaps
- Chưa có nguồn Odoo 19 cho inter-company (chỉ bản 13 và OCA); chưa xác nhận Odoo có chia sẻ Project/Task giữa công ty.
- ERPNext có Inter Company Sales/Purchase Order (theo hiểu biết chung) nhưng chưa lấy được nguồn trong lượt này.
- SAP B1 cần add-on Intercompany Integration Solution (hiểu biết chung, chưa có nguồn).

## 7. Phía khách hàng (portal, duyệt, nghiệm thu, ảnh)

### Takeaway
Odoo Field Service có worksheet + "Customer Report" để khách ký tại chỗ và gửi email báo cáo; Project sharing cho khách xem/sửa việc qua portal. Đây là mẫu gần nhất với nghiệm thu lắp đặt.

### Cited Findings
- Odoo Field Service: bật Worksheets ở Planning ‣ Configuration ‣ Settings (mục Field Service); bật Worksheets thì "Customer Report" cũng bật. Thợ điền tab Worksheet rồi bấm Complete, báo cáo khách tự sinh để khách ký cuối buổi. — [Odoo saas-19.4: Field service](https://www.odoo.com/documentation/saas-19.4/applications/services/planning/field_service.html)
- "Sign Report" mở trang ký (vẽ hoặc tải chữ ký); "Send Report" gửi email cho khách. — [Cybrosys: Odoo 19 Enterprise Book – Field Service](https://www.cybrosys.com/odoo/odoo-books/v19/field-service/my-task/)
- Module bên thứ ba cho Odoo 19 chặn chuyển việc sang Done khi chưa xong checklist và chưa có chữ ký. — [Odoo Apps: bb_fsm](https://apps.odoo.com/apps/modules/19.0/bb_fsm)
- Odoo Project sharing cho portal user (xem phần 1). — [Odoo 19: Project management](https://www.odoo.com/documentation/19.0/applications/services/project/project_management.html)

### Inferences
- Nghiệm thu nên là: biên bản (worksheet) + chữ ký khách + gửi bản PDF, và là điều kiện để đóng việc lắp — Odoo chuẩn chưa chặn, phải thêm module.

### Gaps
- Chưa có nguồn về ảnh hiện trường trong worksheet Odoo, portal khách của ERPNext/D365/SAP B1, duyệt báo giá online.

## 8. Khác: chấm công, chi phí so ngân sách, lập lịch nguồn lực / tải việc, giai đoạn mở rộng

### Takeaway
Odoo Planning lập lịch ca theo vai cho người và cả máy móc, gắn dự án và dòng đơn bán; D365 quản ngân sách/estimate và nhà thầu phụ chi tiết nhất. Odoo Planning và Field Service theo hiểu biết chung là ứng dụng Enterprise (trả phí).

### Cited Findings
- Odoo Planning: shift gán cho resource (nhân viên hoặc material như cần cẩu); Roles; Shift Templates (gắn role và project); Gantt kéo thả, chia, nhân bản ca; shift không người = open shift; ca lặp tạo trước 6 tháng; ca chưa publish có sọc chéo; người nghỉ phép hiện xám. Shift gắn Project và Sales Order Item. — [Odoo 19: Planning](https://www.odoo.com/documentation/19.0/applications/services/planning.html)
- Odoo milestone làm cơ sở xuất hoá đơn: "Quantity (%)" đặt % số lượng đã giao trên SO khi đạt mốc; dự án tạo từ SO dịch vụ tính tiền theo mốc thì tự bật milestone. — [Odoo 19: Project milestones](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_milestones.html)
- ERPNext Projects: Timesheet, theo dõi chi phí (expense, vật tư), xuất hoá đơn theo giờ, theo mốc hoặc giá trọn gói; tích hợp Accounting, HR, Sales, Purchase, Inventory. — [ERPNext: Projects](https://docs.frappe.io/erpnext/user/manual/en/projects)
- D365 nhà thầu phụ: dòng T&M ghi chi phí khi thầu phụ nhập giờ được duyệt; dòng fixed price tính theo mốc nhưng fixed price subcontract chưa hỗ trợ cho kịch bản resource/non-stocked; nút "Update prices" trên Project Details làm mới giá. — [MS Learn: Subcontract lines for time](https://learn.microsoft.com/en-us/dynamics365/project-operations/pro/subcontracting/subcontract-line-time); [MS Learn: Subcontracting project team members](https://learn.microsoft.com/en-us/dynamics365/project-operations/pro/subcontracting/subcontracting-project-team-members)

### Inferences
- Lập lịch đội lắp nên theo kiểu Odoo Planning: ca theo vai, có trạng thái nháp/đã công bố, thấy nghỉ phép, công bố thì báo cho đội.

### Gaps
- Chưa xác nhận trong nguồn đã đọc rằng Odoo Planning/Field Service chỉ có ở Enterprise.
- Chưa có nguồn chi tiết: ERPNext Manufacturing (Production Plan, Work Order gắn Project/Sales Order); SAP B1 Service (Service Call, Service Contract); Acumatica Field Service; Daily Field Report của Acumatica Construction.
