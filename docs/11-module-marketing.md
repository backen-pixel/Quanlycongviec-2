# 11 — Kiến trúc module Marketing: kết nối Facebook, Zalo

Lập 18/11/2026. Chỉ có **kiến trúc**; quy tắc chi tiết làm sau. Anh chọn làm Marketing trước, nên thứ tự cũ (Marketing để cuối,
docs/09 §4) thay bằng thứ tự ở cuối tài liệu này. Dựng trên khung module (docs/10).

## Ý chính

Marketing **không phải một hệ riêng**, mà là một module trên khung module (`ban_ghi` + giai đoạn), cộng thêm hai phần mới:

- **Chiều vào:** tin nhắn hoặc lead từ Facebook và Zalo → webhook → hàng đợi → ghép vào **khách** (`doi_tac`) → tạo hoặc cập nhật **thẻ Marketing**.
- **Chiều ra:** trả lời từ thẻ, hoặc nút Zalo / Facebook trong luồng → **hàng đợi `luong_viec` đã có** → thợ chạy nền gọi API.

Khi thẻ Marketing đủ điều kiện, **luồng đã có** chuyển nó sang CRM, dùng `ban_ghi_lien_ket` để giữ dấu vết về kênh nguồn.

## Thành phần

| # | Thành phần | Loại | Vai trò |
|---|---|---|---|
| 1 | `ket_noi_kenh` | Bảng mới | Mỗi công ty có các kết nối: loại (`fb_page`, `zalo_oa`), id trang hoặc OA, token. Token chỉ backend đọc được, không bao giờ trả về trình duyệt (docs/08 đợt 3) |
| 2 | Cổng webhook `/api/webhooks/facebook`, `/api/webhooks/zalo` | Route mới | Kiểm chữ ký, ghi dữ liệu thô vào `tin_vao`, trả 200 ngay. Phải gắn **trước** `express.json`, vì kiểm chữ ký cần body gốc |
| 3 | `tin_vao` | Bảng mới (hàng đợi vào) | Mỗi sự kiện một dòng, khoá theo id tin của nền tảng để không xử lý trùng. Lỗi thì thử lại, giống `luong_viec` |
| 4 | Thợ xử lý | Thêm việc vào thợ chạy nền đã có | Ghép người gửi với `doi_tac` (theo id Facebook / Zalo, sau đó theo SĐT), ghi tin vào hội thoại, tạo hoặc cập nhật thẻ Marketing |
| 5 | `doi_tac` | Khối của khung (đưa lên từ đợt B) | Khách, kèm các định danh kênh và kênh nguồn |
| 6 | Hội thoại khách: `kh_hoi_thoai`, `kh_tin_nhan` | Khối mới | Tin nhắn hai chiều theo khách và kênh, hiện trong thẻ. **Tách khỏi chat nội bộ** (017–019), vì người ngoài không phải nhân viên |
| 7 | Module `marketing` | Cấu hình, không cần mã | Giai đoạn kiểu Mới → Đang tư vấn → Đủ điều kiện / Rác. Bật các khối đối tác, hội thoại, nhãn (chiến dịch) |
| 8 | Nút luồng Zalo / Facebook | Thêm loại việc vào `luong_viec` | Thợ gửi tin; kết quả ghi `luong_nhat_ky` (docs/08 đợt 3) |
| 9 | Làm mới token | Việc định kỳ của thợ | Token của Zalo OA có hạn ngắn, phải làm mới bằng refresh token |

## Dùng lại, không viết mới

- Hàng đợi, thợ chạy nền, thử lại, nhật ký: lấy từ 025.
- Luồng chuyển thẻ Marketing sang CRM, và các nút Chờ, Thông báo: lấy từ 023 và 025.
- Quyền xem thẻ, hội thoại, khách: theo quyền module `marketing.*`, sinh ra khi tạo module.
- AI tóm tắt hội thoại, phân loại lead: dùng công cụ AI đã có, làm sau.

## Điều kiện bên ngoài (người phải làm tay, chạy song song với việc viết mã)

| Kênh | Cần có |
|---|---|
| Facebook | Meta app, Page, xác minh doanh nghiệp, App Review cho quyền nhắn tin và đọc lead. Chỉ được trả lời trong 24 giờ kể từ tin cuối của khách |
| Zalo | OA đã xác thực, app trên Zalo for Developers, đăng ký webhook. Nhắn chủ động ngoài khung tư vấn phải dùng ZNS (mẫu được duyệt, trả phí từng tin) |
| Cả hai | **Địa chỉ HTTPS công khai** cho webhook. Môi trường dev cần một đường hầm (tunnel) |

Số giờ và luật của từng nền tảng phải kiểm lại trên tài liệu chính thức khi bắt đầu làm, vì các nền tảng hay đổi.

## Thứ tự mới

| Bước | Làm | Chờ |
|---|---|---|
| 0 | Gộp PR #2 | Codex soát, anh Hùng duyệt |
| 1 | Khung module tầng 1 (`chuc_nang`) + khối `doi_tac` | Bước 0 |
| 2 | `ket_noi_kenh`, webhook, `tin_vao`, thợ xử lý, hội thoại khách. **Làm Facebook trước** (webhook và test dễ hơn), Zalo sau | Bước 1. Meta app ở chế độ dev đủ để thử với tài khoản của mình |
| 3 | Chiều ra: nút luồng và trả lời từ thẻ | App Review của Facebook, OA của Zalo |
| 4 | Báo cáo kênh: lead từ đâu, ra đơn bao nhiêu (bước Học) | Có dữ liệu CRM chuyển tiếp |

Các khối tệp, checklist, nhãn của đợt A làm song song hoặc ngay sau bước 1, vì không chặn Marketing.

## Tình trạng (18/11/2026), chưa commit, chờ gộp PR #2

**Đã có mã cho bước 1 và bước 2 (chiều vào, Facebook):**
- `029_khung_module_doi_tac.sql`: `chuc_nang`, khách, module Marketing.
- `030_ket_noi_kenh_hoi_thoai.sql`: kết nối, `tin_vao`, hội thoại.
- `routes/webhook.js`, `luong/tinVao.js`, `routes/ketNoi.js`.
- Khối Khách và Hội thoại trong thẻ; trang **Marketing › Mạng xã hội** (`/modules/marketing/social`, tab Facebook / Zalo, hội thoại gần đây).

**Đã kiểm:**
- Test SQL 27/27 trên Postgres 17 ở máy (Supabase giả lập).
- Test backend 36/36.
- Đã soát rủi ro cao một vòng và sửa hết mục CHẶN / NÊN SỬA.

**Cập nhật cuối ngày 18/11 (Mạng xã hội đủ 4 mục cho Facebook và Zalo):**
- 029, 030, 031 đã chạy trên DB thật. **032, 033 chưa chạy**; mã backend mới đọc cột `ket_noi_kenh.tu_dong` (033) nên trang Cài đặt / Nhắn tin báo "Lỗi máy chủ" cho tới khi chạy 033.
- `033_hop_thu_gui_tin.sql`: hộp thư (`hop_thu`, `hop_thu_chi_tiet`, `hop_thu_da_doc`), trả lời khách qua hàng đợi (`gui_tin_khach` → thợ `luong/tinRa.js`; khung Facebook 24 giờ, Zalo 7 ngày; chặn gửi trùng trong 10 giây; kết nối tắt thì tin chờ thành lỗi), danh bạ theo kênh (chỉ kèm thẻ / hội thoại mình xem được), tự động theo kết nối (trả lời tin đầu khi tin còn trong khung, giao người ít việc nhất nếu thẻ chưa có người, báo lead mới, tìm SĐT di động 10 số đứng riêng), làm mới token Zalo kiểu so-rồi-đổi.
- Zalo OA: đăng nhập OAuth v4 (PKCE) → nhập OA Secret Key (kiểm chữ ký webhook) → nối. Không có nhập tay token cho Zalo.
- Kiểm: test SQL 29/29 (có test âm cho SĐT, danh bạ, gửi trùng, kết nối tắt), backend 56/56, build đạt; trang Zalo hiện đủ 4 mục trên trình duyệt (dữ liệu chờ 033).

**Cài đặt từng Trang / OA (034):** ở Mạng xã hội › Cài đặt, mỗi Trang có **Công ty sở hữu** (công ty kinh doanh cùng HST; chia lead chọn sẵn công ty này, xếp đầu danh sách) và **Người phụ trách** (thành viên đang làm của đơn vị nhận lead; lead mới giao ngay người này, chưa đặt hoặc người đó đã nghỉ thì quay về tự giao người ít việc nhất). Phải chạy 034 **trước** khi deploy backend: danh sách kết nối đọc hai cột mới.

**Tự chuyển lead về công ty sở hữu (037):** Trang đã chọn công ty sở hữu → khách nhắn lần đầu, thẻ Marketing chung tạo ra rồi chuyển ngay sang CRM công ty đó (như Chia lead): thẻ Marketing vào giai đoạn thắng, khách được chép sang, thẻ CRM giao **Người phụ trách** (giờ là nhân viên đang làm của công ty sở hữu) và gắn **Khu vực** (khu vực đang dùng của công ty sở hữu), báo người phụ trách (chưa giao thì báo quản lý công ty). Hội thoại đi theo thẻ CRM: tin sau của khách vào thẳng thẻ đó, người nhận trả lời ngay trong khối "Hội thoại với khách" trên thẻ (cần quyền sửa thẻ; Facebook 24 giờ, Zalo 7 ngày). Chuyển không được (công ty sở hữu chưa có CRM…) → thẻ ở lại Marketing chung, giao như cũ, không mất tin. Chia lead tay về đúng công ty sở hữu cũng dùng người + khu vực của Trang, và cũng chuyển hội thoại sang thẻ mới. Chạy 037 **trước** khi deploy backend (danh sách kết nối đọc cột khu_vuc_id).

**Tên khách (038):** webhook Facebook / Zalo chỉ gửi mã khách, không gửi tên. Khách nhắn lần đầu → backend hỏi tên trước khi tạo thẻ (Facebook: User Profile API `GET /{PSID}?fields=name` bằng token Trang; Zalo: `/v3.0/oa/user/detail` bằng access token OA), thẻ và bản chép sang CRM mang tên thật. Khách cũ còn tên mặc định ("Khách Facebook …1234"): thợ chạy nền hỏi dần 10 người mỗi lượt. Không lấy được → giữ tên mặc định, thử lại sau 1 ngày; tin vẫn ghi bình thường. Chỉ thay tên còn đúng tên mặc định, tên nhân viên đã sửa giữ nguyên. Facebook: hỏi hồ sơ theo PSID trước (cần Meta duyệt Business Asset User Profile Access); không được thì đọc tên người tham gia hội thoại của Trang (`/{page}/conversations?user_id=`, chỉ cần pages_messaging — chưa có xác nhận chính thức của Meta là luôn trả tên khi chưa duyệt). Chạy 038 trước khi deploy backend.

**SĐT của khách (039):** chỉ quét tin khách gửi đến; lấy mọi số di động VN trong tin, đưa về dạng 0xxxxxxxxx (+84 / 84 → 0), bỏ các số thuộc phía Trang: số có trong tin Trang / nhân viên đã gửi ở hội thoại, số trong mẫu trả lời tự động, số nhập ở ô "SĐT của Trang / shop" (Tự động › Tìm SĐT), số điện thoại nhân viên trong HST. Lấy số đầu tiên còn lại. Khách đã có số (cả bản ở công ty nhận lead) thì không quét nữa. Chạy 039 **trước** khi deploy (màn Tự động gửi mục sdt_trang — DB cũ từ chối).

**Chạy tự động (040):** đầu tab Tự động có bảng "Chạy tự động": mỗi Trang / OA một công tắc, kèm các mục đang bật; nút Bật tất cả / Tắt tất cả. Tắt = tạm dừng mọi mục ở tab Tự động (trả lời tin đầu, tự giao người, báo lead mới, tìm SĐT) của Trang đó, cài đặt từng mục giữ nguyên; lưu các mục không bật lại Trang đang tắt. Tự chuyển lead về công ty sở hữu và người phụ trách (tab Cài đặt) vẫn chạy. Cần quyền "Quản lý kết nối kênh" ở mọi Trang được chọn, thiếu một là không đổi Trang nào. Chạy 040 trước khi deploy.

**Tiến trình (041):** tab Tự động có khu "Tiến trình" — nhật ký từng việc tự động đã làm với khách (bảng tu_dong_nhat_ky, đọc qua nhat_ky_tu_dong, chỉ người "Quản lý kết nối kênh"): chuyển lead (sang công ty nào / lỗi gì), tự giao người, trả lời tin đầu, báo lead mới, tìm SĐT (số lấy được / bỏ qua vì chưa bật, Trang tắt, hay số của phía Trang), lấy tên (tên / lý do kênh báo, vd Meta chưa duyệt quyền). Lọc theo Trang (HopLoc), tự tải lại khi có tin. Giữ 30 ngày. Bật "Tìm SĐT" (từ tắt) thì quét lại tin cũ của khách chưa có số. Chạy 041 trước khi deploy (dat_ten_khach thêm tham số p_loi). 042: SĐT trong nhật ký lưu dạng che (091****678); người không xem được khách (hoặc khách đã xoá) không thấy tên khách và kết quả lấy SĐT / tên; lọc kênh trong DB; quét lại tin cũ chỉ 100 hội thoại gần nhất, bỏ qua khi Trang tắt. Chạy 042 trước khi deploy (backend gửi p_kenh).

**Chỉ tạo lead khi có tên + SĐT (043):** mục ở tab Tự động (tu_dong.tao_the = du_ten_sdt; Trang có sẵn đã bật, Trang mới mặc định tạo ngay như cũ). Khách nhắn: tin vẫn ghi, hội thoại vẫn hiện ở Hộp thư (nhãn "Chưa có lead"), tự trả lời tin đầu vẫn chạy; thẻ lead (kèm tự chuyển công ty sở hữu, tự giao, báo lead) chỉ tạo khi có tên (lấy từ Facebook / Zalo) và SĐT (luôn quét tin khách, bỏ số phía Trang). Đủ lúc nào tạo lúc đó (tin có SĐT / tên lấy được sau / quét lại tin cũ), tin trước đó gắn vào thẻ. Hội thoại chưa có thẻ: xem / trả lời theo quyền module nhận lead của Trang ở phạm vi cả công ty. Nhật ký ghi "Chờ tên / SĐT". Không áp lên công tắc Chạy tự động (tắt vẫn chờ đủ). Chạy 042 + 043 trước khi deploy.

**Hộp thư — lọc + thông số (044):** đầu màn Nhắn tin có ô thông số (hội thoại, chưa đọc, đã có lead, chưa có lead, có tên, có SĐT, khách nhắn hôm nay — bấm "Chưa đọc" / "Đã có lead" / "Chưa có lead" để lọc) và bảng theo Trang / công ty nhận lead. Bộ lọc (HopLoc): Trang / OA, công ty nhận lead (thẻ đã chuyển sang công ty nào; chưa có thẻ thì công ty sở hữu của Trang), lead, chưa đọc. Số liệu chỉ tính hội thoại người xem được (hop_thu_loc dùng chung quyen_hoi_thoai). Chạy 044 trước khi deploy.

**Chịu tải nhiều Trang (045):** thợ tin vào xử lý các Trang / OA song song (tối đa 8 cùng lúc), tin của cùng Trang giữ thứ tự — một Trang dồn tin không làm chậm Trang khác. Mỗi tin một lần gọi DB (ghi_tin_vao: ghi tin + ghi tên + báo xong / hẹn lại); khách mới hỏi DB một lần cho cả lượt (khach_can_ten_nhieu); khách nhắn nhiều tin trong lượt chỉ hỏi tên một lần. Hộp thư gom tín hiệu realtime 1,5 giây rồi tải một lần. Chạy 045 trước khi deploy backend.

**Realtime (035):** webhook nhận tin xong và người dùng bấm Gửi đều "kích" thợ xử lý tin ngay (`kichTinNhan`), không chờ lượt 15 giây. Có tin mới hoặc tin gửi đổi trạng thái thì DB phát `hop_thu` (chỉ mã hội thoại) vào kênh riêng `hst:<HST>`; màn Nhắn tin nghe rồi tải lại qua API. Tải lại 60 giây một lần chỉ còn là dự phòng. Chạy 035 **trước** khi deploy, nếu không màn Nhắn tin chỉ còn tải lại 60 giây một lần.

**Khoá app Meta theo hệ sinh thái (036):** quản trị HST nhập App ID / App Secret / Configuration ID ở Mạng xã hội › Cài đặt › Cấu hình app. Máy chủ kiểm khoá với Meta, mã hoá App Secret (KHOA_TOKEN_KENH) rồi lưu bảng `app_kenh` (người dùng không đọc thẳng; App Secret không trả về), tự sinh Verify token. Đăng nhập Facebook, kiểm token, callback xoá dữ liệu dùng khoá của HST; HST chưa khai thì dùng biến môi trường như cũ. Webhook: khoá chung (biến môi trường) nhận tin mọi Trang; khoá của HST chỉ nhận tin Trang thuộc đúng HST đó (HST A không giả được tin cho Trang của B). Chưa làm: Zalo vẫn dùng biến môi trường; Trang đã nối bằng app chung trước khi HST khai app riêng sẽ bị kiểm bằng app của HST (có thể báo "Token do app khác" → nối lại qua app của HST). Chạy 036 **trước** khi deploy: không đọc được bảng thì thợ kiểm token dừng lượt.

**CRM nhìn thấy dữ liệu marketing (050):** `ds_ban_ghi` trả thêm cho mỗi thẻ `nguon` (của khách gắn thẻ), `trang` (tên Trang / OA
của các hội thoại gắn thẻ) và `tin_cuoi_khach`; không trả SĐT (SĐT vẫn ở khối Khách của thẻ). Trang module (CRM và mọi module khác):
thẻ Kanban hiện tên Trang dưới SĐT và đếm thời gian từ **lần khách nhắn cuối** thay vì lần cập nhật khi thẻ là lead; Danh sách thêm cột
**Nguồn** (kênh + Trang / OA) và huy hiệu tin chưa đọc; **Bộ lọc** (HopLoc) thêm khu "Lead từ marketing" — kênh (Facebook / Zalo /
Không qua kênh), Trang / OA (lấy từ chính dữ liệu đang xem), "Khách đang chờ trả lời" — và khu "Ngày tạo thẻ" (Tuần này / Tháng này /
Tuỳ chỉnh, tham khảo bộ lọc lead của QLCV1). Khu marketing chỉ hiện khi module thật sự có thẻ đến từ kênh. **Thêm thông tin marketing trong CRM (051):** thẻ chi tiết — đầu khối "Hội thoại với khách" ghi Trang / OA khách nhắn vào,
"Khách nhắn … trước" và khung trả lời còn lại (Facebook 24 giờ, Zalo 7 ngày; sắp hết thì hổ phách, quá thì đỏ "Hết khung trả lời");
web tự tính từ tin cuối của khách, chặn thật vẫn là `han_tra_loi` trong DB lúc gửi. Danh sách thêm cột "Khách nhắn". Tổng quan thêm
khối "Lead theo Trang / OA" 30 ngày — `tong_quan_module` trả thêm `theo_trang` (thẻ nhắn vào nhiều Trang thì tính cho từng Trang,
nên tổng có thể lớn hơn số thẻ). Chạy 051 trước khi deploy; chưa chạy thì khối Tổng quan tự ẩn.

Bản vẽ Stitch đối chiếu: `design/stitch-crm/` (project "QLCV2 · CRM", design system "Executive Precision mềm").
Chạy 050 trước khi deploy
cũng được: frontend thiếu trường thì chỉ không hiện ô lọc Trang và cột Nguồn rỗng.

**Thứ tự triển khai:** chạy 029, 030 **trước**, deploy backend **sau**. Nếu deploy backend trước, route danh sách module tự lùi về truy vấn cũ khi thiếu cột `chuc_nang`; thợ chạy nền ghi lỗi `tin_vao_nhat` nhưng vẫn chạy phần còn lại.

**Còn lại / chấp nhận:**
- Thẻ tạo từ tin nhắn chưa có người phụ trách, nên chưa ai được báo. Quản lý Marketing phải chia thẻ (sau này có thể dùng nút luồng "Cập nhật việc → giao cho vai trò").
- ~~CRM chưa có giao diện tìm và gắn khách có sẵn~~ — xong ở 070–072: khối Khách trong thẻ tìm / gắn / tạo / gỡ khách; trang **CRM › Khách hàng** (`/modules/crm/customers`: danh sách, chi tiết kèm thẻ + hội thoại, gộp khách trùng SĐT); **Cài đặt CRM › Số chặn** (số bị chặn không tự tạo lead). Chạy 070 → 071 → 072 trước khi deploy backend.
- Tên khách Facebook tạm là "Khách Facebook …1234" cho tới khi lấy hồ sơ qua Graph API. URL tệp của Facebook sẽ hết hạn; chỉ giữ được lâu khi có khối Tệp.
- Kết nối không xoá được, chỉ tắt. Token phải đúng là của Trang mới lưu được.
- Chưa chạy trên Supabase thật; chưa thử với Trang thật (cần M1, M3).

## Công ty tự kết nối Trang Facebook (đề xuất, 18/11/2026)

### QLCV1 làm thế nào, và vì sao không nhân rộng được

Khảo sát `C:\Projects\Quanlycongviec`:
- **Thêm Trang:** người dùng tự làm trên Meta (tạo app, lấy token), rồi **dán tay Page ID + token** vào CRM. Không có đăng nhập Facebook, không chọn Trang từ danh sách.
- **App:** một Meta app chung trong env cho mọi công ty, thêm một app riêng chỉ để nhận Lead của 1 Trang VPT.
- **Đăng ký webhook cho từng Trang** (`subscribed_apps`): làm tay bằng nút trong tab Webhook. Quên bước này là lỗi hay gặp nhất: Dashboard báo xanh mà không có tin về.
- **Token:** để chữ thường, không mã hoá. Nhắc "sau 30 ngày" thay vì hỏi Facebook xem token còn sống không, nên token chết không ai biết.
- **Rủi ro chưa kiểm:** `facebook_pages` có policy `USING (true)` (`database/42_facebook_integration.sql:111`); không thấy migration nào thu quyền anon.

Kiểu này chỉ chạy được khi có người rành Meta ngồi làm cho từng công ty, nên không thể để mọi công ty tự thêm.

### QLCV2 hiện tại (030)

Cũng là dán tay ID + token, nhưng đã có:
- kiểm token đúng của Trang;
- chỉ quản trị HST làm được;
- token không trả về trình duyệt.

Vẫn **thiếu**:
- tự đăng ký webhook cho Trang;
- kiểm token còn sống;
- gỡ kết nối;
- mã hoá token.

### Đề xuất: "Kết nối bằng Facebook", một app cho cả nền tảng

| Bước | Người dùng thấy | Máy chủ làm |
|---|---|---|
| 1 | Bấm **Kết nối bằng Facebook** ở Marketing › Mạng xã hội, tab Facebook | Tạo `state` ký số (gắn người + công ty, sống 10 phút), chuyển sang hộp đăng nhập của Facebook (Facebook Login for Business) |
| 2 | Đăng nhập Facebook, tick các Trang cho phép | — |
| 3 | Quay về QLCV2, thấy danh sách Trang mình quản lý | Kiểm `state`, đổi `code` lấy token người dùng (dùng App Secret, ở máy chủ), gọi `/me/accounts` lấy Trang + page token |
| 4 | Chọn Trang, chọn module nhận thẻ, bấm **Kết nối** | Với mỗi Trang: kiểm chưa thuộc công ty khác; **tự gọi `POST /{page}/subscribed_apps`** (messages, messaging_postbacks, message_echoes); `debug_token` để ghi app phát hành, quyền thực có, hạn; lưu token **đã mã hoá** |
| 5 | Thẻ Kết nối hiện trạng thái từng Trang: Đang nhận / Cần kết nối lại | Thợ chạy nền **mỗi ngày** gọi `debug_token`. Token chết hoặc mất quyền thì đổi trạng thái và báo quản trị |
| 6 | Bấm **Gỡ** | Gọi `DELETE /{page}/subscribed_apps`, xoá token, tắt kết nối |

Giữ form dán tay hiện có làm đường dự phòng, cho trường hợp dùng System User token của Business Manager.

**Đã làm (18/11/2026), chưa commit.** Chạy theo mặc định F1 và F3.

Chỗ đặt và quyền:
- Kết nối nằm **trong module Marketing**: trang **Mạng xã hội** (`/modules/marketing/social`, tab Facebook / Zalo; có mục trong menu phân hệ Marketing). Trang Cấu hình công ty không còn phần này.
- Quyền mới `ket_noi_kenh.quan_ly`, mặc định cấp cho Quản lý công ty. Quản trị HST luôn có quyền.

Bảo vệ token:
- Token mã hoá AES-256-GCM bằng khoá `KHOA_TOKEN_KENH` (`helpers/maHoa.js`).
- `luu_ket_noi_kenh` **chỉ backend gọi được**, vì backend phải kiểm token đúng Trang trước khi ghi. DB vẫn kiểm quyền theo người đã đăng nhập.

Luồng OAuth:
- `state` được ký, kèm cookie gắn với trình duyệt người bấm, nên link đăng nhập gửi cho người khác không dùng được.
- `?fb_loi=` chỉ mang mã lỗi; câu hiển thị do web tự dịch.

Vòng đời kết nối:
- Kết nối xong thì tự đăng ký webhook cho Trang.
- Kiểm token mỗi ngày bằng `debug_token`. Nếu lỗi nằm ở phía mình (App Secret sai, khoá đổi) thì dừng cả lượt, không đánh hỏng hàng loạt.
- Gỡ kết nối thì huỷ đăng ký webhook và xoá token; lịch sử khách và hội thoại vẫn giữ.
- Trang đã nối hoặc từng nối với công ty khác thì bị chặn. Muốn chuyển Trang sang công ty khác thì làm tay khi có trường hợp thật.

Kiểm tra:
- Test SQL 27/27, backend 46/46, build đạt.
- Đã soát rủi ro cao vòng 2 và sửa 1 mục CHẶN: người dùng gọi thẳng hàm ghi token để nhận vơ Trang.

**Cấu hình máy chủ (env):** `FB_APP_ID`, `FB_APP_SECRET`, `FB_VERIFY_TOKEN`, `KHOA_TOKEN_KENH`, `APP_URL`, tuỳ chọn `FB_LOGIN_CONFIG_ID`. Phải khai trong Meta app hai địa chỉ:
- URL chuyển về: `<APP_URL>/api/connect/facebook/callback`.
- Webhook: `<địa chỉ API>/api/webhooks/facebook` (Render: `https://qlcv2-api.onrender.com/api/webhooks/facebook`). Trang Cài đặt hiện sẵn các URL này kèm nút chép.

**Việc làm một lần ở phía Meta** (chủ nền tảng làm, không phải từng công ty):
- Meta app loại Business, có Facebook Login for Business, Messenger, Webhooks.
- Xác minh doanh nghiệp (Business Verification).
- Có URL chính sách riêng tư và cách xoá dữ liệu.
- **App Review: Advanced Access** cho `pages_show_list`, `pages_messaging`, `pages_manage_metadata`, `pages_read_engagement` (sau thêm `leads_retrieval`). Theo kinh nghiệm QLCV1, mất khoảng 2–4 tuần.
- **Chưa duyệt xong** thì chỉ người có vai trò trong app (admin, developer, tester) kết nối được, đủ để thử với Trang của mình.
- Có thể Meta yêu cầu đăng ký Tech Provider khi phục vụ Trang của doanh nghiệp khác. Cần kiểm lại trên tài liệu Meta lúc làm.

### Cần anh quyết

| # | Câu hỏi | Mặc định nếu chưa trả lời |
|---|---|---|
| F1 | Ai trong công ty được kết nối Trang: chỉ quản trị HST, hay thêm quyền mới "Quản lý kết nối kênh" để quản lý công ty tự làm? | **Đã làm theo mặc định:** thêm quyền mới, cấp cho Quản lý công ty |
| F2 | Doanh nghiệp nào đứng tên Meta app và làm xác minh? | — (bắt buộc phải có; **còn chờ**) |
| F3 | Trang đã nối với công ty khác: chặn (bên kia phải gỡ trước), hay cho chuyển nếu người kết nối mới chứng minh được quyền quản trị Trang? | **Đã làm theo mặc định:** chặn |

## Cần anh quyết trước bước 2

| # | Câu hỏi |
|---|---|
| M1 | Kết nối Page / OA nào trước, của công ty nào? |
| M2 | Ai được xem hội thoại với khách? Có lưu SĐT, ảnh khách gửi không? Đây là dữ liệu cá nhân (NĐ 13/2023), trùng câu Q3 của docs/07 |
| M3 | Đã có địa chỉ production (HTTPS) để đăng ký webhook chưa? |
