/**
 * Khoá app Meta theo hệ sinh thái (036). HST khai trong Cài đặt (bảng app_kenh, App Secret mã hoá) thì dùng khoá đó,
 * không thì dùng biến môi trường (FB_APP_ID…) như trước. Đọc qua service_role, nhớ 60 giây.
 * DB lỗi / chưa chạy 036 → coi như chưa khai (lùi về biến môi trường), không làm hỏng webhook hay đăng nhập.
 */
const { giaiMa } = require('./maHoa');
const { supabaseQuanTri } = require('../config/supabase');

function taoAppKenh({ env = process.env, quanTri = supabaseQuanTri } = {}) {
  let nho = null;
  const trangThai = { loiDoc: null };   // lần đọc gần nhất lỗi gì (thợ kiểm token dừng lượt thay vì dùng nhầm khoá chung)

  /** Khoá Facebook đã khai của mọi HST: [{ hst, FB_APP_ID, FB_APP_SECRET, FB_VERIFY_TOKEN, FB_LOGIN_CONFIG_ID }] */
  async function ds() {
    if (nho && Date.now() - nho.luc < 60_000) return nho.ds;
    let data = [];
    try {
      const r = await quanTri().rpc('app_kenh_tat_ca', { p_kenh: 'facebook' });
      if (r.error) throw new Error(r.error.message);
      data = Array.isArray(r.data) ? r.data : [];
      trangThai.loiDoc = null;
    } catch (e) {
      trangThai.loiDoc = e.message;
      console.error('Khoá app theo HST: chưa đọc được, dùng biến môi trường —', e.message);
      return [];
    }
    const out = data.map((a) => {
      let s = null;
      try { s = giaiMa(a.bi_mat, env); } catch { /* KHOA_TOKEN_KENH đổi: coi như HST chưa khai */ }
      return { hst: a.he_sinh_thai_id, FB_APP_ID: a.app_id, FB_APP_SECRET: s, FB_VERIFY_TOKEN: a.verify_token, FB_LOGIN_CONFIG_ID: a.login_config_id || undefined };
    }).filter((a) => a.FB_APP_SECRET);
    nho = { luc: Date.now(), ds: out };
    return out;
  }

  /** env để tạo taoGraph cho một HST: khoá của HST nếu đã khai, không thì biến môi trường. */
  async function envHst(hst) {
    const a = hst && (await ds()).find((x) => x.hst === hst);
    return a ? { ...env, ...a } : env;
  }

  // lỗi DB phải ném ra: webhook trả 500 để Meta gửi lại, không coi nhầm là "Trang không thuộc HST" rồi bỏ tin
  const motCot = async (bang, cot, loc) => {
    let q = quanTri().from(bang).select(cot);
    for (const [k, v] of Object.entries(loc)) q = q.eq(k, v);
    const { data, error } = await q.maybeSingle();
    if (error) throw new Error(error.message);
    return data?.[cot] || null;
  };

  return {
    ds,
    trangThai,
    envHst,
    hstCongTy: (id) => motCot('cong_ty', 'he_sinh_thai_id', { id }),
    hstTrang: (taiKhoan) => motCot('ket_noi_kenh', 'he_sinh_thai_id', { kenh: 'facebook', tai_khoan: taiKhoan }),
    xoaNho: () => { nho = null; },
  };
}

module.exports = { taoAppKenh };
