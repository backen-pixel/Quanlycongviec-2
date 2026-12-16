// Kế hoạch sản xuất (272): route gọi đúng hàm SQL, dữ liệu sai → 400 trước khi gọi DB.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');

const ID = '10000000-0000-0000-0000-000000000001';

test('272 kế hoạch xưởng: đọc lịch, xếp ngày xong, sức làm', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: { the: [] } }) }; next(); });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });

  const r = await gui(`/b/ke-hoach-xuong?cong_ty_id=${ID}&tu=2027-07-12&den=2027-07-25`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { the: [] }]);
  assert.deepStrictEqual(goi.at(-1), ['ke_hoach_xuong', { p_cong_ty: ID, p_tu: '2027-07-12', p_den: '2027-07-25' }]);
  assert.strictEqual((await gui(`/b/ke-hoach-xuong?cong_ty_id=${ID}&tu=12/07/2027&den=2027-07-25`)).status, 400);

  await gui(`/b/${ID}/ngay-xong`, 'PUT', { ngay: '2027-07-15' });
  assert.deepStrictEqual(goi.at(-1), ['xep_ngay_xong', { p_id: ID, p_ngay: '2027-07-15', p_ly_do: null }]);
  // 603: đổi / bỏ ngày đã xếp mang lý do (hàm SQL bắt lý do, báo Sale)
  await gui(`/b/${ID}/ngay-xong`, 'PUT', { ngay: null, ly_do: 'Chờ khách chốt màu' });
  assert.deepStrictEqual(goi.at(-1), ['xep_ngay_xong', { p_id: ID, p_ngay: null, p_ly_do: 'Chờ khách chốt màu' }]);

  await gui('/b/suc-lam', 'PUT', { cong_ty_id: ID, so: 4 });
  assert.deepStrictEqual(goi.at(-1), ['dat_suc_lam', { p_cong_ty: ID, p_so: 4 }]);
  for (const sai of [{ cong_ty_id: ID, so: 0 }, { cong_ty_id: ID, so: 1.5 }, { cong_ty_id: 'x', so: 2 }]) {
    assert.strictEqual((await gui('/b/suc-lam', 'PUT', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, 4);

  // 274: thông tin lệnh, xưởng khác, đơn con — kiểu lạ / trường lạ bị chặn, mảng rỗng + chuỗi rỗng bỏ
  await gui(`/b/${ID}/lenh`);
  assert.deepStrictEqual(goi.at(-1), ['thong_tin_lenh', { p_the: ID }]);
  await gui(`/b/${ID}/xuong-khac`);
  assert.deepStrictEqual(goi.at(-1), ['ds_xuong_khac', { p_sx: ID }]);
  await gui(`/b/${ID}/sx-con`, 'POST', { kieu: 'xuong_khac', cong_ty_id: ID, dong_ids: [ID], ghi_chu: '' });
  assert.deepStrictEqual(goi.at(-1), ['tao_sx_con', { p_sx: ID, p_kieu: 'xuong_khac', p_du_lieu: { cong_ty_id: ID, dong_ids: [ID] } }]);
  await gui(`/b/${ID}/sx-con`, 'POST', { kieu: 'phat_sinh', dong_ids: [] });
  assert.deepStrictEqual(goi.at(-1), ['tao_sx_con', { p_sx: ID, p_kieu: 'phat_sinh', p_du_lieu: {} }]);
  for (const sai of [{ kieu: 'khac' }, { kieu: 'phat_sinh', gia: 1 }, { kieu: 'xuong_khac', dong_ids: ['x'] }]) {
    assert.strictEqual((await gui(`/b/${ID}/sx-con`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, 8);

  // 279: giờ + số ngày lắp
  await gui(`/b/${ID}/lich-lap`, 'PUT', { gio_lap: '14:00', so_ngay_lap: 2 });
  assert.deepStrictEqual(goi.at(-1), ['dat_lich_lap', { p_id: ID, p_gio: '14:00', p_so_ngay: 2 }]);
  for (const sai of [{ gio_lap: '2pm', so_ngay_lap: 1 }, { gio_lap: null, so_ngay_lap: 0 }, { gio_lap: null }]) {
    assert.strictEqual((await gui(`/b/${ID}/lich-lap`, 'PUT', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, 9);
});

test('491: đơn phát sinh / làm lại mang hạng mục, ngày lắp + hạn riêng; màu hạng mục', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ID }) }; next(); });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });

  const dong = [{ ten: 'Cánh acrylic', so_luong: 6, mau_vat_lieu: 'W01' }];
  assert.strictEqual((await gui(`/b/${ID}/sx-con`, 'POST', { kieu: 'phat_sinh', dong_ids: [ID], dong, ngay_lap: '2027-01-20', han_chot: '2027-01-18' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_sx_con', { p_sx: ID, p_kieu: 'phat_sinh', p_du_lieu: { dong_ids: [ID], dong, ngay_lap: '2027-01-20', han_chot: '2027-01-18' } }]);
  const n = goi.length;
  for (const sai of [{ kieu: 'phat_sinh', dong: [{ ten: 'X', don_gia: 5 }] }, { kieu: 'phat_sinh', dong: [{ ten: ' ' }] }, { kieu: 'phat_sinh', ngay_lap: '20/01/2027' },
    { kieu: 'phat_sinh', dong: [{ ten: 'X', mau_vat_lieu: 'x'.repeat(101) }] }]) {
    assert.strictEqual((await gui(`/b/${ID}/sx-con`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB (dòng mới không nhận giá)');
  await gui(`/b/hang-muc/${ID}/mau`, 'PUT', { mau_vat_lieu: ' W01 ' });
  assert.deepStrictEqual(goi.at(-1), ['sua_mau_hang_muc', { p_dong: ID, p_mau: 'W01' }]);
  await gui(`/b/hang-muc/${ID}/mau`, 'PUT', { mau_vat_lieu: null });
  assert.deepStrictEqual(goi.at(-1), ['sua_mau_hang_muc', { p_dong: ID, p_mau: null }]);
  assert.strictEqual((await gui('/b/hang-muc/x/mau', 'PUT', { mau_vat_lieu: 'W' })).status, 404);
});

test('567: người quản lý thẻ Sản xuất đổi xưởng / loại — lựa chọn, đổi, bắt lý do, khoá lạ bị chặn', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ten === 'lua_chon_doi_xuong' ? { cong_ty: [] } : ID }) }; next(); });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });

  const r = await gui(`/b/${ID}/doi-xuong`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { cong_ty: [] }]);
  assert.deepStrictEqual(goi.at(-1), ['lua_chon_doi_xuong', { p_the: ID }]);
  assert.strictEqual((await gui(`/b/${ID}/doi-xuong`, 'POST', { phan_loai: ' Cửa ', ly_do: ' Sale báo nhầm ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['doi_xuong_the_sx', { p_the: ID, p_cong_ty: null, p_phan_loai: 'Cửa', p_ly_do: 'Sale báo nhầm' }]);
  const n = goi.length;
  for (const sai of [{ cong_ty_id: ID }, { cong_ty_id: ID, ly_do: 'a' }, { cong_ty_id: 'x', ly_do: 'Nhầm' }, { ly_do: 'Nhầm', cong_ty: ID }]) {
    assert.strictEqual((await gui(`/b/${ID}/doi-xuong`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB');
  assert.strictEqual((await gui('/b/abc/doi-xuong')).status, 404);
});

test('572: lead / deal đổi công ty, lần đổi gần nhất, khôi phục — gọi đúng hàm, bắt lý do, khoá lạ bị chặn', async (t) => {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ten === 'doi_cong_ty_crm_gan_nhat' ? null : ten === 'cong_ty_nhan_crm' ? { cong_ty: [] } : ID }) }; next(); });
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });

  assert.deepStrictEqual(await (await gui(`/b/${ID}/doi-cong-ty`)).json(), { cong_ty: [] });
  assert.deepStrictEqual(goi.at(-1), ['cong_ty_nhan_crm', { p_the: ID }]);
  assert.strictEqual((await gui(`/b/${ID}/doi-cong-ty`, 'POST', { cong_ty_id: ID, ly_do: ' Tạo nhầm ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['doi_cong_ty_crm', { p_the: ID, p_cong_ty: ID, p_khu_vuc: null, p_ly_do: 'Tạo nhầm' }]);
  assert.deepStrictEqual(await (await gui(`/b/${ID}/doi-cong-ty/gan-nhat`)).json(), null);
  assert.strictEqual((await gui(`/b/${ID}/doi-cong-ty/khoi-phuc`, 'POST', { ly_do: 'Đưa về' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['khoi_phuc_doi_cong_ty_crm', { p_the: ID, p_ly_do: 'Đưa về' }]);
  const n = goi.length;
  for (const [d, b] of [['/doi-cong-ty', { cong_ty_id: ID }], ['/doi-cong-ty', { cong_ty_id: 'x', ly_do: 'Nhầm' }], ['/doi-cong-ty', { cong_ty_id: ID, ly_do: 'Nhầm', phu_trach_id: ID }],
    ['/doi-cong-ty/khoi-phuc', { ly_do: 'a' }]]) {
    assert.strictEqual((await gui(`/b/${ID}${d}`, 'POST', b)).status, 400, JSON.stringify(b));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB');
  assert.strictEqual((await gui('/b/abc/doi-cong-ty')).status, 404);
});
