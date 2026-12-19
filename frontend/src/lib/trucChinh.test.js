// Chạy: node --test frontend/src/lib/trucChinh.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { changHienTai, trangThaiChang, vatTuTre, xepLuoi } from './trucChinh.js';

test('vật tư trễ (609): quá hẹn về, hẹn về sau ngày cần, quá ngày cần chưa có ngày về; đã về thì không trễ', () => {
  const hom = '2026-12-16';
  assert.equal(vatTuTre({ trang_thai: 'da_dat', ve_ngay: '2026-12-15', can_ngay: '2026-12-30' }, hom), 'qua_hen');
  assert.equal(vatTuTre({ trang_thai: 'da_dat', ve_ngay: '2026-12-20', can_ngay: '2026-12-18' }, hom), 'muon');
  assert.equal(vatTuTre({ trang_thai: 'cho_mua', ve_ngay: null, can_ngay: '2026-12-10' }, hom), 'chua_ve');
  assert.equal(vatTuTre({ trang_thai: 'da_dat', ve_ngay: '2026-12-18', can_ngay: '2026-12-20' }, hom), null, 'về kịp');
  assert.equal(vatTuTre({ trang_thai: 'cho_mua', ve_ngay: null, can_ngay: null }, hom), null, 'không có ngày nào → không đoán');
  assert.equal(vatTuTre({ trang_thai: 'da_ve', ve_ngay: '2026-12-01', can_ngay: '2026-11-30' }, hom), null, 'đã về');
  assert.equal(vatTuTre({ trang_thai: 'tam_dung', ve_ngay: null, can_ngay: '2026-12-01' }, hom), null, 'lệnh tạm dừng không báo trễ');
});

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

test('649: việc mẫu chờ chặng vào đúng ô, có cờ cho, không tính vào xong / tổng', () => {
  const d = { viec: [{ id: 'm1', tieu_de: 'Thu đợt cuối', xong: false }, { id: 'm2', tieu_de: 'Gửi hợp đồng', xong: false }] };
  const truc = { chang_deal: 'hop_dong', viec: { m1: { chang: 'cho_thu_tien', luong: 'tien', cho: true }, m2: { chang: 'hop_dong', luong: 'hua', cho: false } } };
  const { o, dem } = xepLuoi(d, truc, 'cho_ban_giao', '2026-12-19');
  assert.equal(o['tien:cho_thu_tien'][0].cho, true);
  assert.equal(o['hua:hop_dong'][0].cho, false);
  assert.deepEqual([dem.tien, dem.hua], [[0, 0], [0, 1]], 'việc chờ không vào số đếm');
});

test('650: thẻ dự án đặt đúng ô của lưới', async () => {
  const { viTriThe } = await import('./trucChinh.js');
  const d = { deal: { id: 'd', so: 1 }, the: [{ id: 's', module_ma: 'san_xuat' }, { id: 'l1', module_ma: 'ldvc' }, { id: 'l2', module_ma: 'ldvc', tiep_nhan_luc: '2026-12-01', ngay_giao: '2026-12-20' }] };
  const o = viTriThe(d, 'san_xuat');
  assert.deepEqual(Object.fromEntries(Object.entries(o).map(([k, v]) => [k, v.map((x) => x.id)])),
    { 'hua:chot_ban_ve': ['d'], 'lam:san_xuat': ['s'], 'lam:cho_giao': ['l1'], 'lam:dang_lap': ['l2'] });
  assert.deepEqual(Object.keys(viTriThe({ deal: { id: 'd', don_cho: { cong_ty: 'X' } }, the: [] }, 'hop_dong')), ['hua:hop_dong', 'lam:san_xuat'], 'đơn đang chờ ở ô Sản xuất');
});
