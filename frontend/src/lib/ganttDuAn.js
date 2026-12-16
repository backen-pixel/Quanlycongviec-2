// 5.8 Gantt toàn dự án (chỉ đọc): các thanh CRM → Sản xuất → Lắp đặt + dải quy định 7 ngày + hôm nay, tính từ đúng dữ liệu chi_tiet_du_an (285)
//   người xem đã có — không gọi thêm hàm nào. Ngày bắt đầu một thẻ = dòng "tạo" trong nhật ký (chỉ có khi xem được thẻ), không thì ngày tiếp nhận.
import { congNgay } from './lichLap.js';
import { quyDinh7Ngay } from './keHoachSx.js';

const ngayVn = (luc) => (luc ? new Date(Date.parse(luc) + 7 * 36e5).toISOString().slice(0, 10) : null);   // giờ VN (+7, không đổi giờ mùa)
const soNgay = (a, b) => Math.round((Date.parse(b) - Date.parse(a)) / 864e5);
const som = (ds) => ds.filter(Boolean).sort()[0] || null;
const muon = (ds) => ds.filter(Boolean).sort().at(-1) || null;

/**
 * d = chi_tiet_du_an; homNay = 'yyyy-mm-dd'.
 * → { tu, den, so_ngay, hom_nay, hang: [{ ma, nhom, ten, tu, den, trang_thai, tu_chua_ro, den_chua_ro, ghi_chu }], moc7: [{ ten, tu, den }] }
 *   trang_thai: xong · dang · tre (quá ngày cuối mà chưa kết thúc) · chua_ngay (không có ngày nào để vẽ).
 */
export function ganttDuAn(d, homNay) {
  const tao = Object.fromEntries((d.lich_su || []).filter((k) => k.loai === 'tao').map((k) => [k.ban_ghi_id, ngayVn(k.luc)]));
  const batDau = (x) => tao[x.id] || ngayVn(x.tiep_nhan_luc);
  const lapCua = (x) => x.ngay_lap || d.deal.ngay_lap || null;
  const sx = d.the.filter((x) => x.module_ma === 'san_xuat');
  const ld = d.the.filter((x) => x.module_ma === 'ldvc');

  const thanh = (x, nhom, tu, den, ghi_chu) => {
    const xong = !!x.ket_thuc_luc;
    const denThat = den || (tu && (xong ? ngayVn(x.ket_thuc_luc) : muon([tu, homNay])));
    return {
      ma: x.id, nhom, ten: `#${x.so} ${x.tieu_de}`, tu: tu || null, den: denThat || null, tu_chua_ro: !tu && !!denThat, den_chua_ro: !den && !!denThat,
      trang_thai: !tu && !denThat ? 'chua_ngay' : xong ? 'xong' : den && den < homNay ? 'tre' : 'dang', ghi_chu,
    };
  };

  // CRM: từ lúc tạo deal tới lần bàn giao Sản xuất đầu tiên (chưa bàn giao: tới hôm nay hoặc lúc deal kết thúc)
  const banGiao = som(sx.map(batDau));
  const crm = { ...thanh(d.deal, 'crm', batDau(d.deal), banGiao || (d.deal.ket_thuc_luc ? ngayVn(d.deal.ket_thuc_luc) : null)), ten: `#${d.deal.so} ${d.deal.tieu_de}` };
  if (banGiao) crm.trang_thai = 'xong';
  const hang = [
    crm,
    // Sản xuất: bàn giao → ngày hoàn thiện (lắp − 2, quy định 7 ngày)
    ...sx.map((x) => thanh(x, 'san_xuat', batDau(x), lapCua(x) && congNgay(lapCua(x), -2), !lapCua(x) && 'Chưa có ngày lắp')),
    // Lắp đặt: ngày lấy hàng → ngày lắp cuối (lắp nhiều ngày theo số ngày lắp đặt ở deal)
    ...ld.map((x) => {
      const lap = lapCua(x);
      const cuoi = lap && congNgay(lap, Math.max(1, d.deal.so_ngay_lap || 1) - 1);
      return thanh(x, 'ldvc', x.ngay_giao || lap, cuoi, !lap ? 'Chưa có ngày lắp' : !x.ngay_giao && 'Chưa có ngày lấy hàng');
    }),
  ];

  const lap = d.deal.ngay_lap || som(ld.map(lapCua)) || som(sx.map(lapCua));
  const moc7 = lap ? quyDinh7Ngay(lap, som(sx.map((x) => ngayVn(x.tiep_nhan_luc)))).buoc.map((b) => ({ ten: b.ten, tu: b.tu || b.den, den: b.den })) : [];

  const ngay = [homNay, ...hang.flatMap((h) => [h.tu, h.den]), ...moc7.flatMap((m) => [m.tu, m.den])];
  const tu = congNgay(som(ngay), -1);
  const den = congNgay(muon(ngay), 1);
  for (const h of hang) if (h.tu_chua_ro) h.tu = tu;
  return { tu, den, so_ngay: soNgay(tu, den) + 1, hom_nay: homNay, hang, moc7 };
}

/** Vị trí % trên trục của đoạn [tu, den] (tính cả hai đầu). */
export function viTri(g, tu, den) {
  return { left: (soNgay(g.tu, tu) / g.so_ngay) * 100, width: ((soNgay(tu, den) + 1) / g.so_ngay) * 100 };
}

/** Nhãn trục: mọi ngày khi ≤ 21 ngày, không thì chỉ thứ Hai. → [{ ngay, i }] */
export function nhanTruc(g) {
  return Array.from({ length: g.so_ngay }, (_, i) => ({ ngay: congNgay(g.tu, i), i }))
    .filter(({ ngay }) => g.so_ngay <= 21 || new Date(`${ngay}T00:00:00Z`).getUTCDay() === 1);
}
