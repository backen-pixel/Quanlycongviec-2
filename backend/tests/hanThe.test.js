// Hạn thẻ (415, 416, 417): đề nghị đổi hạn, duyệt / từ chối, hạn chốt của khách, ngày lắp kèm lý do + xem trước — tham số gửi xuống SQL, dữ liệu rác → 400.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const hanThe = require('../src/routes/hanThe');
const banGhi = require('../src/routes/banGhi');

const BG = '50000000-0000-0000-0000-000000000006';
const DN = '50000000-0000-0000-0000-000000000007';

function chay(t) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => { req.db = { rpc: async (ten, p) => { goi.push([ten, p]); return { data: null }; } }; next(); });
  app.use('/h', hanThe);
  app.use('/b', banGhi);
  const may = app.listen(0);
  t.after(() => may.close());
  const gui = (cach, duong, than) => fetch(`http://127.0.0.1:${may.address().port}${duong}`,
    { method: cach, headers: { 'content-type': 'application/json' }, ...(than && { body: JSON.stringify(than) }) });
  return { goi, gui };
}

test('đề nghị đổi hạn: gửi / duyệt / từ chối; thiếu lý do, ngày rác, trường lạ → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', '/h/de-nghi', { ban_ghi_id: BG, han_moi: '2027-01-05', ly_do: ' Khách đổi màu ', ben_tre: 'khach' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['gui_de_nghi_doi_han', { p_the: BG, p_han_moi: '2027-01-05', p_ly_do: 'Khách đổi màu', p_ben_tre: 'khach' }]);
  for (const sai of [{ ban_ghi_id: BG, han_moi: '2027-01-05', ly_do: 'ab' }, { ban_ghi_id: BG, han_moi: '5/1/2027', ly_do: 'Lý do đủ' },
    { ban_ghi_id: 'x', han_moi: '2027-01-05', ly_do: 'Lý do đủ' }, { ban_ghi_id: BG, han_moi: '2027-01-05', ly_do: 'Lý do đủ', ben_tre: 'ai' },
    { ban_ghi_id: BG, han_moi: '2027-01-05', ly_do: 'Lý do đủ', loai: 'ngay_lap' }]) {
    assert.strictEqual((await gui('POST', '/h/de-nghi', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('POST', `/h/de-nghi/${DN}`, { dong_y: false, tra_loi: 'Không kịp' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['duyet_de_nghi_doi_han', { p_id: DN, p_dong_y: false, p_tra_loi: 'Không kịp' }]);
  assert.strictEqual((await gui('POST', '/h/de-nghi/x', { dong_y: true })).status, 400);
  assert.strictEqual((await gui('POST', `/h/de-nghi/${DN}`, { dong_y: 'co' })).status, 400);
  assert.strictEqual((await gui('GET', '/h/de-nghi')).status, 200);
  assert.strictEqual(goi.at(-1)[0], 'ds_de_nghi_doi_han');
  assert.strictEqual(goi.length, 3);
});

test('hạn chốt của khách: xem / thêm / đánh dấu chốt / xoá', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', `/h/khach/${BG}`, { noi_dung: 'Chốt màu cánh', han: '2027-01-02' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_han_chot_khach', { p_deal: BG, p_id: null, p_noi_dung: 'Chốt màu cánh', p_han: '2027-01-02', p_xong: null }]);
  assert.strictEqual((await gui('POST', `/h/khach/${BG}`, { id: DN, xong: false })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1], { p_deal: BG, p_id: DN, p_noi_dung: null, p_han: null, p_xong: false });
  assert.strictEqual((await gui('POST', `/h/khach/${BG}`, { han: 'mai' })).status, 400);
  assert.strictEqual((await gui('GET', '/h/khach/x')).status, 400);
  assert.strictEqual((await gui('DELETE', `/h/khach/muc/${DN}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['xoa_han_chot_khach', { p_id: DN }]);
});

test('ngày lắp: gửi lý do + bên gây trễ; xem trước theo ngày', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('PUT', `/b/${BG}/ngay-lap`, { ngay_lap: '2027-01-09', ly_do: 'Khách vắng', ben_tre: 'khach' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_ngay_lap', { p_id: BG, p_ngay: '2027-01-09', p_ly_do: 'Khách vắng', p_ben_tre: 'khach' }]);
  assert.strictEqual((await gui('PUT', `/b/${BG}/ngay-lap`, { ngay_lap: null })).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1], { p_id: BG, p_ngay: null, p_ly_do: null, p_ben_tre: null });
  assert.strictEqual((await gui('PUT', `/b/${BG}/ngay-lap`, { ngay_lap: '2027-01-09', ben_tre: 'ai' })).status, 400);
  assert.strictEqual((await gui('GET', `/b/${BG}/ngay-lap/xem-truoc?ngay=2027-01-09`)).status, 200);
  assert.deepStrictEqual(goi.slice(-2), [['xem_truoc_ngay_lap', { p_id: BG, p_ngay: '2027-01-09' }],
    ['doi_lap_ngay', { p_deal: BG, p_ngay: '2027-01-09' }]]);   // 496: kèm số đơn của đội
  assert.strictEqual((await gui('GET', `/b/${BG}/ngay-lap/xem-truoc?ngay=x`)).status, 400);
  // 531: ngày lắp riêng của đơn làm lại — bắt ngày + lý do
  assert.strictEqual((await gui('PUT', `/b/${BG}/ngay-lap-rieng`, { ngay_lap: '2027-02-01', ly_do: 'Khách hẹn lại' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_ngay_lap_rieng', { p_id: BG, p_ngay: '2027-02-01', p_ly_do: 'Khách hẹn lại' }]);
  assert.strictEqual((await gui('PUT', `/b/${BG}/ngay-lap-rieng`, { ngay_lap: '2027-02-01' })).status, 400);
  assert.strictEqual((await gui('PUT', `/b/${BG}/ngay-lap-rieng`, { ngay_lap: null, ly_do: 'Khách hẹn lại' })).status, 400);
});

test('trang Hạn (445): mốc sắp tới, đề nghị tôi gửi, lịch sử gia hạn; công ty / số ngày rác → 400', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('GET', `/h/sap-toi?cong_ty_id=${BG}`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['ds_han_sap_toi', { p_cong_ty: BG, p_sap: 7 }]);
  assert.strictEqual((await gui('GET', `/h/sap-toi?cong_ty_id=${BG}&sap=30`)).status, 200);
  assert.deepStrictEqual(goi.at(-1)[1], { p_cong_ty: BG, p_sap: 30 });
  assert.strictEqual((await gui('GET', `/h/lich-su?cong_ty_id=${BG}&ngay=90`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['lich_su_gia_han', { p_cong_ty: BG, p_ngay: 90 }]);
  assert.strictEqual((await gui('GET', '/h/de-nghi/toi-gui')).status, 200);
  assert.strictEqual(goi.at(-1)[0], 'ds_de_nghi_toi_gui');
  for (const sai of ['/h/sap-toi', '/h/sap-toi?cong_ty_id=x', `/h/sap-toi?cong_ty_id=${BG}&sap=61`, `/h/lich-su?cong_ty_id=${BG}&ngay=0`, `/h/lich-su?cong_ty_id=${BG}&ngay=400`]) {
    assert.strictEqual((await gui('GET', sai)).status, 400, sai);
  }
  assert.strictEqual(goi.length, 4);
});
