/**
 * Data Deletion Callback của Meta (App settings › Basic › User data deletion › Data deletion callback URL).
 *   POST /api/data-deletion          Meta gửi form signed_request khi người dùng gỡ app và yêu cầu xoá dữ liệu.
 *                                    Kiểm chữ ký HMAC-SHA256 (FB_APP_SECRET) → trả { url, confirmation_code }.
 *   GET  /api/data-deletion/status   trang người dùng đọc trạng thái theo mã xác nhận (HTML, không cần JS).
 * QLCV2 không lưu ID tài khoản Facebook nào (token người dùng chỉ dùng một lần, không lưu) → không có gì gắn với user_id
 * để xoá; token Trang do người đó cấp bị Facebook vô hiệu khi gỡ app, thợ kiểm token hằng ngày đánh dấu "cần kết nối lại".
 * Mã xác nhận suy ra từ user_id bằng HMAC (không lưu DB, không lộ user_id).
 */
const crypto = require('crypto');
const express = require('express');
const config = require('../config');
const { taoAppKenh } = require('../helpers/appKenh');

/** signed_request → payload nếu chữ ký đúng (HMAC-SHA256 trên phần payload còn mã hoá, khoá App Secret), không thì null. */
function docSignedRequest(sr, biMat) {
  if (!biMat || typeof sr !== 'string') return null;
  const cham = sr.indexOf('.');
  if (cham < 1) return null;
  const [kyMa, payload] = [sr.slice(0, cham), sr.slice(cham + 1)];
  const ky = Buffer.from(kyMa, 'base64url');
  const dung = crypto.createHmac('sha256', biMat).update(payload).digest();
  if (ky.length !== dung.length || !crypto.timingSafeEqual(ky, dung)) return null;
  try {
    const d = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    return String(d.algorithm || '').toUpperCase() === 'HMAC-SHA256' && d.user_id ? d : null;
  } catch { return null; }
}

const maXacNhan = (userId, biMat) => crypto.createHmac('sha256', biMat).update(`xoa-du-lieu:${userId}`).digest('hex').slice(0, 20).toUpperCase();
const MA = /^[A-F0-9]{20}$/;

function trangTrangThai(ma) {
  const coMa = MA.test(ma || '');
  return `<!doctype html><html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Trạng thái yêu cầu xoá dữ liệu — QLCV2 / Data deletion status</title>
<style>body{margin:0;background:#f8fafc;color:#0f172a;font:15px/1.65 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}main{max-width:760px;margin:0 auto;padding:32px 16px 64px}
.the{background:#fff;border:1px solid #e2e8f0;border-radius:16px;padding:28px}h1{font-size:22px;margin:0 0 8px}h2{font-size:17px;margin:24px 0 6px}code{background:#f1f5f9;padding:2px 6px;border-radius:6px}a{color:#4f46e5}.phu{color:#475569;font-size:13px}</style></head>
<body><main><div class="the">${coMa ? `
<h1>Yêu cầu xoá dữ liệu: đã hoàn tất</h1>
<p>Mã xác nhận: <code>${ma}</code></p>
<p>QLCV2 không lưu ID tài khoản Facebook của bạn và không lưu mã truy cập (access token) của tài khoản cá nhân — mã này chỉ dùng một lần khi nối Trang rồi bỏ. Vì vậy không còn dữ liệu nào gắn với tài khoản Facebook của bạn trong QLCV2.</p>
<p>Mã truy cập của các Trang bạn đã cho phép bị Facebook vô hiệu khi bạn gỡ ứng dụng; QLCV2 ngừng dùng chúng và đánh dấu kết nối "cần kết nối lại".</p>
<p>Tin nhắn bạn đã gửi tới một Trang thuộc về hội thoại của Trang đó (do doanh nghiệp quản lý). Muốn xoá các tin đó, xem <a href="/data-deletion">hướng dẫn xoá dữ liệu</a>.</p>
<h2>Data deletion request: completed</h2>
<p>Confirmation code: <code>${ma}</code></p>
<p>QLCV2 does not store your Facebook account ID or your personal access token (it is used once to connect a Page and then discarded), so no data linked to your Facebook account remains in QLCV2. Page access tokens you granted are invalidated by Facebook when you remove the app; QLCV2 stops using them and marks the connection as needing reconnection. Messages you sent to a Page belong to that Page's conversation, managed by the business — to delete them, see the <a href="/data-deletion">data deletion instructions</a>.</p>`
    : `<h1>Không tìm thấy yêu cầu / Request not found</h1><p>Mã xác nhận không hợp lệ. / The confirmation code is not valid.</p><p><a href="/data-deletion">Hướng dẫn xoá dữ liệu / Data deletion instructions</a></p>`}
<p class="phu"><a href="/privacy">Chính sách bảo mật / Privacy Policy</a></p></div></main></body></html>`;
}

function taoRouter({ env = process.env, quanTri } = {}) {
  const router = express.Router();
  const web = () => (env.APP_URL || config.corsOrigins[0] || '').replace(/\/$/, '');
  const app = taoAppKenh({ env, ...(quanTri && { quanTri }) });
  router.post('/', express.urlencoded({ extended: false, limit: '20kb' }), async (req, res) => {
    // khoá chung trên máy chủ + khoá của từng HST (036): khoá nào ký đúng thì dùng khoá đó
    const khoa = [env.FB_APP_SECRET, ...(await app.ds()).map((a) => a.FB_APP_SECRET)].filter(Boolean);
    if (!khoa.length) return res.status(503).json({ error: 'not_configured' });
    let d = null; let biMat = null;
    for (const k of khoa) { d = docSignedRequest(req.body?.signed_request, k); if (d) { biMat = k; break; } }
    if (!d) return res.status(400).json({ error: 'invalid_signed_request' });
    const ma = maXacNhan(String(d.user_id), biMat);
    console.log(`[xoa-du-lieu] Meta yêu cầu xoá dữ liệu, mã ${ma}`);   // không ghi user_id
    res.json({ url: `${web()}/api/data-deletion/status?code=${ma}`, confirmation_code: ma });
  });
  router.get('/status', (req, res) => {
    const ma = String(req.query.code || '').toUpperCase();
    res.status(MA.test(ma) ? 200 : 404).type('html').send(trangTrangThai(ma));
  });
  return router;
}

module.exports = { taoRouter, docSignedRequest, maXacNhan };
