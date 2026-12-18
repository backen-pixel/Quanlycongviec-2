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

test('Gantt theo chặng: vùng ngày suy từ các thanh, việc nằm ở hàng chặng của nó, hạn ngoài vùng bị đánh dấu', async () => {
  const { vungChang, hangChang } = await import('./ganttDuAn.js');
  const { xepLuoi } = await import('./trucChinh.js');
  const viec = [{ id: 'v1', ban_ghi_id: 's', tieu_de: 'Cắt ván', xong: false, han: '2027-03-04' }, { id: 'v2', ban_ghi_id: 's', tieu_de: 'Dán cạnh', xong: true, han: '2027-03-04' },
    { id: 'v3', ban_ghi_id: 's', tieu_de: 'Đóng gói', xong: false, han: '2027-03-20' }, { id: 'v4', ban_ghi_id: 's', tieu_de: 'Chưa hạn', xong: false, han: null },
    { id: 'v5', ban_ghi_id: 'd', tieu_de: 'Ký hợp đồng', xong: true, han: '2027-02-25' }];
  const d = { deal, the: [sx, ld], lich_su: lichSu, viec };
  const g = ganttDuAn(d, '2027-03-05');
  assert.equal(g.den, '2027-03-21', 'trục kéo tới hạn việc xa nhất + 1');
  assert.deepEqual(vungChang(g).map((v) => [v.ma, v.tu, v.den]), [['truoc', '2027-02-21', '2027-02-28'], ['san_xuat', '2027-03-01', '2027-03-08'], ['dang_lap', '2027-03-09', '2027-03-11']],
    'ngày bàn giao 01/03 thuộc Sản xuất; hoàn thiện 08/03 liền lấy hàng 09/03 nên không có vùng Chờ giao');
  const sxc = { chang: 'san_xuat', luong: 'lam' };
  const hc = hangChang(g, xepLuoi(d, { chang_deal: 'chot_ban_ve', viec: { v1: sxc, v2: sxc, v3: sxc, v4: sxc, v5: { chang: 'hop_dong', luong: 'hua' } }, vat_tu: [{ id: 'y', ten: 'Ván', so_luong: 2, trang_thai: 'cho_mua', chang: 'san_xuat' }] }, 'san_xuat', '2027-03-05'));
  assert.deepEqual(hc.map((c) => [c.ma, c.vung?.ma, c.so, c.chua_han]), [['hop_dong', 'truoc', 1, 0], ['san_xuat', 'san_xuat', 4, 1]], 'vật tư không tính là việc');
  assert.deepEqual(hc[1].moc.map((m) => [m.han, m.ds.length, m.xong, m.tre, m.ngoai]), [['2027-03-04', 2, false, true, false], ['2027-03-20', 1, false, false, true]]);
  // khoảng trống giữa hoàn thiện và lấy hàng → vùng Chờ giao
  const g2 = ganttDuAn({ deal, the: [sx, { ...ld, ngay_giao: '2027-03-10', ngay_lap: '2027-03-12' }], lich_su: lichSu }, '2027-03-05');
  assert.deepEqual(vungChang(g2).find((v) => v.ma === 'cho_giao'), { ma: 'cho_giao', ten: 'Chờ giao', tu: '2027-03-09', den: '2027-03-09' });
  // xưởng còn một thẻ (phát sinh) xong sau ngày lấy hàng: vùng Sản xuất dừng trước vùng Đang lắp, không chồng
  const g3 = ganttDuAn({ deal, the: [sx, { ...sx, id: 's2', ngay_lap: '2027-03-14' }, ld], lich_su: lichSu }, '2027-03-05');
  assert.deepEqual(vungChang(g3).map((v) => [v.ma, v.tu, v.den]), [['truoc', '2027-02-21', '2027-02-28'], ['san_xuat', '2027-03-01', '2027-03-08'], ['dang_lap', '2027-03-09', '2027-03-11']]);
});
