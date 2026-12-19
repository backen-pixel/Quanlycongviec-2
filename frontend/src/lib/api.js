import axios from 'axios';
import { tienTrongCauVN } from './dinhDang.js';

const api = axios.create({ baseURL: '/api' });

// "Ghi nhớ đăng nhập": có → localStorage (giữ qua lần mở trình duyệt sau); không → sessionStorage (đóng tab là hết).
function doc(k) {
  try { return localStorage.getItem(k) ?? sessionStorage.getItem(k); } catch { return null; }
}

/** Số ms token (JWT) còn sống; không đọc được thì null.
 *  Tính theo ĐỒNG HỒ MÁY NÀY: tuổi thọ token (exp − iat, đồng hồ máy chủ) trừ thời gian đã qua kể từ lúc nhận token (token_luc) —
 *  đồng hồ máy lệch vài giờ cũng không làm mới liên tục. Thiếu token_luc / iat (phiên cũ) thì so exp với đồng hồ máy như trước. */
export const conHanMs = (token) => {
  try {
    const { exp, iat } = JSON.parse(atob(token.split('.')[1].replace(/-/g, '+').replace(/_/g, '/')));
    const luc = Number(doc('token_luc'));
    return iat && luc ? (exp - iat) * 1000 - (Date.now() - luc) : exp * 1000 - Date.now();
  } catch { return null; }
};

api.interceptors.request.use(async (config) => {
  let token = doc('token');
  // Token đã / sắp hết hạn (để máy qua đêm): làm mới TRƯỚC khi gửi — khỏi để cả loạt request của một màn cùng bị 401 rồi gửi lại.
  // Làm mới hỏng thì vẫn gửi token cũ; đường 401 bên dưới lo tiếp như trước.
  const con = token && doc('refresh_token') ? conHanMs(token) : null;
  if (con !== null && con < 30_000) token = (await lamMoiPhien().catch(() => null))?.token || token;
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

export const THU_LAI_MS = 700;   // lệnh đọc gặp máy chủ không trả lời: thử lại sau 0,7 rồi 1,4 giây (vừa đủ cho một lần khởi động lại)

// Token Supabase sống 1 giờ: gặp 401 thì làm mới đúng một lần rồi gửi lại; vẫn hỏng thì về trang đăng nhập.
let dangLamMoi = null;
/** Làm mới token (dùng chung một lượt khi nhiều nơi cùng gọi). Kênh realtime gọi trước khi token hết hạn. */
export async function lamMoiPhien() {
  const refresh = doc('refresh_token');
  if (!refresh) throw new Error('Không có phiên');
  dangLamMoi ||= axios.post('/api/auth/lam-moi', { refresh_token: refresh })
    .then(({ data }) => { luuPhien(data, !!localStorage.getItem('refresh_token')); return data; })
    .finally(() => { dangLamMoi = null; });
  return dangLamMoi;
}
export const layToken = () => doc('token');

api.interceptors.response.use(undefined, async (error) => {
  const goc = error.config;
  // Máy chủ đang khởi động lại (dev: node --watch mỗi lần file backend đổi; production: deploy, Render thức dậy) hoặc mạng chập chờn:
  // không có trả lời, hoặc 5xx mà không có câu lỗi của máy chủ. Chỉ thử lại lệnh ĐỌC (GET) — lệnh ghi có thể đã chạy, gửi lại là ghi hai lần.
  const tam = !error.response || ([500, 502, 503, 504].includes(error.response.status) && !error.response.data?.loi);
  if (tam && !axios.isCancel(error) && goc?.method === 'get' && (goc._thuLai || 0) < 2) {
    goc._thuLai = (goc._thuLai || 0) + 1;
    await new Promise((r) => setTimeout(r, THU_LAI_MS * goc._thuLai));
    return api(goc);
  }
  const refresh = doc('refresh_token');
  // /auth/toi (tải lại trang sau > 1 giờ) cũng được làm mới token; các route /auth/ khác (đăng nhập, làm mới, đăng xuất) thì không
  if (error.response?.status !== 401 || goc._daThu || !refresh || (goc.url?.startsWith('/auth/') && goc.url !== '/auth/toi')) throw error;
  goc._daThu = true;
  try {
    await lamMoiPhien();
  } catch (e) {
    // chỉ bỏ phiên khi máy chủ nói rõ refresh token hỏng / hết hạn; mạng hỏng, máy chủ chậm (5xx) thì giữ phiên, báo lỗi
    // 408 / 429 (proxy hết giờ, giới hạn tần suất) cũng là lỗi tạm.
    // Ném lỗi CỦA LẦN LÀM MỚI (5xx / mất mạng), không ném lại 401 gốc: nơi nhận (mở app, nút ghi) thấy 401 sẽ coi là hết phiên và đăng xuất.
    if (!e.response || e.response.status >= 500 || [408, 429].includes(e.response.status)) throw e;
    xoaPhien();
    window.location.assign('/login');
    throw error;
  }
  return api(goc);
});

export function luuPhien({ token, refresh_token }, ghiNho = true) {
  xoaPhien();
  const kho = ghiNho ? localStorage : sessionStorage;
  kho.setItem('token', token);
  kho.setItem('refresh_token', refresh_token);
  kho.setItem('token_luc', String(Date.now()));   // lúc nhận token, theo đồng hồ máy này (conHanMs)
  window.dispatchEvent(new Event('phien-moi'));   // kênh realtime cập nhật token
}

export function xoaPhien() {
  for (const kho of [localStorage, sessionStorage]) { kho.removeItem('token'); kho.removeItem('refresh_token'); kho.removeItem('token_luc'); }
}

export const coPhien = () => !!doc('token');

/** Câu lỗi tiếng Việt từ backend, hoặc lỗi mạng. */
export function loiCua(e) {
  return tienTrongCauVN(e?.response?.data?.loi) || 'Không kết nối được máy chủ';
}

/** Tải file (CSV) từ API có kèm token, rồi cho trình duyệt lưu. */
export async function taiFile(duong, params, tenFile) {
  const { data } = await api.get(duong, { params, responseType: 'blob' });
  const url = URL.createObjectURL(data);
  const a = Object.assign(document.createElement('a'), { href: url, download: tenFile });
  a.click();
  URL.revokeObjectURL(url);
}

export default api;
