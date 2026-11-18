// Data Deletion Callback (Meta): kiểm chữ ký signed_request, trả { url, confirmation_code }, trang trạng thái đọc được, không phản chiếu đầu vào.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const express = require('express');
const { taoRouter, docSignedRequest } = require('../src/routes/xoaDuLieu');

const BI_MAT = 'app-secret-thu';
// đúng cách Meta ký: base64url(HMAC-SHA256(payload_đã_mã_hoá, App Secret)) + '.' + base64url(JSON)
const ky = (d, biMat = BI_MAT) => {
  const p = Buffer.from(JSON.stringify(d)).toString('base64url');
  return `${crypto.createHmac('sha256', biMat).update(p).digest('base64url')}.${p}`;
};
const PAYLOAD = { algorithm: 'HMAC-SHA256', expires: 1291840400, issued_at: 1291836800, user_id: '218471' };

async function moMay(t, env) {
  const app = express();
  app.use(express.json());   // như server.js: json toàn cục không được nuốt form của Meta
  // DB giả: không gọi Supabase thật để đọc khoá HST
  app.use('/api/data-deletion', taoRouter({ env, quanTri: () => ({ rpc: async () => ({ data: [] }) }) }));
  const may = app.listen(0);
  t.after(() => may.close());
  return `http://127.0.0.1:${may.address().port}/api/data-deletion`;
}
const gui = (url, sr) => fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ signed_request: sr }) });

test('docSignedRequest: đúng chữ ký → payload; sai khoá / sửa payload / thiếu dấu chấm / sai thuật toán → null', () => {
  assert.strictEqual(docSignedRequest(ky(PAYLOAD), BI_MAT).user_id, '218471');
  assert.strictEqual(docSignedRequest(ky(PAYLOAD, 'khoa-khac'), BI_MAT), null);
  const [s] = ky(PAYLOAD).split('.');
  assert.strictEqual(docSignedRequest(`${s}.${Buffer.from(JSON.stringify({ ...PAYLOAD, user_id: '999' })).toString('base64url')}`, BI_MAT), null);
  assert.strictEqual(docSignedRequest('khongcocham', BI_MAT), null);
  assert.strictEqual(docSignedRequest(ky({ ...PAYLOAD, algorithm: 'NONE' }), BI_MAT), null);
  assert.strictEqual(docSignedRequest(ky(PAYLOAD), ''), null);
});

test('POST: chữ ký đúng → 200 JSON { url, confirmation_code } chữ-số, cùng người thì cùng mã; sai → 400; chưa cấu hình → 503', async (t) => {
  const url = await moMay(t, { FB_APP_SECRET: BI_MAT, APP_URL: 'https://qlcv.test' });
  const r = await gui(url, ky(PAYLOAD));
  assert.strictEqual(r.status, 200);
  assert.match(r.headers.get('content-type'), /application\/json/);
  const d = await r.json();
  assert.deepStrictEqual(Object.keys(d).sort(), ['confirmation_code', 'url']);
  assert.match(d.confirmation_code, /^[A-Z0-9]{20}$/);
  assert.strictEqual(d.url, `https://qlcv.test/api/data-deletion/status?code=${d.confirmation_code}`);
  assert.ok(!JSON.stringify(d).includes('218471'), 'không lộ user_id');
  assert.strictEqual((await (await gui(url, ky(PAYLOAD))).json()).confirmation_code, d.confirmation_code);
  assert.strictEqual((await gui(url, ky(PAYLOAD, 'gia-mao'))).status, 400);
  assert.strictEqual((await gui(await moMay(t, {}), ky(PAYLOAD))).status, 503);
});

test('trang trạng thái: mã đúng dạng → 200 HTML có mã và giải thích; mã lạ → 404, không chèn lại chuỗi người gửi', async (t) => {
  const url = await moMay(t, { FB_APP_SECRET: BI_MAT });
  const { confirmation_code: ma } = await (await gui(url, ky(PAYLOAD))).json();
  const ok = await fetch(`${url}/status?code=${ma}`);
  assert.strictEqual(ok.status, 200);
  const html = await ok.text();
  assert.ok(html.includes(ma) && html.includes('đã hoàn tất') && html.includes('completed'));
  const xau = await fetch(`${url}/status?code=${encodeURIComponent('<script>alert(1)</script>')}`);
  assert.strictEqual(xau.status, 404);
  assert.ok(!(await xau.text()).includes('<script>'));
});
