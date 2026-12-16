import { useEffect, useState } from 'react';
import api from './api';
import { homNay, ngayVN } from './dinhDang';
import { ymd } from './lich';

/** Màu module (module.mau) → lớp Tailwind tĩnh. */
export const MAU = {
  xanh: { cham: 'bg-blue-500', nen: 'bg-blue-50', chu: 'text-blue-700', vien: 'border-blue-200' },
  cam: { cham: 'bg-orange-500', nen: 'bg-orange-50', chu: 'text-orange-700', vien: 'border-orange-200' },
  luc: { cham: 'bg-emerald-500', nen: 'bg-emerald-50', chu: 'text-emerald-700', vien: 'border-emerald-200' },
  tim: { cham: 'bg-violet-500', nen: 'bg-violet-50', chu: 'text-violet-700', vien: 'border-violet-200' },
  hong: { cham: 'bg-pink-500', nen: 'bg-pink-50', chu: 'text-pink-700', vien: 'border-pink-200' },
  xam: { cham: 'bg-slate-500', nen: 'bg-slate-50', chu: 'text-slate-700', vien: 'border-slate-200' },
};
export const UU_TIEN = { cao: ['Cao', 'text-rose-600'], thuong: ['Thường', 'text-slate-500'], thap: ['Thấp', 'text-slate-400'] };
export const ketThuc = (b) => b.loai === 'thang' || b.loai === 'huy';
/** CRM ba pipeline trên một thẻ (056): giai đoạn mang nhom; cột có cờ chuyen_sang tự đưa thẻ sang cột đầu pipeline đích. */
export const PIPELINE = [['lead', 'Lead'], ['deal', 'Deal'], ['khach', 'Khách hàng']];
export const TEN_PIPELINE = Object.fromEntries(PIPELINE);
export const tien = (v) => (v == null ? '' : `${Number(v).toLocaleString('vi-VN')} đ`);
export const tienGon = (v) => {
  const n = Number(v || 0);
  if (n >= 1e9) return `${(n / 1e9).toLocaleString('vi-VN', { maximumFractionDigits: 1 })} tỷ`;
  if (n >= 1e6) return `${(n / 1e6).toLocaleString('vi-VN', { maximumFractionDigits: 1 })} tr`;
  return n.toLocaleString('vi-VN');
};

const gioNay = () => { const d = new Date(); return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`; };
/** Nhóm theo hạn chót cho kiểu xem "Hoạt động". gio (241, "HH:MM" hoặc null = cả ngày): hôm nay đã qua giờ hạn là quá hạn. */
export function nhomHan(han, gio) {
  if (!han) return 'khong_han';
  const h = homNay();
  if (han < h || (han === h && gio && gio.slice(0, 5) < gioNay())) return 'qua_han';
  if (han === h) return 'hom_nay';
  const d = new Date(`${h}T00:00`); d.setDate(d.getDate() + 7);
  return han <= ymd(d) ? 'tuan_nay' : 'sau';
}
/** Hạn chót thẻ dạng chữ: "28/11/2026 17:30" (ngan: "28/11 17:30"). */
export const chuHanThe = (han, gio, ngan) => (han ? `${ngan ? ngayVN(han).slice(0, 5) : ngayVN(han)}${gio ? ` ${gio.slice(0, 5)}` : ''}` : '');
/** Loại tệp minh chứng (241): [mã, nhãn, accept của ô chọn tệp] — đuôi khớp tep_dung_loai ở DB. */
export const LOAI_TEP = [['anh', 'Ảnh', '.jpg,.jpeg,.png,.webp,.heic,.gif'], ['pdf', 'PDF', '.pdf'], ['excel', 'Excel', '.xls,.xlsx,.csv'],
  ['ban_ve', 'Bản vẽ', '.dwg,.dxf,.skp,.pdf'], ['video', 'Video', '.mp4,.mov,.webm']];
export const tenLoaiTep = (ds = []) => LOAI_TEP.filter(([k]) => ds.includes(k)).map(([, t]) => t).join(', ');
export const acceptLoaiTep = (ds = []) => LOAI_TEP.filter(([k]) => ds.includes(k)).map(([, , a]) => a).join(',') || undefined;
export const NHOM_HAN = [['qua_han', 'Quá hạn', 'text-rose-600'], ['hom_nay', 'Hôm nay', 'text-amber-600'], ['tuan_nay', '7 ngày tới', 'text-accent-700'],
  ['sau', 'Sau đó', 'text-slate-600'], ['khong_han', 'Chưa có hạn', 'text-slate-400']];

// Danh sách module theo công ty — dùng chung cho menu và trang module (một lần tải mỗi công ty).
const cache = {};
// G2/G3: nhiều khối cùng hỏi một công ty lúc chưa có cache → dùng chung một lệnh gọi đang chạy (trước đây mỗi khối gọi riêng)
const dangTai = {};
const taiModule = (id) => (dangTai[id] ||= api.get('/ban-ghi/module', { params: { cong_ty_id: id } })
  .then((r) => (cache[id] = r.data)).finally(() => { delete dangTai[id]; }));
export function useModules(congTyId) {
  // nhớ danh sách thuộc công ty nào: vừa đổi công ty thì trả null (đang tải), không trả nhầm module của công ty cũ
  const [st, setSt] = useState(() => ({ id: congTyId, ds: cache[congTyId] || null }));
  useEffect(() => {
    if (!congTyId) return;
    if (cache[congTyId]) { setSt({ id: congTyId, ds: cache[congTyId] }); return; }
    taiModule(congTyId).then((ds) => setSt({ id: congTyId, ds })).catch(() => setSt({ id: congTyId, ds: [] }));
  }, [congTyId]);
  return st.id === congTyId ? st.ds : (cache[congTyId] || null);
}

/** Module của nhiều công ty một lượt (menu phân hệ tìm công ty khác có CRM). Dùng chung cache với useModules;
 *  công ty nào tải lỗi thì trả null (coi như chưa biết), không ghi cache để lần sau thử lại. */
export function useModulesNhieu(ids) {
  const khoa = ids.join(',');
  const [, setLan] = useState(0);
  useEffect(() => {
    const thieu = ids.filter((id) => !cache[id]);
    if (!thieu.length) return undefined;
    let bo = false;
    Promise.all(thieu.map((id) => taiModule(id).catch(() => {})))
      .then(() => { if (!bo) setLan((x) => x + 1); });
    return () => { bo = true; };
  }, [khoa]); // eslint-disable-line react-hooks/exhaustive-deps
  return Object.fromEntries(ids.map((id) => [id, cache[id] || null]));
}

/** Công ty đã bật module (cong_ty_module): [{ id, ten }] — dùng cho mọi ô chọn / lọc công ty của module (CRM, Xưởng…). null = đang tải. */
export function useCongTyCoModule(moduleId) {
  const [ds, setDs] = useState(null);
  useEffect(() => {
    setDs(null);
    if (!moduleId) return undefined;
    let bo = false;
    api.get('/cai-dat-module/cong-ty', { params: { module_id: moduleId } }).then((r) => { if (!bo) setDs(r.data); }).catch(() => { if (!bo) setDs([]); });
    return () => { bo = true; };
  }, [moduleId]);
  return ds;
}
