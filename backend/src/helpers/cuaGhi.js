/**
 * Cửa ghi chuẩn (T-454 K7, đặc tả QLCV2-B1-cua-ghi-chuan.md mục 3, 5, 12).
 * - Client sinh `request_id` (uuid) cho MỖI ý định ghi, gửi lại đúng mã đó khi thử lại vì mạng → nhận kết quả cũ, `lap_lai: true`.
 * - Client gửi `version` của bản đang sửa; lệch → 409 `{ ma: 'LECH_PHIEN_BAN' }`: đọc lại, cho người dùng xem, gửi bằng request_id MỚI.
 * - Mọi rpc ghi có đồng hồ chặn 10 giây (12.5 chốt 3): hết giờ → 503 THU_LAI_SAU (loiSupabase), không treo / lặp.
 */
const { z } = require('zod');

const THOI_HAN_MS = 10000;
// Hạn riêng theo thao tác (soát vòng 1 N4). tinh_ky_luong chạy tinh_lai_phieu cho TỪNG người của công ty → công ty đông có thể quá
// 10 giây và ra 503 giả (dữ liệu vẫn an toàn: gửi lại cùng request_id chờ khoá rồi nhận kết quả cũ). 60 giây vẫn chặn được kiểu treo /
// lặp vô hạn mà 12.5 chốt 3 nhắm tới. Thao tác thường giữ 10 giây.
const THOI_HAN_THEO_HAM = { tinh_ky_luong: 60000 };
const RequestId = z.string({ required_error: 'Thiếu mã yêu cầu', invalid_type_error: 'Thiếu mã yêu cầu' }).uuid('Mã yêu cầu không hợp lệ');
const PhienBan = z.number({ required_error: 'Thiếu phiên bản', invalid_type_error: 'Thiếu phiên bản' }).int().min(0).max(2147483647);   // 0: HST chưa có phiên bản ma trận

/** Kiểm request_id + version (version null được khi tạo mới). Trả { request_id, version } hoặc { loi, ma } để route trả 400. */
function docCuaGhi(body, { choPhepTaoMoi = false } = {}) {
  const r = RequestId.safeParse(body?.request_id);
  if (!r.success) return { loi: 'Thiếu mã yêu cầu — tải lại trang rồi thử lại', ma: 'THIEU_REQUEST_ID' };
  const v = choPhepTaoMoi && body?.version === null ? { success: true, data: null } : PhienBan.safeParse(body?.version);
  if (!v.success) return { loi: 'Thiếu phiên bản dữ liệu — tải lại trang rồi thử lại', ma: 'THIEU_PHIEN_BAN' };
  return { request_id: r.data, version: v.data };
}

/** request_id con, tất định theo request_id gốc + nhãn: route gọi 2 cửa liền nhau thì gửi lại cả cụm vẫn ra kết quả cũ ở cả hai. */
function requestIdCon(goc, nhan) {
  const h = require('crypto').createHash('sha256').update(goc + ':' + nhan).digest('hex');
  return h.slice(0, 8) + '-' + h.slice(8, 12) + '-5' + h.slice(13, 16) + '-8' + h.slice(17, 20) + '-' + h.slice(20, 32);
}

/** Gọi rpc ghi có đồng hồ chặn. */
function goiCuaGhi(db, ham, thamSo, ms = THOI_HAN_THEO_HAM[ham] ?? THOI_HAN_MS) {
  const q = db.rpc(ham, thamSo);
  return typeof q?.abortSignal === 'function' ? q.abortSignal(AbortSignal.timeout(ms)) : q;
}

module.exports = { docCuaGhi, goiCuaGhi, requestIdCon, THOI_HAN_MS, THOI_HAN_THEO_HAM };
