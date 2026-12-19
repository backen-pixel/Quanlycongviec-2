import test from 'node:test';
import assert from 'node:assert/strict';
import { boLanDau } from './boLanDau.js';

const dongHo = () => { let t = 1000; const gio = () => t; gio.them = (ms) => { t += ms; }; return gio; };

test('lần gọi đầu ngay sau khi mở màn bị bỏ, các lần sau gọi thật', () => {
  const gio = dongHo(); let n = 0;
  const tai = boLanDau(() => { n += 1; }, 10000, gio);
  gio.them(1300); tai();   // vừa vào kênh: trùng lần tải lúc mở màn
  assert.equal(n, 0);
  gio.them(500); tai();    // thẻ đổi ngay sau đó: phải tải
  tai();
  assert.equal(n, 2);
});

test('vào kênh chậm hơn ngưỡng (hoặc tải dự phòng sau 1 phút) thì không bỏ', () => {
  const gio = dongHo(); let n = 0;
  const tai = boLanDau(() => { n += 1; }, 10000, gio);
  gio.them(60000); tai();
  assert.equal(n, 1);
  tai();
  assert.equal(n, 2);
});

test('mỗi bộ bỏ (mỗi lần đổi công ty / module) bỏ lại một lần', () => {
  const gio = dongHo(); let n = 0;
  const a = boLanDau(() => { n += 1; }, 10000, gio); a(); a();
  const b = boLanDau(() => { n += 1; }, 10000, gio); b(); b();
  assert.equal(n, 2);
});
