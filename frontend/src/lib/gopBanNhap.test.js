// Chạy: node --test frontend/src/lib/gopBanNhap.test.js
// K13 lát 1, sửa theo soát vòng 1: sau 409 + "Tải lại", bản nháp KHÔNG được đè lên thay đổi của người khác.
import test from 'node:test';
import assert from 'node:assert/strict';
import { gopBanNhap } from './gopBanNhap.js';

test('người khác đổi ô Y, tôi đổi ô X: bản gộp = bản máy chủ + ô X của tôi; ô Y KHÔNG bị trả về giá trị cũ', () => {
  const gocCu = { x: 'phong_ban', y: 'cong_ty', z: 'ca_nhan' };
  const nhap = { x: 'cong_ty', y: 'cong_ty', z: 'ca_nhan' };            // tôi chỉ sửa x
  const gocMoi = { x: 'phong_ban', z: 'ca_nhan' };                       // người khác thu hồi y
  const g = gopBanNhap(gocCu, nhap, gocMoi);
  assert.deepEqual(g.nhap, { x: 'cong_ty', z: 'ca_nhan' });
  assert.equal('y' in g.nhap, false, 'quyền y người kia vừa thu hồi không được cấp lại');
  assert.deepEqual(g.xungDot, []);
  assert.deepEqual(g.nguoiKhacDoi, ['y']);
});

test('tôi thêm ô mới và bỏ một ô: cả hai được giữ trên bản mới', () => {
  const g = gopBanNhap({ a: 'cong_ty', b: 'cong_ty' }, { b: 'cong_ty', c: 'ca_nhan' }, { a: 'cong_ty', b: 'cong_ty', d: 'cong_ty' });
  assert.deepEqual(g.nhap, { b: 'cong_ty', c: 'ca_nhan', d: 'cong_ty' });   // a bỏ, c thêm, d của người khác giữ
  assert.deepEqual(g.nguoiKhacDoi, ['d']); assert.deepEqual(g.xungDot, []);
});

test('cùng một ô, hai người đổi khác nhau: mặc định giữ giá trị MÁY CHỦ và báo xung đột để người dùng chọn', () => {
  const g = gopBanNhap({ x: 'ca_nhan' }, { x: 'cong_ty' }, { x: 'phong_ban' });
  assert.equal(g.nhap.x, 'phong_ban');
  assert.deepEqual(g.xungDot, [{ khoa: 'x', toi: 'cong_ty', mayChu: 'phong_ban' }]);
});

test('xung đột kiểu "tôi thu hồi, người kia đổi phạm vi" và ngược lại đều báo, không tự đè', () => {
  const a = gopBanNhap({ x: 'ca_nhan' }, {}, { x: 'cong_ty' });          // tôi bỏ x, người kia nâng x
  assert.equal(a.nhap.x, 'cong_ty'); assert.deepEqual(a.xungDot, [{ khoa: 'x', toi: undefined, mayChu: 'cong_ty' }]);
  const b = gopBanNhap({ x: 'ca_nhan' }, { x: 'cong_ty' }, {});          // tôi nâng x, người kia thu hồi x
  assert.equal('x' in b.nhap, false); assert.deepEqual(b.xungDot, [{ khoa: 'x', toi: 'cong_ty', mayChu: undefined }]);
});

test('hai người cùng đổi ra cùng một giá trị: không xung đột', () => {
  const g = gopBanNhap({ x: 'ca_nhan' }, { x: 'cong_ty' }, { x: 'cong_ty' });
  assert.deepEqual(g.nhap, { x: 'cong_ty' }); assert.deepEqual(g.xungDot, []);
});

test('quyền riêng: null (bớt quyền) khác "không có" (theo vai trò) — không nhầm hai trạng thái', () => {
  const g = gopBanNhap({}, { q: null }, { r: 'cong_ty' });               // tôi bớt q; người kia thêm r
  assert.deepEqual(g.nhap, { q: null, r: 'cong_ty' }); assert.deepEqual(g.xungDot, []);
  const h = gopBanNhap({ q: null }, { q: null }, {});                     // tôi không đụng q; người kia gỡ q
  assert.deepEqual(h.nhap, {}); assert.deepEqual(h.nguoiKhacDoi, ['q']);
});

test('không ai đổi gì: bản gộp = bản mới, không báo gì; không sửa đối tượng đầu vào', () => {
  const gocCu = { a: 'cong_ty' }; const nhap = { a: 'cong_ty' }; const gocMoi = { a: 'cong_ty' };
  const g = gopBanNhap(gocCu, nhap, gocMoi);
  assert.deepEqual(g, { nhap: { a: 'cong_ty' }, xungDot: [], nguoiKhacDoi: [] });
  assert.notEqual(g.nhap, gocMoi);
  assert.deepEqual(gocMoi, { a: 'cong_ty' });
});
