// Thu mua + kho (264): route gọi đúng hàm SQL với tham số đúng; dữ liệu sai → 400 trước khi gọi DB; id sai → 404.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const thuMua = require('../src/routes/thuMua');

const CT = '10000000-0000-0000-0000-000000000001';
const ID = '20000000-0000-0000-0000-000000000002';

function chay(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ten === 'luu_don_mua' ? ID : [] }) }; next(); });
  app.use('/t', thuMua);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, gui };
}

test('thu mua: NCC, đơn mua, trạng thái, nhận hàng', async (t) => {
  const { goi, gui } = chay(t);
  await gui(`/t/ncc?cong_ty_id=${CT}`);
  assert.deepStrictEqual(goi.at(-1), ['ds_ncc', { p_cong_ty: CT }]);
  assert.strictEqual((await gui('/t/ncc')).status, 400, 'thiếu công ty');
  assert.strictEqual((await gui('/t/ncc', 'POST', { cong_ty_id: CT, ten: 'An Cường', sdt: '0909000111' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['luu_ncc', { p_cong_ty: CT, p_id: null, p_du_lieu: { ten: 'An Cường', sdt: '0909000111' } }]);
  assert.strictEqual((await gui('/t/ncc', 'POST', { cong_ty_id: CT, ten: 'X', sdt: 'abc' })).status, 400, 'SĐT sai');
  await gui(`/t/ncc/${ID}`, 'PATCH', { cong_ty_id: CT, dang_dung: false });
  assert.deepStrictEqual(goi.at(-1), ['luu_ncc', { p_cong_ty: CT, p_id: ID, p_du_lieu: { dang_dung: false } }]);
  const don = { cong_ty_id: CT, ncc_id: ID, dong: [{ ten: 'Ván MDF', so_luong: 10, don_gia: 320000, yeu_cau_id: ID }] };
  const r = await gui('/t/don', 'POST', don);
  assert.deepStrictEqual([r.status, await r.json()], [201, { id: ID }]);
  assert.deepStrictEqual(goi.at(-1), ['luu_don_mua', { p_cong_ty: CT, p_id: null, p_du_lieu: { ncc_id: ID, dong: [{ ten: 'Ván MDF', so_luong: 10, don_gia: 320000, yeu_cau_id: ID }] } }]);
  for (const sai of [{ ...don, dong: [] }, { ...don, dong: [{ ten: 'x', so_luong: 0 }] }, { ...don, dong: [{ ten: 'x', so_luong: 1, don_gia: -1 }] }, { ...don, la: 1 }]) {
    assert.strictEqual((await gui('/t/don', 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  await gui(`/t/don/${ID}/trang-thai`, 'POST', { trang_thai: 'huy', ly_do: 'NCC hết hàng' });
  assert.deepStrictEqual(goi.at(-1), ['doi_trang_thai_don_mua', { p_id: ID, p_trang_thai: 'huy', p_ly_do: 'NCC hết hàng' }]);
  assert.strictEqual((await gui(`/t/don/${ID}/trang-thai`, 'POST', { trang_thai: 'da_ve' })).status, 400, 'đã về chỉ qua nhận hàng');
  await gui(`/t/don/${ID}/nhan`, 'POST', { kho_id: CT, ds: [{ dong_id: ID, so_luong: 6 }] });
  assert.deepStrictEqual(goi.at(-1), ['nhan_hang_don_mua', { p_id: ID, p_kho: CT, p_ds: [{ dong_id: ID, so_luong: 6 }], p_phieu: {} }]);
  await gui(`/t/don/${ID}/nhan`, 'POST', { ds: [{ dong_id: ID, so_luong: 4, so_loi: 1 }], ngay_nhan: '2026-12-08', so_chung_tu: ' PGH-01 ', ghi_chu: 'Nứt góc' });   // 562
  assert.deepStrictEqual(goi.at(-1), ['nhan_hang_don_mua', { p_id: ID, p_kho: null, p_ds: [{ dong_id: ID, so_luong: 4, so_loi: 1 }],
    p_phieu: { ngay_nhan: '2026-12-08', so_chung_tu: 'PGH-01', ghi_chu: 'Nứt góc' } }]);
  assert.strictEqual((await gui(`/t/don/${ID}/nhan`, 'POST', { ds: [{ dong_id: ID, so_luong: 1, so_loi: -1 }] })).status, 400);
  await gui(`/t/don/${ID}/dong`, 'POST', { ly_do: 'NCC hết hàng' });
  assert.deepStrictEqual(goi.at(-1), ['dong_don_mua', { p_id: ID, p_ly_do: 'NCC hết hàng' }]);
  assert.strictEqual((await gui(`/t/don/${ID}/dong`, 'POST', { ly_do: 'x' })).status, 400);
  assert.strictEqual((await gui('/t/don/abc')).status, 404);
});

test('kho: tồn, sổ, xuất, kiểm kê', async (t) => {
  const { goi, gui } = chay(t);
  await gui(`/t/ton?cong_ty_id=${CT}&kho_id=xx`);
  assert.deepStrictEqual(goi.at(-1), ['ton_kho', { p_cong_ty: CT, p_kho: null }], 'kho_id sai → bỏ lọc');
  await gui(`/t/so?cong_ty_id=${CT}&hang_hoa_id=${ID}`);
  assert.deepStrictEqual(goi.at(-1), ['so_kho', { p_cong_ty: CT, p_kho: null, p_hang: ID }]);
  await gui('/t/xuat', 'POST', { kho_id: CT, ds: [{ hang_hoa_id: ID, so_luong: 3 }], ban_ghi_id: ID });
  assert.deepStrictEqual(goi.at(-1), ['xuat_kho', { p_kho: CT, p_ds: [{ hang_hoa_id: ID, so_luong: 3 }], p_ban_ghi: ID, p_ghi_chu: null }]);
  assert.strictEqual((await gui('/t/xuat', 'POST', { kho_id: CT, ds: [{ hang_hoa_id: ID, so_luong: -1 }] })).status, 400);
  assert.strictEqual((await gui('/t/kiem-ke', 'POST', { kho_id: CT, hang_hoa_id: ID, thuc_te: 6, ly_do: 'x' })).status, 400, 'lý do ngắn');
  await gui('/t/kiem-ke', 'POST', { kho_id: CT, hang_hoa_id: ID, thuc_te: 6, ly_do: 'Hỏng 1 tấm' });
  assert.deepStrictEqual(goi.at(-1), ['kiem_ke_kho', { p_kho: CT, p_hang: ID, p_thuc_te: 6, p_ly_do: 'Hỏng 1 tấm' }]);
});

test('492: mua tiếp yêu cầu tạm dừng, đổi ngày hẹn giao đơn đã gửi', async (t) => {
  const { goi, gui } = chay(t);
  await gui(`/t/yeu-cau/${ID}/tiep-tuc`, 'POST');
  assert.deepStrictEqual(goi.at(-1), ['tiep_tuc_yeu_cau_vat_tu', { p_id: ID }]);
  assert.strictEqual((await gui('/t/yeu-cau/x/tiep-tuc', 'POST')).status, 404);
  await gui(`/t/don/${ID}/ngay-hen`, 'PUT', { ngay_hen_giao: '2027-01-15', ly_do: ' NCC hẹn lại ' });
  assert.deepStrictEqual(goi.at(-1), ['doi_ngay_hen_giao', { p_id: ID, p_ngay: '2027-01-15', p_ly_do: 'NCC hẹn lại' }]);
  const n = goi.length;
  for (const sai of [{ ngay_hen_giao: '15/01/2027', ly_do: 'NCC hẹn lại' }, { ngay_hen_giao: '2027-01-15', ly_do: 'x' }, { ngay_hen_giao: '2027-01-15' }]) {
    assert.strictEqual((await gui(`/t/don/${ID}/ngay-hen`, 'PUT', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB');
});
