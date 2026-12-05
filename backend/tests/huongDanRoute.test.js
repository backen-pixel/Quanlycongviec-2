// GET /api/huong-dan/trang: trả mô tả màn + việc của trang; thiếu / sai đường dẫn → 400. Không đọc CSDL.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const huongDan = require('../src/routes/huongDan');

test('hướng dẫn theo trang', async (t) => {
  const app = express();
  app.use('/h', huongDan);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/h/trang`;
  const r = await fetch(`${url}?duong_dan=${encodeURIComponent('/modules/crm/debts')}`);
  const d = await r.json();
  assert.strictEqual(r.status, 200);
  assert.strictEqual(d.man.ten, 'Công nợ');
  assert.ok(d.viec.some((v) => v.ma === 'cong_no_theo_deal' && v.buoc.length));
  assert.strictEqual((await fetch(url)).status, 400);
  assert.strictEqual((await fetch(`${url}?duong_dan=khong-gach`)).status, 400);
});
