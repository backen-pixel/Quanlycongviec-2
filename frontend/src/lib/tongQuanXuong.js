// Tổng quan xưởng (260, docs/18 1.6): đếm từ danh sách thẻ Sản xuất (ds_ban_ghi) — không cần API riêng.
//   loaiBuoc: { buoc_id: 'bat_dau' | 'thuong' | 'thang' | 'huy' } · plId: id trường "Phân loại" (null = không chia) · hom: 'yyyy-mm-dd' giờ VN
export function tomTatXuong(ds, loaiBuoc, plId, hom) {
  const ngay = (iso, n) => { const d = new Date(`${iso}T00:00:00Z`); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
  const sap = ngay(hom, 2);
  const kq = { mo: 0, cho_nhan: 0, cho_vat_tu: 0, tre: 0, sap_han: 0, dung_han: 0, xong_thang: 0, phan_loai: {}, ds_tre: [] };
  for (const b of ds || []) {
    if (b.ket_thuc_luc) { if (loaiBuoc[b.buoc_id] === 'thang') kq.xong_thang += 1; continue; }
    kq.mo += 1;
    if (b.tu_crm && !b.tiep_nhan_luc) kq.cho_nhan += 1;
    if (b.cho_vat_tu > 0) kq.cho_vat_tu += 1;   // 264: thẻ còn vật tư chưa về
    if (b.han_chot && b.han_chot < hom) { kq.tre += 1; kq.ds_tre.push(b); }
    else if (b.han_chot && b.han_chot <= sap) kq.sap_han += 1;
    else kq.dung_han += 1;
    if (plId) { const p = b.truong?.[plId] || 'Chưa phân loại'; kq.phan_loai[p] = (kq.phan_loai[p] || 0) + 1; }
  }
  kq.ds_tre.sort((a, b) => a.han_chot.localeCompare(b.han_chot));
  return kq;
}
