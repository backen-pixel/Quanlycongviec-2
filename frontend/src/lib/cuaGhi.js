// Cửa ghi chuẩn phía giao diện (T-454 K7 / K7b, K3). Không phụ thuộc React: test bằng `node --test`.
// Backend: backend/src/helpers/cuaGhi.js (docCuaGhi, goiCuaGhi) và helpers/loiSupabase.js (bảng mã lỗi).

/** Mã máy của lỗi (backend trả { loi, ma }): giao diện rẽ nhánh theo `ma`, không theo câu chữ. */
export const maCua = (e) => e?.response?.data?.ma || '';

/** uuid v4 cho request_id (crypto.randomUUID cần https / localhost — có dự phòng). */
export function taoRequestId() {
  if (globalThis.crypto?.randomUUID) return globalThis.crypto.randomUUID();
  const b = globalThis.crypto.getRandomValues(new Uint8Array(16));
  b[6] = (b[6] & 0x0f) | 0x40; b[8] = (b[8] & 0x3f) | 0x80;
  const h = [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-${h.slice(12, 16)}-${h.slice(16, 20)}-${h.slice(20)}`;
}

export const CAU_LECH = 'Dữ liệu vừa được người khác sửa — tải lại để xem bản mới rồi làm lại.';
export const CAU_BAN = 'Máy chủ đang bận, thử lại sau ít giây. Bấm lại sẽ gửi tiếp, không bị ghi trùng.';

// 408 / 502 / 503 / 504: proxy hoặc máy chủ chưa trả lời kịp. Không có `response`: mất mạng. Cả hai đều thử lại được.
const MA_HTTP_TAM = [408, 502, 503, 504];
const khongCoPhanHoi = (e) => !e?.response && !!e?.request;

/** Lỗi tạm thời: máy chủ bận / không tới được máy chủ. KHÔNG phải lỗi xác thực nên không được bỏ phiên (K3). */
export const laLoiTamThoi = (e) => e?.response?.status >= 500 || khongCoPhanHoi(e);

/** Câu báo khi máy chủ tạm không đọc được quyền (503 — K3) hoặc mất mạng lúc mở app: KHÔNG đăng xuất, cho thử lại. */
export const LOI_KIEM_QUYEN = 'Hệ thống tạm không kiểm được quyền, thử lại';

/**
 * Lần tải /auth/toi (mở app) lỗi thì làm gì: 401 / 403 = phiên không dùng được → 'bo_phien';
 * lỗi khác (503 đọc quyền, 502 / 504 máy chủ khởi động, mất mạng) → 'thu_lai' tới `toiDa` lần, rồi 'bao_loi' (giữ phiên, hiện nút Thử lại).
 */
export function xuLyLoiTaiToi(e, lan, toiDa = 3) {
  const st = e?.response?.status;
  if (st === 401 || st === 403) return 'bo_phien';
  return lan >= toiDa ? 'bao_loi' : 'thu_lai';
}

/** 'lech' = 409 LECH_PHIEN_BAN; 'tam' = bận / mất mạng, thử lại được; 'khac' = lỗi dữ liệu hay quyền (hiện câu của máy chủ). */
export function loaiLoiGhi(e) {
  if (maCua(e) === 'LECH_PHIEN_BAN') return 'lech';
  if (khongCoPhanHoi(e) || MA_HTTP_TAM.includes(e?.response?.status) || maCua(e) === 'THU_LAI_SAU') return 'tam';
  return 'khac';
}

/** Câu báo cho người dùng. `loiCua` truyền từ api.js (đổi tiền trong câu về dạng Việt Nam). */
export function cauLoiGhi(e, loiCua) {
  const loai = loaiLoiGhi(e);
  if (loai === 'lech') return CAU_LECH;
  if (loai === 'tam') return CAU_BAN;
  return loiCua(e);
}

/**
 * Bộ nhớ request_id theo Ý ĐỊNH ghi (khoá = thao tác + bản ghi + version + nội dung): mỗi ý định MỘT mã.
 * - Bấm lại vì mất mạng / máy chủ bận → GIỮ mã cũ: máy chủ nhận ra bản lặp, trả kết quả lần trước, không ghi trùng.
 * - Xong, hoặc lỗi khác (kể cả 409 — phải tải lại, version mới → khoá mới) → bỏ mã; lần sau sinh mã mới.
 */
export function taoBoGhi() {
  const ma = new Map();
  return async (khoa, fn) => {
    if (!ma.has(khoa)) ma.set(khoa, taoRequestId());
    try {
      const kq = await fn(ma.get(khoa));
      ma.delete(khoa);
      return kq;
    } catch (e) {
      if (loaiLoiGhi(e) !== 'tam') ma.delete(khoa);
      throw e;
    }
  };
}
