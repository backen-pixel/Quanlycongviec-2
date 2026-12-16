# QLCV2 mạnh lịch lùi, còn hụt hạn gốc

Lập 02/12/2026. Đọc từ sáu ghi chú nghiên cứu ở `docs/nghien-cuu/research_notes/Chức năng quản lý dự án ERP/`.

Dò năm nhóm phần mềm (ERP lớn, ERP chuyên tủ bếp và nhôm kính, phần mềm Việt Nam, công cụ quản lý việc, phần mềm xây dựng và dịch vụ hiện trường), PM kiêm Sale cần **52 chức năng**, chia sáu nhóm và thêm nhóm trợ lý AI. QLCV2 **đã có 17, có một phần 15, chưa có 20**. QLCV2 đi trước thị trường ở ba chỗ. Thứ nhất là **lập lịch lùi từ ngày lắp** (quy định 7 ngày, hạn giai đoạn tính lùi): không sản phẩm nào trong nguồn chứng minh làm tự động ở cấp dự án. Thứ hai là **một chuỗi deal → Sản xuất → Lắp đặt đi qua nhiều công ty**: các phần mềm Việt Nam đã dò không mô tả luồng này. Thứ ba là **phát sinh có phí tự sinh hoá đơn**: các công cụ quản lý việc không làm sẵn. Bốn chỗ hụt lớn nhất: chưa có **hạn gốc bất biến**; gia hạn **chưa bắt lý do ở mọi đường**; phát sinh **chưa có bước khách đồng ý kèm bằng chứng**; chưa có **nghiệm thu lắp đặt**. Thị trường làm cả bốn việc này bằng những cách rẻ (baseline, "Shift Reason", duyệt thay khách kèm lý do, biên bản khách ký). Chỗ hụt thứ năm là quyền: PM không giao việc, không gia hạn, không xem việc trên thẻ Sản xuất hay Lắp đặt của công ty khác. Thị trường mở việc này bằng cách mời người ngoài vào với quyền hẹp. Với QLCV2, mở như vậy là **nới quyền dữ liệu giữa các công ty, phải trình anh Hùng**. Có một lối đi không cần nới quyền cho phần lớn nhu cầu: **PM gửi đề nghị, người phụ trách bên kia bấm duyệt**.

## Cách đọc và độ tin cậy

Mỗi chức năng có bốn dòng: mô tả, cách thị trường làm (có nguồn), trạng thái ở QLCV2 (có bằng chứng), và mức ưu tiên. **P1** = làm ngay, chặn việc hằng ngày hoặc đụng tiền và lời hứa với khách. **P2** = làm trong đợt kế. **P3** = để sau.

Có ba giới hạn cần biết trước. Thứ nhất, migration **291–299 và 400–404 còn là file chưa commit**. Chúng chưa qua soát phiên mới, chưa qua Codex, và chưa rõ đã áp lên CSDL dev hay chưa. Chức năng nào chỉ dựa vào các số này được ghi "(chưa gộp)". Ba số 296, 402, 404 là **NỚI quyền** chéo công ty. Theo CLAUDE.md mục 2.5, chúng cần test chéo công ty trước khi coi là "đã có". Thứ hai, phần "PM làm được / không làm được" trên thẻ công ty khác dựa vào đọc thân hàm và một lần chạy PGlite do người giao việc cung cấp. Ghi chú không chạy lại lần đó. Thứ ba, nhiều nguồn ngành tủ bếp và nhôm kính chỉ là trang giới thiệu hoặc đoạn trích của máy tìm kiếm. Nhiều trang trợ giúp của monday.com và ClickUp chặn tải. "Chưa thấy" nghĩa là chưa tìm ra, không có nghĩa là sản phẩm không có.

## Danh mục chức năng của PM

### Nhóm 1. Giao việc

**1.1 Bộ việc mẫu theo giai đoạn.** Deal tới giai đoạn nào thì tự sinh bộ việc của giai đoạn đó.
- Thị trường: Odoo chép giai đoạn, việc, việc con từ mẫu dự án. "Project Roles" giao việc theo vai khi tạo dự án ([Odoo 19: Project templates](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_templates.html)). ERPNext đổ chuỗi việc mẫu, tính ngày và bỏ qua ngày nghỉ ([ERPNext v13: Project Template](https://docs.frappe.io/erpnext/v13/user/manual/en/projects/project-template)). AMIS và FastWork tự giao việc khi xong một bước quy trình ([MISA AMIS](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/); [FastWork](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work+/fastwork-workplace/tong-quan-quan-ly-cong-viec-tren-fastwork)).
- QLCV2: **Có.** `luu_viec_mau`, `luu_viec_bo`. Từ 235, bộ việc sinh cho mọi giai đoạn. Việc của giai đoạn chưa tới ở trạng thái "chờ giai đoạn". 253 ẩn việc Lead khi thẻ sang Deal. 291 thêm bộ việc theo phân loại. Màn `TabViecMau.jsx`. Người làm là người đặt sẵn hoặc phụ trách thẻ, chưa giao theo vai.
- Ưu tiên: giữ. Giao theo vai (đo, thiết kế, lắp) là **P3**, vì phụ trách thẻ đã đủ dùng. Riêng doc 25 C3 (việc CRM còn mở khi deal xong) là P1 theo doc 25.

**1.2 Checklist, form, minh chứng trong việc.** Mỗi việc có danh sách con, form điền, và bắt tệp hoặc kết quả trước khi tích xong.
- Thị trường: Base tách to-do trong checklist (không hạn) với việc con (có người, có hạn) ([Base: checklist](https://help.base.vn/support/solutions/articles/63000268640-base-wework-create-checklist-in-a-task)). Buildertrend có to-do kèm checklist, hạn, ưu tiên, tệp ([Buildertrend](https://buildertrend.com/help-article/navigating-project-management/)).
- QLCV2: **Có.** Checklist có `nguoi_id`, `uu_tien`, `tep` (242). Form tối đa 60 trường (242). Minh chứng `can_minh_chung` (240), `loai_tep` (241). Phụ trách hoặc giám sát đánh giá đủ hay chưa đủ.
- Ưu tiên: giữ.

**1.3 Người làm, cùng làm, giám sát.** Một việc có một người chính, nhiều người phối hợp và người theo dõi.
- Thị trường: Odoo cho nhiều người nhận một việc ([Odoo 19: Task creation](https://www.odoo.com/documentation/19.0/applications/services/project/tasks/task_creation.html)). Base có giao nhiều người và người theo dõi ([Base Wework](https://help.base.vn/support/solutions/articles/63000284686-base-wework-introduction-about-base-wework)).
- QLCV2: **Có.** `giam_sat_id` và bảng `ban_ghi_viec_nguoi` (240). Người cùng làm được báo và được nhắc hạn.
- Ưu tiên: giữ.

**1.4 Việc chặn và việc tuần tự trong một thẻ.** Việc phải xong thì thẻ mới tiến cột. Việc sau chờ việc trước.
- Thị trường: Odoo để việc sau ở "Waiting" tới khi việc trước xong ([Odoo 19: Task dependencies](https://www.odoo.com/documentation/19.0/applications/services/project/tasks/task_dependencies.html)). ERPNext có "Dependent Tasks" ([ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)). Notion chỉ hiển thị, không chặn ([Notion](https://www.notion.com/nl/help/guides/tasks-manageable-steps-sub-tasks-dependencies)).
- QLCV2: **Có, chặt hơn Notion.** `chan_chuyen` (180) chặn `chuyen_buoc`. `viec_chan` (240) hiện hộp việc chặn. Bộ tuần tự mở lượt bằng `mo_luot_viec` (240).
- Ưu tiên: giữ.

**1.5 Phụ thuộc việc giữa các thẻ trong chuỗi.** Ví dụ: việc "chốt màu cánh" trên deal phải xong thì việc "cắt ván" ở xưởng mới chạy.
- Thị trường: Asana có phụ thuộc giữa các dự án ở gói Advanced. Nguồn này là bài của đối thủ ClickUp ([clickup.com/learn](https://clickup.com/learn/topic/project-management/tools/features/gantt-charts/asana/)).
- QLCV2: **Chưa có.** Việc chặn chỉ xét trong một thẻ (180, 240).
- Ưu tiên: **P3.** Cổng giai đoạn và quy định 7 ngày đã giữ thứ tự lớn. **Cần anh duyệt**, vì PM sẽ thấy trạng thái việc của xưởng.

**1.6 Việc của tôi, việc tôi giao, việc tôi giám sát.** Mỗi người có các màn theo vai.
- Thị trường: FastWork có bốn màn: của tôi, tôi giao, tôi theo dõi, của nhân viên tôi ([FastWork](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work+/fastwork-workplace/tong-quan-quan-ly-cong-viec-tren-fastwork)). JobTread cho xem việc giao cho mình hoặc người khác trên mọi job ([JobTread](https://www.jobtread.com/tasks-and-scheduling)).
- QLCV2: **Có một phần.** `viec_cua_toi` (253) và API `GET /theo-doi/viec-cua-toi` có. Màn "việc tôi giao" và "việc tôi giám sát" chưa thấy.
- Ưu tiên: **P2.** PM giao nhiều việc trên nhiều deal, cần một chỗ để soát lại. Chỉ đọc việc PM đã xem được, không lộ thêm dữ liệu.

**1.7 Bảng giao việc của mọi dự án của tôi.** Một bảng gom việc của mọi deal PM phụ trách, kể cả việc ở xưởng và đội lắp.
- Thị trường: không tìm được nguồn về sản phẩm nào gom việc qua nhiều pháp nhân. Gần nhất là JobTread cho xem việc trên mọi job, nhưng trong một công ty ([JobTread](https://www.jobtread.com/tasks-and-scheduling)).
- QLCV2: **Có một phần.** `ds_viec_nhom` (255) và trang Giao việc trong `QuanLyPhatSinh.jsx`. Bảng này chỉ gom theo một công ty và một bảng thẻ.
- Ưu tiên: **P2.** Phần việc trong công ty mình không cần duyệt. Phần việc trên thẻ công ty khác **cần anh duyệt** (đi theo 6.4).

**1.8 PM giao và sửa việc trên thẻ Sản xuất, Lắp đặt.** PM thêm việc, đổi người, đổi hạn việc ở xưởng hoặc đội lắp của công ty khác.
- Thị trường: Odoo mời người ngoài với ba mức quyền. Mức "Edit with limited access" chỉ sửa việc mình theo dõi ([Odoo 19: Project management](https://www.odoo.com/documentation/19.0/applications/services/project/project_management.html)). monday có quyền "chỉ sửa việc giao cho mình" ([monday: Permissions](https://support.monday.com/hc/en-us/articles/360019222479-Permissions-on-monday-com)). D365 biến người của nhà thầu phụ thành "bookable resource" ([MS Learn](https://learn.microsoft.com/id-id/dynamics365/project-operations/pro/subcontracting/subcontractors-as-bookable-resources)).
- QLCV2: **Chưa có theo vai PM.** `luu_viec_ban_ghi` (253) đòi quyền sửa thẻ. Đường duy nhất là thành viên chéo (282): quản trị hệ sinh thái phải thêm tay, và thẻ Lắp đặt không nằm trong 282. Lần chạy PGlite xác nhận PM không giao được việc trên thẻ Sản xuất hay Lắp đặt.
- Ưu tiên: **P1.** Đây là lõi của "deal điều khiển mọi tiến trình". **Cần anh duyệt** (nới quyền chéo công ty).

**1.9 Xem tải xưởng và đội trước khi giao.** Biết xưởng nào kín lịch trước khi chọn.
- Thị trường: Wrike cộng effort theo người theo ngày ([Wrike: Workload](https://help.wrike.com/hc/en-us/articles/360010835433-Workload-Charts-in-Wrike)). 1Office cảnh báo khi một người bị giao quá nhiều hoặc trùng lịch ([1Office](https://1office.vn/en/cong-viec)). V6 lập lịch theo công suất nhóm ([Cyncly V6](https://www.cyncly.com/products/soft-tech-v6/capabilities)).
- QLCV2: **Có một phần.** `lich_ke_hoach` (278) cho số đếm lịch kín xưởng và đội, tối đa 62 ngày, không tên, không khách. `tong_quan_erp` (288) có tải 14 ngày từng xưởng.
- Ưu tiên: **P3.** Số đếm đã đủ cho quyết định chọn xưởng.

### Nhóm 2. Phát sinh

**2.1 Sổ phát sinh có phí, tự sinh hoá đơn.** Ghi phát sinh. Loại có phí thì vào công nợ deal.
- Thị trường: Acumatica dùng Change Order để lưu vết thay đổi doanh thu, cam kết và chi phí ([Acumatica](https://www.acumatica.com/acumatica-construction-change-management/)). Buildertrend có tuỳ chọn tự lập hoá đơn khi khách duyệt ([Buildertrend: Change Order](https://buildertrend.com/help-article/change-order-overview/)). D365 mới công bố bản xem trước "Change Order Management" ([MC1472214](https://mc.merill.net/message/MC1472214)).
- QLCV2: **Có.** Sổ `ban_ghi_phat_sinh` (130). Loại có phí cần `xem_nhay_cam` và `chot`, rồi sinh hoá đơn (chứng từ 086). Xoá phát sinh có phí: hoá đơn chưa thu thì huỷ, đã thu thì chặn.
- Ưu tiên: giữ.

**2.2 Đề nghị → khách đồng ý → chốt, kèm bằng chứng.** Phát sinh có trạng thái. Khách chưa đồng ý thì chưa thành tiền.
- Thị trường: Procore đi PCO → COR → CO và có người duyệt chỉ định ([Procore](https://support.procore.com/products/online/user-guide/project-level/change-orders)). Buildertrend có hạn duyệt cho khách. Nhà thầu duyệt thay khách được nhưng phải ký và ghi lý do ([Buildertrend](https://buildertrend.com/help-article/change-order-overview/)). JobTread bắt PM ghi lý do và cho đính tệp làm bằng chứng khi duyệt tay ([JobTread](https://support.jobtread.com/change-orders)). Base Request có luồng duyệt nhiều kiểu ([Base](https://help.base.vn/support/solutions/articles/63000284890-base-request-how-to-set-the-order-of-approvers-in-a-request-group)).
- QLCV2: **Chưa có.** Sổ phát sinh (130) ghi thẳng: loại, có phí, số tiền, ngày, ghi chú. Không có trạng thái đề nghị, không có tệp bằng chứng.
- Ưu tiên: **P1.** Phát sinh có phí sinh hoá đơn ngay. Ở ngành này khách hay chốt qua Zalo hay điện thoại. Không lưu bằng chứng thì dễ tranh chấp. Không cần anh duyệt về quyền, nhưng PR đụng tiền nên phải qua Codex.

**2.3 Phân công xử lý phát sinh, tách lỗi khách và lỗi nội bộ.** Mỗi phát sinh thành một việc, ghi nguồn gây ra.
- Thị trường: phần mềm kính mắt NextGen bắt chọn lý do làm lại, tách "customer change" và "not made as ordered" ([NextGen](https://docs.nextgen.com/en-US/file-maintenance-help-for-nextgenc2ae-enterprise-3270135/remake-reasons-291028)). ServiceTitan bắt chọn lý do khi tạm giữ job ([ServiceTitan](https://help.servicetitan.com/docs/dispatch-track-your-technicians)).
- QLCV2: **Có.** Phân công phát sinh (245) có `ps_nguon` (khách / lỗi nhân viên), `ps_khoi`, `ps_khoi_loi`, `ps_loai_id`. Màn `KhoiPhanCong.jsx`.
- Ưu tiên: giữ.

**2.4 Đơn phát sinh hoặc làm lại ở xưởng, nối đơn gốc.** Phát sinh cần làm thêm hàng thì sinh đơn con, không sửa đè đơn gốc.
- Thị trường: A+W Cantor tạo đơn làm lại từ khiếu nại vài cú nhấp, giữ tham chiếu đơn gốc. Nguồn là đoạn trích tìm kiếm ([A+W Cantor](https://www.a-w.com/aw-cantor/aw-erpcim/)). Cyncly V6 có RMA cho thu hồi, sửa, làm lại ([Cyncly](https://www.cyncly.com/industries/windows-doors-glass/residential-manufacturers)).
- QLCV2: **Có một phần (chưa gộp).** `tao_sx_con` (274, thân 296). Sale có `crm.ban_giao` tạo được đơn kiểu `phat_sinh` từ deal, ngày lắp lấy theo deal. PM không đặt được xưởng khác (`xuong_khac`) từ deal.
- Ưu tiên: **P3.** Đặt xưởng khác từ deal **cần anh duyệt** (nới quyền).

**2.5 Phát sinh giảm tiền.** Trừ tiền, giảm giá, sự cố sau bán.
- Thị trường: Acumatica giảm cam kết bằng change order âm ([Acumatica datasheet](https://cdn.acumatica.com/media/2018/01/Acumatica_Construction_Subcontractor-Specialty-Contractor_Datasheet_220831.pdf)).
- QLCV2: **Chưa có** (doc 25 C10).
- Ưu tiên: **P2.** Hay gặp khi lắp sai, nhưng hiếm hơn phát sinh tăng. PR đụng tiền, phải qua Codex. Áp giảm giá cho khách thật vẫn là việc phải trình anh (CLAUDE.md 2.8).

**2.6 Trang quản lý phát sinh toàn dự án.** Xem mọi phát sinh của chuỗi deal → Sản xuất → Lắp đặt ở một chỗ.
- Thị trường: Wrike có ô bảng điều khiển cho các phê duyệt đang chờ ([Wrike: Approvals](https://www.wrike.com/features/approvals)).
- QLCV2: **Có.** `ds_phat_sinh` (248). Chế độ `che="du_an"` (265) gom cả chuỗi. Kéo thả để dời hạn. Xem theo hạn, trạng thái, thẻ, lịch, người. Chỉ thấy việc trên thẻ mình xem được.
- Ưu tiên: giữ.

**2.7 Phát sinh kéo theo lịch.** Đổi ngày lắp thì đơn phát sinh và thẻ Lắp đặt của nó dời theo.
- Thị trường: Infor tính lại kế hoạch khi khách đổi thiết kế ([Infor](https://www.infor.com/industries/industrial-manufacturing/windows-doors)). Không nguồn nào xác nhận change order tự đẩy lịch thi công (ghi chú xây dựng, mục 1).
- QLCV2: **Có một phần.** `dat_ngay_lap` (280) dời ngày xong ở thẻ Sản xuất. Đổi ngày lắp không tới thẻ Lắp đặt của đơn phát sinh, vì cách xa ba bậc (doc 25 S6).
- Ưu tiên: **P3** (doc 25 xếp P3).

### Nhóm 3. Hạn và gia hạn

**3.1 Hạn nhiều lớp.** Hạn thẻ, hạn giai đoạn, hạn việc. Việc kéo theo hạn cột.
- Thị trường: ERPNext có ngày bắt đầu và kết thúc dự kiến trên việc ([ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)). Odoo có mốc đỏ khi quá hạn ([Odoo 19: Milestones](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_milestones.html)).
- QLCV2: **Có.** `han_chot` và `han_gio`. `han_ngay` của giai đoạn (054). Cờ `bat_han` (241) bắt đặt hạn khi vào cột. Trigger 277 kéo hạn việc theo hạn cột.
- Ưu tiên: giữ.

**3.2 Lập lịch lùi từ ngày lắp.** Ngày lắp là mốc. Hạn gia công, hoàn thiện, giao tính lùi từ đó.
- Thị trường: ERP lớn làm qua lập lịch sản xuất từ đơn bán (Odoo MTO), không qua phần dự án ([Odoo 19: MTO](https://www.odoo.com/documentation/19.0/applications/inventory_and_mrp/inventory/warehouses_storage/replenishment/mto.html)). ERP cửa và kính lập lịch xuôi theo công suất rồi hứa ngày giao ([Cyncly FeneVision](https://www.cyncly.com/sv/products/fenevision/capabilities)). Không nguồn nào chứng minh có lịch lùi tự động từ ngày lắp (ghi chú ERP chuyên ngành, mục 2).
- QLCV2: **Có, đi trước thị trường.** `so_ngay_truoc_lap` (260). Quy định 7 ngày (280): lắp D, giao D−1, hoàn thiện D−3…D−2, gia công D−5…D−4. `dat_ngay_lap` dời ngày xong Sản xuất.
- Ưu tiên: giữ. Doc 25 S2 còn một lỗ nhỏ: cột chưa đặt "số ngày trước lắp" thì chưa có cảnh báo ở Cài đặt.

**3.3 Hạn gốc bất biến.** Lưu hạn hứa lần đầu. Đo lệch giữa hạn gốc và hạn hiện tại.
- Thị trường: Wrike lưu baseline và tự tính lệch hạn, dùng được trong bảng điều khiển và bộ lọc ([Wrike: Baseline](https://help.wrike.com/hc/en-us/articles/36424453240594-Baseline-Tracking)). Buildertrend có nút "Set Baseline", rồi hiện độ trượt ([Buildertrend: Schedule](https://buildertrend.com/help-article/schedule-overview/)). JobTread đặt baseline lúc công bố lịch ([JobTread](https://www.jobtread.com/product-updates-3)).
- QLCV2: **Chưa có.** Tìm `han_goc` trong `database/` chỉ thấy một câu chú thích ở 296. Doc 25 C4 xếp P1. Câu Q-25.1 đang chờ anh chốt.
- Ưu tiên: **P1.** Đây là luật nền ở `docs/13`. Thiếu nó thì không đo được "giữ lời với khách". Không nới quyền, nhưng phải chờ anh trả lời Q-25.1.

**3.4 Đổi hạn phải có lý do và bên gây trễ, ở mọi đường.** Mỗi lần dời hạn đều ghi vì sao và bên nào gây ra.
- Thị trường: Buildertrend ghi "Shift Reason" và "Shift Notes" cho mỗi lần dời sau baseline, có tab lịch sử ([Buildertrend](https://buildertrend.com/help-article/schedule-overview/)). Procore có loại chậm tuỳ biến kèm công ty ([Procore: Delay](https://support.procore.com/products/online/user-guide/project-level/daily-log/tutorials/create-delay-entries)). Base và AMIS chỉ sửa thẳng ô hạn ([AMIS](https://helpamis.misa.vn/amis-cong-viec/kb/quan-ly-cong-viec-dang-danh-sach/)).
- QLCV2: **Có một phần (chưa gộp).** `sua_ban_ghi` (296) nhận `ly_do` và `ben_tre` (khách / nội bộ / bên thứ ba). Nhưng SQL không bắt buộc. Chỉ hộp sửa hạn ở chi tiết thẻ bắt nhập. Kéo thẻ và sửa hàng loạt vẫn dời hạn mà không có lý do.
- Ưu tiên: **P1.** Rẻ, và là nguồn dữ liệu duy nhất để biết chậm do ai.

**3.5 Đề nghị đổi hạn có duyệt, hai chiều.** Xưởng xin dời hạn thì PM duyệt. PM muốn dời hạn xưởng thì gửi đề nghị, phụ trách xưởng duyệt.
- Thị trường: các bộ lớn không có sẵn. CoDX có tab "Duyệt gia hạn": duyệt thì dời, từ chối thì giữ ([CoDX](https://www.codx.vn/huong-dan-su-dung-codx-task-cho-nguoi-quan-ly/)). AMIS cho đặt người giao việc làm người duyệt, và đặt hạn riêng cho mỗi cấp duyệt ([AMIS](https://helpamis.misa.vn/amis-cong-viec/kb/thiet-lap-han-cho-moi-cap-phe-duyet/)).
- QLCV2: **Chưa có.**
- Ưu tiên: **P2.** Đây là lối thay cho 3.6. Người duyệt là chủ thẻ, nên **không cần nới quyền**. Đề nghị chỉ mang tên thẻ, hạn, lý do: đúng loại dữ liệu PM đã thấy qua `tom_tat_the`.

**3.6 PM sửa thẳng hạn thẻ Sản xuất, Lắp đặt.** PM tự dời hạn thẻ của công ty khác.
- Thị trường: D365 để PM duyệt giờ của pháp nhân khác ([MS Learn: intercompany](https://learn.microsoft.com/ar-sa/dynamics365/project-operations/project-accounting/create-intercompany-transactions)).
- QLCV2: **Chưa có.** Gia hạn đi qua `sua_ban_ghi` và cần quyền sửa thẻ. Hàm này không có nhánh `sale_dieu_khien_ld`. Sửa hạn deal sau khi thắng cũng bị chặn (luật B7, 048). Phải mở lại giai đoạn trước.
- Ưu tiên: **P2.** **Cần anh duyệt.** Nếu anh không mở, 3.5 đủ dùng.

**3.7 Dời ngày lắp, ngày lấy hàng từ deal; xem trước ảnh hưởng; báo đội.**
- Thị trường: Asana hiện hộp liệt kê các ngày sẽ đổi trước khi lưu ([Asana](https://help.asana.com/s/article/auto-shifting-dates-for-dependent-tasks)). V6 đổi ngày giao bằng cách kéo dòng trên bảng giao hàng ([Cyncly V6](https://www.cyncly.com/products/soft-tech-v6/capabilities)). JobTread gom thay đổi lịch thành một tin rồi mới báo người được giao ([JobTread](https://www.jobtread.com/product-updates/2024-09-19-on-demand-schedule-notifications)).
- QLCV2: **Có một phần (một phần chưa gộp).** `dat_ngay_lap` (280) có điều kiện: không ở quá khứ, không trước ngày lấy hàng. `dat_ngay_giao`, `dat_gio_giao` (402) cho Sale của deal gốc. Trigger 277 dời hạn việc theo. Chưa có bước xem trước. Chưa thấy tin báo đội khi lịch đổi. Đổi ngày lắp sau bàn giao không chặn quy định 7 ngày, chỉ có giao diện báo.
- Ưu tiên: **P3.** Phần lõi đã chạy.

**3.8 Hạn chốt của khách.** Ngày khách phải chốt màu cánh, mặt đá, hệ nhôm, loại kính, hoặc duyệt phát sinh.
- Thị trường: Buildertrend cho mỗi phương án vật liệu một hạn, khách chọn và ký trên cổng ([Buildertrend: Selections](https://buildertrend.com/help-article/selections-and-allowances-overview/)). Hạn duyệt phát sinh hiện trên lịch ([Buildertrend](https://buildertrend.com/help-article/change-order-overview/)).
- QLCV2: **Chưa có** (chưa thấy hàm hay màn).
- Ưu tiên: **P2.** Khách chốt trễ thì xưởng không ra lệnh được. Tính lùi từ ngày bắt đầu sản xuất là khớp với 3.2. Quá hạn thì ghi `ben_tre = khach`.

### Nhóm 4. Nhắc nhở

**4.1 Tự nhắc hạn sắp tới và quá hạn.**
- Thị trường: monday kiểm mỗi nửa đêm, gửi báo khi đã qua ngày mà trạng thái chưa đổi ([monday](https://support.monday.com/hc/en-us/articles/360000227739-Alerts-and-Reminders-with-Automations)). Asana có trigger "sắp tới hạn" và "quá hạn". Người dùng than email quá hạn gửi mỗi ngày ([Asana forum](https://forum.asana.com/t/due-date-is-approaching-and-task-is-overdue-e-mail-triggers/113678)). Odoo tô màu xanh, cam, đỏ theo hạn ([Odoo: Activities](https://www.odoo.com/documentation/19.0/applications/essentials/activities.html)).
- QLCV2: **Có.** `nhac_han_crm()` (185, thân 404): hạn hôm nay, ngày mai, quá hạn trong 7 ngày. Chống trùng bằng `nhac_da_gui`.
- Ưu tiên: giữ.

**4.2 Báo PM khi thẻ Sản xuất, Lắp đặt quá hạn hoặc sắp hạn.**
- Thị trường: Asana có quy tắc cấp danh mục dự án, chạy khi "Work is overdue" ([Asana forum](https://forum.asana.com/t/save-time-and-manage-portfolio-workflows-at-scale-with-portfolio-rules/915400)).
- QLCV2: **Có một phần (chưa gộp).** 404 thêm loại `pm_the_qua_han`: báo phụ trách deal gốc, mỗi thẻ một lần mỗi hạn, chỉ tên thẻ và ngày. Chưa có báo "sắp hạn".
- Ưu tiên: **P2.** Thêm "sắp hạn" chỉ dùng cùng trường dữ liệu với 404, nên không mở thêm. Bản thân 404 vẫn phải qua cổng soát.

**4.3 Nhắc tay theo chuỗi.** PM bấm nhắc phụ trách thẻ ở xưởng hay đội lắp.
- Thị trường: Smartsheet tự gửi "update request" để người nhận sửa vài trường ([Smartsheet](https://help.smartsheet.com/articles/2479266-automatically-request-updates-on-tasks)).
- QLCV2: **Có (chưa gộp).** `nhac_chuoi` (404): lời nhắn tối đa 300 ký tự, nút ở `CanXuLy.jsx` và `DaiGiaiDoan.jsx`. Thêm `nhac_the` (186, tối đa 100 thẻ) và `nhac_viec_phat_sinh` (255, mỗi người một lần mỗi 10 phút). `nhac_chuoi` chưa chặn bấm liên tục.
- Ưu tiên: giữ. Nên thêm giới hạn bấm như `nhac_viec_phat_sinh` (P3).

**4.4 Leo thang lên quản lý.** Quá hạn N ngày mà chưa ai xử lý thì báo quản lý của người làm.
- Thị trường: không sản phẩm nào tự biết quản lý theo sơ đồ tổ chức. monday và Asana dựng bằng trigger cộng một cột người ([monday](https://support.monday.com/hc/en-us/articles/360002725619-How-to-create-alert-reminders)). Procore và Buildertrend không mô tả leo thang (ghi chú xây dựng, mục 5).
- QLCV2: **Chưa có.**
- Ưu tiên: **P2.** QLCV2 đã có phân cấp nhân sự, nên làm tốt hơn thị trường được. Báo quản lý **trong công ty chủ thẻ** thì không nới quyền.

**4.5 Nhắc khi xưởng hay đội lắp lâu chưa tiếp nhận.**
- Thị trường: Buildertrend gửi yêu cầu xác nhận để thầu phụ nhận hoặc từ chối hạng mục ([Buildertrend help center](https://helpcenter.buildertrend.net/s/article/Schedule-Overview)). Procore ghi "Ball in Court" để biết việc đang chờ ai ([Procore](https://support.procore.com/products/online/user-guide/project-level/punch-list/tutorials/about-punch-list-emails)).
- QLCV2: **Có một phần.** `du_an_can_xu_ly` (287) có dòng `xuong_chua_nhan`. Thẻ Lắp đặt lâu chưa ai tiếp nhận thì chưa nhắc (doc 25 L3).
- Ưu tiên: **P2.**

**4.6 Tóm tắt định kỳ.** Một tin mỗi ngày hoặc mỗi tuần gom việc trễ, thay cho nhiều tin lẻ.
- Thị trường: Procore có email gom nhiều mục quá hạn ([Procore](https://support.procore.com/products/online/user-guide/project-level/punch-list/tutorials/about-punch-list-emails)).
- QLCV2: **Chưa có** (doc 25 A7). Báo cáo ngày (267) là báo cáo cá nhân, không theo dự án.
- Ưu tiên: **P3.** "Cần xử lý hôm nay" đã gánh phần lớn.

**4.7 @nhắc người công ty khác trong bình luận.**
- Thị trường: Asana cho người được mời vào một việc thấy riêng việc đó ([Asana](https://asana.com/resources/asana-tips-permissions)).
- QLCV2: **Chưa có.** `nguoi_nhac_ban_ghi` (188) chỉ gợi ý người trong công ty của thẻ.
- Ưu tiên: **P3**, vì `nhac_chuoi` đã thay được. **Cần anh duyệt**: lộ danh sách nhân sự và nội dung bình luận qua công ty khác.

**4.8 Nhắc khách: lịch đo, lịch lắp, "đang tới".**
- Thị trường: Jobber nhắc lịch qua SMS hoặc email, có tin "On my way" kèm tên thợ ([Jobber](https://help.getjobber.com/hc/en-us/articles/7297135528855)). Getfly gửi ZNS qua Zalo OA theo sự kiện. Đây là tính năng mở rộng ngoài gói cơ bản ([Getfly](https://helpdesk.getfly.vn/web-version/interactive-blocks/questions-about-facebook-and-zalo)).
- QLCV2: **Chưa thấy** trong ghi chú, dù kênh Zalo đã nối thật.
- Ưu tiên: **P3.** **Cần anh duyệt**: đây là gửi tin cho khách thật (CLAUDE.md 2.8).

### Nhóm 5. Theo dõi tiến độ sản xuất và lắp đặt

**5.1 Tổng quan dự án có dự báo trễ.**
- Thị trường: Mozaik có "Job Dashboard" xem trọn một job ([Mozaik](https://www.mozaiksoftware.com/products/mozaik-enterprise)). Asana chưa tự đặt trạng thái "at risk" khi có việc quá hạn ([Asana forum](https://forum.asana.com/t/automatically-update-project-status/517583)).
- QLCV2: **Có, đi trước Asana.** `ds_du_an` (287): 7 chặng, `du_bao` tự tính (trễ / nguy cơ / đúng / chưa hạn, 284). Không hiện số tiền. Màn `DuAnTongQuan.jsx`.
- Ưu tiên: giữ.

**5.2 Cần xử lý hôm nay.**
- Thị trường: Base Reminders gom việc trong 7 ngày trước và sau hôm nay, tách mục hôm nay và mục trễ ([Base](https://help.base.vn/support/solutions/articles/63000284687-reminders-reminders-of-tasks-to-be-completed)).
- QLCV2: **Có.** `du_an_can_xu_ly` (287) có 6 loại, tối đa 100 dòng. `tong_quan_erp` (288) thêm `cong_giao_chan` và `chua_du_7_ngay`.
- Ưu tiên: giữ. Nên dùng màu xanh, cam, đỏ như Odoo.

**5.3 Dự án của tôi.**
- Thị trường: FastWork có màn "Công việc của tôi" ([FastWork](https://help.fastwork.vn/fastwork-help-center/huong-dan-s-dung-chi-tiet/fastwork-work+/fastwork-workplace/tong-quan-quan-ly-cong-viec-tren-fastwork)).
- QLCV2: **Có một phần.** Nút "Của tôi" lọc ở giao diện theo **họ tên** phụ trách deal. Hai người trùng tên sẽ lẫn nhau.
- Ưu tiên: **P2.** Sửa nhỏ: lọc theo id. Không lộ thêm dữ liệu.

**5.4 Chi tiết dự án gom cả chuỗi, có 5 giai đoạn tóm tắt.**
- Thị trường: SAP B1 chia dự án thành giai đoạn, mỗi giai đoạn có % và việc vướng ([SAP B1 guide](https://innormax.com/wp-content/uploads/2021/11/How_to_Work_with_Project_Management_in_SAP_Business_One_9.3.pdf)). Odoo tự đánh dấu mốc đạt khi mọi việc gắn với mốc đã xong ([Odoo](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_milestones.html)).
- QLCV2: **Có.** `chi_tiet_du_an` (285), `giai_doan_du_an` (403, chưa gộp), `hanh_trinh_ban_ghi` (294). Màn `DuAnChiTiet.jsx`, `DaiGiaiDoan.jsx`. Tiền tách ra `tien_du_an` (286), hiện theo quyền xem tiền.
- Ưu tiên: giữ.

**5.5 Thao tác ngay trên trang dự án.** Giao việc, ghi phát sinh, gia hạn mà không phải mở từng thẻ.
- Thị trường: ERPNext tạo việc, chấm công, đơn mua ngay từ bảng điều khiển dự án ([Frappe](https://docs.frappe.io/erpnext/projects/introduction/getting-started)). Odoo tạo và sửa mốc ngay trên bảng dự án ([Odoo](https://www.odoo.com/documentation/19.0/applications/services/project/project_management/project_milestones.html)).
- QLCV2: **Có một phần.** Trang Dự án chỉ đọc. Ngoại lệ là hộp Kế hoạch Sản xuất và Vận chuyển / Lắp đặt (`HopKeHoachSx.jsx`) và nút Nhắc (404).
- Ưu tiên: **P2.** Chỉ cho thao tác trên thẻ PM đã có quyền (deal), nên không nới quyền.

**5.6 Phần trăm hoàn thành.**
- Thị trường: SAP B1 tính % theo giai đoạn, tổng 100% ([Firebear](https://firebearstudio.com/blog/sap-business-one-project-management.html)). ERPNext dùng trọng số việc ([ERPNext: Task](https://docs.frappe.io/erpnext/user/manual/en/tasks)).
- QLCV2: **Có một phần.** `ds_du_an` có `tien_do` (284). Ghi chú chưa rõ công thức.
- Ưu tiên: **P3.** 7 chặng và 5 giai đoạn đã cho biết tiến độ.

**5.7 PM xem việc, tệp, nhật ký của thẻ Sản xuất, Lắp đặt.**
- Thị trường: Odoo có mức quyền "Read" cho người ngoài ([Odoo](https://www.odoo.com/documentation/19.0/applications/services/project/project_management.html)). Asana có quyền chỉ bình luận ([Asana](https://asana.com/resources/asana-tips-permissions)). Allmoxy cho khách theo dõi trạng thái đơn thời gian thực ([Allmoxy](https://allmoxy.com)).
- QLCV2: **Chưa có.** `chi_tiet_du_an` (285) chỉ trả việc, tệp, nhật ký của thẻ người xem có quyền. Thẻ khác chỉ hiện tóm tắt (`mo_duoc = false`).
- Ưu tiên: **P2.** **Cần anh duyệt** (mở dữ liệu chéo công ty).

**5.8 Gantt toàn dự án.**
- Thị trường: Wrike có đường găng ([Wrike](https://help.wrike.com/hc/en-us/sections/1500000799822-Gantt-Chart)). Buildertrend có Gantt với phụ thuộc và lead/lag ([Buildertrend](https://buildertrend.com/help-article/schedule-overview/)).
- QLCV2: **Chưa có.** Lịch tổng 35 ngày (288) chỉ là số đếm. `KeHoachTuan.jsx` có Gantt nhưng không gắn dự án.
- Ưu tiên: **P3.** Đơn tủ bếp ngắn, mốc cố định theo quy định 7 ngày. Dải mốc đáng tiền hơn Gantt.

**5.9 Lịch lắp và bảng điều phối đội.**
- Thị trường: ServiceTitan có bảng điều phối theo ngày và tuần, tô màu theo trạng thái ([ServiceTitan](https://help.servicetitan.com/v1/docs/use-the-new-daily-and-weekly-dispatch-board)). Odoo Planning có bước công bố ca, công bố xong mới gửi email cho nhân viên ([Odoo: Planning](https://www.odoo.com/documentation/19.0/applications/services/planning.html)).
- QLCV2: **Có một phần.** `LichLapTuan.jsx` (262, 298): 7 ngày, chỉ công ty đang chọn, xuất CSV.
- Ưu tiên: **P3.** Lịch này là của đội lắp. PM đã có `lich_ke_hoach`.

**5.10 Ngày lắp thực tế và nghiệm thu.** Ảnh, biên bản, chữ ký khách. Thiếu thì không đóng việc lắp.
- Thị trường: Odoo Field Service cho thợ điền biên bản rồi khách ký tại chỗ ([Odoo Field service](https://www.odoo.com/documentation/saas-19.4/applications/services/planning/field_service.html)). Một phần thêm của bên thứ ba chặn chuyển việc sang Done khi chưa có chữ ký ([Odoo Apps: bb_fsm](https://apps.odoo.com/apps/modules/19.0/bb_fsm)). Innergy Site Manager cho đội lắp chụp ảnh và báo tiến độ theo phòng ([Woodshop News](https://www.woodshopnews.com/tools-machines/innergy-upgrades-with-site-manager-app)).
- QLCV2: **Chưa có** (doc 25 L1, P1). Chỉ có minh chứng tệp chung trên việc (240).
- Ưu tiên: **P1.** Nghiệm thu là điểm chốt để thu tiền đợt cuối. Ghi nghiệm thu ở thẻ Lắp đặt thì không cần duyệt. **Đưa ảnh và biên bản lên deal cho PM xem thì cần anh duyệt.**

**5.11 Rủi ro dự án, nhật ký quyết định, biên bản họp.**
- Thị trường: 1Office có AI dự báo trễ và giao việc từ biên bản họp ([1Office](https://1office.vn/en/cong-viec)).
- QLCV2: **Chưa có** (chưa thấy hàm hay trang).
- Ưu tiên: **P3.**

### Nhóm 6. Phối hợp nhiều công ty

**6.1 Bàn giao Sản xuất và Lắp đặt từ deal.**
- Thị trường: Odoo có luật liên công ty: một bên tạo đơn mua thì bên kia tự sinh đơn bán ([Odoo 13](https://www.odoo.com/documentation/13.0/applications/inventory_and_mrp/purchase/replenishment/multicompany/setup.html)). Allmoxy cho hai site tự đặt hàng của nhau ([Woodworking Network](https://woodworkingnetwork.com/news/woodworking-industry-news/allmoxy-announces-new-training-facility-and-b2b-ordering)).
- QLCV2: **Có.** `tao_the_san_xuat`, `ke_hoach_ldvc`. Chỉ bàn giao khi deal đã chốt (279). Đội xưởng tự vào thẻ (293).
- Ưu tiên: giữ.

**6.2 Thấy thẻ công ty khác ở mức tóm tắt.**
- Thị trường: OCA khuyên không dùng tài khoản quản trị để tạo chứng từ liên công ty, vì quản trị bỏ qua luật bản ghi ([OCA](https://github.com/OCA/multi-company/blob/58a02de20ba93843c39bfa9c1fcb2dd8ae9459a4/inter_company_rules/README.rst)).
- QLCV2: **Có.** `tom_tat_the` (281): giai đoạn, hạn, phụ trách, ngày lắp, ngày giao, đã tiếp nhận. Không tiền, không SĐT. Chiều ngược có `thong_tin_lenh` (274).
- Ưu tiên: giữ.

**6.3 Đổi xưởng, đổi đơn vị lắp khi bên kia chưa tiếp nhận.**
- Thị trường: không tìm được nguồn.
- QLCV2: **Có (một phần chưa gộp).** `doi_ban_giao_sx` (295) và `doi_don_vi_lap` (402). Chỉ khi chưa tiếp nhận, chưa việc nào xong. Báo hai bên.
- Ưu tiên: giữ.

**6.4 Vai "PM của deal" trên thẻ Sản xuất, Lắp đặt trong chuỗi.** Một vai tự có, không phải nhờ quản trị thêm tay.
- Thị trường: Odoo có ba mức quyền cho người ngoài, mặc định chỉ thấy việc mình theo dõi ([Odoo](https://www.odoo.com/documentation/19.0/applications/services/project/project_management.html)). ClickUp cấp quyền xem, bình luận, sửa trên từng mục ([ClickUp](https://help.clickup.com/hc/articles/6310022323991-Guests-overview)).
- QLCV2: **Có một phần.** Thành viên chéo (282) chỉ do quản trị hệ sinh thái thêm, và không áp cho Lắp đặt. Các việc chéo được mở từng việc một qua `crm.ban_giao` và `sale_dieu_khien_ld` (402).
- Ưu tiên: **P1.** Đây là nền cho 1.8, 3.6, 5.7, 1.7. **Cần anh duyệt.** PR phải kèm test chéo công ty (CLAUDE.md 2.5).

**6.5 Huỷ hoặc tạm dừng lan xuống.** Deal thua hay bị xoá thì thẻ Sản xuất, Lắp đặt không chạy tiếp.
- Thị trường: không tìm được nguồn.
- QLCV2: **Chưa có** (doc 25 C5, P1).
- Ưu tiên: **P1.** Cách làm không cần duyệt: báo và gửi đề nghị huỷ, phụ trách bên kia bấm. **Tự đổi trạng thái thẻ công ty khác thì cần anh duyệt.**

**6.6 Đội lắp thuê ngoài báo tiến độ qua form.**
- Thị trường: Wrike có form công khai, người ngoài điền không cần tài khoản ([Wrike blog](https://wrike.com/blog/new-request-forms-external-non-wrike-users)). Procore cho thầu phụ ghi nhật ký ở trạng thái chờ, tổng thầu duyệt sau ([Procore](https://support.procore.com/products/online/user-guide/project-level/daily-log/tutorials/create-delay-entries)).
- QLCV2: **Chưa có.**
- Ưu tiên: **P3.** **Cần anh duyệt**: đây là kênh đưa dữ liệu ra ngoài, phải có test chéo công ty.

**6.7 Cổng khách: xem tiến độ, duyệt phát sinh, chốt vật liệu.**
- Thị trường: Buildertrend cho khách xem lịch, duyệt phát sinh, chọn vật liệu, gửi bảo hành ([Buildertrend](https://buildertrend.com/communication/construction-client-portal/)). JobTread cho chọn khách thấy toàn lịch, chỉ giai đoạn, hay chỉ việc giao cho khách ([JobTread](https://www.jobtread.com/customer-portals)).
- QLCV2: **Chưa có.**
- Ưu tiên: **P3.** **Cần anh duyệt** (kênh ra ngoài, dữ liệu khách).

### Nhóm 7. Trợ lý AI

**7.1 Hỏi trợ lý về dự án.**
- Thị trường: 1Office gợi ý người nhận việc theo khối lượng ([1Office](https://1office.vn/en/cong-viec)). AMIS tạo việc từ tin nhắn chat, AI gợi ý tiêu đề ([AMIS](https://amis.misa.vn/tinh-nang-moi-san-pham/tinh-nang-amis-cong-viec/)).
- QLCV2: **Có một phần.** `congCu.js` có 17 công cụ chỉ đọc: `du_an`, `phat_sinh_du_an`, `xuong_tre_han`, `lich_lap`… Chưa có công cụ CRM (doc 25 M1, M2).
- Ưu tiên: **P2.** Doc 25 xếp P1. Ở đây xếp P2 vì nằm ngoài sáu nhóm chính.

**7.2 Trợ lý thao tác có xác nhận.** Giao việc, nhắc thay PM, sau khi PM bấm đồng ý.
- Thị trường: Asana cho AI soạn nháp cập nhật trạng thái nhưng không tự đăng ([Asana forum](https://forum.asana.com/t/automatically-update-project-status/517583)).
- QLCV2: **Chưa có.** Doc 25 A4 chờ câu Q2.
- Ưu tiên: **P3.** Chờ anh chốt Q2. Luật "AI chỉ đề xuất" vẫn giữ.

## Bảng tổng hợp 52 chức năng

| # | Chức năng | QLCV2 | Ưu tiên | Cần anh duyệt |
|---|---|---|---|---|
| 1.1 | Bộ việc mẫu theo giai đoạn | Có | giữ | — |
| 1.2 | Checklist, form, minh chứng | Có | giữ | — |
| 1.3 | Người làm, cùng làm, giám sát | Có | giữ | — |
| 1.4 | Việc chặn, tuần tự trong thẻ | Có | giữ | — |
| 1.5 | Phụ thuộc việc giữa các thẻ | Chưa | P3 | Có |
| 1.6 | Việc tôi giao, tôi giám sát | Một phần | P2 | — |
| 1.7 | Bảng việc mọi dự án của tôi | Một phần | P2 | Phần chéo công ty |
| 1.8 | PM giao việc trên thẻ SX / LĐ | Chưa | P1 | Có |
| 1.9 | Xem tải xưởng, đội | Một phần | P3 | — |
| 2.1 | Sổ phát sinh → hoá đơn | Có | giữ | — |
| 2.2 | Đề nghị → khách đồng ý → chốt | Chưa | P1 | — (qua Codex) |
| 2.3 | Phân công, tách lỗi khách / nội bộ | Có | giữ | — |
| 2.4 | Đơn phát sinh / làm lại ở xưởng | Một phần | P3 | Đặt xưởng khác |
| 2.5 | Phát sinh giảm tiền | Chưa | P2 | — (qua Codex) |
| 2.6 | Trang quản lý phát sinh dự án | Có | giữ | — |
| 2.7 | Phát sinh kéo theo lịch | Một phần | P3 | — |
| 3.1 | Hạn nhiều lớp | Có | giữ | — |
| 3.2 | Lập lịch lùi từ ngày lắp | Có | giữ | — |
| 3.3 | Hạn gốc bất biến | Chưa | P1 | Chờ Q-25.1 |
| 3.4 | Lý do + bên trễ ở mọi đường | Một phần | P1 | — |
| 3.5 | Đề nghị đổi hạn có duyệt | Chưa | P2 | — |
| 3.6 | PM sửa thẳng hạn SX / LĐ | Chưa | P2 | Có |
| 3.7 | Dời ngày lắp, xem trước, báo đội | Một phần | P3 | — |
| 3.8 | Hạn chốt của khách | Chưa | P2 | — |
| 4.1 | Tự nhắc hạn | Có | giữ | — |
| 4.2 | Báo PM quá hạn / sắp hạn SX, LĐ | Một phần | P2 | — |
| 4.3 | Nhắc tay theo chuỗi | Có | giữ | — |
| 4.4 | Leo thang lên quản lý | Chưa | P2 | — |
| 4.5 | Nhắc khi chưa tiếp nhận | Một phần | P2 | — |
| 4.6 | Tóm tắt định kỳ | Chưa | P3 | — |
| 4.7 | @nhắc người công ty khác | Chưa | P3 | Có |
| 4.8 | Nhắc khách qua Zalo | Chưa | P3 | Có |
| 5.1 | Tổng quan dự án, dự báo trễ | Có | giữ | — |
| 5.2 | Cần xử lý hôm nay | Có | giữ | — |
| 5.3 | Dự án của tôi (lọc theo id) | Một phần | P2 | — |
| 5.4 | Chi tiết dự án, 5 giai đoạn | Có | giữ | — |
| 5.5 | Thao tác ngay trên trang dự án | Một phần | P2 | — |
| 5.6 | Phần trăm hoàn thành | Một phần | P3 | — |
| 5.7 | PM xem việc, tệp thẻ SX / LĐ | Chưa | P2 | Có |
| 5.8 | Gantt toàn dự án | Chưa | P3 | — |
| 5.9 | Lịch lắp, bảng điều phối | Một phần | P3 | — |
| 5.10 | Ngày lắp thực tế, nghiệm thu | Chưa | P1 | Phần PM xem |
| 5.11 | Rủi ro, nhật ký quyết định | Chưa | P3 | — |
| 6.1 | Bàn giao SX / LĐ từ deal | Có | giữ | — |
| 6.2 | Thấy tóm tắt thẻ công ty khác | Có | giữ | — |
| 6.3 | Đổi xưởng, đơn vị lắp | Có | giữ | — |
| 6.4 | Vai "PM của deal" trên SX / LĐ | Một phần | P1 | Có |
| 6.5 | Huỷ / tạm dừng lan xuống | Chưa | P1 | Nếu tự huỷ |
| 6.6 | Form cho đội lắp thuê ngoài | Chưa | P3 | Có |
| 6.7 | Cổng khách | Chưa | P3 | Có |
| 7.1 | Hỏi trợ lý về dự án | Một phần | P2 | — |
| 7.2 | Trợ lý thao tác có xác nhận | Chưa | P3 | Chờ Q2 |

## Mười ba chức năng phải trình anh, phần còn lại tự làm được

Các chức năng còn thiếu tách làm hai nhóm, theo một câu hỏi: **làm xong thì PM, hoặc người ngoài công ty, có thấy thêm hay sửa thêm dữ liệu của công ty khác không?**

**Cần anh Hùng duyệt (mở thêm dữ liệu hoặc nới quyền chéo công ty, hoặc thêm kênh ra ngoài):** 6.4 vai "PM của deal" trên thẻ Sản xuất, Lắp đặt; 1.8 PM giao, sửa việc trên các thẻ đó; 3.6 PM sửa thẳng hạn thẻ đó; 5.7 PM xem việc, tệp, nhật ký thẻ đó; 1.7 phần gom việc thẻ công ty khác; 1.5 phụ thuộc việc giữa các thẻ; 4.7 @nhắc người công ty khác; 5.10 phần đưa ảnh và biên bản nghiệm thu lên deal; 6.5 nếu chọn tự huỷ thẻ công ty khác; 2.4 phần đặt xưởng khác từ deal; 6.6 form cho đội lắp thuê ngoài; 6.7 cổng khách. Thêm 4.8 nhắc khách qua Zalo, vì gửi tin cho khách là việc luôn trình anh (CLAUDE.md 2.8). Mọi PR trong nhóm này phải kèm **test chéo công ty**; thiếu test là CHẶN (CLAUDE.md 2.5). Bốn chức năng đầu nên gộp thành **một phiếu trình** về vai "PM của deal", để anh quyết một lần.

**Không nới quyền, làm theo cổng thường:** 3.4 lý do và bên trễ ở mọi đường; 2.2 đề nghị, khách đồng ý, bằng chứng; 3.5 đề nghị đổi hạn có duyệt; 6.5 dạng đề nghị huỷ; 5.10 phần ghi nghiệm thu ở thẻ Lắp đặt; 4.2 thêm "sắp hạn"; 4.4 leo thang trong công ty chủ thẻ; 4.5 nhắc chưa tiếp nhận; 5.3 lọc "của tôi" theo id; 5.5 thao tác trên trang dự án (chỉ thẻ đã có quyền); 1.6 việc tôi giao; 3.8 hạn chốt của khách; 2.5 phát sinh giảm; 2.7; 3.7; 4.6; 5.6; 5.8; 5.11; 7.1. Có ba lưu ý. Thứ nhất, 3.3 hạn gốc không nới quyền nhưng **chờ anh trả lời Q-25.1**. Thứ hai, 7.2 chờ câu Q2. Thứ ba, 2.2 và 2.5 đụng tiền, nên **phải qua Codex** (CLAUDE.md 2.5).

Điểm đáng chú ý nhất: thị trường giải bài phối hợp nhiều bên bằng cách **mời người ngoài vào** (Odoo, monday, ClickUp, D365). QLCV2 có thể giải phần lớn bài này bằng **đề nghị – duyệt** (3.5, 6.5, `nhac_chuoi`). Cách này giữ nguyên RLS theo công ty, và bớt hẳn số việc phải trình. Chỉ còn 1.8 và 5.7 là thật sự cần PM chạm vào thẻ công ty khác.

## Lộ trình dựng đề xuất

1. **Gộp an toàn phần đã viết.** Migration 291–299 và 400–404 cần soát ở phiên mới, chạy Codex cho 296, 402, 404 (NỚI quyền), viết test chéo công ty, ghi số pass/fail trên đúng commit. Chưa xong bước này thì các dòng "chưa gộp" trong báo cáo chưa tính là "có".
2. **Hạn gốc và lý do bắt buộc (3.3, 3.4).** Hỏi anh câu Q-25.1 trước. Sau đó bắt `ly_do` và `ben_tre` ở SQL cho mọi đường đổi `han_chot`.
3. **Phát sinh có bằng chứng (2.2).** Thêm trạng thái đề nghị → khách đồng ý → chốt. Duyệt thay khách thì bắt lý do và tệp. Hoá đơn chỉ sinh ở bước chốt.
4. **Nghiệm thu ở thẻ Lắp đặt (5.10, phần không cần duyệt).** Ghi ngày lắp thực tế, ảnh, biên bản. Thiếu thì không đóng thẻ.
5. **Nhắc và lọc rẻ (4.2 sắp hạn, 4.5, 4.4, 5.3, giới hạn bấm `nhac_chuoi`).**
6. **Lối đề nghị – duyệt (3.5, 6.5 dạng đề nghị).** Dùng chung một khung đề nghị.
7. **Trình anh một phiếu về vai "PM của deal" (6.4).** Anh duyệt thì làm 1.8, rồi 5.7, 3.6, 1.7. Anh không duyệt thì bước 6 là đủ.
8. **Đợt kế (P2):** thao tác trên trang dự án (5.5), hạn chốt của khách (3.8), phát sinh giảm (2.5), việc tôi giao (1.6), công cụ CRM cho trợ lý (7.1).
9. **Để sau (P3):** Gantt, tóm tắt định kỳ, % hoàn thành, cổng khách, form đội lắp ngoài, nhắc khách qua Zalo, trợ lý thao tác. Mỗi chức năng cần trình anh làm riêng phiếu.

## Kết luận

Khoảng cách giữa QLCV2 và thị trường không nằm ở số tính năng. Nó nằm ở **dữ liệu để đo lời hứa**. QLCV2 đã tính được ngày lắp, hạn lùi, dự báo trễ, mà sản phẩm khác chưa làm. Nhưng chưa lưu hạn gốc, chưa bắt lý do, chưa có bằng chứng khách đồng ý phát sinh, chưa có biên bản nghiệm thu. Bốn thứ này đều rẻ, đều không nới quyền, và cùng tạo ra một bảng "chậm do ai, bao nhiêu ngày, tốn bao nhiêu". Với chủ doanh nghiệp, bảng này đáng giá hơn Gantt hay cổng khách.

Về quyền chéo công ty, nên chọn mặc định là **đề nghị – duyệt** thay cho mời người ngoài vào. Như vậy chỉ còn một câu cần anh Hùng quyết: PM có được trực tiếp giao việc và xem việc trên thẻ xưởng, đội lắp hay không. Câu đó nên trình một lần, sau khi bộ 402–404 đã qua soát và có test chéo công ty, để anh quyết trên nền đã kiểm chứng.
