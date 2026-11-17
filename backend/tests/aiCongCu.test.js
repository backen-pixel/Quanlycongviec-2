// Danh mục công cụ AI: tên không trùng, định nghĩa gửi mô hình khớp schema kiểm đầu vào, đầu vào xấu bị chặn.
const test = require('node:test');
const assert = require('node:assert');
const { THEO_TEN, DINH_NGHIA } = require('../src/ai/congCu');

test('mỗi công cụ có tên riêng, mô tả, schema và hàm chạy', () => {
  const ten = DINH_NGHIA.map((d) => d.name);
  assert.strictEqual(new Set(ten).size, ten.length);
  for (const d of DINH_NGHIA) {
    assert.ok(d.description.length > 20, d.name);
    assert.strictEqual(d.input_schema.additionalProperties, false, d.name);
    assert.strictEqual(typeof THEO_TEN[d.name].chay, 'function');
    assert.ok(!('schema' in d) && !('chay' in d), 'không gửi hàm / zod cho mô hình');
  }
});

test('đầu vào do mô hình sinh ra được kiểm trước khi chạy', () => {
  assert.ok(!THEO_TEN.lich_vang.schema.safeParse({ tu: '1/11/2026', den: '2026-11-30' }).success);
  assert.ok(THEO_TEN.lich_vang.schema.safeParse({ tu: '2026-11-01', den: '2026-11-30' }).success);
  assert.ok(!THEO_TEN.tim_nhan_vien.schema.safeParse({}).success);
  assert.ok(!THEO_TEN.phep_cua_toi.schema.safeParse({ nam: 'năm nay' }).success);
});
