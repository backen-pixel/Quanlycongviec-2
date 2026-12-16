// Chạy: node --test frontend/src/lib/thangDeal.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { canLyDoLui, laThangDeal, thieuKhiThang } from './thangDeal.js';

test('laThangDeal: chỉ khi thẻ đang ở Deal và cột đích là thắng / sang Khách', () => {
  const deal = { nhom: 'deal' };
  assert.equal(laThangDeal(deal, { nhom: 'deal', loai: 'thang' }), true);
  assert.equal(laThangDeal(deal, { nhom: 'deal', loai: 'thuong', chuyen_sang: 'khach' }), true);
  assert.equal(laThangDeal(deal, { nhom: 'khach', loai: 'thuong' }), true);
  assert.equal(laThangDeal(deal, { nhom: 'deal', loai: 'thuong' }), false);
  assert.equal(laThangDeal(deal, { nhom: 'deal', loai: 'huy' }), false);
  assert.equal(laThangDeal({ nhom: 'lead' }, { nhom: 'deal', loai: 'thang' }), false);
  assert.equal(laThangDeal(undefined, { loai: 'thang' }), false);   // Sản xuất (không nhóm): cột Hoàn thành không hỏi
});

test('thieuKhiThang: deal trống — việc chặn, việc khác, chưa báo giá, chưa cọc', () => {
  const viec = [
    { tieu_de: 'Khảo sát', xong: false, chan_chuyen: true },
    { tieu_de: 'Gửi báo giá', xong: false, chan_chuyen: true },
    { tieu_de: 'Gọi lại', xong: false },
    { tieu_de: 'Đã xong', xong: true, chan_chuyen: true },
  ];
  assert.deepEqual(thieuKhiThang(viec, { chung_tu: [], da_thu: 0 }), [
    '2 việc bắt buộc chưa xong: Khảo sát, Gửi báo giá',
    '1 việc khác chưa xong',
    'Chưa có báo giá',
    'Chưa thu tiền cọc (đã thu 0 đ)',
  ]);
});

test('thieuKhiThang: đủ hết → rỗng; báo giá chưa chấp nhận; không xem tiền; không tải được việc', () => {
  const ct = { chung_tu: [{ loai: 'bao_gia', trang_thai: 'chap_nhan' }, { loai: 'hoa_don', trang_thai: 'thu_mot_phan' }], da_thu: '20000000' };
  assert.deepEqual(thieuKhiThang([{ xong: true }], ct), []);
  assert.deepEqual(thieuKhiThang([], { chung_tu: [{ loai: 'bao_gia', trang_thai: 'da_gui' }, { loai: 'bao_gia', trang_thai: 'tu_choi' }], da_thu: 5 }),
    ['Báo giá chưa được khách chấp nhận']);
  assert.deepEqual(thieuKhiThang([], { chung_tu: [{ loai: 'bao_gia', trang_thai: 'huy' }], da_thu: 5 }), ['Chưa có báo giá']);
  assert.deepEqual(thieuKhiThang([], false), ['Bạn không xem được tiền của thẻ — chưa kiểm báo giá, cọc.']);
  assert.deepEqual(thieuKhiThang([], null), []);   // mục không dùng chứng từ
  assert.match(thieuKhiThang(null, null)[0], /Không tải được/);
  assert.equal(thieuKhiThang(Array.from({ length: 5 }, (_, i) => ({ tieu_de: `V${i}`, chan_chuyen: true })), null)[0], '5 việc bắt buộc chưa xong: V0, V1, V2…');
});

test('canLyDoLui (486): SX / LĐ lùi hoặc mở lại; CRM chỉ khi đã kết thúc; không hỏi khi sang huỷ / đi tiếp', () => {
  const c = (thu_tu, loai = 'thuong') => ({ ten: `C${thu_tu}`, thu_tu, loai });
  assert.equal(canLyDoLui('san_xuat', c(3), c(1), null), 'Lý do lùi về giai đoạn "C1"');
  assert.equal(canLyDoLui('san_xuat', c(1), c(3), null), '');
  assert.equal(canLyDoLui('ldvc', c(5, 'thang'), c(2), '2026-12-01'), 'Lý do mở lại thẻ, về giai đoạn "C2"');
  assert.equal(canLyDoLui('ldvc', c(5), c(2, 'huy'), null), '');
  assert.equal(canLyDoLui('crm', c(5), c(2), null), '', 'Deal đang chạy lùi tự do');
  assert.equal(canLyDoLui('crm', c(9, 'thang'), c(8, 'thang'), '2026-12-01'), 'Lý do lùi về giai đoạn "C8"', 'lùi trong pipeline Khách');
  assert.equal(canLyDoLui('crm', c(7, 'huy'), c(5), '2026-12-01'), 'Lý do mở lại thẻ, về giai đoạn "C5"');
  assert.equal(canLyDoLui('crm', c(8, 'thang'), c(9, 'thang'), '2026-12-01'), '');
  assert.equal(canLyDoLui('ke_hoach', c(3), c(1), null), '', 'phần khác không bắt');
});
