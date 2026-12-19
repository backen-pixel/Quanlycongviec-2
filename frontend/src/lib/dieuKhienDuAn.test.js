// Chạy: node --test frontend/src/lib/dieuKhienDuAn.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { doTre, lichSuGiaHan, mocHan, phatSinhSo, tinhTrang, vatTuSo, viecTheoThe, viecTiepTheo, ngayLapHienTai, hanGoc, loaiNhatKy, nguoiTrongDon } from './dieuKhienDuAn.js';

const NAY = '2026-12-02';
const deal = { id: 'd', module_ma: 'crm', mo_duoc: true, xem: true, ngay_lap: '2026-12-10', ket_thuc_luc: '2026-11-20' };
const sx = { id: 's', module_ma: 'san_xuat', mo_duoc: false, cong_ty: 'Xưởng A', ket_thuc_luc: null };
const v = (id, ban_ghi_id, them = {}) => ({ id, ban_ghi_id, xong: false, dang_chan: false, han: null, ...them });

test('việc tiếp theo: chặn trước, rồi quá hạn, rồi hạn gần; việc xong bỏ qua', () => {
  const d = { viec: [v(1, 'd', { han: '2026-12-05' }), v(2, 'd', { han: '2026-11-30' }), v(3, 'd', { dang_chan: true }), v(4, 'd', { xong: true, dang_chan: true })] };
  assert.equal(viecTiepTheo(d, NAY).id, 3);
  d.viec.splice(2, 1);
  assert.equal(viecTiepTheo(d, NAY).id, 2);
  assert.equal(viecTiepTheo({ viec: [v(5, 'd', { xong: true })] }, NAY), null);
});

test('tình trạng: đang sản xuất thì thẻ xưởng đang giữ (dù chỉ tóm tắt); chưa có thẻ lắp sau sản xuất thì deal giữ', () => {
  const t = tinhTrang({ deal, the: [sx], viec: [] }, NAY);
  assert.equal(t.db.chang, 'san_xuat');
  assert.equal(t.giu, sx);
  const xong = { ...sx, ket_thuc_luc: '2026-12-01' };
  assert.equal(tinhTrang({ deal: { ...deal, ket_thuc_luc: null }, the: [xong], viec: [] }, NAY).giu.id, 'd');
});

test('việc theo thẻ: thẻ chỉ tóm tắt có xem = false và không đếm việc', () => {
  const d = { deal, the: [sx], viec: [v(1, 'd', { xong: true }), v(2, 'd', { dang_chan: true, han: '2026-12-01' })] };
  const [a, b] = viecTheoThe(d, NAY);
  assert.deepEqual([a.xem, a.tong, a.xong, a.chan, a.qua_han], [true, 2, 1, 1, 1]);
  assert.deepEqual([b.xem, b.tong], [false, 0]);
});

test('phát sinh: mở = việc chưa xong; có phí đếm cả hai kiểu; ảnh hưởng hạn chỉ sổ có số ngày', () => {
  const ps = [{ kieu: 'viec', id: 1, xong: false, co_phi: true }, { kieu: 'viec', id: 2, xong: true }, { kieu: 'so', id: 'a', co_phi: true }, { kieu: 'so', id: 'b' }];
  assert.deepEqual(phatSinhSo(ps, { a: 3 }), { mo: 1, co_phi: 2, anh_huong_han: 1, so_ngay: 3 });
  assert.deepEqual(phatSinhSo([]), { mo: 0, co_phi: 0, anh_huong_han: 0, so_ngay: 0 });
});

test('vật tư: đếm theo trạng thái, huỷ không tính', () => {
  assert.deepEqual(vatTuSo([{ trang_thai: 'cho_mua' }, { trang_thai: 'da_ve' }, { trang_thai: 'da_ve' }, { trang_thai: 'huy' }]), { cho_mua: 1, da_dat: 0, da_ve: 2 });
});

test('lịch sử gia hạn: tách kiểu + bên gây trễ từ lý do 405; dòng không đổi hạn bỏ qua', () => {
  const ls = lichSuGiaHan([
    { luc: 't1', ban_ghi_id: 's', han_cu: '2026-12-01', han_moi: '2026-12-04', ly_do: 'Gia hạn (khách): Đề nghị của A: Khách đổi màu cánh', nguoi: 'B' },
    { luc: 't2', ban_ghi_id: 'd', han_cu: null, han_moi: '2026-12-01', ly_do: null },
    { luc: 't3', ban_ghi_id: 'd', loai: 'buoc' },
  ]);
  assert.equal(ls.length, 2);
  assert.deepEqual([ls[0].kieu, ls[0].ben, ls[0].ly_do], ['Gia hạn', 'khach', 'Đề nghị của A: Khách đổi màu cánh']);
  assert.deepEqual([ls[1].kieu, ls[1].ben, ls[1].ly_do], [null, null, null]);
});

test('độ trễ: trễ / hôm nay / sắp tới ≤ 3 ngày / còn xa / xong / chưa có ngày', () => {
  assert.deepEqual([doTre('2026-11-30', false, NAY), doTre(NAY, false, NAY), doTre('2026-12-05', false, NAY), doTre('2026-12-09', false, NAY)],
    [['Trễ 2 ngày', 'do'], ['Hôm nay', 'vang'], ['Còn 3 ngày', 'vang'], ['Còn 7 ngày', 'xanh']]);
  assert.deepEqual(doTre('2026-11-01', true, NAY), ['Đã xong', 'xanh']);
  assert.deepEqual(doTre(null, false, NAY), ['Chưa có ngày', 'xam']);
});

test('mốc hạn: không xem được deal thì hạn chốt khách cần quyền; hoàn thiện = lắp − 2; chưa có thẻ lắp thì ghi rõ', () => {
  const m = mocHan({ deal, the: [{ ...sx, ngay_lap: null }] }, null);
  assert.equal(m[0].can_quyen, true);
  assert.deepEqual([m[1].ngay, m[1].xong], ['2026-12-08', false]);
  assert.equal(m[2].ghi, 'Chưa bàn giao lắp đặt');
  assert.equal(m[3].ngay, '2026-12-10');
  const k = mocHan({ deal, the: [] }, [{ han: '2026-12-01', xong_luc: 'x' }, { han: '2026-12-03', xong_luc: null, qua_han: false }])[0];
  assert.deepEqual([k.ngay, k.xong, k.ghi], ['2026-12-03', false, '1 / 2 đã chốt']);
});

test('ngày lắp hiện tại: muộn nhất còn mở, đếm lần lắp; thẻ đã xong bỏ qua; không có thẻ thì ngày deal', () => {
  const deal = { ngay_lap: '2026-12-14' };
  const the = [{ module_ma: 'ldvc', ngay_lap: '2026-12-19' }, { module_ma: 'san_xuat', ngay_lap: '2026-12-14' },
    { module_ma: 'san_xuat', ngay_lap: '2026-12-21', lap_rieng: true }, { module_ma: 'san_xuat', ngay_lap: '2026-12-30', ket_thuc_luc: 'x' }];
  assert.deepEqual(ngayLapHienTai({ deal, the }), { ngay: '2026-12-21', so_lan: 2 });
  assert.deepEqual(ngayLapHienTai({ deal, the: [] }), { ngay: '2026-12-14', so_lan: 1 });
  assert.equal(ngayLapHienTai({ deal: {}, the: [] }), null);
});

test('hạn gốc: hạn cũ của lần đổi sớm nhất; đặt lần đầu thì là hạn đó; không có nhật ký hạn → null', () => {
  const ls = [
    { ban_ghi_id: 'a', luc: '2026-12-10T02:00:00Z', han_cu: '2026-12-20', han_moi: '2026-12-22' },
    { ban_ghi_id: 'a', luc: '2026-12-01T02:00:00Z', han_cu: null, han_moi: '2026-12-17' },
    { ban_ghi_id: 'a', luc: '2026-12-05T02:00:00Z', han_cu: '2026-12-17', han_moi: '2026-12-20' },
    { ban_ghi_id: 'b', luc: '2026-12-03T02:00:00Z', han_cu: '2026-12-09', han_moi: '2026-12-12' },
    { ban_ghi_id: 'c', luc: '2026-12-03T02:00:00Z', han_cu: null, han_moi: null },
  ];
  assert.deepEqual(hanGoc(ls, 'a'), { goc: '2026-12-17', so_lan: 2 });
  assert.deepEqual(hanGoc(ls, 'b'), { goc: '2026-12-09', so_lan: 1 });
  assert.equal(hanGoc(ls, 'c'), null);
});

test('người trong đơn: gộp theo người qua các thẻ, đếm việc mở / quá hạn trong đơn, quá hạn lên đầu', () => {
  const d = { thanh_vien: [
    { id: 'n1', ho_ten: 'An', ban_ghi_id: 'dl', vai: 'phu_trach' }, { id: 'n1', ho_ten: 'An', ban_ghi_id: 'sx', vai: 'theo_doi' },
    { id: 'n2', ho_ten: 'Bình', ban_ghi_id: 'sx', vai: 'phu_trach' }],
    viec: [{ nguoi_lam: 'An', xong: false, han: '2027-01-01' }, { nguoi_lam: 'An', xong: true, han: '2026-01-01' },
      { nguoi_lam: 'Bình', xong: false, han: '2026-12-01' }, { nguoi_lam: 'Bình', xong: false }] };
  const ds = nguoiTrongDon(d, '2026-12-17');
  assert.deepEqual(ds.map((p) => [p.ho_ten, p.vai.length, p.mo, p.qua_han]), [['Bình', 1, 2, 1], ['An', 2, 1, 0]]);
});

test('loại nhật ký để lọc', () => {
  assert.deepEqual([{ loai: 'tao' }, { loai: 'buoc' }, { loai: 'nguoi' }, { loai: 'sua', phu_trach_moi: 'An' }, { loai: 'sua', han_cu: '2026-12-01', han_moi: '2026-12-02' }, { loai: 'sua' }].map(loaiNhatKy),
    ['tao', 'buoc', 'nguoi', 'nguoi', 'han', 'khac']);
});
