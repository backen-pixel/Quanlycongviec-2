// 602 (T-454 PR-3, soát vòng 1): danh mục chỉ trả khoá gia_von cho người có quyền xem giá vốn. Dòng thêm từ danh mục khi không có
// quyền thì không có khoá gia_von; màn sửa đơn / hoá đơn (HopSuaChungTu → PUT /chung-tu/:id → sua_chung_tu) phải KHÔNG gửi khoá đó
// (sua_chung_tu tự lấy giá vốn hàng hoá), còn dòng có khoá (kể cả null cố ý) thì gửi nguyên — 599:395
// "case when v ? 'gia_von' then ... else h.gia_von end". Hàm dựng dòng ở frontend/src/lib/dongChungTu.js (module ES, nạp bằng import()).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

const WEB = path.join(__dirname, '../../frontend/src');
const nap = () => import(pathToFileURL(path.join(WEB, 'lib/dongChungTu.js')).href);
const hangKhongVon = { hang_hoa_id: 'h1', ma: 'A1', ten: 'Tủ bếp dưới', don_vi: 'm', so_luong: 1, don_gia: 2000000, chiet_khau: 0, thue: 0, he_so: 1, nhom: null };

test('sửa chứng từ: dòng thêm từ danh mục không có khoá gia_von → không gửi khoá gia_von (máy chủ lấy giá vốn hàng hoá)', async () => {
  const { dongSuaChungTu } = await nap();
  const g = dongSuaChungTu(hangKhongVon);
  assert.equal('gia_von' in g, false, `không được gửi khoá gia_von, đang gửi ${JSON.stringify(g.gia_von)}`);
  assert.equal(JSON.stringify(g).includes('gia_von'), false, 'JSON gửi đi không có "gia_von"');
});

test('sửa chứng từ: dòng có khoá gia_von gửi đúng giá trị; null / rỗng cố ý → gửi null', async () => {
  const { dongSuaChungTu } = await nap();
  assert.equal(dongSuaChungTu({ ...hangKhongVon, gia_von: 1200000 }).gia_von, 1200000);
  assert.equal(dongSuaChungTu({ ...hangKhongVon, gia_von: '1200000' }).gia_von, 1200000);
  const n = dongSuaChungTu({ ...hangKhongVon, gia_von: null });
  assert.equal('gia_von' in n, true); assert.equal(n.gia_von, null);
  const r = dongSuaChungTu({ ...hangKhongVon, gia_von: '' });
  assert.equal('gia_von' in r, true); assert.equal(r.gia_von, null);
});

test('sửa chứng từ: các trường khác của dòng giữ như cũ (254)', async () => {
  const { dongSuaChungTu } = await nap();
  assert.deepEqual(dongSuaChungTu({ ten: ' Lắp đặt ', so_luong: '2', don_gia: '500000', chiet_khau: '', thue: '', he_so: '', tang: 0, thanh_tien_khoa: '', gia_von: 200000 }), {
    hang_hoa_id: null, ten: 'Lắp đặt', mo_ta: null, don_vi: null, so_luong: 2, don_gia: 500000, chiet_khau: 0, thue: 0, nhom: null, quy_cach: null,
    he_so: 1, tang: false, thanh_tien_khoa: null, gia_von: 200000 });
});

test('màn sửa chứng từ dựng dòng bằng dongSuaChungTu; khối dòng hàng của thẻ chỉ đặt / gửi gia_von khi có khoá', () => {
  const ct = fs.readFileSync(path.join(WEB, 'pages/ChungTuChiTiet.jsx'), 'utf8');
  assert.ok(/dongMoi = ds\.map\(dongSuaChungTu\)/.test(ct) && /body\.dong = dongMoi/.test(ct), 'HopSuaChungTu.luu phải dựng dòng bằng dongSuaChungTu');
  // T-500 (605): hoá đơn chỉ gửi dòng / chiết khấu khi người dùng đổi (máy chủ từ chối mọi payload có dong với hoá đơn sinh từ phát sinh); hoá đơn giảm chỉ sửa đầu phiếu
  assert.ok(/doiDong = c\.loai !== 'hoa_don' \|\| JSON\.stringify\(dongMoi\) !== JSON\.stringify\(c\.dong\.map\(dongSuaChungTu\)\)/.test(ct), 'hoá đơn: chỉ gửi dòng khi dòng đổi');
  assert.ok(/khoaTien = c\.loai === 'hoa_don' && Number\(c\.tong_tien\) < 0/.test(ct), 'hoá đơn giảm khoá phần tiền');
  assert.ok(!/gia_von:\s*soHoac\(/.test(ct), 'ChungTuChiTiet.jsx không còn gửi gia_von: soHoac(...) (undefined → null)');
  const kh = fs.readFileSync(path.join(WEB, 'components/module/khoi/KhoiChungTu.jsx'), 'utf8');
  assert.ok(/\.\.\.\('gia_von' in d && \{ gia_von: so\(d\.gia_von\) \}\)/.test(kh), 'DongHang.luu chỉ gửi gia_von khi dòng có khoá');
  assert.ok(/\.\.\.\('gia_von' in h && \{ gia_von: h\.gia_von \}\)/.test(kh), 'thêm dòng từ danh mục chỉ đặt gia_von khi hàng có khoá');
});
