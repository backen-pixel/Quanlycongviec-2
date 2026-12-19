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

test('bài học video: danh sách đủ trường, mã không trùng, đường tệp trong kho hợp lệ (phụ đề là .vtt)', async (t) => {
  const { bai } = require('../src/ai/kien-thuc/bai-hoc.json');
  assert.strictEqual(new Set(bai.map((b) => b.ma)).size, bai.length, 'mã bài không trùng');
  const app = express();
  app.use('/h', huongDan);
  const may = app.listen(0);
  t.after(() => may.close());
  const ds = await (await fetch(`http://127.0.0.1:${may.address().port}/h/bai-hoc`)).json();
  assert.strictEqual(ds.length, bai.length);
  for (const b of ds) {
    assert.ok(b.ma && b.ten && b.phan && b.dai, `bài ${b.ma} thiếu trường`);
    assert.match(b.video, /^[a-z0-9-]+(\/[a-z0-9-]+)*\.mp4$/, `đường video của ${b.ma}`);
    if (b.phu_de) assert.match(b.phu_de, /^[a-z0-9-]+(\/[a-z0-9-]+)*\.vtt$/, `đường phụ đề của ${b.ma}`);
  }
  assert.ok(ds.some((b) => b.phu_de) && ds.some((b) => b.phu_de === null));
});
