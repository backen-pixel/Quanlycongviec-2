// 584: POST /hop-thu/khach/:id/an-danh (PII-5) — phải gõ đúng tên khách, lý do bắt buộc, gọi đúng hàm SQL; GET /ban-ghi/:id/lich-su (PII-3).
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const hopThu = require('../src/routes/hopThu');
const banGhi = require('../src/routes/banGhi');

const ID = '50000000-0000-0000-0000-0000000056a1';
const BG = '90000000-0000-0000-0000-0000000056a1';

async function moMay(t, { khach = { ten: 'Trần Lê Khách' }, rpc = async () => ({ data: null, error: null }) } = {}) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    req.db = {
      from: (bang) => ({ select: () => ({ eq: () => ({ maybeSingle: async () => { goi.push(['from', bang]); return { data: khach, error: null }; } }) }) }),
      rpc: async (ten, p) => { goi.push([ten, p]); return rpc(ten, p); },
    };
    next();
  });
  app.use('/h', hopThu);
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const post = (u, body) => fetch(url + u, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  return { url, goi, post };
}

test('an-danh: gõ đúng tên + lý do → gọi an_danh_khach đúng tham số', async (t) => {
  const { goi, post } = await moMay(t);
  const r = await post(`/h/khach/${ID}/an-danh`, { ly_do: 'Đơn yêu cầu xoá dữ liệu ngày 01/12', xac_nhan: 'Trần Lê Khách' });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { ok: true });
  assert.deepStrictEqual(goi.at(-1), ['an_danh_khach', { p_doi_tac: ID, p_ly_do: 'Đơn yêu cầu xoá dữ liệu ngày 01/12' }]);
});

test('an-danh: sai tên xác nhận / thiếu lý do / lý do ngắn / khoá lạ → 400 và KHÔNG gọi hàm SQL', async (t) => {
  const { goi, post } = await moMay(t);
  for (const body of [
    { ly_do: 'Đơn yêu cầu xoá dữ liệu', xac_nhan: 'trần lê khách' },
    { ly_do: 'Đơn yêu cầu xoá dữ liệu', xac_nhan: '' },
    { xac_nhan: 'Trần Lê Khách' },
    { ly_do: 'ok', xac_nhan: 'Trần Lê Khách' },
    { ly_do: 'Đơn yêu cầu xoá dữ liệu', xac_nhan: 'Trần Lê Khách', them: 1 },
  ]) {
    const r = await post(`/h/khach/${ID}/an-danh`, body);
    assert.strictEqual(r.status, 400, JSON.stringify(body));
  }
  assert.ok(!goi.some(([ten]) => ten === 'an_danh_khach'), 'không được gọi an_danh_khach');
  assert.strictEqual((await post('/h/khach/khong-phai-uuid/an-danh', { ly_do: 'Đơn yêu cầu xoá', xac_nhan: 'x' })).status, 404);
});

test('an-danh: không thấy khách → 404; DB từ chối 42501 → 403', async (t) => {
  const a = await moMay(t, { khach: null });
  assert.strictEqual((await a.post(`/h/khach/${ID}/an-danh`, { ly_do: 'Đơn yêu cầu xoá dữ liệu', xac_nhan: 'x' })).status, 404);
  const b = await moMay(t, { rpc: async () => ({ data: null, error: { code: '42501', message: 'Chỉ quản trị hệ sinh thái mới ẩn danh được khách' } }) });
  const r = await b.post(`/h/khach/${ID}/an-danh`, { ly_do: 'Đơn yêu cầu xoá dữ liệu', xac_nhan: 'Trần Lê Khách' });
  assert.strictEqual(r.status, 403);
});

test('lich-su thẻ: gọi lich_su_ban_ghi, trả { du_lieu }; id lạ → 404; 42501 → 403', async (t) => {
  const ds = [{ id: 1, hanh_dong: 'UPDATE', noi_dung_truoc: { tieu_de: 'a' }, noi_dung_sau: { tieu_de: 'b' } }];
  const { url, goi } = await moMay(t, { rpc: async () => ({ data: ds, error: null }) });
  const r = await fetch(`${url}/b/${BG}/lich-su`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { du_lieu: ds });
  assert.deepStrictEqual(goi.at(-1), ['lich_su_ban_ghi', { p_ban_ghi: BG }]);
  assert.strictEqual((await fetch(`${url}/b/rac/lich-su`)).status, 404);
  const x = await moMay(t, { rpc: async () => ({ data: null, error: { code: '42501', message: 'Không có quyền xem bản ghi này' } }) });
  assert.strictEqual((await fetch(`${x.url}/b/${BG}/lich-su`)).status, 403);
});
