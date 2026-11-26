// Bình luận thẻ (188, 225): route gọi đúng hàm SQL với đủ tham số, cách gửi cũ vẫn chạy, dữ liệu sai bị chặn ở cửa vào.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');

const ID = '10000000-0000-0000-0000-000000000001';
const BL = '20000000-0000-0000-0000-000000000002';

async function mo(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: 'moi' }; } }; next(); });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/b`;
  const gui = (duong, method, body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, gui };
}

test('Gửi bình luận: kiểu cũ nhận mặc định; hoạt động có loại, kết quả, tệp, @Tất cả; loại lạ / quá 10 tệp → 400', async (t) => {
  const { goi, gui } = await mo(t);
  assert.strictEqual((await gui(`/${ID}/binh-luan`, 'POST', { noi_dung: ' Chào ' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['binh_luan_ban_ghi', { p_id: ID, p_noi_dung: 'Chào', p_nhac: [], p_loai: 'ghi_chu', p_ket_qua: null, p_tep: [], p_tat_ca: false }]);
  assert.strictEqual((await gui(`/${ID}/binh-luan`, 'POST', { noi_dung: 'Gọi', nhac: [BL], loai: 'goi_dien', ket_qua: ' Hẹn ', tep: [BL], tat_ca: true })).status, 201);
  assert.deepStrictEqual(goi.at(-1)[1], { p_id: ID, p_noi_dung: 'Gọi', p_nhac: [BL], p_loai: 'goi_dien', p_ket_qua: 'Hẹn', p_tep: [BL], p_tat_ca: true });
  const truoc = goi.length;
  assert.strictEqual((await gui(`/${ID}/binh-luan`, 'POST', { noi_dung: 'x', loai: 'la' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/binh-luan`, 'POST', { noi_dung: 'x', tep: Array(11).fill(BL) })).status, 400);
  assert.strictEqual((await gui(`/${ID}/binh-luan`, 'POST', { noi_dung: '  ' })).status, 400);
  assert.strictEqual(goi.length, truoc, 'dữ liệu sai không tới hàm SQL');
});

test('Sửa / xoá bình luận: gọi hàm theo id bình luận; nội dung trống → 400; id sai → 404', async (t) => {
  const { goi, gui } = await mo(t);
  assert.strictEqual((await gui(`/${ID}/binh-luan/${BL}`, 'PATCH', { noi_dung: 'Sửa', ket_qua: '' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['sua_binh_luan_ban_ghi', { p_id: BL, p_noi_dung: 'Sửa', p_ket_qua: '' }]);
  assert.strictEqual((await gui(`/${ID}/binh-luan/${BL}`, 'PATCH', { noi_dung: '' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/binh-luan/${BL}`, 'PATCH', { noi_dung: 'x', loai: 'email' })).status, 400);
  assert.strictEqual((await gui(`/${ID}/binh-luan/khong`, 'PATCH', { noi_dung: 'x' })).status, 404);
  assert.strictEqual((await gui(`/${ID}/binh-luan/${BL}`, 'DELETE')).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_binh_luan_ban_ghi', { p_id: BL }]);
  assert.strictEqual((await gui(`/${ID}/binh-luan/khong`, 'DELETE')).status, 404);
});
