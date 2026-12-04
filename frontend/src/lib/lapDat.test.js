// Chạy: node --test frontend/src/lib/lapDat.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { canLyDoGiao, daDoiGiao, laSuCo, tenMucSuCo, thanLichGiao } from './lapDat.js';

test('lịch lấy hàng: đặt lần đầu không cần lý do, đổi lịch đã hẹn thì cần', () => {
  const chua = { ngay_giao: null, gio_giao: null };
  assert.equal(daDoiGiao(chua, { ngay: '', gio: '' }), false);
  assert.equal(daDoiGiao(chua, { ngay: '2027-03-15', gio: '' }), true);
  assert.equal(canLyDoGiao(chua, { ngay: '2027-03-15', gio: '08:00' }), false);
  const hen = { ngay_giao: '2027-03-15', gio_giao: '08:00:00' };
  assert.equal(daDoiGiao(hen, { ngay: '2027-03-15', gio: '08:00' }), false, 'giờ DB có giây vẫn coi là chưa đổi');
  assert.equal(canLyDoGiao(hen, { ngay: '2027-03-16', gio: '08:00' }), true);
  assert.equal(canLyDoGiao(hen, { ngay: '2027-03-15', gio: '' }), true, 'bỏ giờ đã hẹn cũng cần lý do');
  assert.equal(canLyDoGiao({ ngay_giao: '2027-03-15', gio_giao: null }, { ngay: '2027-03-15', gio: '14:00' }), false, 'thêm giờ lần đầu');
});

test('thân gửi: giờ cắt giây, rỗng thành null, lý do bỏ khoảng trắng', () => {
  assert.deepEqual(thanLichGiao({ ngay: '2027-03-16', gio: '08:00:00' }, '  Xe hỏng '), { ngay_giao: '2027-03-16', gio_giao: '08:00', ly_do: 'Xe hỏng' });
  assert.deepEqual(thanLichGiao({ ngay: '2027-03-16', gio: '' }, '  '), { ngay_giao: '2027-03-16', gio_giao: null });
});

test('sự cố: chỉ loại "Sự cố…" trên thẻ Lắp đặt', () => {
  assert.equal(laSuCo('ldvc', 'Sự cố'), true);
  assert.equal(laSuCo('ldvc', 'Sự cố kính'), true);
  assert.equal(laSuCo('san_xuat', 'Sự cố xưởng'), false);
  assert.equal(laSuCo('ldvc', 'Thêm vật tư'), false);
  assert.equal(laSuCo('ldvc', undefined), false);
  assert.equal(tenMucSuCo('thieu_hang'), 'Thiếu / sai hàng');
  assert.equal(tenMucSuCo('x'), '');
});

test('496 đội đã có đơn ngày này: chỉ số, chia buổi; vàng khi đụng buổi', async () => {
  const { canhBaoDoi } = await import('./lapDat.js');
  assert.equal(canhBaoDoi({ doi: 'Đội An', so_don: 0 }, '08:00'), null);
  const d = { doi: 'Đội An', so_don: 1, sang: 1, chieu: 0, chua_gio: 0 };
  assert.deepEqual(canhBaoDoi(d, '14:00'), { chu: 'Đội An đã có 1 đơn ngày này (sáng 1)', vang: false }, 'sáng có đơn, deal hẹn chiều: không vàng');
  assert.equal(canhBaoDoi(d, '09:00').vang, true, 'cùng buổi sáng');
  assert.equal(canhBaoDoi(d, null).vang, true, 'deal chưa giờ = cả ngày');
  assert.equal(canhBaoDoi({ ...d, sang: 0, chua_gio: 1 }, '14:00').vang, true, 'đơn chưa giờ đụng mọi buổi');
});
