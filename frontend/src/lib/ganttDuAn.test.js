// Chạy: node --test frontend/src/lib/ganttDuAn.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { ganttDuAn, nhanTruc, viTri } from './ganttDuAn.js';

const deal = { id: 'd', so: 1, tieu_de: 'Bếp A', module_ma: 'crm', ngay_lap: '2027-03-10', so_ngay_lap: 2 };
const sx = { id: 's', so: 2, tieu_de: 'SX A', module_ma: 'san_xuat', ngay_lap: '2027-03-10', tiep_nhan_luc: '2027-03-02T01:00:00+00:00' };
const ld = { id: 'l', so: 3, tieu_de: 'LĐ A', module_ma: 'ldvc', ngay_lap: '2027-03-10', ngay_giao: '2027-03-09' };
const lichSu = [{ ban_ghi_id: 'd', loai: 'tao', luc: '2027-02-20T18:00:00+00:00' }, { ban_ghi_id: 's', loai: 'tao', luc: '2027-03-01T10:00:00+00:00' }];

test('5.8 Gantt: CRM tới bàn giao, SX bàn giao → hoàn thiện (lắp − 2), LĐ lấy hàng → lắp nhiều ngày, mốc 7 ngày', () => {
  const g = ganttDuAn({ deal, the: [sx, ld], lich_su: lichSu }, '2027-03-05');
  const h = Object.fromEntries(g.hang.map((x) => [x.nhom, x]));
  assert.deepEqual([h.crm.tu, h.crm.den, h.crm.trang_thai], ['2027-02-21', '2027-03-01', 'xong'], 'tạo lúc 18h UTC = 01h hôm sau giờ VN');
  assert.deepEqual([h.san_xuat.tu, h.san_xuat.den, h.san_xuat.trang_thai], ['2027-03-01', '2027-03-08', 'dang']);
  assert.deepEqual([h.ldvc.tu, h.ldvc.den], ['2027-03-09', '2027-03-11'], '2 ngày lắp');
  assert.deepEqual(g.moc7.map((m) => [m.ten, m.tu, m.den]), [['Kế hoạch', '2027-03-02', '2027-03-04'], ['Gia công', '2027-03-05', '2027-03-06'],
    ['Hoàn thiện', '2027-03-07', '2027-03-08'], ['Giao hàng', '2027-03-09', '2027-03-09'], ['Lắp đặt', '2027-03-10', '2027-03-10']]);
  assert.deepEqual([g.tu, g.den, g.so_ngay], ['2027-02-20', '2027-03-12', 21]);
  assert.deepEqual(viTri(g, '2027-02-20', '2027-02-20'), { left: 0, width: 100 / 21 });
  assert.equal(nhanTruc(g).length, 21, '≤ 21 ngày: nhãn mọi ngày');
});

test('5.8 Gantt: trễ, chưa có ngày, không xem được nhật ký (bắt đầu chưa rõ)', () => {
  // chưa bàn giao SX: CRM chạy tới hôm nay
  const g1 = ganttDuAn({ deal: { ...deal, ngay_lap: null }, the: [], lich_su: lichSu }, '2027-03-05');
  assert.deepEqual([g1.hang[0].den, g1.hang[0].den_chua_ro, g1.hang[0].trang_thai], ['2027-03-05', true, 'dang']);
  assert.deepEqual(g1.moc7, [], 'chưa có ngày lắp: không có mốc 7 ngày');
  // qua ngày hoàn thiện mà SX chưa kết thúc → trễ; không có dòng tạo → dùng ngày tiếp nhận
  const g2 = ganttDuAn({ deal, the: [sx], lich_su: [] }, '2027-03-09');
  const s = g2.hang.find((x) => x.nhom === 'san_xuat');
  assert.deepEqual([s.tu, s.trang_thai], ['2027-03-02', 'tre']);
  assert.equal(g2.hang[0].tu_chua_ro, true, 'deal không có dòng tạo: thanh bắt đầu ở đầu trục');
  assert.equal(g2.hang[0].tu, g2.tu);
  // SX chưa tiếp nhận, không có ngày lắp → không có gì để vẽ
  const g3 = ganttDuAn({ deal: { ...deal, ngay_lap: null }, the: [{ ...sx, ngay_lap: null, tiep_nhan_luc: null }], lich_su: [] }, '2027-03-09');
  const s3 = g3.hang.find((x) => x.nhom === 'san_xuat');
  assert.deepEqual([s3.trang_thai, s3.ghi_chu], ['chua_ngay', 'Chưa có ngày lắp']);
  // kết thúc rồi: xong dù đã qua ngày cuối
  const g4 = ganttDuAn({ deal, the: [{ ...ld, ket_thuc_luc: '2027-03-11T09:00:00Z' }], lich_su: [] }, '2027-03-20');
  assert.equal(g4.hang.find((x) => x.nhom === 'ldvc').trang_thai, 'xong');
  assert.ok(nhanTruc(g4).every(({ ngay }) => new Date(`${ngay}T00:00:00Z`).getUTCDay() === 1) || g4.so_ngay <= 21);
});
