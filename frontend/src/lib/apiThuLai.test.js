// Chạy: node --test frontend/src/lib/apiThuLai.test.js
// Máy chủ khởi động lại (dev: node --watch; production: deploy) → lệnh ĐỌC tự thử lại tối đa 2 lần; lệnh ghi, lỗi có câu của máy chủ,
// lệnh đã huỷ thì không. Chạy interceptor THẬT của api.js với adapter giả (không mạng, không máy chủ).
import test from 'node:test';
import assert from 'node:assert/strict';
import axios, { AxiosError } from 'axios';

const kho = () => { const m = new Map(); return { getItem: (k) => (m.has(k) ? m.get(k) : null), setItem: (k, v) => m.set(k, String(v)), removeItem: (k) => m.delete(k) }; };
Object.defineProperty(globalThis, 'localStorage', { value: kho(), configurable: true });
Object.defineProperty(globalThis, 'sessionStorage', { value: kho(), configurable: true });
Object.defineProperty(globalThis, 'window', { value: { location: { assign: () => {} }, dispatchEvent: () => true }, configurable: true });
const { default: api } = await import('./api.js');

const ok = (config) => ({ data: { ok: true }, status: 200, statusText: 'OK', headers: {}, config });
const mat = (config) => { throw new AxiosError('mất mạng', 'ERR_NETWORK', config, {}); };
const loi = (status, data) => (config) => { throw new AxiosError('x', 'ERR_BAD_RESPONSE', config, {}, { status, data, headers: {}, config }); };
/** Adapter trả lần lượt theo danh sách; trả số lần đã gọi. */
function dung(ds) { const goi = { n: 0 }; api.defaults.adapter = async (config) => ds[Math.min(goi.n++, ds.length - 1)](config); return goi; }

test('GET gặp mất mạng rồi 500 rỗng (proxy Vite khi API đang khởi động lại): thử lại, lần thứ ba thành công', async () => {
  const goi = dung([mat, loi(500, ''), ok]);
  const r = await api.get('/ban-ghi');
  assert.equal(r.data.ok, true); assert.equal(goi.n, 3);
});

test('GET hỏng mãi: thử lại đúng 2 lần rồi báo lỗi', async () => {
  const goi = dung([loi(502, '')]);
  await assert.rejects(api.get('/ban-ghi')); assert.equal(goi.n, 3);
});

test('lỗi có câu của máy chủ (500 thật, 503 đọc quyền K3) thì KHÔNG thử lại', async () => {
  for (const st of [500, 503]) {
    const goi = dung([loi(st, { loi: 'Lỗi thật' }), ok]);
    const e = await api.get('/ban-ghi').then(() => null, (x) => x);
    assert.equal(e.response.status, st); assert.equal(goi.n, 1);
  }
});

test('lệnh ghi (POST, PATCH) KHÔNG thử lại — có thể đã ghi rồi', async () => {
  for (const goiLenh of [() => api.post('/ban-ghi', {}), () => api.patch('/ban-ghi/1', {})]) {
    const goi = dung([mat, ok]);
    await assert.rejects(goiLenh()); assert.equal(goi.n, 1);
  }
});

test('lệnh đã huỷ (rời màn) KHÔNG thử lại', async () => {
  const goi = dung([(config) => { throw new axios.CanceledError('huỷ', 'ERR_CANCELED', config); }, ok]);
  await assert.rejects(api.get('/ban-ghi')); assert.equal(goi.n, 1);
});
