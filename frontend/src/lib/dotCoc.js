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
