// K12 (báo cáo thử vai 03/12): kéo / bấm deal sang cột thắng ("Đã ký hợp đồng") phải hỏi lại và liệt kê việc chưa xong.
// Chỉ đọc dữ liệu giao diện đã có (việc của thẻ, chứng từ của thẻ); không chặn — máy chủ (chuyen_buoc) vẫn là nơi quyết.

/** Lần chuyển này có phải thắng deal không: thẻ đang ở pipeline Deal, cột đích là cột thắng hoặc đưa thẻ sang Khách hàng. */
export const laThangDeal = (cu, dich) => cu?.nhom === 'deal' && !!dich && dich.loai !== 'huy'
  && (dich.loai === 'thang' || dich.nhom === 'khach' || dich.chuyen_sang === 'khach');

/**
 * viec: mảng việc của thẻ (GET /ban-ghi/:id/viec) hoặc null khi không tải được.
 * ct: chứng từ của thẻ (GET /chung-tu/ban-ghi/:id) · null = mục không dùng chứng từ · false = không xem được tiền.
 * Trả mảng câu ngắn, rỗng = không thấy gì còn thiếu.
 */
export function thieuKhiThang(viec, ct) {
  const ra = [];
  if (viec === null) ra.push('Không tải được danh sách việc — chưa kiểm việc còn mở.');
  else {
    const mo = viec.filter((v) => !v.xong);
    const chan = mo.filter((v) => v.chan_chuyen);
    if (chan.length) ra.push(`${chan.length} việc bắt buộc chưa xong: ${chan.slice(0, 3).map((v) => v.tieu_de).join(', ')}${chan.length > 3 ? '…' : ''}`);
    if (mo.length > chan.length) ra.push(`${mo.length - chan.length} việc khác chưa xong`);
  }
  if (ct === false) ra.push('Bạn không xem được tiền của thẻ — chưa kiểm báo giá, cọc.');
  else if (ct) {
    const bg = ct.chung_tu.filter((x) => x.loai === 'bao_gia' && !['tu_choi', 'huy'].includes(x.trang_thai));
    if (!bg.length) ra.push('Chưa có báo giá');
    else if (!bg.some((x) => x.trang_thai === 'chap_nhan')) ra.push('Báo giá chưa được khách chấp nhận');
    if (!(Number(ct.da_thu) > 0)) ra.push('Chưa thu tiền cọc (đã thu 0 đ)');
  }
  return ra;
}
