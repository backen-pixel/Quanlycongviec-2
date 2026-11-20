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

// ── T-447 sau soát vòng 1 ──
test('355-2: số token vượt trần một lượt được kẹp về trần (không mất dòng sổ), log ghi số đã kẹp', async () => {
  const goi = [];
  ghiSo.nho.quanTri = () => ({ rpc: async (t, p) => { goi.push(p); return { error: null }; } });
  const [r, log] = await bat(() => ghiSo.ghi({ ...luot, vao: 5_000_000, ra: 250_000 }));
  assert.strictEqual(r, true);
  assert.deepStrictEqual([goi[0].p_vao, goi[0].p_ra], [1_000_000, 100_000]);
  assert.match(log[0][1], /vào 5000000→1000000, ra 250000→100000/);
  goi.length = 0;
  await ghiSo.ghi({ ...luot, vao: 1_000_000, ra: 100_000 });
  assert.deepStrictEqual([goi[0].p_vao, goi[0].p_ra], [1_000_000, 100_000], 'đúng bằng trần: giữ nguyên');
});

test('355-1: sanSang() báo 503 khi thiếu khoá service; có khoá thì null', async () => {
  ghiSo.nho.quanTri = () => { throw new Error('Thiếu SUPABASE_SECRET_KEY'); };
  const [thieu] = await bat(async () => ghiSo.sanSang());
  assert.match(thieu, /^Trợ lý AI tạm dừng: máy chủ chưa cấu hình ghi sổ/);
  ghiSo.nho.quanTri = () => ({ rpc: async () => ({ error: null }) });
  assert.strictEqual(ghiSo.sanSang(), null);
});

test('355-1: ghi sổ lỗi giữa lượt thì lượt kế tiếp của CÙNG người bị chặn tới khi ghi bù được; người khác không bị', async () => {
  ghiSo.choGhi.clear();
  let hong = true; const goi = [];
  ghiSo.nho.quanTri = () => ({ rpc: async (t, p) => { goi.push(p); return hong ? { error: { message: 'mất kết nối' } } : { error: null }; } });
  const [r] = await bat(() => ghiSo.ghi({ ...luot, nhanVienId: 'nvA' }));
  assert.strictEqual(r, false);
  let [chan] = await bat(() => ghiSo.kiemTruoc('nvA'));
  assert.match(chan, /chưa ghi được sổ sử dụng của lượt trước/);
  assert.strictEqual(await ghiSo.kiemTruoc('nvB'), null, 'người khác vẫn chạy');
  hong = false; goi.length = 0;
  assert.strictEqual(await ghiSo.kiemTruoc('nvA'), null, 'ghi bù được thì cho chạy tiếp');
  assert.strictEqual(goi.length, 1);
  assert.deepStrictEqual([goi[0].p_nhan_vien, goi[0].p_vao], ['nvA', 10], 'dòng sổ lượt trước đã được ghi bù');
  goi.length = 0;
  assert.strictEqual(await ghiSo.kiemTruoc('nvA'), null);
  assert.strictEqual(goi.length, 0, 'không ghi bù lần nữa');
});
