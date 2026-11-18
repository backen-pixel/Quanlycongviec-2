// Zalo OA: PKCE + URL đăng nhập, chữ ký webhook (OA Secret Key), tách / đọc sự kiện, làm mới token (refresh dùng một lần, so-rồi-đổi),
// gửi tin tư vấn, đăng nhập OA (state + cookie + PKCE), chọn OA kèm OA Secret Key.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const express = require('express');
const { taoZalo, dungChuKyZalo, docTokenZalo, ghiTokenZalo, tokenZaloHopLe } = require('../src/helpers/zaloApi');
const { taoRouter: taoWebhook, tachSuKienZalo } = require('../src/routes/webhook');
const { docZalo } = require('../src/luong/tinVao');
const { guiTinRa } = require('../src/luong/tinRa');
const { taoRouter, taoGoiLaiZalo, kyState } = require('../src/routes/ketNoi');

const ENV = { KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64'), ZALO_APP_ID: 'zapp', ZALO_APP_SECRET: 'zsec', APP_URL: 'https://qlcv.test' };
const CT = '10000000-0000-0000-0000-000000000001';
const TAM = '20000000-0000-0000-0000-000000000002';
const MOD = '30000000-0000-0000-0000-000000000003';
const SU_KIEN = { app_id: 'zapp', event_name: 'user_send_text', timestamp: '1763452800000', sender: { id: 'zu-1' }, recipient: { id: '44332211' },
  message: { msg_id: 'zmsg-1', text: 'Cho em xin giá' } };
const kyZalo = (raw, secret) => `mac=${crypto.createHash('sha256').update(`zapp${raw}1763452800000${secret}`).digest('hex')}`;
function dbGia(tra = {}) {
  const goi = [];
  return { goi, rpc: async (ten, p) => { goi.push([ten, p]); return typeof tra[ten] === 'function' ? tra[ten](p) : { data: tra[ten] ?? null }; } };
}

test('PKCE + URL đăng nhập OA có app_id, redirect_uri, code_challenge = S256(verifier), state', () => {
  const z = taoZalo({ env: ENV });
  const { verifier, challenge } = z.pkce();
  assert.strictEqual(challenge, crypto.createHash('sha256').update(verifier).digest('base64url'));
  const u = new URL(z.urlDangNhap('st', 'https://qlcv.test/cb', challenge));
  assert.strictEqual(u.origin + u.pathname, 'https://oauth.zaloapp.com/v4/oa/permission');
  assert.deepStrictEqual([u.searchParams.get('app_id'), u.searchParams.get('code_challenge'), u.searchParams.get('state')], ['zapp', challenge, 'st']);
});

test('chữ ký webhook: đúng OA Secret Key mới qua; sai khoá / sửa body / thiếu khoá thì không', () => {
  const raw = Buffer.from(JSON.stringify(SU_KIEN));
  assert.ok(dungChuKyZalo(raw, SU_KIEN, kyZalo(raw, 'oa-sec'), 'oa-sec'));
  assert.ok(!dungChuKyZalo(raw, SU_KIEN, kyZalo(raw, 'khac'), 'oa-sec'));
  assert.ok(!dungChuKyZalo(Buffer.from(`${raw} `), SU_KIEN, kyZalo(raw, 'oa-sec'), 'oa-sec'));
  assert.ok(!dungChuKyZalo(raw, SU_KIEN, kyZalo(raw, 'oa-sec'), null));
});

test('tách sự kiện: chỉ tin nhắn; OA tự gửi (oa_send) lấy OA ở sender; đọc tin → vào / ra, tệp chỉ https', () => {
  assert.deepStrictEqual([tachSuKienZalo(SU_KIEN).taiKhoan, tachSuKienZalo(SU_KIEN).maSuKien], ['44332211', 'zmsg-1']);
  assert.strictEqual(tachSuKienZalo({ ...SU_KIEN, event_name: 'follow' }), null);
  const ra = { ...SU_KIEN, event_name: 'oa_send_text', sender: { id: '44332211' }, recipient: { id: 'zu-1' } };
  assert.strictEqual(tachSuKienZalo(ra).taiKhoan, '44332211');
  assert.deepStrictEqual([docZalo('44332211', SU_KIEN).p_chieu, docZalo('44332211', SU_KIEN).p_ma_khach], ['vao', 'zu-1']);
  assert.deepStrictEqual([docZalo('44332211', ra).p_chieu, docZalo('44332211', ra).p_ma_khach], ['ra', 'zu-1']);
  const anh = docZalo('1', { ...SU_KIEN, event_name: 'user_send_image', message: { msg_id: 'm', attachments: [{ type: 'image', payload: { url: 'javascript:x' } }] } });
  assert.deepStrictEqual(anh.p_tep, [{ loai: 'image', url: null }]);
});

test('webhook Zalo: OA chưa nối → bỏ (200); sai chữ ký 401; đúng → ghi hàng đợi', async (t) => {
  const tk = ghiTokenZalo({ a: 'acc', r: 'ref', h: new Date(Date.now() + 3600e3).toISOString(), s: 'oa-sec' }, ENV);
  const db = dbGia({ lay_token_kenh: tk, nhan_tin_vao: true });
  const app = express(); app.use('/api/webhooks', taoWebhook({ db: () => db, env: ENV }));
  const may = app.listen(0); t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/api/webhooks/zalo`;
  const raw = JSON.stringify(SU_KIEN);
  const gui = (ky) => fetch(url, { method: 'POST', headers: { 'X-ZEvent-Signature': ky }, body: raw });
  assert.strictEqual((await gui(kyZalo(raw, 'sai'))).status, 401);
  assert.ok(!db.goi.some(([x]) => x === 'nhan_tin_vao'));
  assert.strictEqual((await gui(kyZalo(raw, 'oa-sec'))).status, 200);
  assert.deepStrictEqual(db.goi.find(([x]) => x === 'nhan_tin_vao')[1], { p_kenh: 'zalo', p_tai_khoan: '44332211', p_ma_su_kien: 'zmsg-1', p_du_lieu: SU_KIEN });

  const db2 = dbGia({ lay_token_kenh: null });
  const app2 = express(); app2.use('/api/webhooks', taoWebhook({ db: () => db2, env: ENV }));
  const may2 = app2.listen(0); t.after(() => may2.close());
  assert.strictEqual((await fetch(`http://127.0.0.1:${may2.address().port}/api/webhooks/zalo`, { method: 'POST', headers: { 'X-ZEvent-Signature': 'mac=x' }, body: raw })).status, 200);
});

test('token: còn hạn dùng luôn; sắp hết → làm mới + ghi so-rồi-đổi; máy khác đã làm mới (refresh bị từ chối) → dùng token nó lưu', async () => {
  const conHan = ghiTokenZalo({ a: 'A1', r: 'R1', h: new Date(Date.now() + 3600e3).toISOString(), s: 'sec' }, ENV);
  assert.strictEqual((await tokenZaloHopLe({ db: dbGia(), zalo: {}, env: ENV, taiKhoan: '1', chuoi: conHan })).access, 'A1');

  const sapHet = ghiTokenZalo({ a: 'A1', r: 'R1', h: new Date(Date.now() + 60e3).toISOString(), s: 'sec' }, ENV);
  const zalo = { lamMoi: async (tk) => ({ a: 'A2', r: 'R2', h: new Date(Date.now() + 90000e3).toISOString(), s: tk.s }) };
  const db = dbGia({ ket_noi_cap_token: true });
  const kq = await tokenZaloHopLe({ db, zalo, env: ENV, taiKhoan: '1', chuoi: sapHet });
  assert.strictEqual(kq.access, 'A2');
  const ghi = db.goi.find(([x]) => x === 'ket_noi_cap_token')[1];
  assert.strictEqual(ghi.p_token_cu, sapHet);
  assert.deepStrictEqual(docTokenZalo(ghi.p_token_moi, ENV), { ...kq.tk });
  assert.strictEqual(kq.tk.s, 'sec', 'giữ OA Secret Key');

  const daDoi = ghiTokenZalo({ a: 'A3', r: 'R3', h: new Date(Date.now() + 90000e3).toISOString(), s: 'sec' }, ENV);
  const kq2 = await tokenZaloHopLe({ db: dbGia({ lay_token_kenh: daDoi }), zalo: { lamMoi: async () => { throw new Error('Invalid refresh token'); } },
    env: ENV, taiKhoan: '1', chuoi: sapHet });
  assert.strictEqual(kq2.access, 'A3');
  await assert.rejects(tokenZaloHopLe({ db: dbGia({ lay_token_kenh: sapHet }), zalo: { lamMoi: async () => { throw new Error('Invalid refresh token'); } },
    env: ENV, taiKhoan: '1', chuoi: sapHet }), /Invalid refresh token/);
});

test('gửi tin Zalo: message/cs với access_token header, user_id, text; báo mã tin; Zalo báo lỗi → lỗi', async () => {
  const tk = ghiTokenZalo({ a: 'ACC', r: 'R', h: new Date(Date.now() + 3600e3).toISOString(), s: 's' }, ENV);
  const db = dbGia({ tin_ra_nhat: [{ id: 'a', kenh: 'zalo', tai_khoan: '1', ma_khach: 'zu-1', token: tk, noi_dung: 'Chào chị' },
    { id: 'b', kenh: 'zalo', tai_khoan: '1', ma_khach: 'zu-2', token: tk, noi_dung: 'x' }] });
  const mang = [];
  const goiMang = async (url, o) => {
    mang.push({ url, o });
    const b = JSON.parse(o.body);
    return { ok: true, json: async () => (b.recipient.user_id === 'zu-2' ? { error: -213, message: 'User has not interacted with OA in 7 days' } : { error: 0, data: { message_id: 'zm-ok' } }) };
  };
  await guiTinRa({ db, env: ENV, goiMang });
  assert.strictEqual(mang[0].url, 'https://openapi.zalo.me/v3.0/oa/message/cs');
  assert.strictEqual(mang[0].o.headers.access_token, 'ACC');
  assert.deepStrictEqual(JSON.parse(mang[0].o.body), { recipient: { user_id: 'zu-1' }, message: { text: 'Chào chị' } });
  const xong = db.goi.filter(([x]) => x === 'tin_ra_xong').map(([, p]) => [p.p_id, p.p_ma_tin, p.p_loi]);
  assert.deepStrictEqual(xong, [['a', 'zm-ok', null], ['b', null, 'User has not interacted with OA in 7 days']]);
});

async function moMay(t, { db, quanTri, goiMang }) {
  const app = express();
  app.use(express.json());
  app.get('/api/connect/zalo/callback', taoGoiLaiZalo({ env: ENV, goiMang, quanTri: () => quanTri }));
  app.use((req, _r, next) => { req.user = { id: 'u1' }; req.db = db; next(); });
  app.use('/api/ket-noi', taoRouter({ env: ENV, goiMang, quanTri: () => quanTri }));
  const may = app.listen(0); t.after(() => may.close());
  return `http://127.0.0.1:${may.address().port}/api/ket-noi`;
}

test('đăng nhập OA: bắt đầu cần quyền, đặt cookie nonce.verifier; gọi lại đúng cookie → đổi code có code_verifier, lưu tạm token mã hoá', async (t) => {
  let url = await moMay(t, { db: dbGia({ quan_ly_ket_noi: false }), quanTri: dbGia(), goiMang: async () => ({}) });
  assert.strictEqual((await fetch(`${url}/zalo/bat-dau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ cong_ty_id: CT }) })).status, 403);

  const mang = [];
  const goiMang = async (u, o) => {
    mang.push({ u, o });
    if (u.includes('/access_token')) return { ok: true, json: async () => ({ access_token: 'ACC', refresh_token: 'REF', expires_in: 90000 }) };
    return { ok: true, json: async () => ({ error: 0, data: { oa_id: '44332211', name: 'OA Phúc Đạt' } }) };
  };
  const qt = dbGia({ ket_noi_tam_ghi: TAM });
  url = await moMay(t, { db: dbGia({ quan_ly_ket_noi: true }), quanTri: qt, goiMang });
  const r = await fetch(`${url}/zalo/bat-dau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ cong_ty_id: CT }) });
  assert.strictEqual(r.status, 200);
  const cookie = r.headers.get('set-cookie').split(';')[0];
  const state = new URL((await r.json()).url).searchParams.get('state');
  const verifier = decodeURIComponent(cookie.split('=')[1]).split('.')[1];

  // state Facebook (không có k) bị từ chối ở cổng Zalo
  const stFb = kyState({ u: 'u1', c: CT, n: 'x', h: Date.now() + 60000 }, ENV);
  let g = await fetch(`${url.replace('/api/ket-noi', '/api/connect')}/zalo/callback?${new URLSearchParams({ code: 'c', state: stFb })}`, { redirect: 'manual', headers: { Cookie: cookie } });
  assert.strictEqual(new URL(g.headers.get('location')).searchParams.get('error'), 'phien');

  g = await fetch(`${url.replace('/api/ket-noi', '/api/connect')}/zalo/callback?${new URLSearchParams({ code: 'c', state })}`, { redirect: 'manual', headers: { Cookie: cookie } });
  assert.strictEqual(g.headers.get('location'), `https://qlcv.test/modules/marketing/social?channel=zalo&session=${TAM}`);
  const doi = mang.find((x) => x.u.includes('/access_token'));
  assert.strictEqual(doi.o.headers.secret_key, 'zsec');
  assert.strictEqual(new URLSearchParams(String(doi.o.body)).get('code_verifier'), verifier);
  const tam = qt.goi.find(([x]) => x === 'ket_noi_tam_ghi')[1];
  assert.deepStrictEqual([tam.p_kenh, tam.p_nguoi, tam.p_trang[0].id], ['zalo', 'u1', '44332211']);
  assert.strictEqual(docTokenZalo(tam.p_trang[0].token, ENV).a, 'ACC');
});

test('chọn OA: lưu qua service_role kèm người bấm; token có OA Secret Key; phiên người khác 410', async (t) => {
  const tam = (nguoi) => ({ nguoi, kenh: 'zalo', cong_ty_id: CT, trang: [{ id: '44332211', ten: 'OA', token: ghiTokenZalo({ a: 'A', r: 'R', h: 'x', s: null }, ENV) }] });
  const body = JSON.stringify({ tam: TAM, module_id: MOD, oa_secret: 'oa-secret-123' });
  let url = await moMay(t, { db: dbGia(), quanTri: dbGia({ ket_noi_tam_lay: tam('khac') }), goiMang: async () => ({}) });
  assert.strictEqual((await fetch(`${url}/zalo/chon`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body })).status, 410);
  const qt = dbGia({ ket_noi_tam_lay: tam('u1'), luu_ket_noi_kenh: 'kn' });
  url = await moMay(t, { db: dbGia(), quanTri: qt, goiMang: async () => ({}) });
  assert.deepStrictEqual(await (await fetch(`${url}/zalo/chon`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body })).json(), [{ id: '44332211', ten: 'OA', ok: true }]);
  const luu = qt.goi.find(([x]) => x === 'luu_ket_noi_kenh')[1];
  assert.deepStrictEqual([luu.p_nguoi, luu.p_kenh, luu.p_tai_khoan], ['u1', 'zalo', '44332211']);
  assert.strictEqual(docTokenZalo(luu.p_token, ENV).s, 'oa-secret-123');
});
