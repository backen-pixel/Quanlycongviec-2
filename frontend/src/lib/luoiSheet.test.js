// Chạy: node --test frontend/src/lib/luoiSheet.test.js
import test from 'node:test';
import assert from 'node:assert/strict';
import * as XLSX from 'xlsx';
import { luoiSheet, parseRef, tenCot } from './luoiSheet.js';

test('tenCot / parseRef', () => {
  assert.deepEqual([0, 25, 26, 27, 701, 702].map(tenCot), ['A', 'Z', 'AA', 'AB', 'ZZ', 'AAA']);
  assert.deepEqual(parseRef('B2:AA10'), { s: { r: 1, c: 1 }, e: { r: 9, c: 26 } });
  assert.deepEqual(parseRef('C3'), { s: { r: 2, c: 2 }, e: { r: 2, c: 2 } });
});

test('luoiSheet: ô gộp có rs/cs, ô bị gộp bỏ, cắt cột trống bên phải, số định dạng', () => {
  const ws = XLSX.utils.aoa_to_sheet([
    ['BÁO GIÁ', null, null, null],
    ['Tên', 'SL', 'Đơn giá', null],
    ['Tủ bếp', 2, 5257000, null],
  ]);
  ws['!merges'] = [XLSX.utils.decode_range('A1:C1')];
  ws.C3.z = '#,##0'; delete ws.C3.w;
  XLSX.utils.format_cell(ws.C3);
  const g = luoiSheet(ws);
  assert.deepEqual(g.cot, [0, 1, 2], 'cột D trống bị cắt');
  assert.equal(g.dong.length, 3);
  assert.deepEqual(g.dong[0].o.map((x) => [x.c, x.chu, x.cs]), [[0, 'BÁO GIÁ', 3]], 'B1, C1 bị gộp → bỏ');
  const o = g.dong[2].o;
  assert.equal(o[1].so, true); assert.equal(o[0].so, false);
  assert.equal(o[2].chu, String(ws.C3.w ?? 5257000));
  assert.deepEqual(luoiSheet({}), { dong: [], cot: [], bot: false });
});
