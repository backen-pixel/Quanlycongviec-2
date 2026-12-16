/** 425 (2.7): phát sinh ảnh hưởng hạn N ngày → gợi ý gia hạn thẻ trong chuỗi (thẻ đang mở + các thẻ đi ra từ nó, lấy từ /hanh-trinh/:id).
 *  Chỉ gợi ý thẻ mở được, chưa kết thúc, đã có hạn. Không gia hạn gì ở đây — người dùng bấm đồng ý thì gọi sua_ban_ghi từng thẻ. */
export const congNgay = (iso, n) => {
  const d = new Date(`${iso}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
};

export const goiYGiaHan = (ht, soNgay) => [ht?.goc, ...(ht?.the || [])]
  .filter((x) => x && x.mo_duoc && !x.ket_thuc_luc && x.han_chot)
  .map((x) => ({ id: x.id, so: x.so, tieu_de: x.tieu_de, module: x.module, cu: x.han_chot, moi: congNgay(x.han_chot, soNgay) }));

// lý do ghi vào nhật ký thẻ (405 bắt ≥ 3 ký tự, tối đa 500)
export const lyDoGiaHan = (p) => `Phát sinh: ${p.loai}${p.ghi_chu ? ` — ${p.ghi_chu}` : ''} (+${p.so_ngay_han} ngày)`.slice(0, 500);
