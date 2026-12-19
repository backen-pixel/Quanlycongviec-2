// Bảng điều khiển + dải "Tình trạng" của MỘT dự án (docs/29). Chỉ tính trên dữ liệu đã có quyền: chi_tiet_du_an (285) trả việc / phát sinh /
// nhật ký của thẻ mình xem đủ; thẻ chỉ có tóm tắt (mo_duoc = false) thì giao diện ghi "cần quyền ở …", không đoán số.
import { congNgay } from './lichLap.js';
import { duBaoDuAn } from './duAnChiTiet.js';

const soNgay = (iso) => Date.parse(`${iso}T00:00:00Z`) / 864e5;
const somNhat = (ds) => ds.filter(Boolean).sort()[0] || null;
export const quaHanViec = (v, hom) => !v.xong && !!v.han && v.han < hom;

/** Việc tiếp theo của cả dự án: việc chưa xong, đang chặn chuyển cột → quá hạn → hạn gần → không hạn. null = không còn việc mở mình xem được. */
export function viecTiepTheo(d, hom) {
  const mo = d.viec.filter((v) => !v.xong);
  mo.sort((a, b) => (b.dang_chan - a.dang_chan) || (quaHanViec(b, hom) - quaHanViec(a, hom)) || (a.han || '9').localeCompare(b.han || '9'));
  return mo[0] || null;
}

/** Bốn câu đầu trang: đang ở đâu (chặng + thẻ đang giữ), việc tiếp theo, ai đang giữ, có trễ không (dự báo cùng luật danh sách). */
export function tinhTrang(d, hom) {
  const db = duBaoDuAn(d, hom);
  const cua = d.the.filter((x) => x.module_ma === db.chang);
  // chặng Lắp đặt mà chưa có thẻ lắp (xưởng xong, chưa bàn giao) → deal (Sale) đang giữ
  const giu = db.chang === 'xong' ? null : db.chang === 'crm' ? d.deal : cua.find((x) => !x.ket_thuc_luc) || cua[0] || d.deal;
  return { db, giu, viec: viecTiepTheo(d, hom) };
}

/** Việc theo từng thẻ của chuỗi (deal, Sản xuất, Lắp đặt): xong / tổng, đang chặn, quá hạn. xem = false → thẻ chỉ có tóm tắt, không có số. */
export function viecTheoThe(d, hom) {
  return [d.deal, ...d.the].map((x) => {
    const ds = d.viec.filter((v) => v.ban_ghi_id === x.id);
    return { x, xem: !!x.mo_duoc, tong: ds.length, xong: ds.filter((v) => v.xong).length,
      chan: ds.filter((v) => v.dang_chan).length, qua_han: ds.filter((v) => quaHanViec(v, hom)).length };
  });
}

/** Phát sinh: đang mở (việc phát sinh chưa xong), có phí (đếm, không tiền), ảnh hưởng hạn (sổ phát sinh có số ngày — psHan từ 450). */
export function phatSinhSo(ps, psHan = {}) {
  const anh = ps.filter((p) => p.kieu === 'so' && psHan[p.id]);
  return { mo: ps.filter((p) => p.kieu === 'viec' && !p.xong).length, co_phi: ps.filter((p) => p.co_phi).length,
    anh_huong_han: anh.length, so_ngay: anh.reduce((s, p) => s + Number(psHan[p.id]), 0) };
}

/** Yêu cầu vật tư (264) của các thẻ Sản xuất xem được → đếm theo trạng thái; huỷ không tính. */
export function vatTuSo(ds) {
  const dem = (tt) => ds.filter((y) => y.trang_thai === tt).length;
  return { cho_mua: dem('cho_mua'), da_dat: dem('da_dat'), da_ve: dem('da_ve') };
}

const BEN = { 'khách': 'khach', 'nội bộ': 'noi_bo', 'bên thứ ba': 'ben_thu_ba' };
/** Lịch sử đổi hạn từ nhật ký (405 ghi "Gia hạn (khách): lý do"). Đổi hạn không qua 405 (đặt hạn lần đầu…) thì ben / kieu trống. */
export function lichSuGiaHan(lichSu) {
  return lichSu.filter((k) => k.han_cu != null || k.han_moi != null).map((k) => {
    const m = /^(Gia hạn|Kéo sớm hạn|Bỏ hạn)(?: \((khách|nội bộ|bên thứ ba)\))?: ([\s\S]*)$/.exec(k.ly_do || '');
    return { luc: k.luc, ban_ghi_id: k.ban_ghi_id, han_cu: k.han_cu, han_moi: k.han_moi, nguoi: k.nguoi,
      kieu: m?.[1] || null, ben: m?.[2] ? BEN[m[2]] : null, ly_do: m ? m[3] : k.ly_do || null };
  });
}

/**
 * Hạn gốc của một thẻ (docs/13: hạn gốc không đổi; docs/36 D5) suy từ nhật ký đổi hạn: lần ghi sớm nhất có hạn → hạn cũ của lần đó
 * (đặt hạn lần đầu thì là hạn mới). → { goc, so_lan (số lần ĐỔI hạn đã có) } | null khi thẻ chưa từng ghi hạn trong nhật ký mình xem được.
 * shortcut: chi_tiet_du_an chỉ trả 200 dòng nhật ký mới nhất của cả dự án — dự án đổi rất nhiều thì hạn gốc có thể lệch; cần đúng thì lưu cột hạn gốc.
 */
export function hanGoc(lichSu, theId) {
  const ds = lichSu.filter((k) => k.ban_ghi_id === theId && (k.han_cu != null || k.han_moi != null)).sort((a, b) => String(a.luc).localeCompare(String(b.luc)));
  if (!ds.length) return null;
  return { goc: ds[0].han_cu ?? ds[0].han_moi, so_lan: ds.filter((k) => k.han_cu != null).length };
}

/** Nhãn độ trễ của một mốc → [chữ, màu Nhan]. */
export function doTre(ngay, xong, hom) {
  if (xong) return ['Đã xong', 'xanh'];
  if (!ngay) return ['Chưa có ngày', 'xam'];
  const con = soNgay(ngay) - soNgay(hom);
  if (con < 0) return [`Trễ ${-con} ngày`, 'do'];
  if (con === 0) return ['Hôm nay', 'vang'];
  return [`Còn ${con} ngày`, con <= 3 ? 'vang' : 'xanh'];
}

/**
 * Ngày lắp hiện tại (vòng 7 S2: một trang có ba ngày lắp khác nhau): ngày muộn nhất còn phải lắp — thẻ Lắp đặt đang mở (ngày của thẻ hoặc deal),
 * đơn Sản xuất đang mở có ngày lắp riêng (lần 2). → { ngay, so_lan } (so_lan = số ngày lắp khác nhau còn mở) | null khi chưa có ngày nào.
 */
export function ngayLapHienTai(d) {
  const mo = d.the.filter((x) => !x.ket_thuc_luc);
  const ngay = [...new Set([
    ...mo.filter((x) => x.module_ma === 'ldvc').map((x) => x.ngay_lap || d.deal.ngay_lap),
    // đơn Sản xuất có ngày lắp riêng: cờ lap_rieng nếu dữ liệu có, không thì ngày lắp khác ngày lắp deal (thẻ theo deal luôn bằng deal)
    ...mo.filter((x) => x.module_ma === 'san_xuat' && (x.lap_rieng || (x.ngay_lap && x.ngay_lap !== d.deal.ngay_lap))).map((x) => x.ngay_lap),
  ].filter(Boolean))].sort();
  if (!ngay.length) return d.deal.ngay_lap ? { ngay: d.deal.ngay_lap, so_lan: 1 } : null;
  return { ngay: ngay.at(-1), so_lan: ngay.length };
}

/**
 * Bốn mốc hạn: hạn chốt khách (417, hck = ds_han_chot_khach; null = không xem được deal), ngày hoàn thiện (SX: ngày xưởng xếp hoặc lắp − 2),
 * ngày lấy hàng, ngày lắp. → [{ ma, ten, ngay, xong, ghi, can_quyen }]. Mốc của thẻ chỉ có tóm tắt vẫn có ngày (tom_tat_the trả ngày).
 */
export function mocHan(d, hck) {
  const sx = d.the.filter((x) => x.module_ma === 'san_xuat'); const ld = d.the.filter((x) => x.module_ma === 'ldvc');
  const moSx = sx.filter((x) => !x.ket_thuc_luc); const moLd = ld.filter((x) => !x.ket_thuc_luc);
  const lap = (x) => x.ngay_lap || d.deal.ngay_lap;
  const khach = !hck ? { can_quyen: true, ghi: 'Cần quyền xem deal' }
    : !hck.length ? { ghi: 'Chưa đặt mốc nào' }
      : { ngay: somNhat(hck.filter((m) => !m.xong_luc).map((m) => m.han)) || somNhat(hck.map((m) => m.han)), xong: hck.every((m) => m.xong_luc),
        ghi: `${hck.filter((m) => m.xong_luc).length} / ${hck.length} đã chốt${hck.some((m) => m.qua_han) ? ` · ${hck.filter((m) => m.qua_han).length} quá hạn` : ''}` };
  return [
    { ma: 'khach', ten: 'Hạn chốt khách', ...khach },
    { ma: 'hoan_thien', ten: 'Ngày hoàn thiện', ...(!sx.length ? { ghi: 'Chưa bàn giao xưởng' }
      : { ngay: somNhat((moSx.length ? moSx : sx).map((x) => x.ngay_xong_kh || (lap(x) && congNgay(lap(x), -2)))), xong: !moSx.length }) },
    { ma: 'lay_hang', ten: 'Ngày lấy hàng', ...(!ld.length ? { ghi: 'Chưa bàn giao lắp đặt' }
      : { ngay: somNhat((moLd.length ? moLd : ld).map((x) => x.ngay_giao)), xong: !moLd.length }) },
    { ma: 'lap', ten: 'Ngày lắp', ngay: somNhat((moLd.length ? moLd : ld).map(lap)) || d.deal.ngay_lap || null, xong: ld.length > 0 && !moLd.length },
  ];
}

/**
 * "Người trong đơn" (docs/36 D5, Q8.4): gộp thành viên của mọi thẻ mình xem đủ theo người → [{ id, ho_ten, vai: [{ ban_ghi_id, vai }], mo, qua_han }]
 * (mo / qua_han = việc đang mở / quá hạn của người đó TRONG đơn này). Người có việc quá hạn lên đầu, rồi nhiều việc mở.
 * shortcut: việc chỉ có tên người làm nên đếm việc so theo họ tên — trùng tên thì cộng lẫn; cần đúng thì trả id người làm.
 */
export function nguoiTrongDon(d, hom) {
  const m = new Map();
  for (const n of d.thanh_vien) {
    const p = m.get(n.id) || { id: n.id, ho_ten: n.ho_ten, vai: [], mo: 0, qua_han: 0 };
    p.vai.push({ ban_ghi_id: n.ban_ghi_id, vai: n.vai }); m.set(n.id, p);
  }
  const ds = [...m.values()];
  for (const p of ds) {
    const viec = d.viec.filter((v) => !v.xong && v.nguoi_lam === p.ho_ten);
    p.mo = viec.length; p.qua_han = viec.filter((v) => quaHanViec(v, hom)).length;
  }
  return ds.sort((a, b) => (b.qua_han - a.qua_han) || (b.mo - a.mo) || a.ho_ten.localeCompare(b.ho_ten, 'vi'));
}

/** Loại một dòng nhật ký để lọc: 'buoc' (chuyển cột) | 'han' (đổi hạn) | 'nguoi' (giao người, đổi thành viên) | 'tao' | 'khac'. */
export const loaiNhatKy = (k) => (k.loai === 'tao' ? 'tao' : k.loai === 'buoc' ? 'buoc' : k.loai === 'nguoi' || k.phu_trach_moi ? 'nguoi' : k.han_moi || k.han_cu ? 'han' : 'khac');
