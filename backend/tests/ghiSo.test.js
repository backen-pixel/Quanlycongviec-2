// Ghi sổ AI bằng khoá service: đúng tham số, lỗi không nuốt (log) và không làm gãy, thiếu khoá thì cảnh báo.
const test = require('node:test');
const assert = require('node:assert');
const ghiSo = require('../src/ai/ghiSo');

function bat(fn) {
  const log = []; const goc = { e: console.error, w: console.warn };
  console.error = (...a) => log.push(['error', a.join(' ')]); console.warn = (...a) => log.push(['warn', a.join(' ')]);
  return fn().finally(() => { console.error = goc.e; console.warn = goc.w; }).then((r) => [r, log]);
}
const luot = { congTyId: 'c1', nhanVienId: 'nv1', moHinh: 'm', vao: 10, ra: 5, congCu: ['a'], cauHoi: 'q', nhan: 'T' };

test('ghi sổ gọi ai_ghi_su_dung bằng client quản trị với nhân viên + công ty đã xác minh', async () => {
  const goi = [];
  ghiSo.nho.quanTri = () => ({ rpc: async (t, p) => { goi.push([t, p]); return { error: null }; } });
  assert.strictEqual(await ghiSo.ghi(luot), true);
  assert.strictEqual(goi[0][0], 'ai_ghi_su_dung');
  assert.deepStrictEqual([goi[0][1].p_cong_ty, goi[0][1].p_nhan_vien, goi[0][1].p_vao, goi[0][1].p_ra], ['c1', 'nv1', 10, 5]);
});

test('lỗi DB hoặc lỗi mạng khi ghi sổ: log có nhãn, trả false, không ném', async () => {
  ghiSo.nho.quanTri = () => ({ rpc: async () => ({ error: { message: 'vượt trần' } }) });
  let [r, log] = await bat(() => ghiSo.ghi(luot));
  assert.strictEqual(r, false); assert.match(log[0][1], /^T: ghi sổ lỗi — vượt trần/);
  ghiSo.nho.quanTri = () => ({ rpc: async () => { throw new Error('mạng'); } });
  [r, log] = await bat(() => ghiSo.ghi(luot));
  assert.strictEqual(r, false); assert.strictEqual(log[0][0], 'error');
});

test('không có khoá service (dev): cảnh báo, không gãy', async () => {
  ghiSo.nho.quanTri = () => { throw new Error('Thiếu SUPABASE_SECRET_KEY'); };
  const [r, log] = await bat(() => ghiSo.ghi(luot));
  assert.strictEqual(r, false); assert.strictEqual(log[0][0], 'warn');
});
