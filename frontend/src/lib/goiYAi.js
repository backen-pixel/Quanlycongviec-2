// Câu gợi ý của Trợ lý AI theo màn đang mở (docs/38 Đợt 1). Chỉ dữ liệu, không import gì:
// backend/tests/aiGoiY.test.js nạp file này và bắt mọi câu ở đây phải có trong bộ kiểm backend/scripts/ai-cau-hoi.json.
export const HOM_NAY = 'Hôm nay tôi cần làm gì?';
export const THE_DANG_MO = 'Thẻ này đang kẹt ở đâu?';
export const GOI_Y_CHUNG = ['Việc của tôi đang mở?', 'Tuần này ai nghỉ phép?', 'Xin nghỉ phép ở đâu?', 'Ai quản lý các phòng ban?'];
// Đầu đường dẫn → câu. Kế toán chỉ có câu "ở đâu / thế nào": AI không đọc số tiền (docs/13 TT7).
export const GOI_Y_THEO_MAN = [
  ['/projects', ['Dự án nào cần xử lý hôm nay?', 'Dự án nào đang trễ?', 'Phát sinh nào đang quá hạn?']],
  ['/modules/san_xuat', ['Xưởng đang trễ những đơn nào?', 'Tuần này xưởng có ngày nào quá tải không?', 'Đơn nào đang chờ vật tư?']],
  ['/modules/ldvc', ['Tuần này đội lắp đi những đâu?', 'Vì sao thẻ lắp đặt không kéo sang Vận chuyển được?', 'Báo sự cố công trình ở đâu?']],
  ['/modules/crm', ['Dự án nào cần xử lý hôm nay?', 'Bàn giao deal cho xưởng thế nào?', 'Ghi phát sinh trên deal ở đâu?']],
  ['/purchasing', ['Đơn nào đang chờ vật tư?', 'Lập đơn mua từ yêu cầu vật tư thế nào?']],
  ['/inventory', ['Đơn nào đang chờ vật tư?', 'Xuất vật tư cho thẻ sản xuất ở đâu?', 'Kiểm kê kho thế nào?']],
  ['/ke-toan', ['Xem khách còn nợ ở đâu?', 'Ghi khoản thu thế nào?', 'Deal chốt chưa có hoá đơn xem ở đâu?']],
];

/** Câu gợi ý cho màn `pathname`; `coTheMo` = đang mở chi tiết một thẻ (?record=). */
export function goiYAi(pathname = '', coTheMo = false) {
  const rieng = GOI_Y_THEO_MAN.find(([p]) => pathname === p || pathname.startsWith(`${p}/`))?.[1] || GOI_Y_CHUNG;
  return [...(coTheMo ? [THE_DANG_MO] : []), HOM_NAY, ...rieng];
}
