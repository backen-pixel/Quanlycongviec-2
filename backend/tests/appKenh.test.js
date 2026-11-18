// Khoá app Facebook theo HST (036): webhook chỉ nhận tin Trang thuộc đúng HST có khoá ký; verify token HST; lưu khoá (kiểm Meta,
// mã hoá, không trả lại); callback xoá dữ liệu dùng khoá HST; DB lỗi → lùi về biến môi trường.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const express = require('express');
const { maHoa } = require('../src/helpers/maHoa');
const { taoAppKenh } = require('../src/helpers/appKenh');
const webhook = require('../src/routes/webhook');
const ketNoi = require('../src/routes/ketNoi');
const xoaDuLieu = require('../src/routes/xoaDuLieu');

const KHOA = crypto.randomBytes(32).toString('base64');
const ENV = { KHOA_TOKEN_KENH: KHOA };
const HST_A = 'a0000000-0000-0000-0000-00000000000a';
const HST_B = 'b0000000-0000-0000-0000-00000000000b';
const BM_A = 'a'.repeat(32);
const BM_B = 'b'.repeat(32);
const CT = '10000000-0000-0000-0000-000000000001';

/** DB giả: app_kenh_tat_ca trả khoá đã mã hoá của 2 HST; ket_noi_kenh / cong_ty tra theo bảng trang / congTy. */
function dbGia({ app = [[HST_A, '1234567890', BM_A, 'vt-a'], [HST_B, '2222222222', BM_B, 'vt-b']], trang = { P_A: HST_A, P_B: HST_B }, congTy = { [CT]: HST_A }, loi = false, loiTra = false } = {}) {
  const goi = [];
  const tim = (bang, loc) => (bang === 'ket_noi_kenh' ? trang[loc.tai_khoan] : bang === 'cong_ty' ? congTy[loc.id] : null);
  const db = {
    goi,
    rpc: async (ten, p) => {
      goi.push([ten, p]);
      if (ten === 'app_kenh_tat_ca') return loi ? { error: { message: 'function does not exist' } }
        : { data: app.map(([hst, id, bm, vt]) => ({ he_sinh_thai_id: hst, app_id: id, bi_mat: maHoa(bm, ENV), verify_token: vt, login_config_id: null })) };
      return { data: ten === 'app_kenh_xem' ? { app_id: '1234567890', co_bi_mat: true } : true };
    },
    from: (bang) => { const loc = {}; const q = { select: () => q, eq: (k, v) => { loc[k] = v; return q; },
      maybeSingle: async () => (loiTra ? { data: null, error: { message: 'timeout' } } : { data: tim(bang, loc) ? { he_sinh_thai_id: tim(bang, loc) } : null }) }; return q; },
  };
  return db;
}
const ky = (raw, bm) => `sha256=${crypto.createHmac('sha256', bm).update(raw).digest('hex')}`;
const suKien = (trang, mid) => ({ id: trang, messaging: [{ sender: { id: 'psid' }, recipient: { id: trang }, timestamp: 1, message: { mid, text: 'x' } }] });
async function moMay(t, gan) { const app = express(); gan(app); const may = app.listen(0); t.after(() => may.close()); return `http://127.0.0.1:${may.address().port}`; }

test('appKenh: giải mã khoá từng HST, envHst trộn khoá HST / lùi về env; khoá không giải mã được bị bỏ; DB lỗi → []', async () => {
  const db = dbGia({ app: [[HST_A, '1234567890', BM_A, 'vt-a']] });
  const a = taoAppKenh({ env: { ...ENV, FB_APP_ID: '999', FB_APP_SECRET: 'env' }, quanTri: () => db });
  assert.deepStrictEqual((await a.ds()).map((x) => [x.hst, x.FB_APP_ID, x.FB_APP_SECRET]), [[HST_A, '1234567890', BM_A]]);
  assert.strictEqual((await a.envHst(HST_A)).FB_APP_SECRET, BM_A);
  assert.strictEqual((await a.envHst(HST_B)).FB_APP_SECRET, 'env', 'HST chưa khai: dùng biến môi trường');
  assert.strictEqual(await a.hstCongTy(CT), HST_A);
  const khacKhoa = taoAppKenh({ env: { KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64') }, quanTri: () => db });
  assert.deepStrictEqual(await khacKhoa.ds(), [], 'KHOA_TOKEN_KENH đổi: không dùng khoá rác');
  assert.deepStrictEqual(await taoAppKenh({ env: ENV, quanTri: () => dbGia({ loi: true }) }).ds(), [], 'chưa chạy 036');
});

test('webhook: khoá HST A ký → chỉ nhận tin Trang của HST A, bỏ tin Trang của HST B; sai mọi khoá → 401; chưa khai khoá nào → 503', async (t) => {
  const db = dbGia();
  const goc = await moMay(t, (app) => app.use('/w', webhook.taoRouter({ db: () => db, env: ENV, kich: () => {} })));
  const raw = JSON.stringify({ object: 'page', entry: [suKien('P_A', 'm.a'), suKien('P_B', 'm.b')] });
  const gui = (sig) => fetch(`${goc}/w/facebook`, { method: 'POST', headers: { 'X-Hub-Signature-256': sig }, body: raw });
  assert.strictEqual((await gui(ky(raw, BM_A))).status, 200);
  assert.deepStrictEqual(db.goi.filter(([x]) => x === 'nhan_tin_vao').map(([, p]) => p.p_ma_su_kien), ['m.a'], 'A không giả được tin cho Trang của B');
  assert.strictEqual((await gui(ky(raw, 'c'.repeat(32)))).status, 401);
  const trong = await moMay(t, (app) => app.use('/w', webhook.taoRouter({ db: () => dbGia({ app: [] }), env: ENV, kich: () => {} })));
  assert.strictEqual((await fetch(`${trong}/w/facebook`, { method: 'POST', body: raw })).status, 503);
});

test('webhook: khoá chung (biến môi trường) vẫn nhận tin mọi Trang; GET xác minh nhận verify token của HST', async (t) => {
  const db = dbGia();
  const goc = await moMay(t, (app) => app.use('/w', webhook.taoRouter({ db: () => db, env: { ...ENV, FB_APP_SECRET: 'chung' }, kich: () => {} })));
  const raw = JSON.stringify({ object: 'page', entry: [suKien('P_A', 'm.a'), suKien('P_B', 'm.b')] });
  assert.strictEqual((await fetch(`${goc}/w/facebook`, { method: 'POST', headers: { 'X-Hub-Signature-256': ky(raw, 'chung') }, body: raw })).status, 200);
  assert.deepStrictEqual(db.goi.filter(([x]) => x === 'nhan_tin_vao').map(([, p]) => p.p_ma_su_kien), ['m.a', 'm.b']);
  const xm = (tk) => fetch(`${goc}/w/facebook?hub.mode=subscribe&hub.verify_token=${tk}&hub.challenge=ok`);
  assert.strictEqual(await (await xm('vt-b')).text(), 'ok');
  assert.strictEqual((await xm('sai')).status, 403);
  assert.strictEqual((await xm('')).status, 403, 'token rỗng không khớp HST nào');
});

test('PUT /ket-noi/app: kiểm App ID + Secret với Meta, lưu bản MÃ HOÁ qua service_role kèm người bấm; Meta từ chối → 400; secret null = giữ khoá', async (t) => {
  const qt = dbGia();
  const meta = [];
  const goiMang = async (url) => { meta.push(url); return url.includes(BM_A) ? { ok: true, json: async () => ({ id: '1234567890', name: 'App QLCV2' }) } : { ok: false, json: async () => ({ error: { message: 'Invalid OAuth access token' } }) }; };
  const goc = await moMay(t, (app) => { app.use(express.json()); app.use((req, _r, next) => { req.user = { id: 'u1' }; req.db = qt; next(); }); app.use('/k', ketNoi.taoRouter({ env: ENV, goiMang, quanTri: () => qt })); });
  const put = (b) => fetch(`${goc}/k/app`, { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(b) });
  assert.strictEqual((await put({ cong_ty_id: CT, app_id: '1234567890', app_secret: BM_A })).status, 200);
  const luu = qt.goi.find(([x]) => x === 'app_kenh_luu')[1];
  assert.deepStrictEqual([luu.p_nguoi, luu.p_hst, luu.p_app_id], ['u1', HST_A, '1234567890']);
  assert.match(luu.p_bi_mat, /^v1:/);
  assert.ok(!luu.p_bi_mat.includes(BM_A), 'không lưu khoá thô');
  assert.strictEqual((await put({ cong_ty_id: CT, app_id: '1234567890', app_secret: 'f'.repeat(32) })).status, 400, 'Meta không nhận → không lưu');
  assert.strictEqual((await put({ cong_ty_id: CT, app_id: 'abc', app_secret: BM_A })).status, 400);
  const truoc = meta.length;
  assert.strictEqual((await put({ cong_ty_id: CT, app_id: '1234567890', app_secret: null })).status, 200);
  assert.strictEqual(meta.length, truoc, 'giữ khoá cũ: không gọi Meta');
  assert.strictEqual(qt.goi.filter(([x]) => x === 'app_kenh_luu').at(-1)[1].p_bi_mat, null);
  const xem = await (await fetch(`${goc}/k/app?cong_ty_id=${CT}`)).json();
  assert.ok(!JSON.stringify(xem).includes(BM_A), 'GET không trả App Secret');
});

test('callback xoá dữ liệu: nhận signed_request ký bằng khoá của một HST', async (t) => {
  const p = Buffer.from(JSON.stringify({ algorithm: 'HMAC-SHA256', user_id: '42' })).toString('base64url');
  const sr = `${crypto.createHmac('sha256', BM_B).update(p).digest('base64url')}.${p}`;
  const goc = await moMay(t, (app) => app.use('/x', xoaDuLieu.taoRouter({ env: ENV, quanTri: () => dbGia() })));
  const r = await fetch(`${goc}/x`, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ signed_request: sr }) });
  assert.strictEqual(r.status, 200);
  assert.match((await r.json()).confirmation_code, /^[A-Z0-9]{20}$/);
});

test('webhook: DB lỗi khi tra Trang thuộc HST nào → 500 (Meta gửi lại), không bỏ tin rồi báo đã nhận', async (t) => {
  const db = dbGia({ loiTra: true });
  const goc = await moMay(t, (app) => app.use('/w', webhook.taoRouter({ db: () => db, env: ENV, kich: () => {} })));
  const raw = JSON.stringify({ object: 'page', entry: [suKien('P_A', 'm.a')] });
  assert.strictEqual((await fetch(`${goc}/w/facebook`, { method: 'POST', headers: { 'X-Hub-Signature-256': ky(raw, BM_A) }, body: raw })).status, 500);
  assert.strictEqual(db.goi.filter(([x]) => x === 'nhan_tin_vao').length, 0);
});

test('kiemTokenKenh: không đọc được khoá HST → dừng lượt, không đánh Trang nào hỏng', async () => {
  const { kiemTokenKenh } = require('../src/luong/kiemKenh');
  const db = dbGia({ loi: true });
  const goc = db.rpc;
  db.rpc = async (ten, p) => (ten === 'ket_noi_can_kiem' ? { data: [{ id: 'k1', kenh: 'facebook', tai_khoan: 'P_A', token: maHoa('tok', ENV) }] } : goc(ten, p));
  assert.strictEqual(await kiemTokenKenh({ db, env: { ...ENV, FB_APP_ID: '999', FB_APP_SECRET: 'chung' }, goiMang: async () => { throw new Error('không được gọi Meta'); } }), 0);
  assert.ok(!db.goi.some(([x]) => x === 'ket_noi_ghi_kiem' || x === 'ket_noi_can_kiem'));
});
