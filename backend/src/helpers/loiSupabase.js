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
  // T-454 K7 (mặc định T-453b mục 12.2): cửa ghi chuẩn
  PT409: [409, 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại'],   // chỉ lệch phiên bản
  TB409: [409, 'Dữ liệu đã được người khác sửa — tải lại rồi lưu lại'],   // mã dự phòng ADR-0032 §4.1
  55000: [409, 'Thao tác không làm được ở trạng thái hiện tại'],
  P0002: [404, 'Không tìm thấy'],
  PT503: [503, 'Chức năng chưa sẵn sàng, thử lại sau'],
  40001: [503, 'Máy chủ dữ liệu bận, thử lại sau'],
  '40P01': [503, 'Máy chủ dữ liệu bận, thử lại sau'],
  // statement_timeout của CSDL cắt câu lệnh (vd. tính kỳ lương công ty đông): giao dịch đã lui, thử lại được (soát K7 K7-1)
  // statement timeout 8 giây: thường do máy chủ đang bận, thử lại là được (câu của main; hợp cả đọc lẫn ghi)
  57014: [503, 'Máy chủ đang bận, chưa tải xong. Thử lại sau ít phút.'],
};
const LOI_CHUNG = 'Lỗi máy chủ. Thử tải lại; vẫn lỗi thì báo quản trị.';
// Mã máy đọc (client rẽ nhánh theo `ma`, không theo HTTP). HINT của hàm SQL đúng mẫu thì thắng; không thì mặc định theo SQLSTATE.
const MA_MAC_DINH = {
  PT409: 'LECH_PHIEN_BAN', TB409: 'LECH_PHIEN_BAN', 55000: 'TRANG_THAI_KHONG_CHO_PHEP', 42501: 'KHONG_QUYEN', P0002: 'KHONG_TIM_THAY',
  PGRST116: 'KHONG_TIM_THAY', P0001: 'KHONG_HOP_LE', 22023: 'DAU_VAO_SAI', PT503: 'CHUA_SAN_SANG', 40001: 'THU_LAI_SAU', '40P01': 'THU_LAI_SAU',
  23505: 'TRUNG', 57014: 'THU_LAI_SAU',
};
const MAU_MA = /^[A-Z][A-Z0-9_]{2,59}$/;
// Lỗi do chính hàm SQL của mình raise có câu tiếng Việt rõ ràng → giữ nguyên
const GIU_CAU = new Set(['42501', 'P0001', '22023', 'PT409', 'TB409', '55000', 'P0002', 'PT503']);
// Ràng buộc CHECK có ý nghĩa nghiệp vụ → câu rõ ràng thay cho "Dữ liệu không hợp lệ"
const RANG_BUOC = {
  lich_toi_da_48_gio_tuan: 'Tổng giờ làm vượt 48 giờ/tuần (Điều 105 Bộ luật Lao động)',
  lich_toi_da_10_gio_ngay: 'Giờ làm một ngày vượt 10 giờ (Điều 105 Bộ luật Lao động)',
};

// Lỗi kết nối / CSDL chưa sẵn sàng (không phải lỗi dữ liệu của người dùng) → 503, thử lại được.
const LOI_KET_NOI = /^(08|53|57P0)|^PGRST00[0-3]$/;
const CAU_KET_NOI = /fetch failed|ECONNREFUSED|ECONNRESET|ETIMEDOUT|network|AbortError|TimeoutError/i;  // K7: hết đồng hồ chặn

// Tường lửa Cloudflare trước Supabase chặn chuỗi giống tấn công (vd. "' OR 1=1 --"): trả trang HTML 403, không có mã lỗi.
const TUONG_LUA = /<title>Attention Required! \| Cloudflare/;

function doiLoi(error) {
  if (!error?.code && TUONG_LUA.test(error?.message || '')) {
    return { status: 400, loi: 'Nội dung có chuỗi giống mã tấn công nên bị chặn — bỏ dấu nháy hoặc "--" rồi thử lại', ma: 'KHONG_HOP_LE' };
  }
  if (!BANG_MA[error?.code] && (LOI_KET_NOI.test(error?.code || '') || (!error?.code && CAU_KET_NOI.test(error?.message || '')))) {
    return { status: 503, loi: 'Máy chủ dữ liệu tạm thời không phản hồi, thử lại sau', ma: 'THU_LAI_SAU' };
  }
  const rb = Object.keys(RANG_BUOC).find((k) => error?.message?.includes(k));
  if (rb) return { status: 400, loi: RANG_BUOC[rb], ma: 'KHONG_HOP_LE' };
  const [status, macDinh] = BANG_MA[error?.code] || [500, LOI_CHUNG];
  const loi = GIU_CAU.has(error?.code) && /[À-ỹ]/.test(error.message || '') ? error.message : macDinh;
  const ma = status === 500 ? 'LOI_MAY_CHU'
    : (MAU_MA.test(error?.hint || '') && BANG_MA[error?.code] ? error.hint : (MA_MAC_DINH[error?.code] || (status === 400 ? 'KHONG_HOP_LE' : 'LOI')));
  return { status, loi, ma };
}

/** Gửi lỗi ra response; ghi log khi là lỗi máy chủ. */
function traLoi(res, error) {
  const { status, loi, ma } = doiLoi(error);
  if (status >= 500) console.error('[supabase]', error);
  return res.status(status).json({ loi, ma });
}

/** Lỗi khi ĐỌC quyền: 42501 → 403; mọi lỗi khác → 503 (fail closed: không cho qua, không báo 500). */
function traLoiQuyen(res, error) {
  if (error?.code === '42501') return traLoi(res, error);
  console.error('[supabase] đọc quyền lỗi', error);
  return res.status(503).json({ loi: 'Không kiểm được quyền, thử lại sau', ma: 'THU_LAI_SAU' });
}

/** '' → null đệ quy một tầng (form gửi chuỗi rỗng cho ô bỏ trống). */
function rongThanhNull(o) {
  if (!o || typeof o !== 'object') return o;
  return Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v === '' ? null : v]));
}

module.exports = { LOI_CHUNG, doiLoi, traLoi, traLoiQuyen, rongThanhNull };
