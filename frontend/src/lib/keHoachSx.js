// Lịch lùi từ ngày lắp (270, theo QLCV1 "Lịch theo lắp"): hạn của thẻ ở mỗi cột Sản xuất = ngày lắp − số ngày cài ở cột (Cài đặt → Hạn xử lý).
import { congNgay } from './lichLap.js';

/** buoc: [{ id?, ten, so_ngay_truoc_lap }] theo thứ tự cột; chỉ cột có số ngày. daQua = hạn trước hôm nay (xưởng đã trễ ngay khi nhận). */
export function lichLui(buoc, ngayLap, homNay) {
  if (!ngayLap) return [];
  return (buoc || []).filter((b) => b.so_ngay_truoc_lap != null)
    .map((b) => { const ngay = congNgay(ngayLap, -b.so_ngay_truoc_lap); return { id: b.id, ten: b.ten, so_ngay: b.so_ngay_truoc_lap, ngay, daQua: ngay < homNay }; });
}

/** 279: số ngày làm việc từ `tu` (không tính) tới `den` (tính); congNgay(ngày) > 0 = ngày làm việc (lịch công ty). Âm nếu den trước tu. */
export function demNgayLamViec(tu, den, lv) {
  if (!tu || !den || tu === den) return 0;
  const [a, b, dau] = tu < den ? [tu, den, 1] : [den, tu, -1];
  let n = 0;
  for (let d = congNgay(a, 1); d <= b; d = congNgay(d, 1)) if (lv(d) > 0) n += 1;
  return n * dau;
}

/** 279: ngày xưởng tiếp nhận dự kiến (QLCV1): bàn giao trước 12h → hôm đó, từ 12h → hôm sau; rồi đẩy tới ngày làm việc. gio = giờ hiện tại (0–23). */
export function ngayTiepNhan(homNay, gio, congNgayLv) {
  let d = gio >= 12 ? congNgay(homNay, 1) : homNay;
  for (let i = 0; i < 60 && congNgayLv(d) <= 0; i += 1) d = congNgay(d, 1);
  return d;
}

/**
 * 280: quy định 7 ngày (QLCV1, ngày lịch, tính lùi từ lắp D): kế hoạch tiếp nhận…D−6 (≥ 1 ngày) · gia công D−5…D−4 ·
 *   hoàn thiện D−3…D−2 · giao hàng D−1 · lắp D. Ngày hoàn thành SX = D−2. Sớm nhất = tiếp nhận + 6; du = ngày lắp không sớm hơn.
 *   466: lv = lịch công ty xưởng (congNgay, > 0 = ngày làm việc) → ngày hoàn thành rơi Chủ nhật / ngày lễ thì lùi về ngày làm việc trước (như máy chủ).
 */
export function quyDinh7Ngay(ngayLap, tiepNhan, lv) {
  const somNhat = tiepNhan ? congNgay(tiepNhan, 6) : null;
  if (!ngayLap) return { somNhat, du: null, buoc: [], hoanThanh: null };
  const d = (n) => congNgay(ngayLap, -n);
  const hoanThanh = luiNgayLam(d(2), lv);
  return {
    somNhat, du: !somNhat || ngayLap >= somNhat, hoanThanh,
    buoc: [
      { ten: 'Kế hoạch', tu: tiepNhan || null, den: d(6) },
      { ten: 'Gia công', tu: d(5), den: d(4) },
      { ten: 'Hoàn thiện', tu: d(3) < hoanThanh ? d(3) : hoanThanh, den: hoanThanh },
      { ten: 'Giao hàng', tu: d(1), den: d(1) },
      { ten: 'Lắp đặt', tu: ngayLap, den: ngayLap },
    ],
  };
}

/** 466: ngày làm việc gần nhất ≤ ngay theo lịch lv (không có lịch → giữ ngày). Cùng quy tắc lui_ve_ngay_lam ở máy chủ. */
export function luiNgayLam(ngay, lv) {
  let d = ngay;
  for (let i = 0; lv && d && i < 60 && lv(d) <= 0; i += 1) d = congNgay(d, -1);
  return lv && d && lv(d) > 0 ? d : ngay;
}

/**
 * Dải mốc hạn của thẻ Sản xuất / Lắp đặt: hạn cột đang đứng → xưởng xong → lấy hàng → lắp. Mọi mốc từ ngày lắp của Kế hoạch SX & VC/LĐ ở deal.
 *   the: chi tiết thẻ · cot: giai đoạn đang đứng · lenh: thong_tin_lenh (null = chưa tải) · sx: thẻ Sản xuất (LĐ: lấy hàng là ngày giao của chính thẻ).
 *   Mỗi mốc { ma, ngay, gio, n }: n = số ngày còn (âm = đã qua; null khi thẻ đã kết thúc hoặc chưa có ngày).
 *   Cột chưa cài số ngày trước lắp mà thẻ có ngày lắp → chuaKeHoach + hanCu (hạn chót đang giữ từ cột trước / deal — không đưa ra như hạn đúng);
 *   466: thẻ Sản xuất có hạn cột = ngày hoàn thiện (máy chủ đặt khi bàn giao / dời ngày lắp) → đưa ra như hạn đúng.
 */
export function mocHanThe(the, cot, lenh, sx, homNay) {
  const n = (ngay) => (ngay && !the.ket_thuc_luc ? Math.round((Date.parse(ngay) - Date.parse(homNay)) / 864e5) : null);
  const moc = (ma, ngay, khac) => ({ ma, ngay: ngay || null, n: n(ngay), ...khac });
  const lap = the.ngay_lap;
  let hanCot;
  if (lap && cot?.so_ngay_truoc_lap != null) {
    const ngay = congNgay(lap, -cot.so_ngay_truoc_lap);
    hanCot = moc('cot', ngay, { hanCu: the.han_chot && the.han_chot !== ngay ? the.han_chot : null });
  } else if (lap && sx && the.han_chot && the.han_chot === lenh?.ngay_xong_kh) hanCot = moc('cot', the.han_chot, { gio: the.han_gio });   // 466: hạn cột theo ngày hoàn thiện
  else if (lap) hanCot = moc('cot', null, { chuaKeHoach: true, hanCu: the.han_chot || null });
  else hanCot = moc('cot', the.han_chot, { gio: the.han_gio });
  const ld = sx ? lenh?.lap_dat : the;
  const xong = lenh?.ngay_xong_kh;
  return [
    { ...hanCot, ten: cot?.ten },
    ...(sx ? [moc('xong', xong, { sauHoanThien: !!(xong && lap && xong > congNgay(lap, -2)) })] : []),
    moc('lay', ld?.ngay_giao, { gio: ld?.gio_giao, chuaDonVi: sx && !!lenh && !lenh.lap_dat }),
    moc('lap', lap, { gio: the.gio_lap, soNgay: the.so_ngay_lap }),
  ];
}

/** 277: lịch công đoạn của MỘT thẻ — cột đã qua (trước cột đang đứng) = xong, cột đang đứng / sau mà hạn đã qua = trễ. */
export function lichCongDoan(buoc, hienTai, ngayLap, homNay) {
  const iHt = buoc.findIndex((b) => b.id === hienTai);
  return lichLui(buoc, ngayLap, homNay).map((r) => {
    const i = buoc.findIndex((b) => b.id === r.id);
    const xong = iHt >= 0 && i < iHt;
    return { ...r, dang: r.id === hienTai, xong, tre: !xong && r.daQua };
  });
}
