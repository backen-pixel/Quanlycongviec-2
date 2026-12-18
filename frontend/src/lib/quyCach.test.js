// Chạy: node --test frontend/src/lib/quyCach.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { apQuyCach, ghepQuyCach, tinhHeSo, thieuBatBuoc, lamSachGt, soQc, maTuNhan } from './quyCach.js';

const TU_BEP = {
  truong: [
    { ma: 'ngang', nhan: 'Ngang', kieu: 'so', don_vi: 'mm', bat_buoc: true },
    { ma: 'cao', nhan: 'Cao', kieu: 'so', don_vi: 'mm', bat_buoc: true },
    { ma: 'sau', nhan: 'Sâu', kieu: 'so', don_vi: 'mm' },
    { ma: 'thung', nhan: 'Thùng', kieu: 'chon', lua_chon: ['MDF chống ẩm', 'Nhựa Picomat'] },
    { ma: 'mau', nhan: 'Màu', kieu: 'chu', bat_buoc: true },
  ],
  he_so: { kieu: 'm2', a: 'ngang', b: 'cao' },
};

test('[QC-X6] ghép chữ: số liền nhau cùng đơn vị ghi đơn vị một lần; phần khác nối ·; bỏ ô trống', () => {
  assert.equal(ghepQuyCach(TU_BEP, { ngang: 3650, cao: 720, sau: 560, thung: 'MDF chống ẩm', mau: 'Trắng sứ' }),
    'Ngang 3650 × Cao 720 × Sâu 560 mm · Thùng MDF chống ẩm · Màu Trắng sứ');
  assert.equal(ghepQuyCach(TU_BEP, { ngang: 3650, sau: '', mau: ' Xám ' }), 'Ngang 3650 mm · Màu Xám');
  assert.equal(ghepQuyCach(TU_BEP, {}), '');
  assert.equal(ghepQuyCach(null, { a: 1 }), '');
});

test('[QC-X6] ghép chữ: khác đơn vị tách loạt; cắt 200 ký tự', () => {
  const m = { truong: [{ ma: 'a', nhan: 'Dài', kieu: 'so', don_vi: 'mm' }, { ma: 'b', nhan: 'Dày', kieu: 'so', don_vi: 'li' }, { ma: 'c', nhan: 'SL cánh', kieu: 'so' }] };
  assert.equal(ghepQuyCach(m, { a: 3000, b: 18, c: 4 }), 'Dài 3000 mm · Dày 18 li · SL cánh 4');
  assert.equal(ghepQuyCach({ truong: [{ ma: 'x', nhan: 'X', kieu: 'chu' }] }, { x: 'a'.repeat(300) }).length, 200);
});

test('[QC-X6] hệ số: m², m dài, cái, thiếu số đo', () => {
  assert.equal(tinhHeSo(TU_BEP, { ngang: 3650, cao: 720 }), 2.628);
  assert.equal(tinhHeSo(TU_BEP, { ngang: '3650', cao: '720,5' }), 2.629825);
  assert.equal(tinhHeSo(TU_BEP, { ngang: 3650 }), null);
  assert.equal(tinhHeSo(TU_BEP, { ngang: 0, cao: 720 }), null);
  assert.equal(tinhHeSo({ ...TU_BEP, he_so: { kieu: 'm_dai', a: 'ngang' } }, { ngang: 3650 }), 3.65);
  assert.equal(tinhHeSo({ ...TU_BEP, he_so: { kieu: 'cai' } }, { ngang: 3650, cao: 720 }), null);
  assert.equal(tinhHeSo({ truong: [] }, {}), null);
});

test('[QC-X6] thiếu trường bắt buộc', () => {
  assert.deepEqual(thieuBatBuoc(TU_BEP, { ngang: 1 }), ['Cao', 'Màu']);
  assert.deepEqual(thieuBatBuoc(TU_BEP, { ngang: 1, cao: 2, mau: 'X' }), []);
});

test('[QC-X11] áp theo mẫu: hệ số không đổi thì giữ khoá thành tiền; đổi thì bỏ khoá', () => {
  const d = { ten: 'Tủ', he_so: 2.628, thanh_tien_khoa: 9000000, quy_cach: 'cũ' };
  assert.equal(apQuyCach(d, { quy_cach: 'Ngang 3650 × Cao 720 mm', he_so: 2.628 }).thanh_tien_khoa, 9000000);
  assert.equal(apQuyCach(d, { quy_cach: 'Màu Xám' }).thanh_tien_khoa, 9000000);
  assert.equal(apQuyCach({ ...d, he_so: '2.628' }, { he_so: 2.628 }).thanh_tien_khoa, 9000000);
  assert.equal(apQuyCach({ ...d, he_so: '' }, { he_so: 1 }).thanh_tien_khoa, 9000000);
  const doi = apQuyCach(d, { quy_cach: 'Ngang 4000 × Cao 720 mm', he_so: 2.88 });
  assert.equal(doi.thanh_tien_khoa, null);
  assert.equal(doi.he_so, 2.88);
  assert.equal(doi.quy_cach, 'Ngang 4000 × Cao 720 mm');
});

test('làm sạch giá trị: bỏ rỗng / ngoài mẫu, ô số thành số', () => {
  assert.deepEqual(lamSachGt(TU_BEP, { ngang: '3650', cao: '', la: 'x', mau: ' Trắng ' }), { ngang: 3650, mau: 'Trắng' });
  assert.deepEqual(lamSachGt(TU_BEP, { ngang: 'khoảng 3m' }), { ngang: 'khoảng 3m' });
});

test('soQc, maTuNhan', () => {
  assert.equal(soQc('2,5'), 2.5);
  assert.equal(soQc('3m'), null);
  assert.equal(maTuNhan('Chiều cao (mm)'), 'chieu_cao_mm');
  assert.equal(maTuNhan('Đế đá'), 'de_da');
  assert.equal(maTuNhan('!!!'), 'truong');
});
