// T-447 582-2: limiter IP-only của /dang-nhap chỉ đếm lần THẤT BẠI — đăng nhập thành công không tiêu hạn mức chung của IP.
process.env.SUPABASE_SECRET_KEY = 'khoa-gia-quan-tri';
process.env.GIOI_HAN_DANG_NHAP_IP = '3';
const test = require('node:test');
const assert = require('node:assert');
const app = require('../src/server');

const goc = global.fetch;
// Giả Supabase Auth: mật khẩu "dung" → phiên hợp lệ; còn lại → 400 invalid_credentials. Mọi cuộc gọi khác (ghi nhật ký) → 200 rỗng.
global.fetch = async (url, opts) => {
  const u = String(url);
  if (u.includes('/api/auth/')) return goc(url, opts);
  if (u.includes('/auth/v1/token')) {
    const body = JSON.parse(opts?.body || '{}');
    if (body.password === 'dung') {
      return new Response(JSON.stringify({ access_token: 'a', refresh_token: 'r', token_type: 'bearer', expires_in: 3600, expires_at: 9999999999,
        user: { id: '00000000-0000-0000-0000-000000000001', aud: 'authenticated', email: 'a@x.vn', app_metadata: {}, user_metadata: {}, created_at: '2020-01-01T00:00:00Z' } }),
      { status: 200, headers: { 'Content-Type': 'application/json' } });
    }
    return new Response(JSON.stringify({ code: 400, error_code: 'invalid_credentials', msg: 'Invalid login credentials' }), { status: 400, headers: { 'Content-Type': 'application/json' } });
  }
  return new Response('{}', { status: 200, headers: { 'Content-Type': 'application/json' } });
};
test.after(() => { global.fetch = goc; });

test('đăng nhập thành công không tiêu hạn mức IP; chỉ lần thất bại mới đếm', async (t) => {
  const may = app.listen(0); t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/api/auth/dang-nhap`;
  const post = async (password, i) => (await goc(url, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: `u${i}@x.vn`, password }) })).status;
  for (let i = 0; i < 6; i++) assert.strictEqual(await post('dung', i), 200, `lần thành công thứ ${i + 1} không được bị chặn (ngưỡng IP = 3)`);
  for (let i = 0; i < 3; i++) assert.strictEqual(await post('sai', 10 + i), 401);
  assert.strictEqual(await post('sai', 20), 429, 'thất bại vượt ngưỡng vẫn bị chặn');
});
