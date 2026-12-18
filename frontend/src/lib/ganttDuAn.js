// 5.8 Gantt toàn dự án (chỉ đọc): các thanh CRM → Sản xuất → Lắp đặt + dải quy định 7 ngày + hôm nay, tính từ đúng dữ liệu chi_tiet_du_an (285)
//   người xem đã có — không gọi thêm hàm nào. Ngày bắt đầu một thẻ = dòng "tạo" trong nhật ký (chỉ có khi xem được thẻ), không thì ngày tiếp nhận.
import { congNgay } from './lichLap.js';
import { quyDinh7Ngay } from './keHoachSx.js';
import { CHANG10, LUONG } from './trucChinh.js';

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

  // hạn của việc cũng nằm trên trục (hàng "Việc · chặng")
  const ngay = [homNay, ...hang.flatMap((h) => [h.tu, h.den]), ...moc7.flatMap((m) => [m.tu, m.den]), ...(d.viec || []).map((v) => v.han)];
  const tu = congNgay(som(ngay), -1);
  const den = congNgay(muon(ngay), 1);
  for (const h of hang) if (h.tu_chua_ro) h.tu = tu;
  return { tu, den, so_ngay: soNgay(tu, den) + 1, hom_nay: homNay, hang, moc7 };
}

// chặng của trục chính → vùng ngày trên Gantt
const VUNG_CUA = { coc: 'truoc', thiet_ke: 'truoc', dam_phan: 'truoc', hop_dong: 'truoc', chot_ban_ve: 'truoc', san_xuat: 'san_xuat', cho_giao: 'cho_giao', dang_lap: 'dang_lap' };

/**
 * Chia trục ngày theo chặng, suy từ chính các thanh: trước bàn giao = thanh CRM · Sản xuất = các thanh xưởng · Chờ giao = khoảng giữa
 * hoàn thiện và lấy hàng · Đang lắp = các thanh đội lắp. Ngày giáp ranh thuộc chặng sau. → [{ ma, ten, tu, den }]
 * shortcut: chặng 1–5 gộp một vùng vì chưa lưu ngày deal vào từng cột gắn chặng; chặng 9–10 chưa có ngày nên không có vùng — tách khi có ngày qua chặng.
 */
export function vungChang(g) {
  const doan = (ma, ten, nhom) => {
    const ds = g.hang.filter((h) => h.nhom === nhom && h.tu && h.den);
    return ds.length ? { ma, ten, tu: som(ds.map((h) => h.tu)), den: muon(ds.map((h) => h.den)) } : null;
  };
  const sx = doan('san_xuat', 'Sản xuất', 'san_xuat');
  const lap = doan('dang_lap', 'Đang lắp', 'ldvc');
  const giao = sx && lap && congNgay(sx.den, 1) < lap.tu ? { ma: 'cho_giao', ten: 'Chờ giao', tu: congNgay(sx.den, 1), den: congNgay(lap.tu, -1) } : null;
  // xưởng còn làm (thẻ phát sinh) sau ngày lấy hàng: vùng Sản xuất vẫn dừng trước vùng Đang lắp, các vùng không chồng nhau
  const ds = [doan('truoc', 'Cọc → Chốt bản vẽ', 'crm'), sx, giao, lap].filter(Boolean);
  ds.forEach((v, i) => { const sau = ds[i + 1]; if (sau && v.den >= sau.tu) v.den = congNgay(sau.tu, -1); });
  return ds.filter((v) => v.tu <= v.den);
}

/**
 * Việc xếp theo chặng (luoi = xepLuoi của lib/trucChinh.js; bỏ vật tư). Chỉ chặng có việc.
 * → [{ ma, ten, vung, chua_han, moc: [{ han, ds, xong, tre, ngoai }] }] — moc gom việc cùng ngày hạn; ngoai = hạn nằm ngoài vùng của chặng.
 */
export function hangChang(g, luoi) {
  const vung = vungChang(g);
  return CHANG10.map(([ma, ten]) => {
    const ds = LUONG.flatMap(([l]) => luoi.o[`${l}:${ma}`] || []).filter((x) => !x.vat_tu);
    const v = vung.find((z) => z.ma === VUNG_CUA[ma]) || null;
    const theoHan = {};
    for (const x of ds) if (x.han) (theoHan[x.han] ||= []).push(x);
    const moc = Object.keys(theoHan).sort().map((han) => ({ han, ds: theoHan[han], xong: theoHan[han].every((x) => x.xong), tre: theoHan[han].some((x) => x.tre), ngoai: !!v && (han < v.tu || han > v.den) }));
    return { ma, ten, vung: v, chua_han: ds.filter((x) => !x.han).length, moc, so: ds.length };
  }).filter((c) => c.so);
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
