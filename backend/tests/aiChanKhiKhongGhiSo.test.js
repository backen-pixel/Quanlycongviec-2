// T-447 355-1: route AI không gọi mô hình khi không ghi sổ được (thiếu khoá service / lượt trước ghi sổ lỗi).
const http = require('node:http');
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const ghiSo = require('../src/ai/ghiSo');

process.env.ANTHROPIC_API_KEY = 'khoa-gia';
let mohinhBiGoi = 0;
const mayMoHinh = http.createServer((req, res) => { mohinhBiGoi += 1; res.statusCode = 500; res.end('{}'); });
const CT = '00000000-0000-4000-8000-000000000001';
const BG = '00000000-0000-4000-8000-000000000002';

async function dung(t, rpc) {
  await new Promise((xong) => mayMoHinh.listen(0, '127.0.0.1', xong));
  process.env.ANTHROPIC_BASE_URL = `http://127.0.0.1:${mayMoHinh.address().port}`;
  t.after(() => mayMoHinh.close());
  const app = express(); app.use(express.json());
  app.use((req, res, next) => { req.db = { rpc, from: () => { throw new Error('không được đọc việc'); } }; next(); });
  app.use('/ai', require('../src/routes/ai'));
  const may = app.listen(0); t.after(() => may.close());
  const post = (duong, body) => fetch(`http://127.0.0.1:${may.address().port}/ai${duong}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  return post;
}
const bd = { data: { nhan_vien_id: 'nvA', ho_ten: 'A', cong_ty: 'C', vai_tro: 'nhan_vien', con_lai: 1000 }, error: null };

test('thiếu khoá service: /tro-chuyen và /viet trả 503 trước khi gọi mô hình hay ai_bat_dau', async (t) => {
  ghiSo.nho.quanTri = () => { throw new Error('Thiếu SUPABASE_SECRET_KEY'); };
  let rpcGoi = 0;
  const post = await dung(t, async () => { rpcGoi += 1; return bd; });
  const log = console.warn; console.warn = () => {};
  try {
    const a = await post('/tro-chuyen', { cong_ty_id: CT, tin_nhan: [{ vai: 'nguoi', noi_dung: 'xin chào' }] });
    assert.strictEqual(a.status, 503);
    assert.match((await a.json()).loi, /Trợ lý AI tạm dừng: máy chủ chưa cấu hình ghi sổ/);
    const b = await post('/viet', { ban_ghi_id: BG, kieu: 'tom_tat' });
    assert.strictEqual(b.status, 503);
  } finally { console.warn = log; }
  assert.strictEqual(mohinhBiGoi, 0, 'không được gọi mô hình');
  assert.strictEqual(rpcGoi, 0);
});

test('lượt trước ghi sổ lỗi: lượt kế tiếp của người đó bị 503 trước khi gọi mô hình', async (t) => {
  ghiSo.choGhi.clear();
  ghiSo.nho.quanTri = () => ({ rpc: async () => ({ error: { message: 'mất kết nối' } }) });
  const log = console.error; console.error = () => {};
  try {
    await ghiSo.ghi({ congTyId: CT, nhanVienId: 'nvA', moHinh: 'm', vao: 1, ra: 1, congCu: [], cauHoi: 'q' });
    const post = await dung(t, async () => bd);
    const r = await post('/tro-chuyen', { cong_ty_id: CT, tin_nhan: [{ vai: 'nguoi', noi_dung: 'xin chào' }] });
    assert.strictEqual(r.status, 503);
    assert.match((await r.json()).loi, /chưa ghi được sổ sử dụng/);
  } finally { console.error = log; ghiSo.choGhi.clear(); }
  assert.strictEqual(mohinhBiGoi, 0);
});
