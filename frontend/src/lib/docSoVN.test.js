// Chạy: node --test frontend/src/lib/docSoVN.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import { docSoVN } from './dinhDang.js';

test('docSoVN: chấm ngăn nghìn, phẩy thập phân', () => {
  assert.equal(docSoVN('3.000.000'), '3000000');
  assert.equal(docSoVN('3000000'), '3000000');
  assert.equal(docSoVN('5,175'), '5.175');
  assert.equal(docSoVN('1.234,5'), '1234.5');
  assert.equal(docSoVN('2,5 m'), '2.5');
  assert.equal(docSoVN('1,2,3'), '12.3');   // nhiều phẩy: phẩy cuối là thập phân
  assert.equal(docSoVN(''), '');
  assert.equal(docSoVN('abc'), '');
});
