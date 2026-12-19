// Chạy: node --test frontend/src/lib/taiDinhKy.test.js — nhịp tải lại của chuông: tab ẩn không hỏi, hiện lại hỏi bù, tin dồn dập gom một lần
import test from 'node:test';
import assert from 'node:assert/strict';
import { taoNhip } from './taiDinhKy.js';

function dung(t, tuyChon = {}) {
  t.mock.timers.enable({ apis: ['setInterval', 'setTimeout', 'Date'] });
  const doc = new EventTarget(); doc.visibilityState = 'visible';
  const win = new EventTarget();
  let so = 0;
  const don = taoNhip(() => { so += 1; }, { ms: 120000, suKien: 'tin', doc, win, ...tuyChon });
  const an = (x) => { doc.visibilityState = x ? 'hidden' : 'visible'; doc.dispatchEvent(new Event('visibilitychange')); };
  return { so: () => so, don, an, tin: () => win.dispatchEvent(new Event('tin')), qua: (ms) => t.mock.timers.tick(ms) };
}

test('tải ngay, rồi mỗi chu kỳ khi tab đang hiện', (t) => {
  const n = dung(t);
  assert.equal(n.so(), 1);
  n.qua(120000); n.qua(120000);
  assert.equal(n.so(), 3);
});

test('tab ẩn: không hỏi theo chu kỳ; hiện lại sau khi quá chu kỳ thì hỏi bù đúng một lần', (t) => {
  const n = dung(t);
  n.an(true);
  n.qua(120000 * 5);
  assert.equal(n.so(), 1, 'ẩn 10 phút không hỏi lần nào');
  n.an(false);
  assert.equal(n.so(), 2, 'hiện lại: hỏi ngay');
  n.an(true); n.qua(1000); n.an(false);
  assert.equal(n.so(), 2, 'ẩn rồi hiện trong 1 giây: chưa quá chu kỳ, không hỏi');
});

test('tin realtime dồn dập gom thành một lần tải', (t) => {
  const n = dung(t);
  n.tin(); n.qua(100); n.tin(); n.qua(100); n.tin();
  assert.equal(n.so(), 1, 'chưa hết thời gian gom');
  n.qua(400);
  assert.equal(n.so(), 2, 'ba tin liền nhau = một lần tải');
});

test('tin tới lúc tab ẩn: ghi nợ, hiện lại mới tải', (t) => {
  const n = dung(t);
  n.an(true); n.tin(); n.tin(); n.qua(5000);
  assert.equal(n.so(), 1);
  n.an(false);
  assert.equal(n.so(), 2);
  n.an(true); n.an(false);
  assert.equal(n.so(), 2, 'hết nợ thì không tải thêm');
});

test('dọn: hết nhịp, hết nghe', (t) => {
  const n = dung(t);
  n.tin(); n.don();
  n.qua(120000 * 3); n.tin(); n.qua(1000); n.an(true); n.an(false);
  assert.equal(n.so(), 1);
});
