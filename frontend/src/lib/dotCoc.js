// Cọc đọc từ file Excel báo giá (docExcelBaoGia → coc: [{ ten, so_tien, da_nhan }]) → danh sách đợt thanh toán gửi PUT /chung-tu/ban-ghi/:id/dot.
// luu_dot_tt thay cả danh sách nên giữ nguyên các đợt đã có (gửi kèm id), chỉ thêm đợt mới; trùng tên (không phân biệt hoa thường,
// bỏ phần "(đã nhận…)") thì bỏ qua. Tên ≤ 100 ký tự, số tiền > 0, tối đa 20 đợt. Trả { ds, them, bo_qua }.
const chuan = (t) => String(t || '').replace(/\s*\(đã nhận[^)]*\)\s*$/i, '').trim().toLowerCase();

export function gopDotCoc(dotCu = [], coc = []) {
  const ds = dotCu.map((d) => ({ id: d.id, ten: d.ten, so_tien: Number(d.so_tien), han: d.han || null }));
  const daCo = new Set(ds.map((d) => chuan(d.ten)));
  let them = 0; let boQua = 0;
  for (const c of coc) {
    const soTien = Math.round(Number(c.so_tien));
    const ten = `${String(c.ten || '').trim().slice(0, 80)}${c.da_nhan ? ' (đã nhận theo file)' : ''}`.slice(0, 100);
    if (!ten.trim() || !(soTien > 0) || daCo.has(chuan(ten)) || ds.length >= 20) { boQua += 1; continue; }
    ds.push({ ten, so_tien: soTien, han: null });
    daCo.add(chuan(ten)); them += 1;
  }
  return { ds, them, bo_qua: boQua };
}

// K4 (thu-vai): chỉ số các đợt QUÁ HẠN chưa thu đủ, cùng cách cổng giao hàng 262 tính — tổng đã thu của deal (khoản thu không bắt buộc
// chọn đợt) trừ dần cho các đợt theo thứ tự hạn rồi thứ tự lưu. Đợt không hạn không tính. homNay dạng 'YYYY-MM-DD'.
export function dotQuaHan(dot = [], daThu = 0, homNay) {
  const qua = new Set(); let ton = 0;
  dot.map((d, i) => ({ han: d.han, tien: Number(d.so_tien) || 0, i })).filter((d) => d.han)
    .sort((a, b) => (a.han === b.han ? a.i - b.i : a.han < b.han ? -1 : 1))
    .forEach((d) => { ton += d.tien; if (d.han < homNay && ton > Number(daThu || 0)) qua.add(d.i); });
  return qua;
}

// Tổng các đợt khi khác tổng hoá đơn của deal (null = khớp, chưa có đợt hoặc chưa có hoá đơn) — để cảnh báo, không chặn lưu.
export function lechTongDot(dot = [], tongHd) {
  const tong = dot.reduce((a, d) => a + (Number(d.so_tien) || 0), 0);
  return dot.length && tongHd != null && tong !== Number(tongHd) ? tong : null;
}

/** 489 (ca 11, 12): lập đơn từ báo giá x khi thẻ đã có báo giá khác được chấp nhận → câu nhắc (không chặn); '' = không có. */
export function canhBaoBanKhac(ds, x) {
  const y = x.loai === 'bao_gia' && ds.find((z) => z.loai === 'bao_gia' && z.id !== x.id && z.trang_thai === 'chap_nhan');
  return y ? `Thẻ đã có ${y.ma} được chấp nhận${y.co_tiep ? ' và đã lập đơn' : ''}. Lập thêm đơn từ ${x.ma} có thể tính tiền hai lần — huỷ đơn cũ trước nếu khách chốt bản mới.` : '';
}
