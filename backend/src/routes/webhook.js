/**
 * Webhook kênh mạng xã hội (030, docs/11). Hiện có Facebook Messenger; Zalo OA thêm cùng chỗ.
 *   GET  /api/webhooks/facebook  Meta xác minh khi đăng ký (hub.verify_token = FB_VERIFY_TOKEN hoặc verify token của một HST, 036)
 *   POST /api/webhooks/facebook  kiểm chữ ký X-Hub-Signature-256 (HMAC-SHA256 bằng App Secret) → ghi thô vào tin_vao → 200 ngay.
 *     Khoá chung (FB_APP_SECRET, chủ máy chủ) nhận tin mọi Trang; khoá của một HST (036) CHỈ nhận tin Trang thuộc HST đó —
 *     quản trị HST A biết khoá của A cũng không giả được tin cho Trang của HST B.
 * Xử lý (ghép khách, tạo thẻ) do thợ chạy nền làm sau — Meta chỉ chờ vài giây và gửi lại nếu không nhận 200.
 * Phải gắn TRƯỚC express.json(): chữ ký tính trên body gốc.
 */
const express = require('express');
const crypto = require('crypto');
const { supabaseQuanTri } = require('../config/supabase');
const { dungChuKyZalo, docTokenZalo } = require('../helpers/zaloApi');
const { taoAppKenh } = require('../helpers/appKenh');

function dungChuKy(raw, chuKy, biMat) {
  if (!biMat || typeof chuKy !== 'string' || !chuKy.startsWith('sha256=')) return false;
  const mong = Buffer.from(crypto.createHmac('sha256', biMat).update(raw).digest('hex'));
  const nhan = Buffer.from(chuKy.slice(7));
  return mong.length === nhan.length && crypto.timingSafeEqual(mong, nhan);
}

/** Sự kiện tin nhắn (cả tin Page tự gửi — is_echo) trong body webhook Page → [{ taiKhoan, maSuKien, duLieu }]. */
function tachSuKienFacebook(body) {
  if (body?.object !== 'page') return [];
  return (body.entry || []).flatMap((e) => (e.messaging || [])
    .filter((m) => typeof m?.message?.mid === 'string')
    .map((m) => ({ taiKhoan: String(e.id), maSuKien: m.message.mid, duLieu: m })));
}

/** Sự kiện tin nhắn Zalo OA (user_send_* từ khách, oa_send_* do OA gửi) → { taiKhoan: oa_id, maSuKien, duLieu }; sự kiện khác → null. */
function tachSuKienZalo(body) {
  const ev = String(body?.event_name || '');
  if (!/^(user|oa)_send_/.test(ev)) return null;
  const echo = ev.startsWith('oa_send');
  const oaId = String(body.oa_id || (echo ? body.sender?.id : body.recipient?.id) || '');
  if (!/^[0-9A-Za-z_]{1,64}$/.test(oaId)) return null;
  return { taiKhoan: oaId, maSuKien: String(body.message?.msg_id || `${ev}:${body.timestamp}:${body.sender?.id}`), duLieu: body };
}

// kich: xử lý tin ngay sau khi trả lời Meta / Zalo (không chờ lượt 15 giây của thợ chạy nền)
function taoRouter({ db = () => supabaseQuanTri(), env = process.env, kich = () => require('../luong/thoChayNen').kichTinNhan() } = {}) {
  const router = express.Router();
  const app = taoAppKenh({ env, quanTri: db });

  router.get('/facebook', async (req, res) => {
    const q = req.query;
    const tk = q['hub.verify_token'];
    const dung = q['hub.mode'] === 'subscribe' && typeof tk === 'string' && tk !== ''
      && ((env.FB_VERIFY_TOKEN && tk === env.FB_VERIFY_TOKEN) || (await app.ds()).some((a) => a.FB_VERIFY_TOKEN === tk));
    if (dung) return res.type('text/plain').send(String(q['hub.challenge'] ?? ''));
    res.sendStatus(403);
  });

  router.post('/facebook', express.raw({ type: '*/*', limit: '1mb' }), async (req, res) => {
    const raw = Buffer.isBuffer(req.body) ? req.body : Buffer.alloc(0);
    const chuKy = req.get('x-hub-signature-256');
    const chung = Boolean(env.FB_APP_SECRET) && dungChuKy(raw, chuKy, env.FB_APP_SECRET);
    let hstKhop = null;                                   // khớp khoá HST nào (khi không khớp khoá chung)
    if (!chung) {
      const ds = await app.ds();
      if (!env.FB_APP_SECRET && !ds.length) return res.sendStatus(503);   // chưa khai khoá nào
      hstKhop = new Set(ds.filter((a) => dungChuKy(raw, chuKy, a.FB_APP_SECRET)).map((a) => a.hst));
      if (!hstKhop.size) return res.sendStatus(401);
    }
    let body;
    try { body = JSON.parse(raw.toString('utf8')); } catch { return res.sendStatus(400); }
    try {
      const may = db();
      for (const s of tachSuKienFacebook(body)) {
        if (!chung && !hstKhop.has(await app.hstTrang(s.taiKhoan))) {
          console.error(`Webhook Facebook: bỏ sự kiện ${s.maSuKien} — chữ ký không phải app của HST sở hữu Trang ${s.taiKhoan}`);
          continue;
        }
        const { error } = await may.rpc('nhan_tin_vao', { p_kenh: 'facebook', p_tai_khoan: s.taiKhoan, p_ma_su_kien: s.maSuKien, p_du_lieu: s.duLieu });
        // Lỗi dữ liệu của RIÊNG sự kiện này (có mã SQLSTATE, vd quá 64 KB): ghi log, bỏ qua — trả 500 thì Meta gửi lại mãi
        // và có thể tắt webhook của mọi Trang. Lỗi không có mã (mất kết nối DB…) mới trả 500 để Meta gửi lại.
        if (error && /^[0-9A-Z]{5}$/.test(error.code || '')) console.error(`Webhook Facebook: bỏ sự kiện ${s.maSuKien}:`, error.message);
        else if (error) throw new Error(error.message);
      }
    } catch (e) {
      console.error('Webhook Facebook:', e.message);
      return res.sendStatus(500); // Meta gửi lại; tin trùng bị DB bỏ theo id
    }
    res.send('EVENT_RECEIVED');
    kich();
  });

  // Zalo OA: chữ ký dùng OA Secret Key của TỪNG OA (lưu mã hoá cùng token) → đọc khoá theo oa_id rồi mới kiểm
  router.post('/zalo', express.raw({ type: '*/*', limit: '1mb' }), async (req, res) => {
    if (!env.ZALO_APP_ID || !env.KHOA_TOKEN_KENH) return res.sendStatus(503);
    const raw = Buffer.isBuffer(req.body) ? req.body : Buffer.alloc(0);
    let body;
    try { body = JSON.parse(raw.toString('utf8')); } catch { return res.sendStatus(400); }
    if (String(body.app_id) !== String(env.ZALO_APP_ID)) return res.sendStatus(401);
    const s = tachSuKienZalo(body);
    if (!s) return res.send('ok');                       // theo dõi, đã xem…: chưa dùng
    try {
      const may = db();
      const tk = await may.rpc('lay_token_kenh', { p_kenh: 'zalo', p_tai_khoan: s.taiKhoan });
      if (tk.error) throw new Error(tk.error.message);
      if (!tk.data) return res.send('ok');               // OA chưa nối (hoặc đã gỡ): bỏ
      let oaSecret = null;
      try { oaSecret = docTokenZalo(tk.data, env).s; } catch { /* khoá đổi / dữ liệu hỏng → coi như sai chữ ký */ }
      if (!dungChuKyZalo(raw, body, req.get('x-zevent-signature'), oaSecret)) return res.sendStatus(401);
      const { error } = await may.rpc('nhan_tin_vao', { p_kenh: 'zalo', p_tai_khoan: s.taiKhoan, p_ma_su_kien: s.maSuKien, p_du_lieu: s.duLieu });
      if (error && /^[0-9A-Z]{5}$/.test(error.code || '')) console.error(`Webhook Zalo: bỏ sự kiện ${s.maSuKien}:`, error.message);
      else if (error) throw new Error(error.message);
    } catch (e) {
      console.error('Webhook Zalo:', e.message);
      return res.sendStatus(500);
    }
    res.send('ok');
    kich();
  });

  return router;
}

module.exports = { taoRouter, dungChuKy, tachSuKienFacebook, tachSuKienZalo };
