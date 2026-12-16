// T-447 583-3: PATCH /to-chuc/cong-ty/:id — cột thường lỗi thì công tắc / hạn mức AI không bị đổi.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');

const ID = '00000000-0000-4000-8000-000000000009';
async function chay(t, { updateLoi, updateRong }) {
  const goi = [];
  const db = {
    from: () => ({ update: (cot) => ({ eq: () => ({ select: async () => { goi.push(['update', cot]); return updateLoi ? { error: { message: 'trùng mã', code: '23505' } } : { data: updateRong ? [] : [{ id: ID }] }; } }) }) }),
    rpc: async (ten, p) => { goi.push([ten, p]); return { error: null }; },
  };
  const app = express(); app.use(express.json());
  app.use((req, res, next) => { req.db = db; next(); });
  app.use('/tc', require('../src/routes/toChuc'));
  const may = app.listen(0); t.after(() => may.close());
  const r = await fetch(`http://127.0.0.1:${may.address().port}/tc/cong-ty/${ID}`, { method: 'PATCH', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ ten: 'Mới', ai_bat: true, ai_han_muc_thang: 500 }) });
  return { status: r.status, goi };
}

test('cột thường lỗi: không gọi dat_ai_cong_ty (AI giữ nguyên)', async (t) => {
  const log = console.error; console.error = () => {};
  try {
    const { status, goi } = await chay(t, { updateLoi: true });
    assert.notStrictEqual(status, 200);
    assert.deepStrictEqual(goi.map(([ten]) => ten), ['update']);
  } finally { console.error = log; }
});
test('cột thường bị RLS chặn (0 dòng) → 403, không đổi AI', async (t) => {
  const { status, goi } = await chay(t, { updateRong: true });
  assert.strictEqual(status, 403);
  assert.deepStrictEqual(goi.map(([ten]) => ten), ['update']);
});
test('thành công: cột trước, rồi dat_ai_cong_ty với đúng giá trị', async (t) => {
  const { status, goi } = await chay(t, {});
  assert.strictEqual(status, 200);
  assert.deepStrictEqual(goi.map(([ten]) => ten), ['update', 'dat_ai_cong_ty']);
  assert.deepStrictEqual(goi[1][1], { p_cong_ty: ID, p_bat: true, p_han_muc: 500 });
});
