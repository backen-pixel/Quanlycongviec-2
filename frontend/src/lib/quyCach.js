// 563: mẫu quy cách theo nhóm hàng (docs/modules/quy-cach-san-pham.md L2, L4, L6).
// Mẫu: { truong: [{ ma, nhan, kieu: 'so' | 'chon' | 'chu', don_vi?, lua_chon?, cho_go_khac?, bat_buoc? }], he_so?: { kieu: 'cai' | 'm_dai' | 'm2', a?, b? } }
// Giá trị: { [ma]: chữ | số }. Chữ quy cách ghép ra là bản chính (in, xưởng, lắp, thu mua đọc).

const coGiaTri = (v) => v != null && String(v).trim() !== '';

/** Ô số người gõ ("3650", "2,5") → số; không phải số → null. */
export function soQc(v) {
  if (typeof v === 'number') return Number.isFinite(v) ? v : null;
  const s = String(v ?? '').trim().replace(',', '.');
  if (!/^-?\d+(\.\d+)?$/.test(s)) return null;
  return Number(s);
}

/** Ghép chữ quy cách theo thứ tự mẫu: trường số liền nhau nối " × ", cùng đơn vị thì ghi đơn vị một lần ở cuối;
 *  các phần còn lại nối " · ". Vd. "Ngang 3650 × Cao 720 mm · Thùng MDF chống ẩm". Cắt ở 200 ký tự (cột quy_cach). */
export function ghepQuyCach(mau, gt) {
  const phan = [];
  let loat = null;   // { dv, muc: [] } — loạt trường số liền nhau cùng đơn vị
  const dongLoat = () => { if (loat) phan.push(loat.muc.join(' × ') + (loat.dv ? ` ${loat.dv}` : '')); loat = null; };
  for (const t of mau?.truong || []) {
    const v = gt?.[t.ma];
    if (!coGiaTri(v)) continue;
    const chu = `${t.nhan} ${String(v).trim()}`;
    if (t.kieu === 'so') {
      const dv = t.don_vi?.trim() || '';
      if (loat && loat.dv !== dv) dongLoat();
      if (!loat) loat = { dv, muc: [] };
      loat.muc.push(chu);
    } else {
      dongLoat();
      phan.push(t.don_vi?.trim() ? `${chu} ${t.don_vi.trim()}` : chu);
    }
  }
  dongLoat();
  return phan.join(' · ').slice(0, 200);
}

/** Hệ số theo mẫu (số đo mm): m dài = A ÷ 1000; m² = A × B ÷ 1 000 000; làm tròn 6 số lẻ.
 *  Mẫu "cái", thiếu A / B hoặc kết quả ≤ 0 → null (giữ hệ số đang có). */
export function tinhHeSo(mau, gt) {
  const h = mau?.he_so;
  if (!h || h.kieu === 'cai') return null;
  const a = soQc(gt?.[h.a]);
  const b = h.kieu === 'm2' ? soQc(gt?.[h.b]) : 1000000;
  if (a == null || b == null) return null;
  const kq = Math.round((h.kieu === 'm2' ? (a * b) / 1e6 : a / 1000) * 1e6) / 1e6;
  return kq > 0 ? kq : null;
}

/** Gộp kết quả hộp "Theo mẫu" (x) vào dòng hàng d. Chỉ bỏ khoá thành tiền khi hệ số thật sự đổi:
 *  hệ số như cũ mà bỏ khoá thì thành tiền đổi im lặng (đặc tả L5, soát C1). */
export function apQuyCach(d, x) {
  const doiHeSo = 'he_so' in x && Number(x.he_so) !== (Number(d.he_so) || 1);
  return { ...d, ...x, ...(doiHeSo && { thanh_tien_khoa: null }) };
}

/** Nhãn các trường bắt buộc còn trống. */
export function thieuBatBuoc(mau, gt) {
  return (mau?.truong || []).filter((t) => t.bat_buoc && !coGiaTri(gt?.[t.ma])).map((t) => t.nhan);
}

/** Bỏ khoá rỗng / không thuộc mẫu; ô số đổi sang số. Trả {} khi không còn gì. */
export function lamSachGt(mau, gt) {
  const ra = {};
  for (const t of mau?.truong || []) {
    const v = gt?.[t.ma];
    if (!coGiaTri(v)) continue;
    ra[t.ma] = t.kieu === 'so' && soQc(v) != null ? soQc(v) : String(v).trim().slice(0, 100);
  }
  return ra;
}

/** Mã trường từ nhãn: "Chiều cao (mm)" → "chieu_cao_mm". */
export function maTuNhan(nhan) {
  return String(nhan || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase()
    .replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '').slice(0, 30) || 'truong';
}
