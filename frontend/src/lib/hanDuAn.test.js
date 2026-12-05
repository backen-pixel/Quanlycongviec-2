import test from 'node:test';
import assert from 'node:assert';
import { benCua, demTheoBen, docLyDo, mocXuong, nhomHan, soNgay } from './hanDuAn.js';

test('mốc xưởng: ngày hoàn thiện + ngày lắp của thẻ đang mở, trong kỳ', () => {
  const the = [{ id: 'a', so: 1, tieu_de: 'A', ngay_xong_kh: '2026-12-06', ngay_lap: '2026-12-08', phu_trach: 'X' },
    { id: 'b', so: 2, tieu_de: 'B', ngay_xong_kh: '2026-12-20', ngay_lap: null },
    { id: 'c', so: 3, tieu_de: 'C', ngay_xong_kh: '2026-12-01', ket_thuc: true }];
  const m = mocXuong(the, '2026-12-12', [{ ban_ghi_id: 'a', cua_toi: true }]);
  assert.deepStrictEqual(m.map((x) => [x.loai, x.ban_ghi_id, x.ngay, x.cua_toi]), [['hoan_thien', 'a', '2026-12-06', true], ['ngay_lap', 'a', '2026-12-08', true]]);
  assert.deepStrictEqual(mocXuong(null, '2026-12-12'), []);
});

test('số ngày giữa hai ngày, qua tháng', () => {
  assert.strictEqual(soNgay('2026-11-28', '2026-12-05'), 7);
  assert.strictEqual(soNgay('2026-12-05', '2026-12-01'), -4);
  assert.strictEqual(soNgay(null, '2026-12-01'), null);
});

test('nhóm mốc theo hôm nay', () => {
  const n = nhomHan([{ ngay: '2026-12-01' }, { ngay: '2026-12-02' }, { ngay: '2026-12-09' }, { ngay: '2026-11-20' }], '2026-12-02');
  assert.deepStrictEqual([n.qua_han.length, n.hom_nay.length, n.sap_toi.length], [2, 1, 1]);
});

test('đọc lý do dạng 405 / 416', () => {
  assert.deepStrictEqual(docLyDo('Gia hạn (khách): Đề nghị của A: Khách đổi màu'), { loai: 'Gia hạn', ben: 'khach', noiDung: 'Đề nghị của A: Khách đổi màu' });
  assert.deepStrictEqual(docLyDo('Dời ngày lắp (bên thứ ba): Xe hỏng'), { loai: 'Dời ngày lắp', ben: 'ben_thu_ba', noiDung: 'Xe hỏng' });
  assert.deepStrictEqual(docLyDo('Kéo sớm hạn: Xong sớm'), { loai: 'Kéo sớm hạn', ben: null, noiDung: 'Xong sớm' });
  assert.deepStrictEqual(docLyDo('Gia hạn: ghi trước 405'), { loai: 'Gia hạn', ben: null, noiDung: 'ghi trước 405' });
});

test('đếm theo bên gây trễ: bỏ lần kéo sớm, cộng số ngày dời', () => {
  const ds = [
    { ly_do: 'Gia hạn (khách): a', tu: '2026-12-01', sang: '2026-12-04' },
    { ly_do: 'Dời ngày lắp (khách): b', tu: '2026-12-10', sang: '2026-12-12' },
    { ly_do: 'Gia hạn (nội bộ): c', tu: '2026-12-01', sang: '2026-12-02' },
    { ly_do: 'Bỏ hạn (bên thứ ba): d', tu: '2026-12-01', sang: null },
    { ly_do: 'Gia hạn: e', tu: '2026-12-01', sang: '2026-12-03' },
    { ly_do: 'Kéo sớm hạn: f', tu: '2026-12-05', sang: '2026-12-01' },
  ];
  const d = demTheoBen(ds);
  assert.deepStrictEqual(d.khach, { lan: 2, ngay: 5 });
  assert.deepStrictEqual(d.noi_bo, { lan: 1, ngay: 1 });
  assert.deepStrictEqual(d.ben_thu_ba, { lan: 1, ngay: 0 });
  assert.deepStrictEqual(d.khong_ghi, { lan: 1, ngay: 2 });
  assert.strictEqual(benCua(ds[5]), null);
  assert.strictEqual(benCua(ds[4]), 'khong_ghi');
});
