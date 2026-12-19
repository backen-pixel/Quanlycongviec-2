/** Trang Hạn của phần Dự án (445, docs/28-trang-han.md): nhóm mốc theo ngày, đọc dòng nhật ký gia hạn, đếm theo bên gây trễ. */
import { congNgay, dauTuan } from './lichLap.js';

export const LOAI_MOC = { han_the: 'Hạn thẻ', hoan_thien: 'Ngày hoàn thiện', lay_hang: 'Lấy hàng', ngay_lap: 'Ngày lắp', han_khach: 'Khách chốt', dot_tt: 'Đợt thanh toán' };   // dot_tt (482): chỉ người xem được tiền
export const PHAN = [['crm', 'CRM'], ['san_xuat', 'Sản xuất'], ['ldvc', 'Lắp đặt']];
export const BEN =[['khach', 'Khách'], ['noi_bo', 'Nội bộ'], ['ben_thu_ba', 'Bên thứ ba'], ['khong_ghi', 'Không ghi']];
const TEN_BEN = { 'khách': 'khach', 'nội bộ': 'noi_bo', 'bên thứ ba': 'ben_thu_ba' };
// loại đổi làm hạn MUỘN đi (đếm vào bảng bên gây trễ); "Kéo sớm hạn" / "Lắp sớm hơn" không tính
const DOI_MUON = ['Gia hạn', 'Bỏ hạn', 'Dời ngày lắp', 'Bỏ ngày lắp'];

/** Số ngày từ ngày `tu` tới `sang` ('YYYY-MM-DD'); thiếu một bên → null. */
export function soNgay(tu, sang) {
  if (!tu || !sang) return null;
  return Math.round((Date.parse(sang.slice(0, 10)) - Date.parse(tu.slice(0, 10))) / 86400000);
}

/** G14: thẻ Sản xuất đang mở (ke_hoach_xuong, lọc theo quyền xem Sản xuất) → mốc "Ngày hoàn thiện" và "Ngày lắp" tới ngày `den`,
 *  cùng dạng dòng với ds_han_sap_toi. shortcut: "của tôi" lấy theo dòng Hạn thẻ của cùng thẻ trong `ds` (ke_hoach_xuong không trả id phụ trách);
 *  thẻ không có hạn thẻ trong kỳ thì coi như không phải của tôi — cần đúng hơn thì thêm cột vào ds_han_sap_toi. */
export function mocXuong(the, den, ds = []) {
  const cuaToi = new Set(ds.filter((m) => m.cua_toi).map((m) => m.ban_ghi_id));
  return (the || []).filter((b) => !b.ket_thuc).flatMap((b) => [['hoan_thien', b.ngay_xong_kh], ['ngay_lap', b.ngay_lap]]
    .filter(([, ngay]) => ngay && ngay <= den)
    .map(([loai, ngay]) => ({ loai, phan: 'san_xuat', ban_ghi_id: b.id, so: b.so, ten: b.tieu_de, noi_dung: null, ngay, gio: null, phu_trach: b.phu_trach, cua_toi: cuaToi.has(b.id) })));
}

/** Mốc (ds_han_sap_toi) → ba nhóm theo ngày so với hôm nay. */
export function nhomHan(ds, nay) {
  const n = { qua_han: [], hom_nay: [], sap_toi: [] };
  for (const m of ds) n[m.ngay < nay ? 'qua_han' : m.ngay === nay ? 'hom_nay' : 'sap_toi'].push(m);
  return n;
}

/** Bộ lọc tab Sắp tới: phần, của tôi, loại mốc, người phụ trách, ô tìm (#số, tên dự án / khách, nội dung mốc). */
export function locMoc(ds, loc) {
  const q = loc.tim?.trim().toLowerCase();
  return ds.filter((m) => (!loc.phan || m.phan === loc.phan) && (!loc.cua_toi || m.cua_toi) && (!loc.loai || m.loai === loc.loai)
    && (!loc.phu_trach || m.phu_trach === loc.phu_trach)
    && (!q || [`#${m.so}`, m.ten, m.noi_dung, m.phu_trach].some((x) => x?.toLowerCase().includes(q))));
}

const THU = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
const thuCua = (iso) => THU[new Date(`${iso}T00:00:00Z`).getUTCDay()];
/**
 * Cột thời gian của tab Sắp tới (bảng như Kanban, trái → phải): Quá hạn · Hôm nay · rồi từng ngày (kỳ ≤ 7 ngày)
 * hoặc từng tuần thứ Hai–Chủ nhật (kỳ dài hơn). Cột luôn đủ dù trống, để thấy khoảng rảnh. → [{ khoa, ten, phu, ds[] }]
 */
export function cotThoiGian(ds, nay, sap) {
  const cot = [{ khoa: 'qua_han', ten: 'Quá hạn', ds: [] }, { khoa: nay, ten: 'Hôm nay', phu: `${thuCua(nay)} ${nay.slice(8, 10)}/${nay.slice(5, 7)}`, ds: [] }];
  const den = congNgay(nay, sap);
  if (sap <= 7) {
    for (let i = 1; i <= sap; i++) {
      const d = congNgay(nay, i);
      cot.push({ khoa: d, ten: i === 1 ? 'Ngày mai' : thuCua(d), phu: `${d.slice(8, 10)}/${d.slice(5, 7)}`, ds: [] });
    }
  } else {
    for (let d = congNgay(nay, 1); d <= den; d = congNgay(dauTuan(d), 7)) {
      const cuoi = [congNgay(dauTuan(d), 6), den].sort()[0];
      cot.push({ khoa: d, ten: d === congNgay(nay, 1) && dauTuan(d) === dauTuan(nay) ? 'Còn lại tuần này' : `Tuần ${d.slice(8, 10)}/${d.slice(5, 7)}`,
        phu: `${d.slice(8, 10)}/${d.slice(5, 7)} – ${cuoi.slice(8, 10)}/${cuoi.slice(5, 7)}`, den: cuoi, ds: [] });
    }
  }
  for (const m of ds) {
    if (m.ngay < nay) { cot[0].ds.push(m); continue; }
    const c = cot.slice(1).find((x) => m.ngay === x.khoa || (x.den && m.ngay >= x.khoa && m.ngay <= x.den));
    if (c) c.ds.push(m);
  }
  return cot;
}

/** "Gia hạn (khách): Khách đổi màu" → { loai: 'Gia hạn', ben: 'khach', noiDung: 'Khách đổi màu' } (dạng ghi ở 405 / 416). */
export function docLyDo(lyDo) {
  const m = /^([^:(]+?)\s*(?:\(([^)]+)\))?\s*:\s*([\s\S]*)$/.exec(lyDo || '');
  if (!m) return { loai: lyDo || '', ben: null, noiDung: '' };
  return { loai: m[1], ben: TEN_BEN[m[2]] || null, noiDung: m[3] };
}

/** Dòng lich_su_gia_han → đếm số lần và tổng số ngày dời theo bên gây trễ (chỉ lần làm hạn muộn đi). */
export function demTheoBen(ds) {
  const dem = Object.fromEntries(BEN.map(([k]) => [k, { lan: 0, ngay: 0 }]));
  for (const r of ds) {
    const { loai, ben } = docLyDo(r.ly_do);
    if (!DOI_MUON.includes(loai)) continue;
    const o = dem[ben || 'khong_ghi'];
    o.lan += 1;
    o.ngay += Math.max(0, soNgay(r.tu, r.sang) ?? 0);
  }
  return dem;
}

/** Bên của một dòng để lọc theo ô đếm: null nếu là lần kéo sớm. */
export function benCua(r) {
  const { loai, ben } = docLyDo(r.ly_do);
  return DOI_MUON.includes(loai) ? ben || 'khong_ghi' : null;
}
