// Lắp đặt (470, 471): lịch lấy hàng một lần lưu kèm lý do; sự cố công trình báo theo mức, đóng kèm cách xử lý — tham số gửi xuống SQL, dữ liệu rác → 400.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');
const hanhTrinh = require('../src/routes/hanhTrinh');

const ID = '50000000-0000-0000-0000-000000000470';
const LOAI = '50000000-0000-0000-0000-000000000471';

function chay(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: null }; } }; next(); });
  app.use('/b', banGhi);
  app.use('/h', hanhTrinh);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (cach, duong, than) => fetch(`http://127.0.0.1:${may.address().port}${duong}`,
    { method: cach, headers: { 'content-type': 'application/json' }, ...(than && { body: JSON.stringify(than) }) });
  return { goi, gui };
}

test('lịch lấy hàng: ngày + giờ + lý do một lần; rác → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('PUT', `/b/${ID}/lich-giao`, { ngay_giao: '2027-01-09', gio_giao: '08:30', ly_do: ' Xe hỏng ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_lich_giao', { p_id: ID, p_ngay: '2027-01-09', p_gio: '08:30', p_ly_do: 'Xe hỏng' }]);
  assert.strictEqual((await gui('PUT', `/b/${ID}/lich-giao`, { ngay_giao: '2027-01-09', gio_giao: null })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1], { p_id: ID, p_ngay: '2027-01-09', p_gio: null, p_ly_do: null });
  for (const sai of [{ ngay_giao: '9/1/2027', gio_giao: null }, { ngay_giao: '2027-01-09', gio_giao: '25:00' }, { ngay_giao: '2027-01-09' },
    { ngay_giao: '2027-01-09', gio_giao: null, la: 1 }, { ngay_giao: '2027-01-09', gio_giao: null, ly_do: 'x'.repeat(501) }]) {
    assert.strictEqual((await gui('PUT', `/b/${ID}/lich-giao`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('PUT', '/b/abc/lich-giao', { ngay_giao: '2027-01-09', gio_giao: null })).status, 404);
});

test('sự cố: báo theo mức, xem trạng thái, đóng kèm cách xử lý; thiếu mức / cách xử lý → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', `/h/${ID}/su-co`, { loai_id: LOAI, co_phi: false, ghi_chu: ' Thiếu cánh ', muc: 'thieu_hang' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['bao_su_co', { p_ban_ghi: ID, p_du_lieu: { loai_id: LOAI, co_phi: false, ghi_chu: 'Thiếu cánh', muc: 'thieu_hang' } }]);
  for (const sai of [{ loai_id: LOAI, co_phi: false, ghi_chu: 'Vỡ' }, { loai_id: LOAI, co_phi: false, muc: 'nang' }, { co_phi: false, muc: 'tai_cho' },
    { loai_id: LOAI, co_phi: false, muc: 'tai_cho', la: 1 }]) {
    assert.strictEqual((await gui('POST', `/h/${ID}/su-co`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('GET', `/h/${ID}/su-co`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['trang_thai_su_co', { p_ban_ghi: ID }]);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/dong`, { cach_xu_ly: ' Xưởng giao bù ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dong_su_co', { p_id: ID, p_cach: 'Xưởng giao bù' }]);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/dong`, { cach_xu_ly: 'ok' })).status, 400);
  assert.strictEqual((await gui('POST', '/h/phat-sinh/abc/dong', { cach_xu_ly: 'Đủ dài' })).status, 404);
});
