/**
 * Kiểm token kết nối kênh (030): mỗi kết nối ~1 lần/ngày hỏi Facebook (debug_token) token còn dùng được không.
 * Hỏng → DB đổi trạng thái "cần kết nối lại" và báo người đã kết nối (QLCV1 chỉ đếm 30 ngày nên token chết không ai biết).
 */
const { giaiMa } = require('../helpers/maHoa');
const { taoGraph } = require('../helpers/facebookGraph');
const { taoZalo, docTokenZalo, tokenZaloHopLe } = require('../helpers/zaloApi');
const { taoAppKenh } = require('../helpers/appKenh');

/** Zalo: làm mới token nếu sắp hết hạn (giữ refresh token còn sống — ~3 tháng không dùng là chết) rồi hỏi thông tin OA. */
async function kiemZalo({ db, zalo, env, k }) {
  let tk;
  try { tk = docTokenZalo(k.token, env); } catch (e) { return { dung: true, loi: e.message }; }   // khoá đổi: lỗi phía mình
  try {
    const kq = await tokenZaloHopLe({ db, zalo, env, taiKhoan: k.tai_khoan, chuoi: k.token });
    const oa = await zalo.layOA(kq.access);
    if (oa.id && oa.id !== k.tai_khoan) return { hopLe: false, loi: 'Token không còn là của OA này' };
    return { hopLe: true, hetHan: kq.tk.h || tk.h };
  } catch (e) {
    if (/Không gọi được Zalo/.test(e.message)) return { dung: true, loi: e.message };
    return { hopLe: false, loi: e.message };                  // Zalo nói rõ token / refresh token không dùng được
  }
}

async function kiemTokenKenh({ db, env = process.env, goiMang = fetch }) {
  const graph = taoGraph({ env, goiMang });
  const zalo = taoZalo({ env, goiMang });
  if (!env.KHOA_TOKEN_KENH) return 0;
  const app = taoAppKenh({ env, quanTri: () => db });                       // khoá Facebook theo HST (036)
  const dsHst = await app.ds();
  // không đọc được khoá HST: dừng lượt — dùng nhầm khoá chung sẽ đánh "cần kết nối lại" hàng loạt Trang của HST
  if (app.trangThai.loiDoc) { console.error('Kiểm token kênh: dừng lượt — chưa đọc được khoá app theo HST:', app.trangThai.loiDoc); return 0; }
  if (!graph.coDu() && !zalo.coDu() && !dsHst.length) return 0;   // chưa cấu hình kênh nào: không có gì để kiểm
  const hong = new Set();   // HST (hoặc khoá chung) đang lỗi phía mình trong lượt này: bỏ qua các Trang còn lại của nó
  const { data, error } = await db.rpc('ket_noi_can_kiem', { p_toi_da: 20 });
  if (error) throw new Error(error.message);
  for (const k of data || []) {
    if (k.kenh === 'zalo') {
      if (!zalo.coDu()) continue;
      const kq = await kiemZalo({ db, zalo, env, k });
      if (kq.dung) { console.error('Kiểm token kênh: dừng lượt —', kq.loi); break; }
      const r = await db.rpc('ket_noi_ghi_kiem', { p_id: k.id, p_hop_le: kq.hopLe, p_loi: kq.loi || null, p_quyen: null, p_het_han: kq.hetHan || null });
      if (r.error) console.error('Kiểm token kênh:', r.error.message);
      continue;
    }
    if (k.kenh !== 'facebook') continue;
    const hst = await app.hstTrang(k.tai_khoan);
    const envH = await app.envHst(hst);
    const nhom = envH === env ? 'chung' : hst;          // khoá đang dùng: của HST hay khoá chung
    if (hong.has(nhom)) continue;
    const g = taoGraph({ env: envH, goiMang });   // app của HST sở hữu Trang
    if (!g.coDu()) continue;
    let kq;
    try {
      kq = await g.kiemToken(giaiMa(k.token, env));
    } catch (e) {
      // Không giải mã được (khoá đổi), Graph lỗi (App Secret sai, mất mạng…): lỗi ở PHÍA MÌNH, không phải token của Trang →
      // không đánh "cần kết nối lại" hàng loạt; chỉ bỏ các Trang dùng cùng khoá này, HST khác vẫn được kiểm.
      console.error(`Kiểm token kênh: bỏ Trang dùng khoá ${nhom === 'chung' ? 'chung' : `HST ${nhom}`} trong lượt này —`, e.message);
      hong.add(nhom);
      continue;
    }
    // chỉ đánh hỏng khi Facebook nói rõ token không dùng được / khác app / khác Trang
    if (kq.hopLe && kq.idTrang && kq.idTrang !== k.tai_khoan) kq = { ...kq, hopLe: false, loi: 'Token không còn là của Trang này' };
    const r = await db.rpc('ket_noi_ghi_kiem', { p_id: k.id, p_hop_le: kq.hopLe, p_loi: kq.loi, p_quyen: kq.quyen || null, p_het_han: kq.hetHan || null });
    if (r.error) console.error('Kiểm token kênh:', r.error.message);
  }
  return (data || []).length;
}

module.exports = { kiemTokenKenh };
