// 251: mẫu in chứng từ theo công ty — PATCH /cong-ty/:id nhận mau_in đúng hình dạng (logo ảnh nhúng png/jpeg/webp), chặn svg / trường lạ / quá dài;
//   GET /cong-ty/:id/mau-in đọc riêng.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const toChuc = require('../src/routes/toChuc');

const CT = '10000000-0000-0000-0000-000000000001';

function chay(t) {
  const ghi = [];
  // DB giả: from('cong_ty').update(x).eq().select() → ghi x; from('cong_ty').select('mau_in').eq().maybeSingle() → mẫu
  const db = {
    from: () => ({
      update: (x) => ({ eq: () => ({ select: async () => { ghi.push(x); return { data: [{ id: CT }] }; } }) }),
      select: () => ({ eq: () => ({ maybeSingle: async () => ({ data: { mau_in: { hotline: '1900' } } }) }) }),
    }),
  };
  const app = express();
  app.use(express.json({ limit: '2mb' }));
  app.use((req, _r, next) => { req.db = db; next(); });
  app.use('/t', toChuc);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (cach, duong, than) => fetch(`http://127.0.0.1:${may.address().port}/t${duong}`,
    { method: cach, headers: { 'content-type': 'application/json' }, ...(than && { body: JSON.stringify(than) }) });
  return { ghi, gui };
}

test('mẫu in: lưu đúng hình dạng, chặn logo svg / trường lạ / quá dài; đọc riêng', async (t) => {
  const { ghi, gui } = chay(t);
  const mau = { logo: 'data:image/png;base64,iVBORw0KGgo=', hotline: ' 1900 1234 ', ngan_hang: 'STK 123 — VCB', ky_trai: 'Đại diện khách hàng', website: '' };
  assert.strictEqual((await gui('PATCH', `/cong-ty/${CT}`, { mau_in: mau })).status, 200);
  assert.deepStrictEqual(ghi.at(-1).mau_in, { ...mau, hotline: '1900 1234', website: null });
  for (const sai of [{ logo: 'data:image/svg+xml;base64,PHN2Zz4=' }, { logo: 'https://x/y.png' }, { la: 1 }, { loi_chao: 'a'.repeat(1001) }]) {
    assert.strictEqual((await gui('PATCH', `/cong-ty/${CT}`, { mau_in: sai })).status, 400, JSON.stringify(sai));
  }
  const r = await gui('GET', `/cong-ty/${CT}/mau-in`);
  assert.deepStrictEqual(await r.json(), { hotline: '1900' });
  assert.strictEqual((await gui('GET', '/cong-ty/khong-phai/mau-in')).status, 400);
});
