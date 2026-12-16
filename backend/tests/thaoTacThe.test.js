// Thao tác thẻ (244): chuyển công ty, xoá kèm lý do + chặn SĐT, khôi phục, điều kiện Deal; chi tiết thẻ đã xoá rơi về the_da_xoa.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const banGhi = require('../src/routes/banGhi');
const caiDat = require('../src/routes/caiDatModule');

const CT = '10000000-0000-0000-0000-000000000001';
const BG = '50000000-0000-0000-0000-000000000006';
const KV = '60000000-0000-0000-0000-000000000007';
const MD = '70000000-0000-0000-0000-000000000008';

function chay(t, traVe = () => ({ data: null })) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return traVe(ten); } }; next(); });
  app.use('/b', banGhi);
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (cach, duong, than) => fetch(`http://127.0.0.1:${may.address().port}${duong}`,
    { method: cach, headers: { 'content-type': 'application/json' }, ...(than && { body: JSON.stringify(than) }) });
  return { goi, gui };
}

test('POST /:id/chuyen-cong-ty-the: gửi chuyen_cong_ty_the; thiếu lý do / công ty rác / trường lạ → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', `/b/${BG}/chuyen-cong-ty-the`, { cong_ty_id: CT, khu_vuc_id: KV, ly_do: ' Khách chuyển nhà ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['chuyen_cong_ty_the', { p_the: BG, p_cong_ty: CT, p_khu_vuc: KV, p_phu_trach: null, p_ly_do: 'Khách chuyển nhà' }]);
  for (const sai of [{ cong_ty_id: CT }, { cong_ty_id: CT, ly_do: 'ab' }, { cong_ty_id: 'x', ly_do: 'Lý do đủ' }, { cong_ty_id: CT, ly_do: 'Lý do đủ', so: 1 }]) {
    assert.strictEqual((await gui('POST', `/b/${BG}/chuyen-cong-ty-the`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, 1);
});

test('POST /:id/xoa + /:id/khoi-phuc: lý do bắt buộc, chan_sdt mặc định false', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', `/b/${BG}/xoa`, { ly_do: 'Khách ảo' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_the', { p_the: BG, p_ly_do: 'Khách ảo', p_chan_sdt: false }]);
  assert.strictEqual((await gui('POST', `/b/${BG}/xoa`, { ly_do: 'Khách ảo', chan_sdt: true })).status, 200);
  assert.strictEqual(goi.at(-1)[1].p_chan_sdt, true);
  assert.strictEqual((await gui('POST', `/b/${BG}/xoa`, { ly_do: '' })).status, 400);
  assert.strictEqual((await gui('POST', `/b/${BG}/xoa`, { ly_do: 'Khách ảo', chan_sdt: 'co' })).status, 400);
  assert.strictEqual((await gui('POST', `/b/${BG}/khoi-phuc`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['khoi_phuc_the', { p_the: BG }]);
  assert.strictEqual((await gui('POST', '/b/khong-phai-id/xoa', { ly_do: 'Khách ảo' })).status, 404);
});

test('GET /:id: chi tiết bị chặn quyền thì thử the_da_xoa; không có thì vẫn 403', async (t) => {
  let daXoa = { id: BG, da_xoa_luc: '2026-11-26T00:00:00Z' };
  const { goi, gui } = chay(t, (ten) => (ten === 'chi_tiet_ban_ghi' ? { error: { code: '42501', message: 'Không có quyền xem bản ghi này' } } : { data: daXoa }));
  const r = await gui('GET', `/b/${BG}`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), daXoa);
  assert.deepStrictEqual(goi.map((x) => x[0]), ['chi_tiet_ban_ghi', 'quan_ly_thanh_vien_the', 'the_da_xoa']);
  daXoa = null;
  assert.strictEqual((await gui('GET', `/b/${BG}`)).status, 403);
});

test('GET /:id: 545 quyen.thanh_vien theo quan_ly_thanh_vien_the; CSDL chưa có hàm thì theo quyền sửa', async (t) => {
  let ql = { data: false };
  const { gui } = chay(t, (ten) => (ten === 'chi_tiet_ban_ghi' ? { data: { id: BG, quyen: { sua: true } } } : ql));
  assert.deepStrictEqual((await (await gui('GET', `/b/${BG}`)).json()).quyen, { sua: true, thanh_vien: false });
  ql = { data: true };
  assert.strictEqual((await (await gui('GET', `/b/${BG}`)).json()).quyen.thanh_vien, true);
  ql = { error: { code: 'PGRST202', message: 'không có hàm' } };
  assert.strictEqual((await (await gui('GET', `/b/${BG}`)).json()).quyen.thanh_vien, true);
});

test('PUT /cai-dat-module/dieu-kien-deal: chỉ nhận mã điều kiện đã biết', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('PUT', '/c/dieu-kien-deal', { module_id: MD, ds: ['khach', 'sdt'] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_dieu_kien_deal', { p_module: MD, p_ds: ['khach', 'sdt'] }]);
  assert.strictEqual((await gui('PUT', '/c/dieu-kien-deal', { module_id: MD, ds: ['tien'] })).status, 400);
  // 246: tin mẫu bình luận — cắt khoảng trắng, chặn rỗng / quá dài / quá 12 câu
  assert.strictEqual((await gui('PUT', '/c/tin-mau-binh-luan', { module_id: MD, ds: [' Đã nhận deal '] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_tin_mau_binh_luan', { p_module: MD, p_ds: ['Đã nhận deal'] }]);
  assert.strictEqual((await gui('PUT', '/c/tin-mau-binh-luan', { module_id: MD, ds: ['  '] })).status, 400);
  assert.strictEqual((await gui('PUT', '/c/tin-mau-binh-luan', { module_id: MD, ds: ['a'.repeat(201)] })).status, 400);
  assert.strictEqual((await gui('PUT', '/c/tin-mau-binh-luan', { module_id: MD, ds: Array(13).fill('x') })).status, 400);
  assert.strictEqual((await gui('GET', `/b/${BG}/dieu-kien-deal`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['kiem_dieu_kien_deal', { p_the: BG }]);
  // 249: thành viên thẻ kèm vai
  const them = [{ nhan_vien_id: CT, vai: 'giam_sat' }];
  assert.strictEqual((await gui('PUT', `/b/${BG}/thanh-vien`, { them, bo: [MD] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_thanh_vien_the', { p_id: BG, p_them: them, p_bo: [MD] }]);
  await gui('PUT', `/b/${BG}/thanh-vien`, { bo: [MD] });
  assert.deepStrictEqual(goi.at(-1)[1].p_them, []);
  assert.strictEqual((await gui('PUT', `/b/${BG}/thanh-vien`, { them: [{ nhan_vien_id: CT, vai: 'chu' }] })).status, 400);
  assert.strictEqual((await gui('PUT', `/b/${BG}/thanh-vien`, { them: [{ nhan_vien_id: 'abc', vai: 'tham_gia' }] })).status, 400);
});

test('cài đặt 5 giai đoạn tóm tắt (403): đọc tên + giai đoạn pipeline; lưu cắt khoảng trắng, chặn thiếu tên / giai đoạn ngoài 1–5', async (t) => {
  const { goi, gui } = chay(t, (ten) => ({ data: ten === 'ten_gd_tt' ? ['a', 'b', 'c', 'd', 'e'] : [{ buoc_id: BG, gd: 1, co: null }] }));
  const r = await gui('GET', `/c/giai-doan-tt?module_id=${MD}&pipeline_id=${KV}`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { ten: ['a', 'b', 'c', 'd', 'e'], gd: [{ buoc_id: BG, gd: 1, co: null }] }]);
  assert.deepStrictEqual(goi.map((x) => x[0]).sort(), ['gd_tt_pipeline', 'ten_gd_tt']);
  assert.strictEqual((await gui('GET', `/c/giai-doan-tt?module_id=${MD}`)).status, 400);
  assert.strictEqual((await gui('PUT', '/c/giai-doan-tt', { module_id: MD, ten: [' A ', 'B', 'C', 'D', 'E'], ds: [{ buoc_id: BG, gd: null }] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_giai_doan_tt', { p_module: MD, p_ten: ['A', 'B', 'C', 'D', 'E'], p_ds: [{ buoc_id: BG, gd: null }] }]);
  await gui('PUT', '/c/giai-doan-tt', { module_id: MD, ds: [] });
  assert.deepStrictEqual(goi.at(-1)[1], { p_module: MD, p_ten: null, p_ds: [] });
  const n = goi.length;
  for (const sai of [{ module_id: MD, ten: ['A'] }, { module_id: MD, ten: ['A', 'B', 'C', 'D', ' '] }, { module_id: MD, ds: [{ buoc_id: BG, gd: 6 }] }, { module_id: MD, la: 1 }]) {
    assert.strictEqual((await gui('PUT', '/c/giai-doan-tt', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n);
});

test('POST /:id/nhac-chuoi (404): gửi nhac_chuoi, cắt khoảng trắng; lời nhắn dài / trường lạ → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', `/b/${BG}/nhac-chuoi`, { loi_nhan: ' Gấp ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['nhac_chuoi', { p_the: BG, p_loi_nhan: 'Gấp' }]);
  assert.strictEqual((await gui('POST', `/b/${BG}/nhac-chuoi`, {})).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1], { p_the: BG, p_loi_nhan: null });
  for (const sai of [{ loi_nhan: 'a'.repeat(301) }, { loi_nhan: 'x', ai: 1 }]) assert.strictEqual((await gui('POST', `/b/${BG}/nhac-chuoi`, sai)).status, 400);
  assert.strictEqual((await gui('POST', '/b/abc/nhac-chuoi', {})).status, 404);
  assert.strictEqual(goi.length, 2);
});
