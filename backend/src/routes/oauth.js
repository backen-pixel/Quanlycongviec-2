/**
 * Đồng ý / thu hồi quyền cho ứng dụng ngoài (Claude qua MCP) — Supabase Auth làm máy chủ OAuth 2.1.
 * Gọi REST của Supabase Auth bằng token phiên web của chính người dùng (giống supabase.auth.oauth.* nhưng không cần phiên trong client).
 */
const express = require('express');
const { z } = require('zod');
const config = require('../config');

const router = express.Router();
const Id = z.string().trim().min(1).max(200).regex(/^[A-Za-z0-9_-]+$/);

async function goiAuth(req, method, duongDan, body) {
  const token = req.headers.authorization.slice(7);
  const r = await fetch(`${config.supabaseUrl}/auth/v1${duongDan}`, {
    method,
    headers: { apikey: config.supabasePublishableKey, Authorization: `Bearer ${token}`, ...(body && { 'Content-Type': 'application/json' }) },
    body: body && JSON.stringify(body),
  });
  const chu = await r.text();
  let json = null;
  try { json = chu ? JSON.parse(chu) : null; } catch { /* trả rỗng */ }
  return { ok: r.ok, status: r.status, json };
}
const loiAuth = (res, r, cau404 = 'Yêu cầu kết nối không còn hiệu lực (quá hạn hoặc đã xử lý) — mở lại từ ứng dụng.') => res.status(r.status === 404 ? 404 : 400).json({
  loi: r.status === 404 ? cau404 : r.json?.msg || r.json?.error_description || r.json?.message || 'Máy chủ đăng nhập từ chối yêu cầu',
});
const CHUA_BAT = 'Supabase chưa bật OAuth Server (Authentication → OAuth Server) — quản trị cần bật trước khi kết nối Claude.';

// Chi tiết yêu cầu uỷ quyền: ứng dụng nào, xin quyền gì, chuyển về đâu (đã đồng ý trước đó → có redirect_url, chuyển luôn)
router.get('/uy-quyen/:id', async (req, res) => {
  const id = Id.safeParse(req.params.id);
  if (!id.success) return res.status(400).json({ loi: 'Mã yêu cầu không hợp lệ' });
  const r = await goiAuth(req, 'GET', `/oauth/authorizations/${id.data}`);
  if (!r.ok) return loiAuth(res, r);
  res.json(r.json);
});

router.post('/uy-quyen/:id', async (req, res) => {
  const id = Id.safeParse(req.params.id);
  const p = z.object({ dong_y: z.boolean() }).safeParse(req.body);
  if (!id.success || !p.success) return res.status(400).json({ loi: 'Yêu cầu không hợp lệ' });
  const r = await goiAuth(req, 'POST', `/oauth/authorizations/${id.data}/consent`, { action: p.data.dong_y ? 'approve' : 'deny' });
  if (!r.ok) return loiAuth(res, r);
  // chỉ trả URL chuyển hướng: web tự chuyển, mã uỷ quyền đi thẳng tới ứng dụng
  res.json({ redirect_url: r.json?.redirect_url || null });
});

// Ứng dụng đã được tôi cho phép (để xem / thu hồi)
router.get('/ket-noi', async (req, res) => {
  const r = await goiAuth(req, 'GET', '/user/oauth/grants');
  if (!r.ok) return loiAuth(res, r, CHUA_BAT);
  res.json(r.json || []);
});
router.delete('/ket-noi/:clientId', async (req, res) => {
  const id = z.string().uuid().safeParse(req.params.clientId);
  if (!id.success) return res.status(400).json({ loi: 'Ứng dụng không hợp lệ' });
  const r = await goiAuth(req, 'DELETE', `/user/oauth/grants?client_id=${id.data}`);
  if (!r.ok) return loiAuth(res, r, CHUA_BAT);
  res.json({ ok: true });
});

module.exports = router;
