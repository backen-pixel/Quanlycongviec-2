/** Đổi lỗi Postgres / PostgREST thành mã HTTP + câu tiếng Việt. Không lộ chi tiết nội bộ ra client. */
const BANG_MA = {
  42501: [403, 'Bạn không có quyền làm việc này'],
  P0001: [400, 'Thao tác không hợp lệ'],
  22023: [400, 'Thiếu thông tin bắt buộc'],
  23505: [409, 'Dữ liệu bị trùng (mã, email hoặc tên đã tồn tại)'],
  23503: [400, 'Dữ liệu liên kết không hợp lệ (công ty, phòng ban, khu vực, chức danh hoặc vai trò không khớp)'],
  23514: [400, 'Dữ liệu không hợp lệ'],
  '22P02': [400, 'Định dạng dữ liệu không hợp lệ'],
  22007: [400, 'Ngày tháng không hợp lệ'],
  22008: [400, 'Ngày tháng không hợp lệ'],
  PGRST116: [404, 'Không tìm thấy'],
};
// Lỗi do chính hàm SQL của mình raise có câu tiếng Việt rõ ràng → giữ nguyên
const GIU_CAU = new Set(['42501', 'P0001', '22023']);
// Ràng buộc CHECK có ý nghĩa nghiệp vụ → câu rõ ràng thay cho "Dữ liệu không hợp lệ"
const RANG_BUOC = {
  lich_toi_da_48_gio_tuan: 'Tổng giờ làm vượt 48 giờ/tuần (Điều 105 Bộ luật Lao động)',
  lich_toi_da_10_gio_ngay: 'Giờ làm một ngày vượt 10 giờ (Điều 105 Bộ luật Lao động)',
};

// Lỗi kết nối / CSDL chưa sẵn sàng (không phải lỗi dữ liệu của người dùng) → 503, thử lại được.
const LOI_KET_NOI = /^(08|53|57P0)|^PGRST00[0-3]$/;
const CAU_KET_NOI = /fetch failed|ECONNREFUSED|ECONNRESET|ETIMEDOUT|network/i;

function doiLoi(error) {
  if (!BANG_MA[error?.code] && (LOI_KET_NOI.test(error?.code || '') || (!error?.code && CAU_KET_NOI.test(error?.message || '')))) {
    return { status: 503, loi: 'Máy chủ dữ liệu tạm thời không phản hồi, thử lại sau' };
  }
  const rb = Object.keys(RANG_BUOC).find((k) => error?.message?.includes(k));
  if (rb) return { status: 400, loi: RANG_BUOC[rb] };
  const [status, macDinh] = BANG_MA[error?.code] || [500, 'Lỗi máy chủ'];
  const loi = GIU_CAU.has(error?.code) && /[À-ỹ]/.test(error.message || '') ? error.message : macDinh;
  return { status, loi };
}

/** Gửi lỗi ra response; ghi log khi là lỗi máy chủ. */
function traLoi(res, error) {
  const { status, loi } = doiLoi(error);
  if (status >= 500) console.error('[supabase]', error);
  return res.status(status).json({ loi });
}

/** Lỗi khi ĐỌC quyền: 42501 → 403; mọi lỗi khác → 503 (fail closed: không cho qua, không báo 500). */
function traLoiQuyen(res, error) {
  if (error?.code === '42501') return traLoi(res, error);
  console.error('[supabase] đọc quyền lỗi', error);
  return res.status(503).json({ loi: 'Không kiểm được quyền, thử lại sau' });
}

/** '' → null đệ quy một tầng (form gửi chuỗi rỗng cho ô bỏ trống). */
function rongThanhNull(o) {
  if (!o || typeof o !== 'object') return o;
  return Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v === '' ? null : v]));
}

module.exports = { doiLoi, traLoi, traLoiQuyen, rongThanhNull };
