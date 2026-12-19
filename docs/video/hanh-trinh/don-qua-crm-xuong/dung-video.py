# Dựng video "Đơn của công ty khác vào CRM của công ty sản xuất trước" (migration 645, 646; docs/modules/don-qua-crm-xuong.md).
# Dùng lại mọi bước của ../../du-an/chi-tiet-du-an/dung-video.py, chỉ đổi cảnh và lời.
# Chạy:  python dung-video.py <thư mục ảnh gốc> <thư mục tạm>     (ảnh gốc là ảnh Chrome chụp lúc thử vai 18/12, để NGOÀI repo)
# Lời đọc không nêu tên công ty, tên khách (lời được gửi tới dịch vụ giọng đọc).
import importlib.util, sys
from pathlib import Path

DAY = Path(__file__).parent
sp = importlib.util.spec_from_file_location('dung', DAY.parent.parent / 'du-an' / 'chi-tiet-du-an' / 'dung-video.py')
m = importlib.util.module_from_spec(sp)
sp.loader.exec_module(m)
m.DAY, m.HINH, m.NHAN, m.TEN = DAY, DAY / 'hinh', 'Đơn qua CRM của công ty sản xuất', 'don-qua-crm-xuong'
m.CHUONG = {0: 'Mở đầu', 1: 'Bước 1 · Sale bàn giao như cũ', 2: 'Bước 2 · Đơn vào CRM của công ty sản xuất',
            3: 'Bước 3 · Công ty sản xuất cho lệnh', 4: 'Bước 4 · Phía Sale sau khi có lệnh', 5: 'Tóm tắt'}

# ảnh gốc (mã ở cuối tên file ảnh Chrome), toạ độ theo px của ảnh rộng 1568
THE, MENU, HOP, GUI = 'wtz6se', '3l8dhj', 'm9p86x', 'b4ck5q'      # phiên Sale: thẻ deal, menu Thao tác, hộp kế hoạch, sau khi gửi
CRM, DON, CO_LENH, SX = '6ha9uw', 'sz1pg5', 'rsc7gb', '7y78r7'    # phiên công ty sản xuất: Kanban CRM, thẻ đơn, sau khi bấm, mục Sản xuất
TIN, KE_HOACH, DOI = 'nit5jv', 'xuhkpv', '5bjbsf'                 # phiên Sale: chuông, hộp kế hoạch có lệnh, đổi xưởng bị chặn
# che số điện thoại của đơn thử trong danh sách chuông và các thẻ phía sau
M_TIN = [(1236, 450, 1350, 469), (1178, 664, 1266, 684), (1240, 697, 1335, 716), (876, 444, 970, 461), (1016, 655, 1092, 714), (340, 444, 462, 461)]

# (mã cảnh, ảnh gốc, [ô khoanh đỏ], [ô che], lời đọc)
m.CANH = [
 ('0.1', THE, [], [], 'Video này cho xem cách chạy mới, khi xưởng là một công ty khác với công ty bán. Trước đây, Sale bàn giao là thẻ Sản xuất sinh ngay ở xưởng. Bây giờ, đơn vào CRM của công ty sản xuất trước. Công ty sản xuất cho lệnh, thì dự án mới về mục Sản xuất.'),
 ('1.1', MENU, [(1200, 122, 1282, 174)], [], 'Bước một. Sale mở deal đã chốt, bấm Thao tác, rồi chọn Kế hoạch sản xuất và vận chuyển lắp đặt. Thao tác này giống hệt trước đây.'),
 ('1.2', HOP, [(40, 118, 358, 178), (43, 183, 357, 250)], [], 'Sale chọn xưởng là công ty sản xuất, chọn phân loại, và chọn ngày lắp hẹn khách.'),
 ('1.3', HOP, [(1376, 714, 1500, 748)], [], 'Rồi bấm Bàn giao Sản xuất. Sale không phải nhập gì thêm.'),
 ('1.4', GUI, [(360, 263, 1548, 289)], [], 'Điểm mới đầu tiên. Thẻ Sản xuất chưa sinh ra. Phần mềm báo đơn đã gửi sang CRM của công ty sản xuất, và đang chờ bên đó tạo lệnh sản xuất.'),
 ('2.1', CRM, [(244, 363, 472, 590)], [], 'Bước hai. Ở CRM của công ty sản xuất có thêm một thẻ đơn. Tên thẻ là mã đơn chung của hai bên. Khách của thẻ là công ty đặt hàng. Thẻ không mang tên hay số điện thoại của khách lẻ.'),
 ('2.2', DON, [(359, 543, 576, 666)], [], 'Mở thẻ đơn. Ở cột Thông tin có một khung ghi đơn của công ty nào, bên đặt hẹn lắp ngày nào, và nút Lệnh sản xuất.'),
 ('3.1', DON, [(369, 622, 496, 656)], [], 'Bước ba. Người giữ CRM của công ty sản xuất ghi giá xong, thì bấm Lệnh sản xuất. Một lần bấm là xác nhận đơn.'),
 ('3.2', CO_LENH, [(359, 543, 576, 618)], [], 'Bấm xong, nút biến mất. Thẻ đơn ghi đã có lệnh sản xuất, nên không ai tạo lệnh lần thứ hai.'),
 ('3.3', SX, [(244, 401, 472, 610)], [], 'Lúc này dự án mới về mục Sản xuất của công ty đó. Thẻ nằm ở cột Tiếp nhận lệnh, có ngày lắp và hạn hoàn thiện. Xưởng làm tiếp như cũ.'),
 ('4.1', TIN, [(1096, 202, 1364, 272)], M_TIN, 'Bước bốn. Sale nhận được tin, công ty sản xuất đã xác nhận đơn, lệnh sản xuất đã tạo. Bấm vào tin là mở đúng deal.'),
 ('4.2', KE_HOACH, [(42, 119, 358, 197)], [], 'Mở lại hộp kế hoạch, Sale thấy lệnh đang ở công ty sản xuất, trạng thái chờ tiếp nhận. Từ đây Sale theo dõi và điều khiển dự án như trước.'),
 ('4.3', DOI, [(53, 289, 348, 359)], [], 'Có một luật mới đi kèm. Lệnh sinh từ đơn đã qua CRM, thì không đổi xưởng tại chỗ được nữa. Muốn đổi, phải nhờ xưởng huỷ đơn, rồi đặt xưởng khác.'),
 ('5.1', SX, [], [], 'Tóm lại. Sale bàn giao như cũ. Đơn vào CRM của công ty sản xuất. Công ty sản xuất bấm Lệnh sản xuất. Dự án về mục Sản xuất. Xưởng cùng công ty với deal thì không đổi gì. Cảm ơn bạn đã xem.'),
]

if __name__ == '__main__':
    m.lam_hinh()
    if '--chi-hinh' not in sys.argv:
        w = m.lam_giong()
        m.ghep(w, m.moc_cat(w))
