// Xác thực khi Supabase Auth lỗi tạm (mạng / 5xx): trả 503, không trả 401 — 401 làm web đăng xuất người dùng (vòng 7 thử vai, 07/12).
const test = require('node:test');
const assert = require('node:assert');
const cauHinh = require('../src/config/supabase');

// thay getUser của client ẩn danh trước khi nạp middleware (middleware giữ tham chiếu tới client, gọi getUser lúc chạy)
let traVe = null;
cauHinh.supabaseAnDanh.auth.getUser = async () => traVe;
const { canDangNhap, loiTam } = require('../src/middleware/auth');

const goi = async (token) => {
  let ma = 200; let than = null; let qua = false;
  const res = { status(m) { ma = m; return this; }, json(b) { than = b; return this; } };
  await canDangNhap({ headers: { authorization: `Bearer ${token}` } }, res, () => { qua = true; });
  return { ma, than, qua };
};

test('lỗi tạm của Supabase Auth → 503, không đăng xuất', async () => {
  traVe = { data: { user: null }, error: Object.assign(new Error('fetch failed'), { name: 'AuthRetryableFetchError', status: 0 }) };
  const r = await goi('tam.1.x');
  assert.strictEqual(r.ma, 503);
  assert.match(r.than.loi, /thử lại/);
  traVe = { data: { user: null }, error: Object.assign(new Error('upstream'), { status: 502 }) };
  assert.strictEqual((await goi('tam.2.x')).ma, 503);
});

test('token hỏng / hết hạn → 401 như cũ; token đúng → qua', async () => {
  traVe = { data: { user: null }, error: Object.assign(new Error('invalid JWT'), { status: 401 }) };
  assert.strictEqual((await goi('hong.1.x')).ma, 401);
  traVe = { data: { user: { id: 'u1' } }, error: null };
  assert.strictEqual((await goi('dung.1.x')).qua, true);
});

test('loiTam chỉ nhận lỗi mạng / 5xx', () => {
  assert.strictEqual(loiTam({ status: 0 }), true);
  assert.strictEqual(loiTam({ status: 503 }), true);
  assert.strictEqual(loiTam({ status: 400 }), false);
  assert.strictEqual(loiTam({ status: 401 }), false);
});
