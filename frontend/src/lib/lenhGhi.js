// Dựng LỆNH GHI đúng hợp đồng của backend Móng (T-454 K4, K7, K7b, K12). Hàm thuần: test bằng `node --test`
// (hopDongGhiMong.test.js đẩy các lệnh này vào đúng router của backend).
// Mỗi hàm nhận (tham, requestId) và trả { method, url, data } để gọi api.request(). `version` là phiên bản của bản ghi ĐANG HIỂN THỊ:
//   lương: ky.version (tính / chốt / mở chốt) hoặc phieu.version (sửa phiếu); ma trận, vai trò, quyền riêng: version ma trận của HST.

export const LY_DO_TOI_THIEU = 5;
export const LY_DO_TOI_DA = 500;
/** Lý do bắt buộc 5–500 ký tự (sau khi cắt khoảng trắng đầu / cuối) — backend cũng kiểm. */
export const hopLeLyDo = (s) => { const n = String(s ?? '').trim().length; return n >= LY_DO_TOI_THIEU && n <= LY_DO_TOI_DA; };
const ly = (s) => String(s).trim();

/** Gọi một lệnh ghi qua bộ nhớ request_id: cùng tham số → cùng khoá → bấm lại vì mạng / máy chủ bận giữ đúng mã cũ. */
export const guiGhi = (ghi, api, build, tham) => ghi(JSON.stringify(build(tham, '')),(rid) => api.request(build(tham, rid)));

// ── Lương (routes/bangLuong.js) ─────────────────────────────────────────────────────────────────────
/** `ky` = ky của GET /bang-luong (null khi kỳ chưa có → version null). */
export const lenhTinhLuong = ({ congTyId, thang, ky, layLai }, rid) => ({ method: 'post', url: '/bang-luong/tinh',
  data: { cong_ty_id: congTyId, thang, ...(layLai ? { lay_lai_ho_so: true } : {}), request_id: rid, version: ky?.version ?? null } });

/** `thayDoi`: các trường số / ghi_chu của phiếu (strict ở backend). */
export const lenhSuaPhieu = ({ id, version, thayDoi }, rid) => ({ method: 'patch', url: `/bang-luong/phieu/${id}`, data: { ...thayDoi, request_id: rid, version } });

export const lenhChotKy = ({ id, version }, rid) => ({ method: 'post', url: `/bang-luong/${id}/chot`, data: { request_id: rid, version } });

export const lenhMoChotKy = ({ id, version, lyDo }, rid) => ({ method: 'post', url: `/bang-luong/${id}/mo-chot`, data: { ly_do: ly(lyDo), request_id: rid, version } });

// ── Ma trận quyền, vai trò (routes/phanQuyen.js) ────────────────────────────────────────────────────
export const lenhLuuMaTran = ({ hst, ma, quyen, lyDo, version }, rid) => ({ method: 'put', url: `/phan-quyen/${hst}/${ma}/quyen`,
  data: { quyen, ly_do: ly(lyDo), request_id: rid, version } });

/** `form`: { ma, ten, mo_ta, chep_tu, phan_he } — trường rỗng bị bỏ. */
export const lenhTaoVaiTro = ({ hst, form, lyDo, version }, rid) => ({ method: 'post', url: `/phan-quyen/${hst}`,
  data: { ma: form.ma, ten: form.ten, ...(form.mo_ta ? { mo_ta: form.mo_ta } : {}), ...(form.chep_tu ? { chep_tu: form.chep_tu } : {}),
    ...(form.phan_he ? { phan_he: form.phan_he } : {}), ly_do: ly(lyDo), request_id: rid, version } });

export const lenhXoaVaiTro = ({ hst, ma, lyDo, version }, rid) => ({ method: 'delete', url: `/phan-quyen/${hst}/${ma}`,
  data: { ly_do: ly(lyDo), request_id: rid, version } });

// ── Quyền riêng (routes/nhanVien.js) — version là của MA TRẬN HST, đọc trước hồ sơ (K7b) ──────────────
export const lenhQuyenRieng = ({ nvId, congTyId, quyen, lyDo, version }, rid) => ({ method: 'put', url: `/nhan-vien/${nvId}/quyen-rieng`,
  data: { cong_ty_id: congTyId, quyen, ly_do: ly(lyDo), request_id: rid, version } });

// ── Khoá / mở khoá tài khoản (routes/nhanVienTaiKhoan.js, K12) ─────────────────────────────────────
// Không có request_id / version: backend (strict) chỉ nhận { khoa, ly_do[, khan] }. Trả 202 { cho_duyet: true } = ĐỀ NGHỊ chờ người khác duyệt.
export const lenhKhoaTaiKhoan = ({ nvId, khoa, lyDo }) => ({ method: 'post', url: `/nhan-vien/${nvId}/khoa`, data: { khoa: !!khoa, ly_do: ly(lyDo) } });
