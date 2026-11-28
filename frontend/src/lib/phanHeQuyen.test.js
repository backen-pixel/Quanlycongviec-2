// Chạy: node --test frontend/src/lib/phanHeQuyen.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { phanHeQuyen, phanHeVaiTro } from './phanHeQuyen.js';

test('phân hệ của quyền và vai trò', () => {
  assert.equal(phanHeQuyen({ ma: 'san_xuat.ke_hoach', module: 'san_xuat' }), 'san_xuat');
  assert.equal(phanHeQuyen({ ma: 'crm.ban_giao', module: 'crm' }), 'crm');
  assert.equal(phanHeQuyen({ ma: 'kho.kiem_ke', module: null }), 'thu_mua');
  assert.equal(phanHeQuyen({ ma: 'nhan_vien.xem_rieng_tu', module: null }), 'nhan_su');
  assert.equal(phanHeQuyen({ ma: 'hang_hoa.quan_ly', module: null }), 'crm');
  assert.equal(phanHeQuyen({ ma: 'su_kien.tao', module: 'su_kien' }), 'chung', 'module khác → chung');
  assert.equal(phanHeQuyen({ ma: 'bao_cao_ngay.xem', module: null }), 'chung');
  assert.equal(phanHeVaiTro({ phan_he: null }), 'chung');
  assert.equal(phanHeVaiTro({ phan_he: 'ldvc' }), 'ldvc');
});
