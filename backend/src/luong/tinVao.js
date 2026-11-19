/**
 * Xử lý hàng đợi tin vào (030): nhặt tin_vao, đọc theo nền tảng, gọi ghi_tin_khach() (khách, hội thoại, thẻ), báo kết quả.
 * Phần riêng của từng nền tảng chỉ nằm ở hàm doc… dưới đây; DB nhận dạng chung.
 * Tên khách (038): webhook chỉ có mã khách → khách mới thì hỏi tên trên kênh trước khi ghi (thẻ mang tên thật);
 * khách cũ còn tên mặc định thì boSungTenKhach() hỏi dần. Hỏi tên lỗi không bao giờ làm hỏng tin.
 */
const { giaiMa } = require('../helpers/maHoa');
const { taoGraph } = require('../helpers/facebookGraph');
const { taoZalo, tokenZaloHopLe } = require('../helpers/zaloApi');

/** Một sự kiện Messenger → tham số ghi_tin_khach. Tin Page tự gửi (is_echo): khách là người nhận, chiều "ra". */
function docFacebook(taiKhoan, m) {
  const echo = Boolean(m.message?.is_echo);
  const maKhach = String((echo ? m.recipient?.id : m.sender?.id) ?? '');
  if (!maKhach || !m.message?.mid) throw new Error('Sự kiện Facebook thiếu người gửi hoặc mã tin');
  // shortcut: chỉ giữ URL tệp của Facebook (hết hạn sau một thời gian); tải về bucket khi làm khối Tệp.
  const url = (u) => (typeof u === 'string' && u.startsWith('https://') ? u : null);
  const tep = (m.message.attachments || []).map((a) => ({ loai: String(a.type || ''), url: url(a.payload?.url) }));
  return {
    p_kenh: 'facebook', p_tai_khoan: taiKhoan, p_ma_khach: maKhach, p_ten_khach: null, p_chieu: echo ? 'ra' : 'vao',
    p_ma_tin: m.message.mid, p_noi_dung: m.message.text ?? null, p_tep: tep,
    p_luc: new Date(Number(m.timestamp) || Date.now()).toISOString(),
  };
}

/** Một sự kiện Zalo OA → tham số ghi_tin_khach. oa_send_* (OA tự gửi): khách là người nhận, chiều "ra". */
function docZalo(taiKhoan, e) {
  const echo = String(e.event_name || '').startsWith('oa_send');
  const maKhach = String((echo ? e.recipient?.id : e.sender?.id) ?? '');
  const maTin = e.message?.msg_id;
  if (!maKhach || !maTin) throw new Error('Sự kiện Zalo thiếu người gửi hoặc mã tin');
  const url = (u) => (typeof u === 'string' && u.startsWith('https://') ? u : null);
  const tep = (e.message?.attachments || []).map((a) => ({ loai: String(a.type || ''), url: url(a.payload?.url || a.payload?.thumbnail) }));
  return {
    p_kenh: 'zalo', p_tai_khoan: taiKhoan, p_ma_khach: maKhach, p_ten_khach: null, p_chieu: echo ? 'ra' : 'vao',
    p_ma_tin: String(maTin), p_noi_dung: e.message?.text ?? null, p_tep: tep,
    p_luc: new Date(Number(e.timestamp) || Date.now()).toISOString(),
  };
}

const DOC = { facebook: docFacebook, zalo: docZalo };

const CHO_TEN_MS = 5000;   // tin đang chờ ghi: kênh chậm thì bỏ tên, không giữ tin lại
const KY_TU_LA = /[\u0000-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g;   // điều khiển, đảo chiều chữ

/** Hỏi tên khách trên kênh bằng token (mã hoá) của Trang / OA. Trả { ten } ; lỗi / quá giờ → { ten: null, loi: <lý do> }. */
async function hoiTen({ db, env, goiMang, kenh, taiKhoan, ma, token }) {
  let hen;
  try {
    const hoi = (async () => {
      if (kenh === 'facebook') return taoGraph({ env, goiMang }).layTenKhach(ma, giaiMa(token, env), taiKhoan);
      if (kenh === 'zalo') {
        const zalo = taoZalo({ env, goiMang });
        const { access } = await tokenZaloHopLe({ db, zalo, env, taiKhoan, chuoi: token });
        return zalo.layTenKhach(access, ma);
      }
      return null;
    })();
    const het = new Promise((_, loi) => { hen = setTimeout(() => loi(new Error('quá 5 giây')), CHO_TEN_MS); });
    const ten = String((await Promise.race([hoi, het])) || '').replace(KY_TU_LA, '').trim().slice(0, 200);
    return { ten: ten || null };
  } catch (e) {
    console.error(`Tên khách ${kenh}: không lấy được —`, e.message);
    return { ten: null, loi: String(e.message || e).slice(0, 300) };
  } finally { clearTimeout(hen); }
}

/** Ghi kết quả hỏi tên (null = đã hỏi, chưa được: DB hẹn 1 ngày) + lý do lỗi vào nhật ký tự động (041). */
async function datTen(db, kenh, taiKhoan, ma, ten, loi = null) {
  const r = await db.rpc('dat_ten_khach', { p_kenh: kenh, p_tai_khoan: taiKhoan, p_ma: ma, p_ten: ten, p_loi: loi });
  if (r.error) console.error('Tên khách: ghi lỗi:', r.error.message);
}

/** Một lượt: trả số tin đã xử lý (kể cả lỗi). DB lỗi khi nhặt thì ném ra. */
async function xuLyTinVao({ db, toiDa = 50, env = process.env, goiMang = fetch }) {
  const { data, error } = await db.rpc('tin_vao_nhat', { p_toi_da: toiDa });
  if (error) throw new Error(error.message);
  for (const v of data || []) {
    let loi = null;
    try {
      const doc = DOC[v.kenh];
      if (!doc) throw new Error(`Chưa hỗ trợ kênh ${v.kenh}`);
      const p = doc(v.tai_khoan, v.du_lieu);
      // khách lần đầu nhắn: DB trả token để hỏi tên (chưa chạy 038 / lỗi → bỏ qua, ghi như cũ)
      const can = env.KHOA_TOKEN_KENH ? await db.rpc('khach_can_ten', { p_kenh: p.p_kenh, p_tai_khoan: p.p_tai_khoan, p_ma: p.p_ma_khach }) : {};
      const hoi = Boolean(can.data);
      const kq = hoi ? await hoiTen({ db, env, goiMang, kenh: p.p_kenh, taiKhoan: p.p_tai_khoan, ma: p.p_ma_khach, token: can.data }) : null;
      if (kq) p.p_ten_khach = kq.ten;
      const r = await db.rpc('ghi_tin_khach', p);
      if (r.error) throw new Error(r.error.message);
      if (kq) await datTen(db, p.p_kenh, p.p_tai_khoan, p.p_ma_khach, kq.ten, kq.loi);
    } catch (e) { loi = e.message || String(e); }
    const x = await db.rpc('tin_vao_xong', { p_id: v.id, p_loi: loi });
    if (x.error) console.error('Thợ tin vào: báo kết quả lỗi:', x.error.message);
  }
  return (data || []).length;
}

/** Khách cũ còn tên mặc định / hỏi lỗi quá 1 ngày: hỏi tên dần, tối đa toiDa người mỗi lượt. */
async function boSungTenKhach({ db, env = process.env, goiMang = fetch, toiDa = 10 }) {
  if (!env.KHOA_TOKEN_KENH) return 0;
  const { data, error } = await db.rpc('khach_thieu_ten', { p_toi_da: toiDa });
  if (error) throw new Error(error.message);
  const hong = new Set();   // Trang / OA vừa báo lỗi (thiếu quyền, token hỏng…): bỏ khách còn lại của nó trong lượt (DB đã hẹn 1 ngày)
  for (const k of data || []) {
    if (hong.has(`${k.kenh}:${k.tai_khoan}`)) continue;
    const kq = await hoiTen({ db, env, goiMang, kenh: k.kenh, taiKhoan: k.tai_khoan, ma: k.ma, token: k.token });
    await datTen(db, k.kenh, k.tai_khoan, k.ma, kq.ten, kq.loi);   // lỗi cũng ghi: nhật ký hiện lý do (vd Meta chưa duyệt quyền)
    if (kq.loi) hong.add(`${k.kenh}:${k.tai_khoan}`);
  }
  return (data || []).length;
}

module.exports = { xuLyTinVao, boSungTenKhach, docFacebook, docZalo };
