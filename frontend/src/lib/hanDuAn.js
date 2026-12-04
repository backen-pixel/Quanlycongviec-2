/** Trang Hạn của phần Dự án (445, docs/28-trang-han.md): nhóm mốc theo ngày, đọc dòng nhật ký gia hạn, đếm theo bên gây trễ. */

export const LOAI_MOC = { han_the: 'Hạn thẻ', lay_hang: 'Lấy hàng', ngay_lap: 'Ngày lắp', han_khach: 'Khách chốt', dot_tt: 'Đợt thanh toán' };   // dot_tt (482): chỉ người xem được tiền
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

/** Mốc (ds_han_sap_toi) → ba nhóm theo ngày so với hôm nay. */
export function nhomHan(ds, nay) {
  const n = { qua_han: [], hom_nay: [], sap_toi: [] };
  for (const m of ds) n[m.ngay < nay ? 'qua_han' : m.ngay === nay ? 'hom_nay' : 'sap_toi'].push(m);
  return n;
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
