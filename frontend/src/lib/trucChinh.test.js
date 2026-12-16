// Chạy: node --test frontend/src/lib/trucChinh.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { changHienTai, trangThaiChang, xepLuoi } from './trucChinh.js';

test('chặng đang làm: có thẻ SX / LĐ theo chặng 7, chưa bàn giao theo cột deal, không cờ → Cọc', () => {
  assert.equal(changHienTai('san_xuat', 'hop_dong'), 'san_xuat');
  assert.equal(changHienTai('giao_lap', null), 'dang_lap');
  assert.equal(changHienTai('cho_ban_giao', 'dam_phan'), 'dam_phan');
  assert.equal(changHienTai('cho_ban_giao', null), 'coc');
  assert.equal(changHienTai('xong', null), 'hoan_thanh');
});

test('trạng thái chặng so với chặng đang làm; Hoàn thành thì mọi chặng xong', () => {
  assert.equal(trangThaiChang('coc', 'hop_dong'), 'xong');
  assert.equal(trangThaiChang('hop_dong', 'hop_dong'), 'dang');
  assert.equal(trangThaiChang('san_xuat', 'hop_dong'), 'chua');
  assert.equal(trangThaiChang('hoan_thanh', 'hoan_thanh'), 'xong');
});

test('xếp việc và vật tư vào ô; việc không suy được chặng vào chặng đang làm; đếm xong / tổng theo luồng', () => {
  const d = { viec: [
    { id: 'v1', tieu_de: 'Gửi báo giá', xong: true },
    { id: 'v2', tieu_de: 'Ký hợp đồng', xong: false, han: '2026-12-01' },
    { id: 'v3', tieu_de: 'Thu tiền phát sinh', xong: false, phat_sinh: true },
    { id: 'v4', tieu_de: 'Gia công', xong: false },
  ] };
  const truc = { chang_deal: null, viec: { v1: { chang: 'coc', luong: 'hua' }, v2: { chang: 'hop_dong', luong: 'hua' }, v3: { chang: null, luong: 'tien' }, v4: { chang: 'san_xuat', luong: 'lam' } },
    vat_tu: [{ id: 'y1', ten: 'Ván MDF', so_luong: '2', don_vi: 'tấm', trang_thai: 'da_ve', chang: 'san_xuat', the: 'sx1' }] };
  const { hien, o, dem } = xepLuoi(d, truc, 'san_xuat', '2026-12-15');
  assert.equal(hien, 'san_xuat');
  assert.deepEqual(o['hua:coc'].map((x) => x.id), ['v1']);
  assert.equal(o['hua:hop_dong'][0].tre, true, 'quá hạn chưa xong là trễ');
  assert.deepEqual(o['tien:san_xuat'].map((x) => x.id), ['v3'], 'không có chặng → chặng đang làm');
  assert.equal(o['mua:san_xuat'][0].ten, 'Ván MDF · 2 tấm');
  assert.equal(o['mua:san_xuat'][0].the, 'sx1', 'vật tư mang thẻ chứa nó (607) để mở thẻ');
  assert.deepEqual(dem, { hua: [1, 2], lam: [0, 1], tien: [0, 1], mua: [1, 1] });
});
