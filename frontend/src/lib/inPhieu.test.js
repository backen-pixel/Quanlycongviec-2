// Chạy: node --test frontend/src/lib/inPhieu.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { htmlPhieu } from './inPhieu.js';

test('phiếu in: thoát chữ, số căn phải định dạng VN, có tổng', () => {
  const h = htmlPhieu({ tieuDe: 'Đơn mua DM-00001', congTy: 'Xưởng <A>', dau: [['NCC', 'An "Cường"']], cot: ['Hàng', 'SL'],
    dong: [['<script>x</script>', 1500000]], cuoi: 'Tổng: 1.500.000 đ' });
  assert.ok(h.includes('Xưởng &lt;A&gt;') && h.includes('An &quot;Cường&quot;') && h.includes('&lt;script&gt;'), 'thoát HTML');
  assert.ok(!h.includes('<script>x'), 'không chèn được mã');
  assert.ok(h.includes('<td class="so">1.500.000</td>') && h.includes('Tổng: 1.500.000 đ'));
});
