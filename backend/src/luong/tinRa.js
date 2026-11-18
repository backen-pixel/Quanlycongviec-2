/**
 * Gửi tin trả lời khách (033): nhặt tin "đang gửi" (tin_ra_nhat), gửi qua kênh, báo tin_ra_xong (mã tin thật / lỗi để DB hẹn lại).
 * Facebook: Send API bằng page token. Zalo OA: tin tư vấn bằng access token (tự làm mới nếu sắp hết hạn). Token giải mã ở đây.
 */
const { giaiMa } = require('../helpers/maHoa');
const { taoGraph } = require('../helpers/facebookGraph');
const { taoZalo, tokenZaloHopLe } = require('../helpers/zaloApi');

async function guiTinRa({ db, env = process.env, goiMang = fetch }) {
  const graph = taoGraph({ env, goiMang });
  const zalo = taoZalo({ env, goiMang });
  if (!env.KHOA_TOKEN_KENH) return 0;  // chưa cấu hình: tin nằm chờ, không đánh lỗi (Facebook gửi tin chỉ cần token Trang)
  const { data, error } = await db.rpc('tin_ra_nhat', { p_toi_da: 20 });
  if (error) throw new Error(error.message);
  for (const t of data || []) {
    let ma = null; let loi = null;
    try {
      if (!t.ma_khach) throw new Error('Không tìm thấy id khách trên kênh');
      if (!t.token) throw new Error('Kết nối không còn token — kết nối lại');
      if (t.kenh === 'facebook') {
        ma = await graph.guiTin(t.ma_khach, t.noi_dung, giaiMa(t.token, env));
      } else if (t.kenh === 'zalo') {
        if (!zalo.coDu()) throw new Error('Máy chủ chưa cấu hình Zalo (ZALO_APP_ID, ZALO_APP_SECRET)');
        const { access } = await tokenZaloHopLe({ db, zalo, env, taiKhoan: t.tai_khoan, chuoi: t.token });
        ma = await zalo.guiTin(access, t.ma_khach, t.noi_dung);
      } else throw new Error(`Chưa hỗ trợ gửi tin qua ${t.kenh}`);
    } catch (e) { loi = e.message || String(e); }
    const r = await db.rpc('tin_ra_xong', { p_id: t.id, p_ma_tin: ma, p_loi: loi });
    if (r.error) console.error('Gửi tin khách: báo kết quả lỗi:', r.error.message);
  }
  return (data || []).length;
}

module.exports = { guiTinRa };
