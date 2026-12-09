/** Đổi lỗi Postgres / PostgREST thành mã HTTP + câu tiếng Việt. Không lộ chi tiết nội bộ ra client. */
const BANG_MA = {
  42501: [403, 'Bạn không có quyền làm việc này'],
  P0001: [400, 'Thao tác không hợp lệ'],
  23505: [409, 'Dữ liệu bị trùng (mã, email hoặc tên đã tồn tại)'],
  23503: [400, 'Dữ liệu liên kết không hợp lệ (công ty, phòng ban, khu vực, chức danh hoặc vai trò không khớp)'],
  23514: [400, 'Dữ liệu không hợp lệ'],
  '22P02': [400, 'Định dạng dữ liệu không hợp lệ'],
  22007: [400, 'Ngày tháng không hợp lệ'],
  22008: [400, 'Ngày tháng không hợp lệ'],
  PGRST116: [404, 'Không tìm thấy'],
  // statement timeout 8 giây: thường do máy chủ đang bận, thử lại là được
  57014: [503, 'Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.'],
};
const LOI_CHUNG = 'Lỗi máy chủ. Thử tải lại; vẫn lỗi thì báo quản trị.';
// Lỗi do chính hàm SQL của mình raise có câu tiếng Việt rõ ràng → giữ nguyên
const GIU_CAU = new Set(['42501', 'P0001']);
// Ràng buộc CHECK có ý nghĩa nghiệp vụ → câu rõ ràng thay cho "Dữ liệu không hợp lệ"
const RANG_BUOC = {
  lich_toi_da_48_gio_tuan: 'Tổng giờ làm vượt 48 giờ/tuần (Điều 105 Bộ luật Lao động)',
  lich_toi_da_10_gio_ngay: 'Giờ làm một ngày vượt 10 giờ (Điều 105 Bộ luật Lao động)',
};

function doiLoi(error) {
  const rb = Object.keys(RANG_BUOC).find((k) => error?.message?.includes(k));
  if (rb) return { status: 400, loi: RANG_BUOC[rb] };
  const [status, macDinh] = BANG_MA[error?.code] || [500, LOI_CHUNG];
  const loi = GIU_CAU.has(error?.code) && /[À-ỹ]/.test(error.message || '') ? error.message : macDinh;
  return { status, loi };
}

/** Gửi lỗi ra response; ghi log khi là lỗi máy chủ. */
function traLoi(res, error) {
  const { status, loi } = doiLoi(error);
  if (status >= 500) console.error('[supabase]', error);
  return res.status(status).json({ loi });
}

/** '' → null đệ quy một tầng (form gửi chuỗi rỗng cho ô bỏ trống). */
function rongThanhNull(o) {
  if (!o || typeof o !== 'object') return o;
  return Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v === '' ? null : v]));
}

module.exports = { LOI_CHUNG, doiLoi, traLoi, rongThanhNull };
