# ADR-0002: Xương main 1, tư tưởng main 2 — dựng QLCV-2 theo thứ tự Móng → Phòng → Nội quy

- **Trạng thái:** Hướng và thứ tự **đã duyệt** (anh Hùng, 20/11/2026). Phần Sản xuất **đã thay một phần** bởi ADR-0003 (22–23/11/2026,
  `docs/adr/0003-san-xuat.md`; ADR-0003 phần lớn còn là đề xuất). Nhiều câu ở mục 9 còn chạy theo mặc định. Trạng thái từng phần: bảng ngay dưới.
- **Ngày:** 20/11/2026 (bản 2), chép vào repo 26/11/2026. **Tên trong sổ đội:** ADR-QLCV2-02 (sổ đội AI, không có trong repo). PR ghi "ADR-QLCV2-02 §x" là trỏ vào ADR này. Số mục giữ như bản gốc.
- **Đọc cùng:** `docs/adr/0001-nen-xay-qlcv2.md` (nền xây, làm rõ chữ "xương"); `docs/14-mong.md` (từng phần Móng); `docs/15-chia-vung.md`
  (ai viết gì, dải số, chủ hàm); `docs/13-bay-tu-tuong-cot-loi.md` (bảy tư tưởng, câu soát PR); `docs/10-khung-module-dot-a.md`.
- **Bản chép này chỉ giữ quyết định và luật.** Không chép nhật ký làm việc, lịch ước, bản đồ đối tượng chi tiết, phân việc nội bộ (mục 8 bản gốc).

## Trạng thái từng phần

| Phần | Trạng thái |
|---|---|
| QLCV-2 là phần mềm chạy thật duy nhất. main 1 chạy tới ngày chuyển dữ liệu. main 2 dừng code mới, chỉ đọc làm kho | **Đã duyệt** — lời anh 20/11 ở mục 0 (tóm: QLCV-2 là đích, gồm xương main 1 và tư tưởng main 2) và anh chọn "Dừng, dồn sức QLCV-2" (20/11); ADR-0001 D1 (23/11) |
| Thứ tự ba bước Móng → Phòng → Nội quy | **Đã duyệt** — lời anh 20/11 (mục 0) |
| Ba tên Móng / Phòng / Nội quy; lớp "cơ chế" của Nội quy đặt vào Móng (3.2) | Đội đề xuất 20/11. **Đã duyệt** qua cách hiểu ở ADR-0001 D2 (anh "Duyệt, chạy đi", 23/11) |
| Nghĩa chữ "xương main 1 + tư tưởng main 2" | **Đã làm rõ** ở ADR-0001 (23/11). Xem 0.2 |
| Đội AI viết backend và frontend QLCV-2 | **Đã duyệt** — anh 20/11: "Cho, đội AI viết" (câu 9.2); frontend: anh 20/11 "em làm" |
| Người gộp PR | **PM gộp khi đủ cổng** (anh 25/11). *Thay cho:* "pkmax-bit soát và gộp" (20/11). PR đụng tiền, quyền, dữ liệu khách: thêm Codex 0 CHẶN trên commit cuối (anh 26/11). Cổng gộp: `CLAUDE.md` ở gốc repo |
| Sản xuất ở bước 2 (lệnh SX một thẻ một cột, xưởng cùng công ty, nút "Chuyển SX") | **Đã bị thay một phần** bởi ADR-0003 (22–23/11). Anh đã chốt: xưởng bán cho công ty lắp, giá bán xưởng là giá vốn công ty lắp (22/11); hai xưởng là hai công ty riêng (23/11). Mẫu công đoạn, Đơn đặt xưởng, lãi gộp ba cửa, nút "Đặt xưởng": **đề xuất**, chờ đặc tả v0.3 anh duyệt. Trước khi duyệt không xây thêm phần Sản xuất (anh 23/11) |
| K5, K6, K12 làm khác Phụ lục B bản gốc (`nhat_ky.cong_ty_id` không NOT NULL; không bật FORCE RLS; quản trị HST khoá khẩn một mình) | PM duyệt theo tứ hợp 20/11; K12 chờ anh xác nhận. Chi tiết và lý do: `docs/14-mong.md` mục 2 |
| Gia hạn "đề nghị → duyệt" (5.3) | **Đã bị thay** — anh 21/11 bỏ bước duyệt gia hạn (xem 5.3) |

## 0. Bối cảnh
Ba nguồn: **main 1** (repo cũ `backen-pixel/Quanlycongviec`, nhánh `main`, đang chạy thật); **main 2** (nhánh `main2` của repo cũ: đặc tả,
luật, ma trận quyền 18 miền); **QLCV-2** (repo này, CSDL mới). Ngày 20/11/2026 hướng đổi 4–5 lần trong một ngày. ADR này chốt
**một hướng, một thứ tự**. Từ đây đổi hướng chỉ qua sửa ADR (luật 6.3). Lời anh 20/11 (nguyên văn):

> "kiến trúc phải biết rằng làm ở qlcv 2 là bao gồm xương từ main 1 và tư tưởng từ main 2 vào qlcv 2 . kiến trúc đưa ra rõ tại sao
> phải làm khung xương trước rồi mới gắn tương tưởng vào chứ không phải làm lòng vòng. qlcv 2 tư tưởng là qlcv 1 nhưng là quản tính
> túy có đủ kinh nghiệm từ qlcv main1 và 2 đề làm hệ thống hiệu xuất cao không định hướng sai như main 1"

> "phải hiểu là qlcv 2 chưa có đủ khung xương nên là cần phải thực hiện khung xương cơ bản rồi gắn cấu trúc vào từ qlcv main 1 rồi mới đưa phần
> tư tưởng từ main 2 vào qlcv 2. phải gioai thích được tại sao thực hiện tránh làm hiểu lầm là làm đi làm lại mất thời gian"

### 0.1 "Không định hướng sai như main 1": ba gốc rễ
1. **Làm theo yêu cầu từng công ty rồi gõ cứng vào mã.** Khoảng 86 migration mang tên riêng công ty; id công ty gõ thẳng vào mã.
2. **Không có khung chung, mỗi module tự làm một kiểu.** Việc của một dự án nằm ở hai sổ, đồng bộ theo tên, lệch 18,3%. Có file route 7.728 dòng.
3. **Không chốt luật trước khi viết.** Tiền cọc nằm ở 4 bảng, phải chép qua lại; giao diện tính tiền một kiểu, máy chủ tính kiểu khác.

### 0.2 Chữ "xương" — đã làm rõ ở ADR-0001 (23/11)
Lời anh 20/11 ("xương từ main 1 + tư tưởng từ main 2") và 23/11 ("lấy lõi tư tưởng và xương sống của main2") không mâu thuẫn:
- "xương từ main 1" = cấu trúc dữ liệu và luồng người dùng của main 1 → **Phòng**.
- "xương sống của main2" = Dự án là xương sống + điểm chốt, sổ quyết định, luật có phiên bản → cơ chế vào **Móng**, luật cụ thể vào **Nội quy**.
- "tư tưởng từ main 2" = luật main 2 đã nghĩ xong → **Nội quy**.
- "qlcv 2 tư tưởng là qlcv 1" = ý tưởng sản phẩm: làm đúng việc main 1 đang làm, nhưng là bản tinh tuý. Đây là **đích**, không phải một bước.

## 1. Quyết định
**QLCV-2 là phần mềm chạy thật duy nhất: dựng trên Móng QLCV-2, xây Phòng theo main 1, treo Nội quy của main 2, đúng thứ tự
Móng → Phòng → Nội quy** (phương án C, mục 4).

| Tên | Lời anh ứng với | Là gì | Gồm |
|---|---|---|---|
| **Móng** (bước 1) | "khung xương cơ bản" | Phần chung mọi miền dùng | Đăng nhập, công ty, quyền, thẻ + module, cửa ghi chuẩn, nhật ký không xoá, bảng luật có phiên bản, chỗ cắm gốc Dự án, chặn dữ liệu cá nhân, kiểm tự động, khung giao diện Stitch |
| **Phòng** (bước 2) | "xương từ main 1", "gắn cấu trúc vào từ qlcv main 1" | Đối tượng, luồng, tên gọi, dữ liệu như main 1 | Khách, lead/deal, báo giá, đơn, thu tiền, Dự án, sản xuất, giao lắp, bảo hành |
| **Nội quy** (bước 3) | "tư tưởng từ main 2" | Luật, quyền, an toàn tiền, bài học lỗi | Ai được làm gì, tiền chỉ kế toán ghi, hạn gốc không sửa, AI chỉ đề xuất, luật chuyển dữ liệu |

## 2. Lấy gì, không lấy gì
- **QLCV-2 = cách xây:** mã, bảng tiếng Việt, `co_quyen`, `ban_ghi`, Stitch.
- **main 1 = xây cái gì.** Lấy: đối tượng và luồng đã chạy thật; tên cột Kanban, tên giai đoạn người dùng quen; dữ liệu cũ (9.9); luật đang nằm
  trong mã thì chuyển thành dữ liệu; hướng đích "từ cọc, Dự án là xương sống". **Không lấy hình mã cũ:** bảng gộp lead và deal bằng cột `type`;
  tiền rải nhiều bảng; xoá cứng; quyền rải trong mã; luật và id công ty gõ cứng.
- **main 2 = xây cho đúng.** Dùng nguyên nội dung: đặc tả các miền (tệp nháp thì ghi "nháp"), ma trận quyền 18 miền, quyết định A1–A17, luật
  chuyển dữ liệu D1–D9, tiêu chí test, bài học lỗi (vd. xung đột ghi trả mã PT409 rõ, không để thư viện tự thử lại; cửa đọc danh sách có ngay
  PR đầu; chặn dữ liệu cá nhân ở cửa ghi; tính tiền ở CSDL). **Viết lại SQL có chủ đích:** migration main 2 tạo bảng trên CSDL cũ của main 1
  (`crm_leads`, `projects`, `customers`), QLCV-2 không có các bảng đó; gõ SQL là phần rẻ, phần đắt (nghĩ luật, tìm lỗi) main 2 đã làm xong.
  **Không lấy:** khung CI theo chặng; cấu trúc bảng mỗi miền một bộ (trái khối dùng chung ở `docs/10-khung-module-dot-a.md`: lấy **tính chất**,
  không lấy hình bảng); file seed đề xuất; migration trùng số.

## 3. Vì sao theo thứ tự này
**3.1 Đây là thứ tự phụ thuộc, không phải thứ tự ưu tiên.** Như xây nhà: móng → chia phòng như gia đình đang sống → nội quy từng phòng.
Đặt nội quy khi chưa chia phòng thì chia xong phải viết lại. Chia phòng khi chưa đổ móng thì mỗi phòng tự đổ một kiểu móng (chính là main 1).

**3.2 Giấy và mã.** Trên giấy, Nội quy đã xong: đặc tả main 2 viết trước khi có bảng; bước 2 dùng ngay khi viết đặc tả từng Phòng.
Chỉ phần đưa vào mã mới phải chờ chỗ gắn. Ví dụ "chỉ Kế toán ghi phiếu thu": trên giấy là một dòng ma trận; trong mã là chốt chặn
trên sổ thu. Chưa có sổ thu (Phòng) thì không có chỗ đặt chốt; chưa có cửa ghi chuẩn (Móng) thì mỗi sổ tự chế một kiểu chốt.
Nội quy có **hai lớp**: lớp **cơ chế** (một cửa ghi, mặc định chặn, nhật ký không xoá, luật có phiên bản, chặn dữ liệu cá nhân ở cửa ghi)
là ổ cắm chung → **Móng**; lớp **luật cụ thể** (ai ghi tiền, hạn nào khoá) → **bước 3**.

**3.3 Bằng chứng.** Ngày 20/11 đội viết luật tiền của main 2 lên QLCV-2 trước khi có Móng và Phòng tiền: 3 bản, mỗi vòng soát sinh
10–16 lỗi chặn mới, không chốt được. Lỗ còn mở chia hai nhóm: câu hỏi Móng/Phòng (tiền để bảng riêng hay trong thẻ…) — làm Móng và
Phòng trước thì tự có đáp án; câu hỏi nghiệp vụ kế toán (VAT, hoàn tiền…) — phải hỏi kế toán (9.8), song song bước 1.

**3.5 Làm ngược thì phải làm lại.** Nội quy trước Phòng → viết lại luật, chốt, test. Nội quy trước Móng → mỗi luật tự chế cơ chế, sau gom lại.
Phòng trước Móng → mỗi module tự viết cửa ghi, nhật ký, phân trang (giống main 1). Chuyển dữ liệu trước khi Phòng xong → chuyển lại, đối soát lại.

## 4. Phương án đã xét
- **A. Gắn Nội quy main 2 vào QLCV-2 ngay.** Không chọn: luật không có chỗ gắn; đã thử và lòng vòng (3.3).
- **B. Lấy main 2 làm nền chạy thật.** Không chọn: main 2 nằm trên CSDL cũ 354 bảng của main 1, bảng cũ phải sống chung; QLCV-2 có CSDL sạch.
- **C. Móng QLCV-2 → Phòng main 1 → Nội quy main 2. Chọn.** Mỗi thứ làm một lần, đúng chỗ; dữ liệu main 1 chuyển được; luật main 2 có chỗ gắn.

## 5. Ba bước
**Nguyên tắc chạy:**
- Phần giấy của bước 2 (bản đồ Phòng, đặc tả 6 mục từng miền có Nội quy viết sẵn) chạy **song song** bước 1. Chỉ migration bước 2 chờ Móng xong.
- Bước 2 và 3 đi **cuốn chiếu theo miền**: miền nào xong Phòng thì gắn Nội quy miền đó ngay, không chờ hết bước 2.
- Vá hợp pháp (dữ liệu khách, NĐ 13/2023) làm lúc nào cũng được. Đó là cổng cứng, không phải đổi hướng.

### 5.1 Bước 1 — Móng
**Thành phần:** K1 vá đã viết · K2 kiểm tự động (CI) · K3 quyền · K4 ma trận quyền có phiên bản · K5 nhật ký không xoá · K6 chặn theo công ty ·
K7 cửa ghi chuẩn (chống ghi trùng, chống ghi đè) · K8 bảng luật có phiên bản · K9 chỗ cắm gốc Dự án · K10 chặn dữ liệu cá nhân ·
K11 danh sách có trần · K12 khoá tài khoản hai người · K13 khung giao diện · K14 Đợt A (pkmax-bit). Thêm 22/11 theo ADR-0003: K15 lịch
làm việc, K17 bản ghi hai công ty, K18 tổ và tăng ca; K16 đã bỏ. K15, K17, K18 đều **đề xuất, chưa duyệt**, làm đầu miền Sản xuất (nên chờ đặc tả
Sản xuất được duyệt), không thuộc "xong khi". Mục đích, luật, test, tình trạng từng K: `docs/14-mong.md`.

**Mã đã có có phải sửa theo Móng không:** mã mới theo chuẩn Móng; mã cũ sửa khi đụng tới. Trừ ba loại sửa ngay: (1) phần tự áp mọi bảng,
không sửa route (nhật ký không xoá, chặn theo công ty, công ty trong nhật ký); (2) hồi tố vì đụng tiền/quyền: hàm ghi lương và hàm đổi
ma trận quyền nhận cửa ghi chuẩn; (3) danh sách đang cắt âm thầm: thêm trần và cờ "đã cắt". Phần còn lại ghi danh sách "nợ chuẩn" trong `docs/`.

**Xong khi** (PM và pkmax-bit cùng xác nhận):
1. K1–K13 đã gộp vào `main`, mỗi mục có test đỏ trước / xanh sau ghi trong thân PR.
2. Bốn tiêu chí đang "một phần" trong bảng tiêu chí của sổ đội AI thành "có": bỏ vai gõ cứng (K3), ma trận có phiên bản (K4),
   nhật ký không xoá (K5), chặn theo công ty (K6).
3. Kiểm tự động chạy mỗi PR và xanh trên `main`.
   **Lối thoát khi chưa có CI:** đội AI chạy test SQL và test backend trên **đúng commit cuối**, ghi số pass/fail và SHA vào thân PR;
   điều kiện 3 coi là đạt. Tới 26/11 `main` chưa có CI, lối thoát này đang áp.
4. **Mốc anh tự thấy** (trên bản thử dữ liệu giả, đội quay màn hình gửi anh): xoá một dòng nhật ký → bị từ chối; nhân viên thường
   sửa phân quyền hay mở kỳ lương đã chốt → bị chặn, có thông báo rõ; bấm Lưu hai lần liền → chỉ ra một bản ghi;
   người công ty A không thấy gì của công ty B.

- **Không thuộc "xong khi"** (theo dõi riêng): hành động trình anh — chạy migration chuyển nhật ký cũ trên CSDL thật, đặt biến môi trường,
  tắt việc xoá nhật ký 30 ngày trên CSDL thật (phần mã nằm trong K5); Đợt A của pkmax-bit.
- **Ai làm:** đội AI viết K1, K3–K13 và mở PR. **PM gộp khi đủ cổng** (anh 25/11), pkmax-bit soát nếu kịp; *thay cho* "pkmax-bit soát và gộp" (20/11).
  pkmax-bit làm CI (K2) và tự làm Đợt A (K14). Đợt A được nhận vào Móng **trừ hai chỗ**: không "xoá thẻ thì xoá theo"
  (`docs/10-khung-module-dot-a.md` dòng 41); tiền không lấy `ban_ghi_nhay_cam` làm nguồn (`docs/10-khung-module-dot-a.md` dòng 26).
- **Năm hàm hai bên cùng sửa (anh 26/11):** PR sửa thân một trong `ds_ban_ghi`, `chuyen_lead_noi_bo`, `chuyen_buoc`, `luong_den`,
  `tao_the_khach` chỉ gộp khi pkmax-bit xác nhận và đã chạy thử chung với PR #22 (ghi số pass/fail). PR không đụng năm hàm này đi cổng thường.

### 5.2 Bước 2 — Phòng (theo main 1)
**Làm gì:** (1) bản đồ đối tượng main 1 → QLCV-2 thành tài liệu repo: mỗi bảng lõi main 1 có đích hoặc "bỏ" kèm lý do; (2) đặc tả 6 mục
**trước** migration mỗi miền, có cửa đọc danh sách, chép sẵn Nội quy main 2 của miền đó, anh duyệt trước khi viết code; (3) migration tạo
đối tượng; (4) script chuyển dữ liệu chạy lại được, diễn tập trên dữ liệu **giả**; (5) màn Stitch theo luồng main 1 (prototype lead → bảo hành).
Thứ tự miền: CRM (nền là PR #22 của pkmax-bit) → Dự án → báo giá → thu tiền → sản xuất (theo ADR-0003) → giao lắp → bảo hành.

**Điểm bản đồ đã chốt hướng:**
- **Lead và deal: "Một bảng liền như cũ"** (anh chốt 20/11). Một Kanban CRM, cột lead rồi cột deal, vạch chia Lead | Deal. "Chuyển thành deal"
  là điểm chốt có người chốt và sự kiện; báo cáo đếm theo sự kiện, không theo cột `type` như main 1.
- **Tiền:** các bảng tiền cũ (phiếu thu, tiền deal, tiền cọc) về **một** sổ thu chỉ ghi thêm (9.6); phân loại phiếu cũ với kế toán trước, cấm cộng đôi.

- **Sổ tiền không làm hai lần:** bảng sổ thu tạo **một lần, đúng hình cuối**, mặc định chặn: không ai ghi được (trừ script chuyển khi diễn tập
  dữ liệu giả) tới khi Nội quy tiền bật. Bước 3 chỉ **thêm** dòng ma trận và chốt chặn, **không đổi bảng**. Đặc tả Phòng tiền và luật tiền viết cùng lúc.
- **Xong khi:** mọi bảng lõi main 1 có dòng ánh xạ; các miền đã dựng có đặc tả trong `docs/modules/`; diễn tập dữ liệu giả đối soát 100% số
  khách / đơn / tiền theo công ty; **một nhân viên bán hàng và một kế toán quen main 1** (anh chỉ định) đi trọn luồng lead → báo giá → cọc →
  sản xuất → giao → bảo hành trên prototype mà không cần hỏi.
- **Ai làm:** đội AI soạn bản đồ, đặc tả, migration, script; pkmax-bit duyệt tên; PM gộp khi đủ cổng (*thay cho* "pkmax-bit gộp", 20/11);
  kế toán xác nhận phân loại phiếu thu cũ và luồng thu tiền; anh duyệt đặc tả miền tiền và mọi lần nhập dữ liệu thật.

### 5.3 Bước 3 — Nội quy
Luật chi tiết (TT1–TT7) và câu soát PR: `docs/13-bay-tu-tuong-cot-loi.md`.

| Nhóm | Gắn gì | Gắn lên |
|---|---|---|
| Hợp pháp | Dữ liệu cá nhân; bàn giao xưởng chỉ chép mã khách | Phần lớn đã ở Móng; phần theo đối tượng gắn ở đây |
| Giữ lời | Điểm cọc mở gốc Dự án; một deal ≤ một gốc; `han_goc` không sửa; gia hạn ghi bên gây trễ | Dự án, thẻ CRM, sản xuất |
| Tiền | Chỉ Kế toán ghi/đảo phiếu thu; bút đảo; hoàn hai bút; thuế theo ngày hoá đơn; lương | Sổ thu, báo giá, hợp đồng, kỳ lương |
| Điểm chốt + tứ hợp | Danh mục điểm chốt; lý do tứ hợp bắt buộc | Chuyển bước, duyệt luồng |
| Luật và quyền | Ma trận có phiên bản; khoá luật nhạy chỉ chủ phát hành | Bảng luật (Móng) |
| AI | Hàng đợi đề nghị, che dữ liệu cá nhân, không tự ghi, không gửi khách | Công cụ AI |
| KPI | Chỉ tính từ sổ, chạy bóng 1 kỳ | Sổ + bảng luật (chờ anh chọn A11) |
| Chuyển thật | Luật chuyển dữ liệu (9.9) | **Hành động trình anh** |

**Đã thay sau ADR (anh 21/11):**
- **Gia hạn:** bỏ bước duyệt. PM tự gia hạn (hạn mới, bên gây trễ, lý do ngắn, hiệu lực ngay, có nhật ký); hạn gốc vẫn khoá để đo trễ.
  *Thay cho:* "gia hạn đề nghị → duyệt".
- **Ít luật, đo lãi gộp:** không thêm bước duyệt hay luật khi chưa cần; kiểm soát bằng đo lãi gộp từng dự án và nhật ký. Phát sinh: PM chốt,
  không người thứ hai. Áp khi gắn mọi nhóm ở bảng trên.
- Các quyết định tiền khác của anh 21/11 (thu hai đợt, chiết khấu sale tự cho tới 5%) và trạng thái từng luật: `docs/13-bay-tu-tuong-cot-loi.md` (TT2, TT4).

**Xong khi:** mỗi PR có mục "Đối chiếu tư tưởng" theo câu soát ở `docs/13-bay-tu-tuong-cot-loi.md`; bảng tiêu chí và danh sách 18 chỗ ngược
trong sổ đội AI (không có trong repo) đều "đã vá" hoặc "ngoại lệ có lý do tứ hợp". **Ai làm:** đội AI chuyển luật main 2 sang tên QLCV-2 và
viết test; kế toán xác nhận nhóm tiền; PM gộp khi đủ cổng; anh duyệt danh sách luật "chỉ chủ", A11 và mọi hành động chạy thật.

## 6. Luật một chiều chống lòng vòng
1. **Đội AI không mở migration miền nghiệp vụ mới khi Móng chưa đạt "xong khi" (5.1).** Ngoại lệ: vá hợp pháp, vá bảo mật.
   Phần giấy của bước 2 không bị chặn. Việc của pkmax-bit theo câu 9.3.
2. **Mỗi PR ghi "Bước 1 / 2 / 3 — ADR-0002 §x"** (PR cũ ghi "ADR-QLCV2-02 §x", cùng nghĩa). PR không thuộc bước đang mở thì không gộp, trừ vá lỗi.
3. **Đổi hướng chỉ qua sửa ADR này:** bản mới, ghi lời anh nguyên văn, cái giữ / bỏ, lý do tứ hợp. Lời truyền qua phiên khác không đổi thứ tự.
4. **Hình đối tượng lấy từ main 1, luật lấy từ main 2, mã viết theo QLCV-2.** Không chép bảng main 1 nguyên dạng, không chép SQL main 2.
   Đối tượng chưa có dòng trong bản đồ Phòng thì chưa được tạo migration.
5. **Một dữ kiện một chỗ ghi, một cửa ghi.** Mã mới theo chuẩn Móng; mã cũ có danh sách "nợ chuẩn" công khai, sửa khi đụng tới. Không có hai chuẩn cho mã mới.
6. **main 2 chỉ đọc, làm kho.** Luật mới viết thẳng vào đặc tả QLCV-2.

## 7. Hệ quả
- Tính năng tiền mới đến sau Móng; đổi lại, luật tiền gắn một lần. pkmax-bit nhận thêm cơ chế vào Móng (cửa ghi chuẩn, nhật ký không xoá, bảng luật, chỗ cắm gốc Dự án) và kiểm tự động. Từ chối phần nào thì ghi ngoại lệ vào ADR này.
- Rủi ro lớn nhất là nút thắt gộp PR: giảm bằng PR nhỏ, xếp hàng rõ, báo số migration trước (9.4). Rủi ro lệch làn: pkmax-bit làm CRM
  (PR #22) trước Móng; hai bên đi khác thứ tự thì lại làm lại (9.3).
- main 1 vẫn chạy, chỉ sửa lỗi và chặn mất dữ liệu tới ngày chuyển. Sửa lỗi main 1 không phải làm lại.
- QLCV-2 chưa chạy thật nên đổi thứ tự lúc này rẻ nhất. Nhưng kênh Meta/Zalo đã nối thật (chưa kiểm có đang nhận tin thật không), và có một bản sao chứa dữ liệu khách thật
  (`docs/01-ke-hoach-nhan-vien.md`). Mọi migration Móng phải tính tới hai điều này.

## 9. Câu hỏi và trạng thái (cập nhật 26/11/2026)

| # | Ai trả lời | Câu hỏi | Trạng thái / mặc định đang dùng | Chặn gì |
|---|---|---|---|---|
| 9.1 | Anh | main 2 dừng code mới hẳn hay chạy song song? | **Đã trả lời 20/11:** "Dừng, dồn sức QLCV-2". PR main 2 đang mở để nguyên | — |
| 9.2 | Anh | Đội AI viết backend QLCV-2? | **Đã trả lời 20/11:** "Cho, đội AI viết" (backend và frontend). Người gộp: **PM khi đủ cổng** (anh 25/11), *thay cho* "pkmax-bit gộp" (20/11) | — |
| 9.3 | pkmax-bit | Theo thứ tự Móng → Phòng → Nội quy, kể cả với PR #22 (CRM)? | **Mặc định:** #22 gộp như pkmax-bit muốn; đặc tả CRM bước 2 lấy #22 làm nền; PR miền mới của pkmax-bit được soát theo câu soát và báo chỗ lệch | Không chặn; lệch thì rủi ro làm lại |
| 9.4 | Anh + pkmax-bit | Nhánh và dải số migration của đội AI | Nhánh `viec/backen-pixel` theo `docs/06-quy-tac-nhanh-git.md`, PR nhỏ đi lần lượt; ngoại lệ anh cho 26/11: bản sửa lương đi nhánh thứ hai. **Dải số anh giữ 26/11:** pkmax-bit ≤ 299, đội AI 300–399; đã báo pkmax-bit trên PR #22. Chi tiết: `docs/15-chia-vung.md` | Thứ tự PR bước 1 |
| 9.5 | pkmax-bit | Bật CI ngay ở bước 1? | **Mặc định:** chưa có CI thì dùng lối thoát 5.1 điều kiện 3 | Không chặn |
| 9.6 | pkmax-bit | Tiền để bảng riêng hay trong thẻ `ban_ghi`? | **Mặc định:** báo giá, hợp đồng, đơn là thẻ `ban_ghi` có phiên bản; dòng tiền thu/chi ở **sổ riêng chỉ ghi thêm**, bút đảo; không lấy `ban_ghi_nhay_cam` | Migration Phòng tiền (không chặn bước 1, không chặn đặc tả) |
| 9.7 | pkmax-bit | Chỗ cắm gốc + module Dự án (một deal ≤ một gốc) thay thẻ nối thẻ ngang hàng (`docs/04-thiet-ke-phan-quyen-module-luong.md` dòng 101)? | **Mặc định:** có, module Dự án trên `ban_ghi`. K9 viết theo mặc định này | K9 |
| 9.8 | Kế toán (qua anh) | (a) đợt thu tính có VAT hay trước VAT; (b) hoàn tiền thu thừa / huỷ khi đã làm một phần; (c) phạt cọc, phí thiết kế giữ lại có xuất hoá đơn không; (d) công ty chỉ một kế toán thì người thứ hai là ai; (e) hoá đơn MISA lập trước khi vào hệ thống, thuế đổi 01/01/2027, dung sai làm tròn | **Mặc định:** (a) đợt thu ghi số phải thu **có VAT**; (b) lát đầu không làm hoàn, chỉ ghi "cần hoàn" để kế toán chi ngoài; (c) hoãn tới phần hoá đơn; (d) quản trị công ty làm người thứ hai riêng bước xác nhận, có cờ báo chủ; (e) cho ghi, gắn cờ + lý do | (a) chặn luật "đã cọc" / tất toán; (b)–(e) chặn hoá đơn và hoàn tiền |
| 9.9 | Anh | Phạm vi nhập 11.001 khách: toàn bộ (`docs/09-de-xuat-he-thong-erp.md` câu Q1) hay thu tối thiểu? | **Mặc định:** cấu trúc chứa đủ; nhập thật theo thu tối thiểu (khách còn đơn/lead mở + 24 tháng); mỗi lần nhập thật anh duyệt. Luật chuyển (mặc định 25/11, anh đổi được): 2 vòng diễn tập, đối soát 100%, phần mềm cũ chỉ đọc ít nhất 12 tháng, anh duyệt từng lần chuyển thật | Script chuyển bước 2 (không chặn thiết kế) |
