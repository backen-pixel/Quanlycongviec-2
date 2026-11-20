/** Danh sách không cắt âm thầm (Bước 1 — Móng — ADR-QLCV2-02 §5.1, K11; T-452 NG-15).
 *  - Phân trang: docTrang + traTrang → { du_lieu, tong, trang, so_dong } (như nhanVien / nhatKy).
 *  - Cần cả tập (danh mục chọn, xuất file): truyVanCoTran lấy tran + 1 dòng; vượt trần thì báo da_cat, KHÔNG cắt im.
 *    Route trả mảng (giữ khoá cũ) báo qua header X-Da-Cat: 1 + X-Tran-Dong; route trả đối tượng thêm khoá da_cat.
 *    Xuất file không được cắt: quaLon → 503 "Danh sách quá lớn, hãy lọc thêm". */
const SO_DONG = [10, 20, 50, 100];
const LOI_QUA_LON = 'Danh sách quá lớn, hãy lọc thêm';

/** Đọc ?trang & ?so_dong; sai dạng → { loi }. */
function docTrang(query, macDinh = 20) {
  const t = query.trang === undefined ? 1 : Number(query.trang);
  const s = query.so_dong === undefined ? macDinh : Number(query.so_dong);
  if (!Number.isInteger(t) || t < 1 || t > 10000 || !SO_DONG.includes(s)) return { loi: 'Phân trang không hợp lệ' };
  return { trang: t, soDong: s, tu: (t - 1) * s, den: t * s - 1 };
}

/** { du_lieu, tong, trang, so_dong } từ kết quả range(...) có count: 'exact'. */
const traTrang = (res, { data, count }, trang, soDong, them = {}) =>
  res.json({ du_lieu: data, tong: count, trang, so_dong: soDong, ...them });

/** Từ hàng lấy về (đã xin tran + 1 dòng): cắt về tran và nói rõ có cắt hay không. */
function catCoTran(hang, tran) {
  const da_cat = hang.length > tran;
  return { du_lieu: da_cat ? hang.slice(0, tran) : hang, da_cat };
}

/** Trả mảng (giữ tương thích): cắt có báo bằng header. */
function traMangCoTran(res, hang, tran) {
  const { du_lieu, da_cat } = catCoTran(hang, tran);
  res.set('X-Tran-Dong', String(tran));
  if (da_cat) res.set('X-Da-Cat', '1');
  res.json(du_lieu);
}

/** Xuất file không được thiếu: vượt trần → 503. Trả true nếu đã trả lỗi. */
function quaLon(res, hang, tran) {
  if (hang.length <= tran) return false;
  res.status(503).json({ loi: LOI_QUA_LON, tran });
  return true;
}

module.exports = { SO_DONG, LOI_QUA_LON, docTrang, traTrang, catCoTran, traMangCoTran, quaLon };
