// Chạy: node --test frontend/src/lib/duAn.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { CHANG_DU_AN, NHOM_HAN, changCua, demDuBao, gomNhom, nhanDuBao, nhomHan, phanTram } from './duAn.js';

const ds = [
  { id: 1, chang: 'san_xuat', du_bao: 'tre', so_ngay: 2, han_dang_chay: '2026-11-28', tien_do: { xong: 3, tong: 5 } },
  { id: 2, chang: 'san_xuat', du_bao: 'nguy_co', so_ngay: 3, han_dang_chay: '2026-12-03', tien_do: { xong: 0, tong: 0 } },
  { id: 3, chang: 'ldvc', du_bao: 'dung', so_ngay: 10, han_dang_chay: '2026-12-10' },
  { id: 4, chang: 'san_xuat', du_bao: 'chua_han', so_ngay: null, han_dang_chay: null },
  { id: 5, chang: 'xong', du_bao: null },
  { id: 6, chang: 'ldvc', du_bao: 'nguy_co', so_ngay: 0, han_dang_chay: '2026-11-30' },
];

test('đếm dự báo: chỉ dự án đang chạy, chưa có hạn không tính là đúng tiến độ', () => {
  assert.deepEqual(demDuBao(ds), { dang_chay: 5, dung: 1, nguy_co: 2, tre: 1, chua_han: 1 });
});

test('% tiến độ: việc xong / tổng; chưa có việc thì không có số', () => {
  assert.equal(phanTram(ds[0]), 60);
  assert.equal(phanTram(ds[1]), null);
  assert.equal(phanTram(ds[2]), null);
});

test('nhãn dự báo', () => {
  assert.deepEqual(ds.map((p) => nhanDuBao(p)[0]),
    ['Trễ 2 ngày', 'Nguy cơ · còn 3 ngày', 'Đúng tiến độ', 'Chưa có hạn', 'Đã xong', 'Nguy cơ · hạn hôm nay']);
  assert.equal(nhanDuBao(ds[0])[1], 'do');
});

test('nhóm theo hạn: tuần từ thứ Hai tới Chủ nhật (30/11/2026 là thứ Hai)', () => {
  const nay = '2026-11-30';
  assert.deepEqual(['2026-11-29', nay, '2026-12-01', '2026-12-06', '2026-12-07', '2026-12-13', '2026-12-14', null].map((h) => nhomHan(h, nay)),
    ['qua', 'hom_nay', 'tuan_nay', 'tuan_nay', 'tuan_sau', 'tuan_sau', 'sau', 'chua']);
  assert.equal(nhomHan('2026-12-07', '2026-12-06'), 'tuan_sau');   // Chủ nhật: tuần này đã hết
});

test('gom nhóm: Kanban theo chặng và theo hạn, giữ cả nhóm trống', () => {
  assert.deepEqual(gomNhom(ds, CHANG_DU_AN, changCua).map(([ma, , x]) => [ma, x.map((p) => p.id)]),
    [['crm', []], ['san_xuat', [1, 2, 4]], ['ldvc', [3, 6]], ['xong', [5]]]);
  assert.deepEqual(gomNhom(ds.filter((p) => p.chang !== 'xong'), NHOM_HAN, (p) => nhomHan(p.han_dang_chay, '2026-11-30')).map(([, , x]) => x.length), [1, 1, 1, 1, 0, 1]);
});

test('CSDL chưa có khoá mới: dự án còn mở vào chặng Chốt, đã đóng vào Xong', () => {
  assert.equal(changCua({ dang_chay: true }), 'crm');
  assert.equal(changCua({ dang_chay: false }), 'xong');
  assert.equal(nhanDuBao({ dang_chay: true })[0], 'Đang chạy');
});
