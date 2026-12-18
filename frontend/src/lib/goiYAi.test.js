// Chạy: node --test frontend/src/lib/goiYAi.test.js — câu gợi ý của Trợ lý AI đổi theo màn đang mở
import test from 'node:test';
import assert from 'node:assert/strict';
import { goiYAi, GOI_Y_CHUNG, HOM_NAY, THE_DANG_MO } from './goiYAi.js';

test('mọi màn có câu "Hôm nay tôi cần làm gì?"; màn lạ dùng câu chung', () => {
  assert.deepEqual(goiYAi('/dashboard'), [HOM_NAY, ...GOI_Y_CHUNG]);
  assert.deepEqual(goiYAi(), [HOM_NAY, ...GOI_Y_CHUNG]);
});

test('màn của từng phần có câu riêng, kể cả trang con; không khớp nhầm đầu tên', () => {
  assert.ok(goiYAi('/modules/san_xuat').includes('Xưởng đang trễ những đơn nào?'));
  assert.ok(goiYAi('/modules/san_xuat/plan').includes('Xưởng đang trễ những đơn nào?'));
  assert.ok(goiYAi('/projects/abc/').includes('Dự án nào đang trễ?'));
  assert.ok(goiYAi('/modules/ldvc/schedule').includes('Tuần này đội lắp đi những đâu?'));
  assert.deepEqual(goiYAi('/projects-cu'), [HOM_NAY, ...GOI_Y_CHUNG], '/projects-cu không phải /projects');
  assert.ok(!goiYAi('/ke-toan').some((c) => /bao nhiêu/i.test(c)), 'Kế toán không có câu hỏi số tiền');
});

test('đang mở một thẻ thì câu về thẻ đứng đầu', () => {
  assert.equal(goiYAi('/modules/crm', true)[0], THE_DANG_MO);
  assert.ok(!goiYAi('/modules/crm').includes(THE_DANG_MO));
});
