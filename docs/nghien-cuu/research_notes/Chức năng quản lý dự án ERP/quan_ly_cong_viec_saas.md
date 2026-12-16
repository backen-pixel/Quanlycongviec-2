# Chức năng cho PM trong phần mềm quản lý công việc SaaS (monday.com, Asana, ClickUp, Wrike; thêm Smartsheet, Notion Projects)

Bối cảnh: một PM điều phối đơn hàng khách đi qua bán hàng → sản xuất → giao/lắp đặt. Ghi chú tra ngày 02/12/2026.
Lưu ý nguồn: nhiều trang help center (support.monday.com, help.clickup.com, một phần help.asana.com) chặn tải trực tiếp (HTTP 403 hoặc cắt nội dung),
nên nhiều dòng dưới đây dựa trên đoạn trích kết quả tìm kiếm của chính trang help đó. Dòng nào chỉ có nguồn diễn đàn hay bên thứ ba thì ghi rõ.

## 1. Giao việc: người làm chính, người theo dõi, khách ngoài công ty, mẫu việc, xem tải trước khi giao

### Takeaway
Cả bốn sản phẩm tách "người được giao" khỏi "người xem/khách", và cho mời người ngoài công ty với quyền giới hạn theo từng bảng/dự án/việc. Xem tải (Workload) trước khi giao có ở cả bốn, nhưng phần nâng cao (sức chứa theo ngày) thường chỉ ở gói cao.

### Cited Findings
**monday.com**
- Guest chỉ thấy các Shareable board được mời vào; chủ bảng còn siết thêm bằng quyền bảng. — [monday.com: Shareable Boards](https://support.monday.com/hc/en-us/articles/115005309925-Shareable-Boards); [Get started as a guest](https://support.monday.com/hc/en-us/articles/115005340405)
- Guest có từ gói Standard trở lên; gói Pro và Enterprise mời guest không giới hạn. — [Shareable Boards](https://support.monday.com/hc/en-us/articles/115005309925-Shareable-Boards); [Plan types](https://support.monday.com/hc/en-us/articles/115005320209)
- Quyền bảng "chỉ sửa việc được giao cho mình": người không phải chủ bảng xem được bảng nhưng chỉ sửa item/subitem giao cho họ (gói Pro trở lên). — [Permissions on monday.com](https://support.monday.com/hc/en-us/articles/360019222479-Permissions-on-monday-com)
- Vai Viewer: xem bảng và viết update, không đổi giá trị cột hay cấu trúc; được liệt kê dưới vai trò Enterprise. — [Permissions on monday.com](https://support.monday.com/hc/en-us/articles/360019222479-Permissions-on-monday-com)
- Một bài diễn đàn báo không mời được viewer vào shareable board ở gói Pro (chưa kiểm chứng). — [community.monday.com](https://community.monday.com/t/unable-to-invite-a-viewer-to-a-shareable-board/18667)

**Asana**
- Guest chỉ truy cập task, project, team được chia sẻ; không thấy những gì chưa chia sẻ. — [Asana: project and Guest permissions](https://asana.com/resources/asana-tips-permissions)
- Thêm collaborator vào một task trong project riêng tư chỉ cho họ thấy task đó và subtask, không thấy phần còn lại của project. — [Asana: permissions](https://asana.com/resources/asana-tips-permissions)
- Project quyền "comment-only": ai có quyền đều xem được nhưng không sửa task. — [Asana: permissions](https://asana.com/resources/asana-tips-permissions)
- Mâu thuẫn: bài diễn đàn cũ (khoảng 2019) nói không giới hạn được collaborator chỉ bình luận; trả lời sau của nhân viên Asana nói có tuỳ chọn đặt mọi collaborator của project là comment-only. Chưa rõ còn đúng không. — [forum.asana.com](https://forum.asana.com/t/how-can-i-set-my-collaborators-to-be-comment-only/20247)

**ClickUp**
- Ba loại guest: permission-controlled guest (gói trả phí; quyền view only, comment, edit hoặc full edit trên từng item), view-only guest (gói trả phí; miễn phí, không giới hạn; cấp thêm quyền thì thành permission-controlled), guest gói Free Forever (chỉ có full quyền trên item được chia sẻ). — [ClickUp: Guest-type user roles](https://help.clickup.com/hc/articles/6310022323991-Guests-overview); [Pricing per user role and plan](https://help.clickup.com/hc/en-us/articles/6303244318999-Pricing-per-user-role-and-plan)
- Số permission-controlled guest có trần theo gói; vượt trần thì cộng thêm một ghế member trả tiền. — [Pricing per user role and plan](https://help.clickup.com/hc/en-us/articles/6303244318999-Pricing-per-user-role-and-plan)
- Guest không mời vào Space được (chỉ vào Folder/List/task). Từ Business Plus trở lên sửa được quyền mặc định và tạo custom role; admin chỉnh riêng quyền xem time estimate, time tracking, tag, tạo view. — [Default user role permissions](https://help.clickup.com/hc/en-us/articles/26603207201431-Default-user-role-permissions)
- Workload view: gói Business dùng không giới hạn nhưng không có tính năng nâng cao; sức chứa theo ngày (per-day capacity) và "Work by Day" chỉ có ở Business Plus, Enterprise. — [Workload view feature availability and limits](https://help.clickup.com/hc/en-us/articles/30657456679703-Workload-view-feature-availability-and-limits)
- "Multiple Assignees" nằm trong danh sách tính năng gói Business (trang so sánh gói). — [ClickUp pricing](https://clickup.com/expandplans)

**Wrike**
- Workload chart cộng effort của mọi task giao cho một người theo ngày/tuần/tháng để cân tải trước khi giao. Lỗi hiểu nhầm hay gặp: bật "Ignore filter" khi đang lọc. Yêu cầu "remaining effort" bị đánh dấu Not planned. — [Workload Charts in Wrike](https://help.wrike.com/hc/en-us/articles/360010835433-Workload-Charts-in-Wrike); [Troubleshoot Workload Chart](https://help.wrike.com/hc/en-us/articles/24589101749655-Troubleshoot-Wrike-Workload-Chart); [community: Not planned](https://help.wrike.com/hc/en-us/community/posts/360044230253-Workload-Remaining-Effort)
- Blueprint: mẫu dự án dùng lại, định sẵn task, người phụ trách, hạn. Khi tạo từ blueprint có tuỳ chọn chép mô tả và người phụ trách (responsibles). — [Wrike community: Blueprints for Beginners](https://help.wrike.com/hc/fr/community/posts/27461113493911-Blueprints-for-Beginners); [Workato docs: Create from blueprint](https://docs.workato.com/connectors/wrike/create-blueprint-action.html)

**Smartsheet**
- Workflow có thể tự gửi "update request" khi giao task hoặc khi một số trường cần cập nhật; trong update request, ngày bắt đầu/kết thúc có dependency là chỉ đọc, predecessor không hiện. — [Smartsheet: Request updates with workflows](https://help.smartsheet.com/articles/2479266-automatically-request-updates-on-tasks)

### Inferences
- Mẫu chung: "người làm chính" là cột/trường People/Assignee; "người xem" là follower/collaborator/subscriber; khách ngoài công ty là guest bị giới hạn theo vật chứa (bảng, project, list). Với QLCV-2, tương đương là giao việc theo thẻ + quyền theo công ty; quyền "chỉ sửa việc giao cho mình" của monday là mẫu đáng tham khảo cho đội lắp đặt hoặc thầu phụ.
- Smartsheet "update request" (gửi form nhỏ cho người không cần vào hệ thống, chỉ sửa vài trường) là mẫu gần với nhu cầu nhắc đội xưởng/đội lắp báo tiến độ.

### Gaps
- Không lấy được chi tiết chính thức về followers/collaborators trên task ClickUp (Watchers), task template/checklist, recurring task, bulk edit của từng sản phẩm (trang help chặn tải; không đủ thời gian tìm riêng).
- Không xác minh được số guest cụ thể theo từng gói ClickUp (một bài diễn đàn nói Business = 10, chưa kiểm chứng).
- Không tìm được tài liệu chính thức về Workload view của monday và Asana (gói nào có, tính sức chứa thế nào). Một bài review của ClickUp (đối thủ) nói Asana không có resource leveling — nguồn không trung lập: [clickup.com/learn](https://clickup.com/learn/topic/project-management/tools/features/gantt-charts/asana/).

## 2. Hạn: ngày bắt đầu/kết thúc, phụ thuộc, tự dời ngày, baseline, xin đổi hạn, lý do đổi, SLA

### Takeaway
Cả bốn có phụ thuộc kiểu finish-to-start và tự dời ngày việc sau khi việc trước dời; monday có chế độ Flexible/Strict, Asana có modal xem trước thay đổi, Wrike mạnh nhất về baseline (có so lệch hạn, dùng được trong dashboard/báo cáo). Không sản phẩm nào có sẵn "xin đổi hạn có duyệt" hay "lý do đổi hạn" như một tính năng riêng — phải dựng bằng trường tuỳ chỉnh + approval/automation.

### Cited Findings
**monday.com**
- Dependency column có ba chế độ: Flexible (việc phụ thuộc không được chồng lên việc trước), Strict (giữ nguyên khoảng cách giữa hai việc, cho phép chồng), No action. API cũng có đúng ba giá trị này. — [monday support: dependency](https://support.monday.com/hc/en-us/articles/360007402599); [developer.monday.com: dependency column](https://developer.monday.com/api-reference/docs/working-with-dependency-column)
- Dependency chỉ dời ngày đã có sẵn: mỗi item phải có Date/Timeline hoặc dùng Duration column để điền. — [monday support: dependency](https://support.monday.com/hc/en-us/articles/360007402599)
- Baseline: ảnh chụp kế hoạch màu xám, tạo từ nút Baseline trên Gantt view (nguồn bên thứ ba). — [lilachbullock.com: monday Gantt](https://www.lilachbullock.com/monday-gantt-chart/)
- Dependency column có ở Pro/Enterprise; "batch dependencies tới 50 task" là tính năng Enterprise (nguồn bên thứ ba, cần đối chiếu trang giá). — [lilachbullock.com](https://www.lilachbullock.com/monday-gantt-chart/)
- Người dùng báo lỗi: timeline task cha không tự cập nhật theo subtask; chế độ Strict có lúc không chạy đúng. — [community: strict/flexible](https://community.monday.com/t/dependencies-disable-new-behavior-strict-flexible/47696); [community: dependency timelines don't always update](https://community.monday.com/t/dependency-timelines-dont-always-update/111446)

**Asana**
- Auto-shift chỉ áp khi task được đánh dấu phụ thuộc và chưa hoàn thành; subtask mặc định không tính, trừ khi đặt subtask phụ thuộc task cha. Đổi ngày ở view khác Timeline/Gantt sẽ hiện modal liệt kê các ngày sẽ đổi trước khi lưu. — [Asana: auto-shifting dates for dependent tasks](https://help.asana.com/s/article/auto-shifting-dates-for-dependent-tasks); [managing tasks and dependencies with timeline](https://help.asana.com/s/article/managing-tasks-and-dependencies-with-timeline)
- Bài diễn đàn 2025: với "maintain buffer", auto-shift giờ chỉ dời việc phía sau (downstream); người dùng xin tuỳ chọn dời ngược lên (người dùng báo, không phải thông báo chính thức). — [forum.asana.com](https://forum.asana.com/t/option-to-shift-upstream-dependencies/1044376)
- Timeline/Gantt ở gói Starter; timeline cấp portfolio và phụ thuộc giữa các project ở gói Advanced (nguồn đối thủ ClickUp, giá có thể cũ). — [clickup.com/learn: Asana Gantt review](https://clickup.com/learn/topic/project-management/tools/features/gantt-charts/asana/)

**ClickUp**
- Reschedule Dependencies: task chặn cần có due date, task bị chặn cần có start date; khi due date của task chặn đổi, start và due của task phụ thuộc dời cùng một khoảng. Gantt có công tắc riêng; dời từ Gantt chỉ áp cho task đang hiển thị. — [ClickUp: Rescheduling dependencies](https://help.clickup.com/hc/en-us/articles/6304547785367-Reschedule-Dependencies); [Dependency relationships](https://help.clickup.com/hc/en-us/articles/6309155073303-Dependency-Relationships)
- Hạn chế do người dùng nêu: dời lịch chỉ xét task chặn đang sửa, không xét mọi task chặn; không dời khi kéo task về sớm hơn; chưa giới hạn theo ngày làm việc. — [feedback: respect all blocking tasks](https://feedback.clickup.com/feature-requests/p/reschedule-dependencies-should-respect-all-blocking-tasks-not-just-the-one-being); [feedback: earlier date](https://feedback.clickup.com/feature-requests/p/reschedule-dependencies-when-moving-the-task-to-an-earlier-date); [feedback: business days](https://feedback.clickup.com/feature-requests/p/limit-rescheduling-dependencies-to-business-days)

**Wrike**
- Baseline đặt từ Table view hoặc Gantt; sau khi ghi, dữ liệu baseline dùng được ở Gantt, Table, Dashboards, Analyze và bộ lọc; Wrike tự tính "baseline due variance" (lệch hạn so với kế hoạch gốc). — [Wrike: Baseline Tracking](https://help.wrike.com/hc/en-us/articles/36424453240594-Baseline-Tracking)
- Snapshot khác baseline: snapshot là ảnh tĩnh, chỉ xem trong Gantt (hiện lịch cũ màu xám); baseline báo cáo được ngoài Gantt. — [Wrike: Baseline Tracking](https://help.wrike.com/hc/en-us/articles/36424453240594-Baseline-Tracking); [Wrike Gantt Chart section](https://help.wrike.com/hc/en-us/sections/1500000799822-Gantt-Chart)
- Gantt của Wrike có các bài về date constraints, lead and lag, conflict monitoring, critical path. Dependency tự xếp lịch sau task liên quan. — [Wrike Gantt Chart section](https://help.wrike.com/hc/en-us/sections/1500000799822-Gantt-Chart); [wrike.com: gantt chart software](https://www.wrike.com/gantt-chart-software/)
- Người dùng than Wrike tự xếp lại task xung đột dependency, xin lead/lag khó bị ghi đè. — [Wrike community: Leads and Lags](https://help.wrike.com/hc/de/community/posts/360025958154--From-Wrike-Your-Feedback-Leads-and-Lags-for-Dependencies-in-Gantt-Chart)

**Notion Projects**
- Dependency (Blocked by / Is blocking) là relation property, bật qua "Customize [database]"; chỉ thấy trên Timeline view; chỉ là hiển thị — không chặn sửa hay đánh dấu xong task bị chặn. — [Notion help: sub-tasks and dependencies](https://www.notion.com/nl/help/guides/tasks-manageable-steps-sub-tasks-dependencies); [notion.vip](https://www.notion.vip/insights/notion-projects-explained-with-crucial-recommendations)

### Inferences
- Có hai trường phái tự dời: giữ khoảng cách (monday Strict, Asana "maintain buffer", ClickUp dời cùng khoảng) và chỉ chống chồng (monday Flexible, Asana "consume buffer"). Asana báo trước bằng modal — gần với luật "hạn gốc bất biến" của QLCV-2 nếu kết hợp lưu hạn gốc riêng (như baseline Wrike).
- Baseline của Wrike (lưu hạn gốc, tính lệch, lọc/báo cáo được) là mẫu sát nhất với "hạn gốc bất biến + hạn hiện tại".
- "Xin đổi hạn có duyệt" và "lý do đổi hạn": không thấy là tính năng có sẵn ở sản phẩm nào; cách làm phổ biến là trường tuỳ chỉnh + approval/automation (suy luận, chưa có nguồn).

### Gaps
- Không tìm được tài liệu chính thức về SLA timer (đếm giờ từ lúc nhận việc) trong 4 sản phẩm này; monday Service, Wrike có thể có nhưng chưa kiểm.
- Không tìm được tài liệu về "date-change request" hay trường "reason for change" có sẵn.
- Không lấy được chi tiết baseline của Asana, ClickUp, Smartsheet.
- Trang chính thức monday về baseline và gói giá dependency không tải được (403).

## 3. Nhắc việc và tự động hoá: nhắc hạn, báo quá hạn, leo thang, đổi trạng thái, inbox, @mention

### Takeaway
Cả monday và Asana có trigger sẵn "đến hạn / sắp đến hạn / đã quá hạn"; leo thang kiểu "quá hạn 2 ngày báo quản lý" dựng được bằng trigger ngày + điều kiện trạng thái, nhưng không có công thức "leo thang" riêng. Gửi nhắc quá hạn mỗi ngày có thể gây ồn.

### Cited Findings
**monday.com**
- Công thức nhắc quá hạn: mỗi ngày lúc nửa đêm kiểm xem ngày đã qua mà trạng thái chưa đổi thì gửi thông báo; không chạy hồi tố. — [monday: Alerts and Reminders with Automations](https://support.monday.com/hc/en-us/articles/360000227739-Alerts-and-Reminders-with-Automations)
- Trigger ngày chạy lúc ngày đến, theo khoảng lệch tương đối (trước/sau X ngày), hoặc sau khi đã qua; công thức nằm ở tab "Due date" của trung tâm automation. — [monday: Alerts and Reminders](https://support.monday.com/hc/en-us/articles/360000227739-Alerts-and-Reminders-with-Automations); [How to create alert reminders](https://support.monday.com/hc/en-us/articles/360002725619-How-to-create-alert-reminders)
- Automation đổi trạng thái kích hoạt được thông báo; không hỗ trợ các cột Mirror, Formula. — [monday: Status change automations](https://support.monday.com/hc/en-us/articles/360011528299-Status-change-automations)
- Người dùng nêu ba khoảng trống của công thức quá hạn gốc và tự làm app bù (diễn đàn). — [community.monday.com](https://community.monday.com/ask-the-com/post/the-3-gaps-in-monday-s-native-overdue-automations-and-what-i-m-building-ISbH2xobzpwKVhE)

**Asana**
- Rules có trigger "Due date is approaching" (từ hôm nay tới 1 tuần trước) và "Task is overdue"; rules có ở mọi gói trả phí. — [Asana: Rules](https://asana.com/features/workflow-automation/rules); [forum: new triggers](https://forum.asana.com/t/new-triggers-for-rules-due-date-is-approaching-and-task-is-overdue/110657)
- Portfolio rules: trigger "Status is changed", "Due date is approaching", "Work is overdue"; action gồm đổi custom field, nhắc viết status. — [forum: portfolio rules](https://forum.asana.com/t/save-time-and-manage-portfolio-workflows-at-scale-with-portfolio-rules/915400)
- Hầu hết hành động trên task (tay hay bằng rule) tự báo cho mọi follower; một bài báo email quá hạn gửi mỗi ngày cho tới khi ai đó dời hạn. — [forum: overdue trigger](https://forum.asana.com/t/trigger-for-overdue-tasks/680238); [forum: email triggers](https://forum.asana.com/t/due-date-is-approaching-and-task-is-overdue-e-mail-triggers/113678)
- Rules riêng trong My Tasks. — [Asana: rules in My Tasks](https://help.asana.com/s/article/rules-in-my-tasks)

**Wrike**
- Approver được nhắc tự động; danh sách approval xếp theo hạn. — [Wrike: Approvals](https://www.wrike.com/features/approvals)

### Inferences
- "Leo thang" = trigger "quá hạn" + điều kiện trạng thái + hành động "báo người X" (quản lý lấy từ cột People khác). Không thấy sản phẩm nào tự biết "quản lý của người được giao" theo sơ đồ tổ chức — QLCV-2 có sẵn phân cấp nhân sự nên làm được tốt hơn.
- Nên tránh lặp email quá hạn mỗi ngày (lỗi Asana bị phàn nàn): gộp vào digest hoặc "Cần xử lý hôm nay".

### Gaps
- Không lấy được nguồn chính thức về digest/inbox, mobile push, nút "nudge"/ping trong từng sản phẩm, và automation của ClickUp, Wrike cho nhắc quá hạn.

## 4. Yêu cầu thay đổi / phát sinh phạm vi: form yêu cầu, luồng duyệt, nối với việc và ngân sách

### Takeaway
Wrike có hệ approval đầy đủ nhất (nhiều người duyệt, hạn duyệt, gắn vào request form, tự đổi trạng thái theo quyết định, widget dashboard), nhưng chỉ ở gói Business trở lên. Asana có loại task "Approval" với 3 quyết định nhưng có lỗi hành vi đã biết. Smartsheet có approval request làm dừng workflow. Không sản phẩm nào nối phát sinh với ngân sách một cách có sẵn trong nguồn đã tìm.

### Cited Findings
**Wrike**
- Approvals có ở gói Business trở lên, một số gói cũ, hoặc add-on Wrike Proof. Mục đích: theo dõi ai phải duyệt, phát hiện chậm do chờ duyệt, xem lịch sử quyết định, làm widget dashboard, tự động hoá bước duyệt bằng workflow, kích hoạt duyệt từ request form. — [Wrike help: approvals](https://help.wrike.com/hc/articles/360023006313) (dòng này lấy từ đoạn trích tìm kiếm của help center Wrike; không xác định chắc bài nào nói gói)
- Duyệt file: approver chọn Approve hoặc Changes required, có Undo decision; nhiều người duyệt thì trạng thái chung là Changes Required khi mọi người đã quyết và ít nhất một người đòi sửa; còn người chưa quyết thì là Pending Approval. Có tuỳ chọn tự kết thúc khi mọi approver đã quyết. — [Wrike help: approvals](https://help.wrike.com/hc/en-us/articles/210325065)
- Request form có bước approval (chọn approver, hạn, trạng thái kết quả); approval có điều kiện chỉ hiện khi chọn một đáp án; quyết định từ chối có thể tự chuyển task sang trạng thái như "In Revisions"; approval áp cho cả folder/project. — [Wrike: Approvals](https://www.wrike.com/features/approvals); [Adding Approvals to Request Forms](https://new.wrike.com/hc/en-us/articles/360053502894-Adding-Approvals-to-Request-Forms)
- Request form công khai qua link hoặc nhúng web, người ngoài không cần tài khoản điền được; item tạo ra mang tác giả "Wrike Bot"; giới hạn 500 yêu cầu/10 phút (gói trả phí); email trao đổi với người gửi chỉ khi form bật tuỳ chọn đó. — [Wrike blog: request forms for external users](https://wrike.com/blog/new-request-forms-external-non-wrike-users); [Wrike help: request forms](https://help.wrike.com/hc/en-us/articles/115004742769)
- Người dùng xin approver group, nhiều cấp duyệt, "không trùng người yêu cầu" (đang là đề xuất cộng đồng). — [Wrike community](https://help.wrike.com/hc/fr/community/posts/30952772547351-Enhance-approval-workflows-with-approver-groups-multiple-approvers-and-not-same-as-requestor-and-not-same-as-prior-approver-options)

**Asana**
- Approval là một loại task; approver chọn Approve, Request changes hoặc Reject, nên kèm bình luận; icon đổi màu (cam = đòi sửa, đỏ = từ chối) trong My Tasks và project. — [Asana: giving feedback and approvals](https://help.asana.com/s/article/giving-feedback-and-approvals); [Asana: approvals](https://help.asana.com/s/article/approvals)
- Lỗi đã biết (diễn đàn): chọn "Request changes" làm task biến khỏi danh sách chưa xong như đã hoàn thành, và mở khoá task phụ thuộc. Cách vá: rule giao lại task cho người phải sửa khi chọn Request changes, hoặc dùng custom field "Approval stage". — [forum: request change should keep incomplete](https://forum.asana.com/t/approvals-request-change-should-keep-the-task-incomplete/76962); [forum: incorrectly unblocks dependent](https://forum.asana.com/t/requesting-changes-on-an-approval-task-incorrectly-unblocks-a-dependent-task/429384); [forum: meet approvals](https://forum.asana.com/t/a-new-type-of-task-is-available-in-asana-meet-approvals/72774)

**Smartsheet**
- Approval request làm workflow dừng tới khi được duyệt hoặc từ chối; có thể gửi tuần tự cho nhiều người; không chạy khi ô kích hoạt có công thức liên sheet hoặc được liên kết. — [Smartsheet: Request approvals with workflows](https://help.smartsheet.com/articles/2479276-request-approval-from-stakeholders)

### Inferences
- Mẫu đáng học cho "phát sinh" trong QLCV-2: form yêu cầu → bước duyệt có hạn → quyết định tự đổi trạng thái thẻ → lưu lịch sử quyết định (Wrike). Tránh lỗi Asana: "đòi sửa" không được coi là xong và không mở khoá việc sau.
- Nối phát sinh với tiền/ngân sách là điểm QLCV-2 làm khác được (các công cụ này không làm sẵn theo nguồn đã tìm).

### Gaps
- Không lấy được tài liệu monday.com về forms + approval (monday WorkForms, cột Approval) — chưa tìm riêng.
- Không tìm được nguồn về nối change request với ngân sách/chi phí trong bất kỳ sản phẩm nào.
- ClickUp approvals/forms chưa kiểm.

## 5. Tiến độ và danh mục: status update, mốc, portfolio, dashboard, cờ rủi ro, "việc của tôi", báo cáo ngoại lệ

### Takeaway
Asana có Portfolios với status update và portfolio rules; Wrike có baseline variance và approval widget trên dashboard. Không thấy sản phẩm nào tự đổi trạng thái dự án sang "at risk" khi có việc quá hạn — phải dựng bằng rule đổi custom field hoặc AI soạn nháp rồi người đăng.

### Cited Findings
- Asana: chưa có cách có sẵn để tự đặt project status "at risk/off track" khi task quá hạn (người dùng xin); AI soạn được status update nháp nhưng không tự đăng. — [forum: automatically update project status](https://forum.asana.com/t/automatically-update-project-status/517583)
- Asana Portfolio rules đổi custom field khi "Work is overdue" và nhắc viết status. — [forum: portfolio rules](https://forum.asana.com/t/save-time-and-manage-portfolio-workflows-at-scale-with-portfolio-rules/915400)
- Asana: timeline cấp portfolio ở gói Advanced (nguồn đối thủ). — [clickup.com/learn](https://clickup.com/learn/topic/project-management/tools/features/gantt-charts/asana/)
- Wrike: baseline due variance dùng được trong Dashboards, Analyze, bộ lọc → lọc ra việc trễ so với kế hoạch gốc. — [Wrike: Baseline Tracking](https://help.wrike.com/hc/en-us/articles/36424453240594-Baseline-Tracking)
- Wrike: widget dashboard cho approval đang chờ; FAQ nhắc phát hiện điểm nghẽn bằng AI. — [Wrike: Approvals](https://www.wrike.com/features/approvals)
- Asana My Tasks hiện trạng thái approval bằng màu, có rules riêng. — [Asana: approvals](https://help.asana.com/s/article/approvals); [rules in My Tasks](https://help.asana.com/s/article/rules-in-my-tasks)

### Inferences
- "Báo cáo ngoại lệ" làm tốt nhất khi có hạn gốc lưu riêng (baseline) để lọc "lệch > N ngày" — QLCV-2 đã có luật hạn gốc bất biến nên làm được dạng này.
- Cờ rủi ro nên tự tính từ dữ liệu (việc quá hạn, chờ duyệt lâu) thay vì để PM tự bật — đây là chỗ các SaaS còn hở.

### Gaps
- Không lấy được nguồn chính thức về monday dashboards/Portfolio (monday Projects), ClickUp Dashboards/Goals/Milestones, Asana Goals, Smartsheet Control Center.
- Không có số liệu về mức dùng các tính năng này.

## 6. Hợp tác khác công ty: guest, bảng chia sẻ, quyền giới hạn người ngoài thấy gì

### Takeaway
Mô hình chung: người ngoài là guest, chỉ thấy vật chứa (bảng/project/list/task) được chia sẻ, quyền cấp theo từng vật chứa. monday tách hẳn "Shareable board" cho khách; Wrike cho người ngoài gửi yêu cầu qua form công khai không cần tài khoản; ClickUp tính phí theo loại guest.

### Cited Findings
- monday: guest chỉ thấy Shareable board được mời; Standard trở lên; Pro/Enterprise không giới hạn guest; quyền "chỉ sửa item giao cho mình" ở Pro trở lên. — [Shareable Boards](https://support.monday.com/hc/en-us/articles/115005309925-Shareable-Boards); [Permissions](https://support.monday.com/hc/en-us/articles/360019222479-Permissions-on-monday-com); [How to share projects with guests](https://support.monday.com/hc/en-us/articles/360000292500)
- Diễn đàn monday: người dùng xin quyền theo cột People cho shareable board ở Enterprise (giới hạn thấy theo người được giao) — là yêu cầu, chưa xác nhận có. — [community.monday.com](https://community.monday.com/t/advanced-permissions-enterprise-shareable-boards-permissions-based-on-people-column/74922)
- Asana: guest chỉ thấy task/project/team được chia sẻ; collaborator trên task của project riêng tư chỉ thấy task đó. — [Asana: permissions](https://asana.com/resources/asana-tips-permissions)
- ClickUp: permission-controlled guest (view/comment/edit/full) trên item cụ thể; view-only guest miễn phí không giới hạn; không mời guest vào Space; quá trần guest thì tính thêm ghế. — [Guest-type user roles](https://help.clickup.com/hc/articles/6310022323991-Guests-overview); [Pricing per user role](https://help.clickup.com/hc/en-us/articles/6303244318999-Pricing-per-user-role-and-plan); [Default permissions](https://help.clickup.com/hc/en-us/articles/26603207201431-Default-user-role-permissions)
- Wrike: request form công khai, người ngoài không cần tài khoản; trao đổi email với người gửi khi form bật tuỳ chọn. — [Wrike blog](https://wrike.com/blog/new-request-forms-external-non-wrike-users); [Email communication with non-Wrike users](https://help.wrike.com/hc/ja/community/posts/7887388446743--From-Wrike-Email-Communication-With-Non-Wrike-Users)

### Inferences
- Không SaaS nào trong nguồn đã tìm chặn ở mức "ẩn cột/trường" cho guest một cách phổ biến (ClickUp chỉnh được quyền xem time tracking/estimate); QLCV-2 với RLS theo công ty + hàm đọc giá trị tiền đã chặt hơn. Khi mở cho thầu phụ/đội lắp ngoài, mẫu "chỉ thấy việc giao cho mình" (monday) + form gửi tiến độ không cần đăng nhập (Smartsheet update request, Wrike external form) là hai mẫu nên cân nhắc — kèm test chéo công ty theo luật repo.

### Gaps
- Không tìm được nguồn chính thức về Wrike External Collaborator (giới hạn quyền, số lượng theo gói), Smartsheet chia sẻ ra ngoài, Notion guest.
- Chưa xác minh được ẩn từng cột với guest ở monday/Asana.
