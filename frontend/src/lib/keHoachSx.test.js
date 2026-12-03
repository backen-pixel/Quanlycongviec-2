// Chạy: node --test frontend/src/lib/keHoachSx.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { demNgayLamViec, lichCongDoan, lichLui, luiNgayLam, mocHanThe, ngayTiepNhan, quyDinh7Ngay } from './keHoachSx.js';

test('280 quy định 7 ngày: sớm nhất = tiếp nhận + 6, hoàn thành = lắp − 2, qua tháng', () => {
  const q = quyDinh7Ngay('2027-03-03', '2027-02-25');
  assert.equal(q.somNhat, '2027-03-03');
  assert.equal(q.du, true);
  assert.equal(q.hoanThanh, '2027-03-01');
  assert.deepEqual(q.buoc.map((b) => [b.ten, b.tu, b.den]), [
    ['Kế hoạch', '2027-02-25', '2027-02-25'], ['Gia công', '2027-02-26', '2027-02-27'],
    ['Hoàn thiện', '2027-02-28', '2027-03-01'], ['Giao hàng', '2027-03-02', '2027-03-02'], ['Lắp đặt', '2027-03-03', '2027-03-03']]);
  assert.equal(quyDinh7Ngay('2027-03-02', '2027-02-25').du, false, 'thiếu 1 ngày');
  assert.equal(quyDinh7Ngay('', '2027-02-25').du, null, 'chưa có ngày lắp');
});

test('279 ngày làm việc + ngày tiếp nhận dự kiến (bỏ Chủ nhật, ngày lễ)', () => {
  // 2027-03-07 là Chủ nhật; 2027-03-10 là ngày lễ thử
  const lv = (d) => (new Date(`${d}T00:00`).getDay() === 0 || d === '2027-03-10' ? 0 : 1);
  assert.equal(demNgayLamViec('2027-03-05', '2027-03-12', lv), 5, 'T6 → T6 tuần sau: bỏ CN + lễ');
  assert.equal(demNgayLamViec('2027-03-12', '2027-03-05', lv), -5);
  assert.equal(demNgayLamViec('2027-03-05', '2027-03-05', lv), 0);
  assert.equal(ngayTiepNhan('2027-03-05', 9, lv), '2027-03-05', 'trước 12h: hôm đó');
  assert.equal(ngayTiepNhan('2027-03-06', 15, lv), '2027-03-08', 'thứ Bảy chiều → qua Chủ nhật → thứ Hai');
  assert.equal(ngayTiepNhan('2027-03-09', 13, lv), '2027-03-11', 'hôm sau là lễ → ngày kế');
});

test('lịch công đoạn của thẻ: cột qua = xong, đang đứng tô, hạn qua mà chưa tới = trễ', () => {
  const buoc = [{ id: 'a', ten: 'Tiếp nhận', so_ngay_truoc_lap: 10 }, { id: 'b', ten: 'Gia công', so_ngay_truoc_lap: 6 },
    { id: 'c', ten: 'QC', so_ngay_truoc_lap: null }, { id: 'd', ten: 'Đóng gói', so_ngay_truoc_lap: 1 }];
  const r = lichCongDoan(buoc, 'b', '2027-03-20', '2027-03-15');
  assert.deepEqual(r.map((x) => [x.id, x.ngay, x.xong, x.dang, x.tre]), [
    ['a', '2027-03-10', true, false, false],
    ['b', '2027-03-14', false, true, true],
    ['d', '2027-03-19', false, false, false],
  ]);
});

test('lịch lùi từ ngày lắp: bỏ cột chưa cài số ngày, đánh dấu hạn đã qua', () => {
  const buoc = [{ ten: 'Tiếp nhận', so_ngay_truoc_lap: 10 }, { ten: 'Duyệt', so_ngay_truoc_lap: null }, { ten: 'Gia công', so_ngay_truoc_lap: 4 }, { ten: 'Đóng gói', so_ngay_truoc_lap: 0 }];
  assert.deepEqual(lichLui(buoc, '2027-03-05', '2027-02-24').map(({ id: _, ...x }) => x), [
    { ten: 'Tiếp nhận', so_ngay: 10, ngay: '2027-02-23', daQua: true },
    { ten: 'Gia công', so_ngay: 4, ngay: '2027-03-01', daQua: false },
    { ten: 'Đóng gói', so_ngay: 0, ngay: '2027-03-05', daQua: false },
  ]);
  assert.deepEqual(lichLui(buoc, '', '2027-02-24'), [], 'chưa có ngày lắp');
});

test('dải mốc hạn thẻ SX: hạn cột theo ngày lắp, cột chưa cài số ngày không đưa hạn cũ ra, xưởng xong sau lắp − 2', () => {
  const the = { ngay_lap: '2027-03-10', gio_lap: '08:00', so_ngay_lap: 2, han_chot: '2027-03-01', ket_thuc_luc: null };
  const lenh = { ngay_xong_kh: '2027-03-09', lap_dat: { ngay_giao: '2027-03-09', gio_giao: '07:30' } };
  const [cot, xong, lay, lap] = mocHanThe(the, { ten: 'Gia công', so_ngay_truoc_lap: 5 }, lenh, true, '2027-03-04');
  assert.deepEqual([cot.ten, cot.ngay, cot.n, cot.hanCu], ['Gia công', '2027-03-05', 1, '2027-03-01'], 'hạn cột = lắp − 5; hạn thẻ khác thì báo');
  assert.deepEqual([xong.ngay, xong.n, xong.sauHoanThien], ['2027-03-09', 5, true], 'xưởng xong 09 > lắp − 2 = 08');
  assert.deepEqual([lay.ngay, lay.gio, lay.chuaDonVi], ['2027-03-09', '07:30', false]);
  assert.deepEqual([lap.ngay, lap.gio, lap.soNgay, lap.n], ['2027-03-10', '08:00', 2, 6]);

  const chua = mocHanThe(the, { ten: 'Duyệt', so_ngay_truoc_lap: null }, { ngay_xong_kh: null, lap_dat: null }, true, '2027-03-04');
  assert.deepEqual([chua[0].ngay, chua[0].chuaKeHoach, chua[0].hanCu], [null, true, '2027-03-01'], 'cột chưa cài: không có hạn theo kế hoạch');
  assert.equal(chua[2].chuaDonVi, true, 'chưa có thẻ Lắp đặt');

  const ld = mocHanThe({ ...the, ngay_lap: null, ngay_giao: '2027-03-03', ket_thuc_luc: '2027-03-03T10:00:00Z' }, null, null, false, '2027-03-04');
  assert.equal(ld.length, 3, 'thẻ Lắp đặt không có mốc xưởng xong');
  assert.deepEqual([ld[0].ngay, ld[0].n, ld[1].ngay, ld[1].n], ['2027-03-01', null, '2027-03-03', null], 'chưa có ngày lắp: hạn thẻ như cũ; thẻ kết thúc thì không đếm');
});

test('466 hoàn thiện lùi ngày nghỉ; hạn cột thẻ SX theo ngày hoàn thiện', () => {
  // lịch thử: Chủ nhật nghỉ, 2027-09-02 / 03 lễ
  const lv = (d) => (new Date(`${d}T00:00`).getDay() === 0 || d === '2027-09-02' || d === '2027-09-03' ? 0 : 1);
  assert.equal(luiNgayLam('2027-06-13', lv), '2027-06-12', 'CN → T7');
  assert.equal(luiNgayLam('2027-09-03', lv), '2027-09-01', 'qua hai ngày lễ');
  assert.equal(luiNgayLam('2027-06-13', null), '2027-06-13', 'chưa có lịch: giữ ngày');
  const q = quyDinh7Ngay('2027-06-15', null, lv);
  assert.equal(q.hoanThanh, '2027-06-12');
  assert.deepEqual(q.buoc.find((b) => b.ten === 'Hoàn thiện'), { ten: 'Hoàn thiện', tu: '2027-06-12', den: '2027-06-12' });
  assert.equal(quyDinh7Ngay('2027-06-15', null).hoanThanh, '2027-06-13', 'không truyền lịch: như cũ');

  const the = { ngay_lap: '2027-06-15', han_chot: '2027-06-12', ket_thuc_luc: null };
  const [cot] = mocHanThe(the, { ten: 'Tiếp nhận', so_ngay_truoc_lap: null }, { ngay_xong_kh: '2027-06-12', lap_dat: null }, true, '2027-06-01');
  assert.deepEqual([cot.ngay, cot.chuaKeHoach], ['2027-06-12', undefined], 'hạn cột = hoàn thiện → đưa ra như hạn đúng');
  const [cu] = mocHanThe({ ...the, han_chot: '2026-12-05' }, { ten: 'Tiếp nhận', so_ngay_truoc_lap: null }, { ngay_xong_kh: '2027-06-12', lap_dat: null }, true, '2027-06-01');
  assert.deepEqual([cu.ngay, cu.chuaKeHoach, cu.hanCu], [null, true, '2026-12-05'], 'thẻ cũ chép hạn deal: vẫn báo hạn cũ');
});
