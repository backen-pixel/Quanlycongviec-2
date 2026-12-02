// Chạy: node --test frontend/src/lib/loaiMua.test.js — cùng ví dụ với database/tests/299_thu_mua_tu_bao_gia.test.sql (luật SQL loai_mua_ngoai)
import test from 'node:test';
import assert from 'node:assert/strict';
import { dsCanMua, loaiMua } from './loaiMua.js';

test('phân loại cần mua: giống loai_mua_ngoai (299)', () => {
  assert.equal(loaiMua('II. PHỤ KIỆN - THIẾT BỊ', 'Ray'), 'phu_kien', 'nhóm phụ kiện – thiết bị vẫn là phụ kiện');
  assert.equal(loaiMua('V. THIẾT BỊ', 'Máy rửa bát'), 'thiet_bi');
  assert.equal(loaiMua(null, 'Máy hút mùi kính cong'), 'kinh', 'kính đứng riêng thắng tên thiết bị');
  assert.equal(loaiMua(null, 'Tủ bếp trên'), null);
  assert.equal(loaiMua(null, 'Kính chào quý khách'), null);
  assert.equal(loaiMua(null, 'Phí lắp kính'), null);
  assert.equal(loaiMua(null, 'Gương phòng tắm'), 'kinh');
  assert.equal(loaiMua('III. ĐÁ', 'Mặt đá Kim Sa'), 'da');
  assert.equal(loaiMua('IV. KHÁC', 'Bếp từ đôi'), 'thiet_bi');
  assert.equal(loaiMua('I. TỦ BẾP', 'Tủ đa năng'), null, 'không bắt "đa năng"');
  assert.equal(loaiMua(null, 'Máy hút mùi'), 'thiet_bi', 'chữ tổ hợp (NFD) từ Excel vẫn khớp');
});

test('danh sách cần mua bỏ dòng số lượng 0 / không tên, giữ chỉ số dòng', () => {
  const ds = [{ nhom: 'II. PHỤ KIỆN', ten: 'Bản lề', so_luong: 12 }, { nhom: 'II. PHỤ KIỆN', ten: 'Ray', so_luong: 0 },
    { nhom: 'I. TỦ BẾP', ten: 'Tủ dưới', so_luong: 3 }, { nhom: 'III. ĐÁ', ten: '', so_luong: 1 }];
  assert.deepEqual(dsCanMua(ds).map((d) => [d.i, d.loai]), [[0, 'phu_kien']]);
});
