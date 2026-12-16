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
  assert.deepStrictEqual(goi.at(-1), ['bao_su_co', { p_ban_ghi: ID, p_du_lieu: { loai_id: LOAI, co_phi: false, ghi_chu: 'Thiếu cánh', muc: 'thieu_hang', can_xuong: false } }]);
  // 507: ô "Cần xưởng xử lý"
  assert.strictEqual((await gui('POST', `/h/${ID}/su-co`, { loai_id: LOAI, co_phi: false, ghi_chu: 'Trầy cánh', muc: 'tai_cho', can_xuong: true })).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_du_lieu.can_xuong, true);
  for (const sai of [{ loai_id: LOAI, co_phi: false, ghi_chu: 'Vỡ' }, { loai_id: LOAI, co_phi: false, muc: 'nang' }, { co_phi: false, muc: 'tai_cho' },
    { loai_id: LOAI, co_phi: false, muc: 'tai_cho', la: 1 }, { loai_id: LOAI, co_phi: false, ghi_chu: 'Vỡ kính', muc: 'tai_cho', can_xuong: 'co' }]) {
    assert.strictEqual((await gui('POST', `/h/${ID}/su-co`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('GET', `/h/${ID}/su-co`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['trang_thai_su_co', { p_ban_ghi: ID }]);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/dong`, { cach_xu_ly: ' Xưởng giao bù ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dong_su_co', { p_id: ID, p_cach: 'Xưởng giao bù' }]);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/dong`, { cach_xu_ly: 'ok' })).status, 400);
  assert.strictEqual((await gui('POST', '/h/phat-sinh/abc/dong', { cach_xu_ly: 'Đủ dài' })).status, 404);
});

// 495–497: tình hình thẻ Lắp đặt, nghiệm thu có lý do, giao không thành, đơn làm lại từ sự cố, giờ lắp của đội, địa chỉ lắp / số đo / mã màu
test('lắp đặt 495–497: tham số xuống SQL; rác → 400; id sai → 404', async (t) => {
  const { goi, gui } = chay(t);
  for (const [duong, ten, k] of [['tinh-hinh-lap', 'tinh_hinh_lap', 'p_the'], ['su-co-cho-xuong', 'su_co_cho_xuong', 'p_sx'], ['thong-tin-lap', 'thong_tin_lap', 'p_the']]) {
    assert.strictEqual((await gui('GET', `/b/${ID}/${duong}`)).status, 200);
    assert.deepStrictEqual(goi.at(-1), [ten, { [k]: ID }]);
    assert.strictEqual((await gui('GET', `/b/abc/${duong}`)).status, 404);
  }
  assert.strictEqual((await gui('POST', `/b/${ID}/nghiem-thu`, { buoc_id: LOAI, ly_do: ' Khách ký nhận phần đã lắp ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['nghiem_thu_co_ly_do', { p_id: ID, p_buoc: LOAI, p_ly_do: 'Khách ký nhận phần đã lắp' }]);
  assert.strictEqual((await gui('POST', `/b/${ID}/nghiem-thu`, { buoc_id: LOAI, ly_do: 'ngắn' })).status, 400);
  assert.strictEqual((await gui('POST', `/b/${ID}/giao-khong-thanh`, { hang_ve: 'xuong', ly_do: ' Khách vắng ', ngay_moi: '2027-01-10' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['giao_khong_thanh', { p_the: ID, p_hang_ve: 'xuong', p_ly_do: 'Khách vắng', p_ngay_moi: '2027-01-10' }]);
  assert.strictEqual((await gui('POST', `/b/${ID}/giao-khong-thanh`, { hang_ve: 'kho_doi', ly_do: 'Xe hỏng' })).status, 200);
  assert.strictEqual(goi.at(-1)[1].p_ngay_moi, null);
  for (const sai of [{ hang_ve: 'nha', ly_do: 'Xe hỏng' }, { hang_ve: 'xuong', ly_do: 'x' }, { hang_ve: 'xuong', ly_do: 'Xe hỏng', ngay_moi: '10/1' }]) {
    assert.strictEqual((await gui('POST', `/b/${ID}/giao-khong-thanh`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('PUT', `/b/${ID}/gio-lap`, { gio_lap: '14:00' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_gio_lap_the', { p_the: ID, p_gio: '14:00' }]);
  assert.strictEqual((await gui('PUT', `/b/${ID}/gio-lap`, { gio_lap: '25:00' })).status, 400);
  assert.strictEqual((await gui('PUT', `/b/${ID}/thong-tin-lap`, { dia_chi_lap: ' 7 Đường Khác ', ly_do: 'Khách chuyển nhà' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['dat_thong_tin_lap', { p_deal: ID, p_du_lieu: { dia_chi_lap: '7 Đường Khác' }, p_ly_do: 'Khách chuyển nhà' }]);
  assert.strictEqual((await gui('PUT', `/b/${ID}/thong-tin-lap`, { ly_do: 'Không đổi gì' })).status, 400);
  assert.strictEqual((await gui('PUT', `/b/${ID}/thong-tin-lap`, { ma_mau: 'x'.repeat(301) })).status, 400);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/don-lam-lai`, { tieu_de: ' Làm lại cánh tủ ' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_don_lam_lai', { p_su_co: ID, p_tieu_de: 'Làm lại cánh tủ', p_ngay_lap: null, p_hang_muc: null }]);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/don-lam-lai`, {})).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_tieu_de, null);
  // 535: ngày lắp lần 2 xuống SQL; ngày rác → 400
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/don-lam-lai`, { ngay_lap: '2027-02-01' })).status, 201);
  assert.strictEqual(goi.at(-1)[1].p_ngay_lap, '2027-02-01');
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/don-lam-lai`, { ngay_lap: '1/2/2027' })).status, 400);
  // 543: hạng mục làm lại xuống SQL; số lượng âm → 400
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/don-lam-lai`, { hang_muc: [{ ten: 'Cánh tủ', so_luong: 2 }] })).status, 201);
  assert.deepStrictEqual(goi.at(-1)[1].p_hang_muc, [{ ten: 'Cánh tủ', so_luong: 2 }]);
  assert.strictEqual((await gui('POST', `/h/phat-sinh/${ID}/don-lam-lai`, { hang_muc: [{ ten: 'Cánh tủ', so_luong: -1 }] })).status, 400);
  // 536: cờ cọc của thẻ Sản xuất
  assert.strictEqual((await gui('GET', `/b/${ID}/coc`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['coc_the_sx', { p_sx: ID }]);
  assert.strictEqual((await gui('GET', '/b/abc/coc')).status, 404);
  assert.strictEqual((await gui('POST', '/h/phat-sinh/abc/don-lam-lai', {})).status, 404);
});

// 505–506: tạm dừng / mở lại lệnh ở deal, nhãn cảnh báo của thẻ
test('tạm dừng lệnh 505–506: tham số xuống SQL; rác → 400; id sai → 404', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui('POST', `/b/${ID}/tam-dung`, { ly_do: 'cho_coc', ghi_chu: ' Hẹn thứ Hai ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['tam_dung_lenh', { p_deal: ID, p_ly_do: 'cho_coc', p_ghi_chu: 'Hẹn thứ Hai' }]);
  assert.strictEqual((await gui('POST', `/b/${ID}/tam-dung`, { ly_do: 'bot', ghi_chu: '' })).status, 200);
  assert.strictEqual(goi.at(-1)[1].p_ghi_chu, null);
  for (const sai of [{}, { ly_do: 'khac' }, { ly_do: 'huy', ghi_chu: 'x'.repeat(501) }, { ly_do: 'huy', la: 1 }]) {
    assert.strictEqual((await gui('POST', `/b/${ID}/tam-dung`, sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('POST', '/b/abc/tam-dung', { ly_do: 'huy' })).status, 404);
  assert.strictEqual((await gui('POST', `/b/${ID}/mo-lai`, { ly_do: ' Đã nhận cọc ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['mo_lai_lenh', { p_deal: ID, p_ly_do: 'Đã nhận cọc' }]);
  assert.strictEqual((await gui('POST', `/b/${ID}/mo-lai`, { ly_do: 'ok' })).status, 400);
  assert.strictEqual((await gui('POST', '/b/canh-bao', { ids: [ID, LOAI] })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['canh_bao_lenh', { p_ids: [ID, LOAI] }]);
  for (const sai of [{}, { ids: ['abc'] }, { ids: Array(501).fill(ID) }]) {
    assert.strictEqual((await gui('POST', '/b/canh-bao', sai)).status, 400, JSON.stringify(sai));
  }
});
