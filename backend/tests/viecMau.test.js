// Mẫu việc theo giai đoạn (140): route gửi đúng RPC, dữ liệu sai hình dạng → 400 trước khi tới DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhiKhoi = require('../src/routes/banGhiKhoi');
const caiDat = require('../src/routes/caiDatModule');

const MD = '30000000-0000-0000-0000-000000000003';
const ID = '40000000-0000-0000-0000-000000000004';
const NV = '50000000-0000-0000-0000-000000000005';

function mo(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: 2 }; } }; next(); });
  app.use('/b', banGhiKhoi);
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const goc = `http://127.0.0.1:${may.address().port}`;
  const gui = (pt, duong, body) => fetch(goc + duong, { method: pt, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, gui };
}

test('POST/PUT /viec-mau gọi luu_viec_mau; DELETE gọi xoa_viec_mau', async (t) => {
  const { goi, gui } = mo(t);
  const mau = { ma_chuan: 'b2', tieu_de: ' Gọi khách ', han_ngay: 2, nguoi_lam_id: null, checklist: ['Gọi lần 1'] };
  let r = await gui('POST', '/c/viec-mau', { module_id: MD, ...mau });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['luu_viec_mau', { p_module: MD, p_id: null, p_du_lieu: { ...mau, tieu_de: 'Gọi khách' } }]);
  r = await gui('PUT', `/c/viec-mau/${ID}`, { module_id: MD, ...mau, nguoi_lam_id: NV });
  assert.strictEqual(r.status, 200);
  assert.strictEqual(goi.at(-1)[1].p_id, ID);
  // 242: form điền khi làm việc — gửi nguyên cho SQL kiểm; null = bỏ form
  const form = { tieu_de: 'Phiếu khảo sát', truong: [{ id: 'dia_chi', kieu: 'chu', nhan: 'Địa chỉ', bat_buoc: true }] };
  assert.strictEqual((await gui('PUT', `/c/viec-mau/${ID}`, { module_id: MD, ...mau, form })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu.form, form);
  assert.strictEqual((await gui('PUT', `/c/viec-mau/${ID}`, { module_id: MD, ...mau, form: null })).status, 200);
  assert.strictEqual(goi.at(-1)[1].p_du_lieu.form, null);
  assert.strictEqual((await gui('PUT', `/c/viec-mau/${ID}`, { module_id: MD, ...mau, form: [] })).status, 400);
  assert.strictEqual((await gui('DELETE', `/c/viec-mau/${ID}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_viec_mau', { p_id: ID }]);
});

test('/viec-mau: thiếu tên, hạn âm, checklist rỗng, khoá lạ, id sai → 400/404', async (t) => {
  const { goi, gui } = mo(t);
  const sai = [
    { module_id: MD, ma_chuan: 'b2', tieu_de: '  ' },
    { module_id: MD, ma_chuan: 'b2', tieu_de: 'x', han_ngay: -1 },
    { module_id: MD, ma_chuan: 'b2', tieu_de: 'x', checklist: [''] },
    { module_id: MD, ma_chuan: 'b2', tieu_de: 'x', la: 1 },
    { ma_chuan: 'b2', tieu_de: 'x' },
  ];
  for (const b of sai) assert.strictEqual((await gui('POST', '/c/viec-mau', b)).status, 400, JSON.stringify(b));
  assert.strictEqual((await gui('PUT', '/c/viec-mau/abc', { module_id: MD, ma_chuan: 'b2', tieu_de: 'x' })).status, 404);
  assert.strictEqual(goi.length, 0);
});

test('/ban-ghi/:id/viec-mau-thieu: GET đếm, POST bù', async (t) => {
  const { goi, gui } = mo(t);
  let r = await gui('GET', `/b/${ID}/viec-mau-thieu`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { thieu: 2 }]);
  assert.deepStrictEqual(goi.at(-1), ['dem_viec_mau_thieu', { p_ban_ghi: ID }]);
  r = await gui('POST', `/b/${ID}/viec-mau-thieu`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { them: 2 }]);
  assert.deepStrictEqual(goi.at(-1), ['bu_viec_mau', { p_ban_ghi: ID }]);
  assert.strictEqual((await gui('GET', '/b/abc/viec-mau-thieu')).status, 404);
});

// 180: cờ chặn chuyển trên mẫu và trên việc; ghi chú việc
test('chan_chuyen trên mẫu, mo_ta + chan_chuyen trên việc đi thẳng tới RPC', async (t) => {
  const { goi, gui } = mo(t);
  let r = await gui('POST', '/c/viec-mau', { module_id: MD, ma_chuan: 'b2', tieu_de: 'Gọi khách', chan_chuyen: true });
  assert.strictEqual(r.status, 201);
  assert.strictEqual(goi.at(-1)[1].p_du_lieu.chan_chuyen, true);
  r = await gui('PATCH', `/b/${ID}/viec/${NV}`, { mo_ta: '  Gửi khách ký ', chan_chuyen: false });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_viec_ban_ghi', { p_ban_ghi: ID, p_id: NV, p_du_lieu: { mo_ta: 'Gửi khách ký', chan_chuyen: false } }]);
  assert.strictEqual((await gui('PATCH', `/b/${ID}/viec/${NV}`, { mo_ta: 'x'.repeat(2001) })).status, 400);
  assert.strictEqual((await gui('PATCH', `/b/${ID}/viec/${NV}`, { chan_chuyen: 'co' })).status, 400);
});

// 181: danh mục lý do thua
test('PUT /ly-do gọi luu_module_ly_do; tên trống, khoá lạ → 400', async (t) => {
  const { goi, gui } = mo(t);
  const r = await gui('PUT', '/c/ly-do', { module_id: MD, ds: [{ id: ID, ten: ' Giá cao ', dang_dung: false }, { ten: 'Khác' }] });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_module_ly_do', { p_module: MD, p_ds: [{ id: ID, ten: 'Giá cao', dang_dung: false }, { ten: 'Khác' }] }]);
  assert.strictEqual((await gui('PUT', '/c/ly-do', { module_id: MD, ds: [{ ten: ' ' }] })).status, 400);
  assert.strictEqual((await gui('PUT', '/c/ly-do', { module_id: MD, ds: [{ ten: 'x', la: 1 }] })).status, 400);
  assert.strictEqual(goi.length, 1);
});

// 240: trường mới của mẫu và cờ tuần tự của bộ
test('mẫu: giờ hạn, người cùng làm, minh chứng, ưu tiên; bộ: tuần tự', async (t) => {
  const { goi, gui } = mo(t);
  const mau = { module_id: MD, ma_chuan: 'b2', tieu_de: 'Gọi', han_gio: '08:30', nguoi_cung_lam: [NV], can_minh_chung: true, uu_tien: 'cao' };
  assert.strictEqual((await gui('POST', '/c/viec-mau', mau)).status, 201);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { ma_chuan: 'b2', tieu_de: 'Gọi', han_gio: '08:30', nguoi_cung_lam: [NV], can_minh_chung: true, uu_tien: 'cao' });
  for (const sai of [{ han_gio: '8h' }, { nguoi_cung_lam: ['x'] }, { uu_tien: 'gap' }]) {
    assert.strictEqual((await gui('POST', '/c/viec-mau', { ...mau, ...sai })).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('PUT', `/c/viec-bo/${ID}`, { module_id: MD, ten: 'Bộ', tuan_tu: true })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_viec_bo', { p_module: MD, p_id: ID, p_du_lieu: { ten: 'Bộ', tuan_tu: true } }]);
  assert.strictEqual((await gui('PUT', `/c/viec-bo/${ID}`, { module_id: MD, ten: 'Bộ', tuan_tu: 'co' })).status, 400);
});

// 291: bộ theo phân loại — chuyển nguyên giá trị đã cắt khoảng trắng; rỗng / quá dài bị chặn
test('bộ: phân loại', async (t) => {
  const { goi, gui } = mo(t);
  assert.strictEqual((await gui('POST', '/c/viec-bo', { module_id: MD, ten: 'Bộ tủ bếp', loai: 'chung', phan_loai: ' Tủ bếp ' })).status, 201);
  assert.deepStrictEqual(goi.at(-1)[1].p_du_lieu, { ten: 'Bộ tủ bếp', loai: 'chung', phan_loai: 'Tủ bếp' });
  for (const phan_loai of ['', 'x'.repeat(101), 3]) {
    assert.strictEqual((await gui('POST', '/c/viec-bo', { module_id: MD, ten: 'B', loai: 'chung', phan_loai })).status, 400, JSON.stringify(phan_loai));
  }
});

test('649: POST/PUT /du-an-viec-mau gọi luu_du_an_viec_mau; DELETE gọi xoa_du_an_viec_mau; luồng / chặng sai → 400', async (t) => {
  const { goi, gui } = mo(t);
  const mau = { cong_ty_id: MD, luong: 'tien', chang: 'cho_thu_tien', tieu_de: ' Thu đợt cuối ', han_ngay: 3, vai: 'ke_toan' };
  let r = await gui('POST', '/c/du-an-viec-mau', mau);
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['luu_du_an_viec_mau', { p_id: null, p_du_lieu: { ...mau, tieu_de: 'Thu đợt cuối' } }]);
  r = await gui('PUT', `/c/du-an-viec-mau/${ID}`, { ...mau, cong_ty_id: undefined });
  assert.strictEqual(r.status, 200);
  assert.strictEqual(goi.at(-1)[1].p_id, ID);
  const n = goi.length;
  for (const sai of [{ ...mau, luong: 'lam' }, { ...mau, chang: 'abc' }, { ...mau, vai: 'nguoi' }, { ...mau, la: 1 }]) {
    assert.strictEqual((await gui('POST', '/c/du-an-viec-mau', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB');
  assert.strictEqual((await gui('DELETE', `/c/du-an-viec-mau/${ID}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_du_an_viec_mau', { p_id: ID }]);
  assert.strictEqual((await gui('DELETE', '/c/du-an-viec-mau/abc')).status, 404);
});

test('650: POST /b/:id/viec-o gọi them_viec_o với chặng, luồng tách khỏi dữ liệu việc; sai dạng → 400', async (t) => {
  const { goi, gui } = mo(t);
  const r = await gui('POST', `/b/${ID}/viec-o`, { chang_truc: 'hop_dong', luong: 'hua', tieu_de: ' Hẹn ký hợp đồng ', han: '2026-12-30' });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['them_viec_o', { p_the: ID, p_chang: 'hop_dong', p_luong: 'hua', p_du_lieu: { tieu_de: 'Hẹn ký hợp đồng', han: '2026-12-30' } }]);
  const n = goi.length;
  for (const sai of [{ chang_truc: 'abc', luong: 'hua', tieu_de: 'X' }, { chang_truc: 'coc', luong: 'mua', tieu_de: 'X' }, { chang_truc: 'coc', luong: 'hua', tieu_de: '' },
    { chang_truc: 'coc', luong: 'hua', tieu_de: 'X', nguoi_lam_id: ID }]) {
    assert.strictEqual((await gui('POST', `/b/${ID}/viec-o`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB');
  assert.strictEqual((await gui('POST', '/b/abc/viec-o', { chang_truc: 'coc', luong: 'hua', tieu_de: 'X' })).status, 404);
});
