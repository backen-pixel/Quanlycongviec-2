// Dòng hàng gửi máy chủ khi sửa đơn hàng / hoá đơn (HopSuaChungTu → PUT /chung-tu/:id → sua_chung_tu).

const soHoac = (v) => (v === '' || v == null ? null : Number(v));

/** Một dòng của HopSuaChungTu → dòng gửi sua_chung_tu.
 *  602: danh mục chỉ trả khoá gia_von cho người có quyền xem giá vốn. Dòng thêm từ danh mục khi không có quyền thì không có khoá
 *  → không gửi khoá gia_von, sua_chung_tu tự lấy giá vốn hàng hoá (599: "case when v ? 'gia_von' ... else h.gia_von").
 *  Dòng có khoá (dòng cũ của chứng từ, dòng người có quyền thêm) → gửi nguyên, kể cả null / rỗng cố ý (→ null). */
export function dongSuaChungTu(d) {
  return {
    hang_hoa_id: d.hang_hoa_id || null, ten: d.ten?.trim() || null, mo_ta: d.mo_ta?.trim() || null,
    don_vi: d.don_vi?.trim() || null, so_luong: soHoac(d.so_luong), don_gia: soHoac(d.don_gia), chiet_khau: soHoac(d.chiet_khau) || 0,
    thue: soHoac(d.thue) || 0, nhom: d.nhom?.trim() || null, quy_cach: d.quy_cach?.trim() || null, he_so: soHoac(d.he_so) || 1,
    tang: !!d.tang, thanh_tien_khoa: soHoac(d.thanh_tien_khoa),
    ...('gia_von' in d && { gia_von: soHoac(d.gia_von) }),
  };
}
