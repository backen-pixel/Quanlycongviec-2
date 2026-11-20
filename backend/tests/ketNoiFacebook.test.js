// "Kết nối bằng Facebook": mã hoá token, state ký + cookie, gọi Graph, chọn Trang (tự đăng ký webhook), gỡ, kiểm token hằng ngày.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const express = require('express');
const { maHoa, giaiMa } = require('../src/helpers/maHoa');
const { taoGraph } = require('../src/helpers/facebookGraph');
const { taoRouter, taoGoiLai, kyState, docState } = require('../src/routes/ketNoi');
const { kiemTokenKenh } = require('../src/luong/kiemKenh');

const ENV = { KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64'), FB_APP_ID: '42', FB_APP_SECRET: 'bi-mat', APP_URL: 'https://qlcv.test' };
const CT = '10000000-0000-0000-0000-000000000001';
const TAM = '20000000-0000-0000-0000-000000000002';
const MOD = '30000000-0000-0000-0000-000000000003';

/** goiMang giả: bảng [đoạn URL, phản hồi JSON, ok]; ghi lại mọi lần gọi. */
function mangGia(bang) {
  const goi = [];
  const f = async (url, o = {}) => {
    goi.push({ url, method: o.method || 'GET', body: o.body ? String(o.body) : '' });
    const h = bang.find(([doan]) => url.includes(doan));
    if (!h) throw new Error('mất mạng');
    return { ok: h[2] !== false, json: async () => h[1] };
  };
  f.goi = goi;
  return f;
}
function dbGia(tra = {}) {
  const goi = [];
  const chuoi = (bang) => ({ select: () => chuoi(bang), eq: () => chuoi(bang), order: async () => ({ data: [] }),
    maybeSingle: async () => ({ data: tra[`from:${bang}`] ?? null }) });
  return { goi, from: (b) => chuoi(b), rpc: async (ten, p) => { goi.push([ten, p]); return typeof tra[ten] === 'function' ? tra[ten](p) : { data: tra[ten] ?? null }; } };
}
async function moMay(t, { db, quanTri, goiMang, env = ENV }) {
  const app = express();
  app.use(express.json());
  app.get('/api/connect/facebook/callback', taoGoiLai({ env, goiMang, quanTri: () => quanTri }));
  app.use((req, _res, next) => { req.user = { id: 'u1' }; req.db = db; next(); });
  app.use('/api/ket-noi', taoRouter({ env, goiMang, quanTri: () => quanTri }));
  const may = app.listen(0);
  t.after(() => may.close());
  return `http://127.0.0.1:${may.address().port}/api/ket-noi`;
}

test('maHoa / giaiMa: khứ hồi, sửa một byte thì hỏng, thiếu khoá thì báo rõ', () => {
  const m = maHoa('EAAB-token', ENV);
  assert.match(m, /^v1:/);
  assert.notStrictEqual(m, maHoa('EAAB-token', ENV)); // iv ngẫu nhiên
  assert.strictEqual(giaiMa(m, ENV), 'EAAB-token');
  const b = Buffer.from(m.slice(3), 'base64'); b[b.length - 1] ^= 1;
  assert.throws(() => giaiMa(`v1:${b.toString('base64')}`, ENV));
  assert.throws(() => maHoa('x', {}), /KHOA_TOKEN_KENH/);
});

test('state: ký đúng thì đọc được; sửa / hết hạn / khoá khác thì null', () => {
  const s = kyState({ u: 'u1', c: CT, n: 'abc', h: Date.now() + 60000 }, ENV);
  assert.strictEqual(docState(s, ENV).c, CT);
  assert.strictEqual(docState(`${s}x`, ENV), null);
  assert.strictEqual(docState(kyState({ u: 'u1', h: Date.now() - 1 }, ENV), ENV), null);
  assert.strictEqual(docState(s, { ...ENV, KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64') }), null);
});

test('taoGraph: URL đăng nhập (scope hoặc config_id), danh sách Trang qua nhiều trang kết quả, debug_token', async () => {
  const g = taoGraph({ env: ENV });
  assert.match(g.urlDangNhap('st', 'https://x/cb'), /client_id=42.*scope=pages_show_list%2Cpages_messaging/);
  assert.match(taoGraph({ env: { ...ENV, FB_LOGIN_CONFIG_ID: '9' } }).urlDangNhap('st', 'https://x/cb'), /config_id=9/);
  const m = mangGia([
    ['after=2', { data: [{ id: '2222222', name: 'B', access_token: 'tb', tasks: [] }] }],
    ['/me/accounts', { data: [{ id: '1111111', name: 'A', access_token: 'ta', tasks: ['MESSAGING'] }], paging: { next: 'https://graph.facebook.com/me/accounts?after=2' } }],
    ['/debug_token', { data: { is_valid: true, app_id: '42', scopes: ['pages_messaging'], expires_at: 0, profile_id: '1111111' } }],
  ]);
  const g2 = taoGraph({ env: ENV, goiMang: m });
  assert.deepStrictEqual((await g2.dsTrang('tu')).map((p) => p.id), ['1111111', '2222222']);
  assert.deepStrictEqual(await g2.kiemToken('ta'), { hopLe: true, loi: null, quyen: ['pages_messaging'], hetHan: null, idTrang: '1111111' });
});

test('bắt đầu: không có quyền 403; có quyền → URL Facebook + cookie httpOnly; chưa cấu hình 503', async (t) => {
  const url = await moMay(t, { db: dbGia({ quan_ly_ket_noi: false }), quanTri: dbGia(), goiMang: mangGia([]) });
  assert.strictEqual((await fetch(`${url}/facebook/bat-dau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ cong_ty_id: CT }) })).status, 403);
  const url2 = await moMay(t, { db: dbGia({ quan_ly_ket_noi: true }), quanTri: dbGia(), goiMang: mangGia([]) });
  const r = await fetch(`${url2}/facebook/bat-dau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ cong_ty_id: CT }) });
  assert.strictEqual(r.status, 200);
  const { url: dn } = await r.json();
  assert.match(dn, /^https:\/\/www\.facebook\.com\/dialog\/oauth\?/);
  assert.match(dn, /redirect_uri=https%3A%2F%2Fqlcv\.test%2Fapi%2Fconnect%2Ffacebook%2Fcallback/);
  assert.match(r.headers.get('set-cookie'), /qlcv_fb_ket_noi=.*Path=\/api\/connect\/facebook.*HttpOnly.*SameSite=Lax/i);   // cookie phải tới được URL quay về
  const url3 = await moMay(t, { db: dbGia({ quan_ly_ket_noi: true }), quanTri: dbGia(), goiMang: mangGia([]), env: { APP_URL: 'https://qlcv.test' } });
  assert.strictEqual((await fetch(`${url3}/facebook/bat-dau`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ cong_ty_id: CT }) })).status, 503);
});

test('cấu hình: URL webhook (địa chỉ API) + URL quay về (địa chỉ web) + biến nào đã đặt — không lộ giá trị', async (t) => {
  const url = await moMay(t, { db: dbGia({ quan_ly_ket_noi: true }), quanTri: dbGia(), goiMang: mangGia([]), env: { ...ENV, RENDER_EXTERNAL_URL: 'https://api.qlcv.test/' } });
  const d = await (await fetch(`${url}/cau-hinh?cong_ty_id=${CT}`)).json();
  assert.deepStrictEqual([d.facebook.webhook, d.facebook.callback, d.facebook.ten_mien],
    ['https://api.qlcv.test/api/webhooks/facebook', 'https://qlcv.test/api/connect/facebook/callback', 'qlcv.test']);
  assert.strictEqual(d.zalo.callback, 'https://qlcv.test/api/connect/zalo/callback');
  assert.deepStrictEqual([d.facebook.chinh_sach, d.facebook.xoa_du_lieu], ['https://qlcv.test/privacy', 'https://qlcv.test/data-deletion']);
  assert.strictEqual(d.facebook.xoa_callback, 'https://api.qlcv.test/api/data-deletion', 'callback xoá dữ liệu ở địa chỉ API');
  // tên miền riêng của API (API_URL_GOC) thắng địa chỉ Render; URL quay về đăng nhập vẫn theo web (cookie đặt ở tên miền web)
  const url2 = await moMay(t, { db: dbGia({ quan_ly_ket_noi: true }), quanTri: dbGia(), goiMang: mangGia([]), env: { ...ENV, RENDER_EXTERNAL_URL: 'https://api.qlcv.test', API_URL_GOC: 'https://be.beppro.io.vn/' } });
  const d2 = await (await fetch(`${url2}/cau-hinh?cong_ty_id=${CT}`)).json();
  assert.deepStrictEqual([d2.facebook.webhook, d2.facebook.xoa_callback, d2.facebook.callback],
    ['https://be.beppro.io.vn/api/webhooks/facebook', 'https://be.beppro.io.vn/api/data-deletion', 'https://qlcv.test/api/connect/facebook/callback']);
  assert.strictEqual(d.zalo.webhook, 'https://qlcv.test/api/webhooks/zalo', 'Zalo: webhook cùng tên miền web đã xác thực');
  assert.deepStrictEqual(d.facebook.bien, { FB_APP_ID: true, FB_APP_SECRET: true, FB_VERIFY_TOKEN: false, FB_LOGIN_CONFIG_ID: false, KHOA_TOKEN_KENH: true });
  assert.ok(!JSON.stringify(d).includes(ENV.FB_APP_SECRET) && !JSON.stringify(d).includes(ENV.KHOA_TOKEN_KENH), 'không trả giá trị bí mật');
});

test('gọi lại: state giả / thiếu cookie đúng → về Marketing báo lỗi; đúng → đổi code, lưu Trang (token mã hoá), về ?session=', async (t) => {
  const m = mangGia([['/oauth/access_token', { access_token: 'user-tok' }], ['/me/accounts', { data: [{ id: '1111111', name: 'A', access_token: 'page-tok', tasks: [] }] }]]);
  const qt = dbGia({ ket_noi_tam_ghi: TAM });
  const url = await moMay(t, { db: dbGia(), quanTri: qt, goiMang: m });
  const st = kyState({ u: 'u1', c: CT, n: 'non', h: Date.now() + 60000 }, ENV);
  const di = (q, cookie) => fetch(`${url.replace('/api/ket-noi', '/api/connect')}/facebook/callback?${new URLSearchParams(q)}`, { redirect: 'manual', headers: cookie ? { Cookie: cookie } : {} });

  const maLoi = (r) => new URL(r.headers.get('location')).searchParams.get('error');
  let r = await di({ state: 'gia.mao', code: 'c' }, 'qlcv_fb_ket_noi=non');
  assert.match(r.headers.get('location'), /^https:\/\/qlcv\.test\/modules\/marketing\/social\?channel=facebook&error=/);
  assert.strictEqual(maLoi(r), 'phien');
  r = await di({ state: st, code: 'c' }, 'qlcv_fb_ket_noi=khac');
  assert.strictEqual(maLoi(r), 'trinh_duyet', 'chỉ trả mã, không chữ tự do');
  r = await di({ state: st, error: 'access_denied' }, 'qlcv_fb_ket_noi=non');
  assert.strictEqual(maLoi(r), 'huy');
  assert.strictEqual(qt.goi.length, 0);

  r = await di({ state: st, code: 'c' }, 'qlcv_fb_ket_noi=non');
  assert.strictEqual(r.headers.get('location'), `https://qlcv.test/modules/marketing/social?channel=facebook&session=${TAM}`);
  assert.ok(m.goi.some((g) => g.url.includes('grant_type=fb_exchange_token') && g.url.includes('fb_exchange_token=user-tok')), 'đổi sang token dài hạn trước khi lấy Trang');
  const [ten, p] = qt.goi[0];
  assert.strictEqual(ten, 'ket_noi_tam_ghi');
  assert.strictEqual(p.p_nguoi, 'u1');
  assert.strictEqual(p.p_cong_ty, CT);
  assert.notStrictEqual(p.p_trang[0].token, 'page-tok');
  assert.strictEqual(giaiMa(p.p_trang[0].token, ENV), 'page-tok');
  assert.ok(m.goi[0].url.includes('client_secret=bi-mat') && m.goi[0].url.includes('code=c'), 'đổi code ở máy chủ bằng App Secret');
});

test('chọn Trang: phiên của người khác 410; lưu + tự đăng ký webhook; đăng ký lỗi thì ghi "cần kết nối lại"', async (t) => {
  const tamCua = (nguoi) => ({ nguoi, cong_ty_id: CT, trang: [{ id: '1111111', ten: 'A', token: maHoa('page-tok', ENV) }] });
  const body = JSON.stringify({ tam: TAM, module_id: MOD, trang: ['1111111'] });
  const gui = (url) => fetch(`${url}/facebook/chon`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body });

  let url = await moMay(t, { db: dbGia(), quanTri: dbGia({ ket_noi_tam_lay: tamCua('u-khac') }), goiMang: mangGia([]) });
  assert.strictEqual((await gui(url)).status, 410);

  const db = dbGia();
  const qt = dbGia({ ket_noi_tam_lay: tamCua('u1'), luu_ket_noi_kenh: 'kn-1' });
  const m = mangGia([['/debug_token', { data: { is_valid: true, app_id: '42', scopes: ['pages_messaging'], expires_at: 0 } }], ['/subscribed_apps', { success: true }]]);
  url = await moMay(t, { db, quanTri: qt, goiMang: m });
  assert.deepStrictEqual(await (await gui(url)).json(), [{ id: '1111111', ten: 'A', ok: true }]);
  assert.ok(!db.goi.some(([x]) => x === 'luu_ket_noi_kenh'), 'không ghi token bằng phiên người dùng');
  const luu = qt.goi.find(([x]) => x === 'luu_ket_noi_kenh')[1];
  assert.strictEqual(luu.p_nguoi, 'u1', 'DB kiểm quyền theo người đã đăng nhập');
  assert.match(luu.p_token, /^v1:/);
  assert.deepStrictEqual(luu.p_quyen, ['pages_messaging']);
  const dk = m.goi.find((x) => x.url.includes('/1111111/subscribed_apps'));
  assert.strictEqual(dk.method, 'POST');
  assert.match(dk.body, /subscribed_fields=messages%2Cmessaging_postbacks%2Cmessage_echoes/);
  assert.ok(qt.goi.some(([x]) => x === 'ket_noi_tam_xoa'), 'xoá kết nối tạm');

  const qt2 = dbGia({ ket_noi_tam_lay: tamCua('u1'), luu_ket_noi_kenh: 'kn-2' });
  url = await moMay(t, { db: dbGia(), quanTri: qt2,
    goiMang: mangGia([['/debug_token', { data: { is_valid: true, app_id: '42' } }], ['/subscribed_apps', { error: { message: '(#200) thiếu quyền' } }, false]]) });
  const kq = await (await gui(url)).json();
  assert.strictEqual(kq[0].ok, false);
  assert.match(kq[0].loi, /#200/);
  assert.strictEqual(qt2.goi.find(([x]) => x === 'ket_noi_ghi_kiem')[1].p_hop_le, false);
});

test('gỡ: huỷ đăng ký webhook bằng token đã giải mã rồi gọi go_ket_noi_kenh', async (t) => {
  const db = dbGia({ 'from:ket_noi_kenh': { kenh: 'facebook', tai_khoan: '1111111' } });
  const m = mangGia([['/1111111/subscribed_apps', { success: true }]]);
  const url = await moMay(t, { db, quanTri: dbGia({ lay_token_kenh: maHoa('page-tok', ENV) }), goiMang: m });
  const r = await fetch(`${url}/${MOD}/go`, { method: 'POST' });
  assert.strictEqual(r.status, 200);
  assert.strictEqual(m.goi[0].method, 'DELETE');
  assert.ok(m.goi[0].url.includes('access_token=page-tok'));
  assert.ok(db.goi.some(([x]) => x === 'go_ket_noi_kenh'));
});

test('kiemTokenKenh: hỏng → ghi_kiem false; khác Trang → false; mất mạng → bỏ qua; chưa cấu hình → không gọi DB', async () => {
  const db = dbGia({ ket_noi_can_kiem: [
    { id: 'a', kenh: 'facebook', tai_khoan: '1111111', token: maHoa('chet', ENV) },
    { id: 'b', kenh: 'facebook', tai_khoan: '2222222', token: maHoa('nham', ENV) },
    { id: 'c', kenh: 'facebook', tai_khoan: '3333333', token: maHoa('mang', ENV) },
  ] });
  const m = async (url) => {
    if (url.includes('input_token=chet')) return { ok: true, json: async () => ({ data: { is_valid: false, error: { message: 'Session has expired' } } }) };
    if (url.includes('input_token=nham')) return { ok: true, json: async () => ({ data: { is_valid: true, app_id: '42', profile_id: '999' } }) };
    throw new Error('ETIMEDOUT');
  };
  assert.strictEqual(await kiemTokenKenh({ db, env: ENV, goiMang: m }), 3);
  const ghi = db.goi.filter(([x]) => x === 'ket_noi_ghi_kiem').map(([, p]) => [p.p_id, p.p_hop_le, p.p_loi]);
  assert.deepStrictEqual(ghi, [['a', false, 'Session has expired'], ['b', false, 'Token không còn là của Trang này']]);
  const db2 = dbGia();
  assert.strictEqual(await kiemTokenKenh({ db: db2, env: {} }), 0);
  assert.strictEqual(db2.goi.length, 0);

  // lỗi ở phía mình (App Secret sai → Graph báo lỗi; khoá mã hoá đổi) → dừng cả lượt, KHÔNG đánh hỏng / báo hàng loạt
  const db3 = dbGia({ ket_noi_can_kiem: [{ id: 'a', kenh: 'facebook', tai_khoan: '1', token: maHoa('t', ENV) }, { id: 'b', kenh: 'facebook', tai_khoan: '2', token: maHoa('t', ENV) }] });
  await kiemTokenKenh({ db: db3, env: ENV, goiMang: async () => ({ ok: false, json: async () => ({ error: { message: 'Error validating client secret' } }) }) });
  await kiemTokenKenh({ db: db3, env: { ...ENV, KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64') }, goiMang: m });
  assert.ok(!db3.goi.some(([x]) => x === 'ket_noi_ghi_kiem'));
});

test('dán tay: không quyền → 403, không gọi Facebook; có quyền → kiểm token đúng Trang, ghi qua service_role kèm người bấm', async (t) => {
  const body = JSON.stringify({ cong_ty_id: CT, kenh: 'facebook', tai_khoan: '1111111', ten: 'A', module_id: MOD, token: 'EAAB-token-dai-hon-hai-muoi' });
  const gui = (url) => fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body });
  const m = mangGia([['graph.facebook.com/me?', { id: '1111111' }], ['/subscribed_apps', { success: true }]]);
  let url = await moMay(t, { db: dbGia({ quan_ly_ket_noi: false }), quanTri: dbGia(), goiMang: m });
  assert.strictEqual((await gui(url)).status, 403);
  assert.strictEqual(m.goi.length, 0);
  const qt = dbGia({ luu_ket_noi_kenh: 'kn-1' });
  url = await moMay(t, { db: dbGia({ quan_ly_ket_noi: true }), quanTri: qt, goiMang: m });
  assert.strictEqual((await gui(url)).status, 201);
  const luu = qt.goi.find(([x]) => x === 'luu_ket_noi_kenh')[1];
  assert.strictEqual(luu.p_nguoi, 'u1');
  assert.strictEqual(giaiMa(luu.p_token, ENV), 'EAAB-token-dai-hon-hai-muoi');
});

test('giaiMa: không nhận tag bị cắt ngắn / chuỗi quá ngắn', () => {
  const b = Buffer.from(maHoa('abc', ENV).slice(3), 'base64');
  assert.throws(() => giaiMa(`v1:${Buffer.concat([b.subarray(0, 12), b.subarray(12, 16), b.subarray(28)]).toString('base64')}`, ENV));
  assert.throws(() => giaiMa('v1:AAAA', ENV), /định dạng/);
});

test('cài đặt Trang (034, 037): PUT so-huu gửi đúng tham số (kèm khu vực); sai dạng → 400; id lạ → 404; GET lua-chon trả dữ liệu DB', async (t) => {
  const db = dbGia({ ket_noi_lua_chon: { cong_ty: [{ id: CT, ten: 'Metalla' }], nguoi: [] }, dat_so_huu_ket_noi: null });
  const url = await moMay(t, { db, quanTri: dbGia(), goiMang: mangGia([]) });
  const KN = '40000000-0000-0000-0000-000000000004';
  const NV = '50000000-0000-0000-0000-000000000005';
  const put = (id, body) => fetch(`${url}/${id}/so-huu`, { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  assert.strictEqual((await put(KN, { cong_ty_so_huu_id: CT, phu_trach_id: NV })).status, 200);
  assert.deepStrictEqual(db.goi.find(([x]) => x === 'dat_so_huu_ket_noi')[1], { p_id: KN, p_cong_ty: CT, p_phu_trach: NV, p_khu_vuc: null }, 'không gửi khu vực = bỏ khu vực');
  const KV = '60000000-0000-0000-0000-000000000006';
  assert.strictEqual((await put(KN, { cong_ty_so_huu_id: CT, phu_trach_id: NV, khu_vuc_id: KV })).status, 200);
  assert.strictEqual(db.goi.filter(([x]) => x === 'dat_so_huu_ket_noi').at(-1)[1].p_khu_vuc, KV);
  assert.strictEqual((await put(KN, { cong_ty_so_huu_id: CT, phu_trach_id: NV, khu_vuc_id: 'hcm' })).status, 400);
  assert.strictEqual((await put(KN, { cong_ty_so_huu_id: null, phu_trach_id: null })).status, 200, 'xoá cài đặt');
  assert.strictEqual((await put(KN, { cong_ty_so_huu_id: 'khong-phai-uuid', phu_trach_id: null })).status, 400);
  assert.strictEqual((await put(KN, { cong_ty_so_huu_id: CT, phu_trach_id: null, la: 1 })).status, 400, 'không nhận trường lạ');
  assert.strictEqual((await put('xyz', { cong_ty_so_huu_id: null, phu_trach_id: null })).status, 404);
  assert.deepStrictEqual(await (await fetch(`${url}/${KN}/lua-chon`)).json(), { cong_ty: [{ id: CT, ten: 'Metalla' }], nguoi: [] });
  assert.strictEqual(db.goi.filter(([x]) => x === 'ket_noi_lua_chon').at(-1)[1].p_cong_ty, null);
  await fetch(`${url}/${KN}/lua-chon?cong_ty_id=${CT}`);
  assert.strictEqual(db.goi.filter(([x]) => x === 'ket_noi_lua_chon').at(-1)[1].p_cong_ty, CT, 'người + khu vực theo công ty đang chọn');
  await fetch(`${url}/${KN}/lua-chon?cong_ty_id=rac`);
  assert.strictEqual(db.goi.filter(([x]) => x === 'ket_noi_lua_chon').at(-1)[1].p_cong_ty, null, 'id rác → bỏ qua');
});

test('chạy tự động (040): PUT chay-tu-dong gửi danh sách (bỏ trùng) + bật/tắt; sai dạng → 400', async (t) => {
  const db = dbGia({ dat_chay_tu_dong: 2 });
  const url = await moMay(t, { db, quanTri: dbGia(), goiMang: mangGia([]) });
  const A = '40000000-0000-0000-0000-00000000000a';
  const B = '40000000-0000-0000-0000-00000000000b';
  const put = (body) => fetch(`${url}/chay-tu-dong`, { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  const r = await put({ ids: [A, B, A], chay: false });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { so: 2 });
  assert.deepStrictEqual(db.goi.find(([x]) => x === 'dat_chay_tu_dong')[1], { p_ids: [A, B], p_chay: false });
  assert.strictEqual((await put({ ids: [], chay: true })).status, 400, 'rỗng');
  assert.strictEqual((await put({ ids: ['x'], chay: true })).status, 400, 'id sai');
  assert.strictEqual((await put({ ids: [A], chay: 'co' })).status, 400, 'không phải bật/tắt');
  assert.strictEqual((await put({ ids: [A], chay: true, la: 1 })).status, 400, 'trường lạ');
});

test('nhật ký tự động (041): GET đọc theo công ty, lọc Trang; thiếu công ty → 400; id Trang rác → bỏ lọc', async (t) => {
  const db = dbGia({ nhat_ky_tu_dong: [{ id: 1, viec: 'tim_sdt', ket_qua: 'xong' }] });
  const url = await moMay(t, { db, quanTri: dbGia(), goiMang: mangGia([]) });
  const KN = '40000000-0000-0000-0000-00000000000a';
  assert.deepStrictEqual(await (await fetch(`${url}/nhat-ky-tu-dong?cong_ty_id=${CT}&ket_noi_id=${KN}&kenh=zalo`)).json(), [{ id: 1, viec: 'tim_sdt', ket_qua: 'xong' }]);
  assert.deepStrictEqual(db.goi.at(-1), ['nhat_ky_tu_dong', { p_cong_ty: CT, p_ket_noi: KN, p_kenh: 'zalo', p_toi_da: 100 }]);
  await fetch(`${url}/nhat-ky-tu-dong?cong_ty_id=${CT}&kenh=rac`);
  assert.strictEqual(db.goi.at(-1)[1].p_kenh, null, 'kênh lạ → bỏ lọc');
  await fetch(`${url}/nhat-ky-tu-dong?cong_ty_id=${CT}&ket_noi_id=rac`);
  assert.strictEqual(db.goi.at(-1)[1].p_ket_noi, null);
  assert.strictEqual((await fetch(`${url}/nhat-ky-tu-dong`)).status, 400);
});

test('kiemTrang: token đúng Trang + đăng ký app QLCV2 có messages; app khác / chưa đặt FB_APP_ID / token hỏng', async () => {
  const bang = (apps) => mangGia([
    ['/subscribed_apps', { data: apps }],
    ['/me?', { id: '111', name: 'Trang A' }],
  ]);
  const g = (env, apps) => taoGraph({ env, goiMang: bang(apps) });
  let kq = await g(ENV, [{ id: '42', name: 'QLCV2', subscribed_fields: ['messages', 'message_echoes'] }, { id: '99', name: 'App QLCV1' }]).kiemTrang('111', 'tok');
  assert.deepStrictEqual([kq.tokenOk, kq.ten, kq.dungTrang, kq.daDangKyQlcv2, kq.coTruongTin], [true, 'Trang A', true, true, true]);
  assert.deepStrictEqual(kq.ungDung.map((a) => a.ten), ['QLCV2', 'App QLCV1']);
  kq = await g(ENV, [{ id: '99', name: 'App QLCV1', subscribed_fields: ['messages'] }]).kiemTrang('111', 'tok');
  assert.deepStrictEqual([kq.daDangKyQlcv2, kq.coTruongTin], [false, null], 'chỉ đăng ký app khác → tin không về QLCV2');
  kq = await g({ ...ENV, FB_APP_ID: undefined }, []).kiemTrang('222', 'tok');
  assert.deepStrictEqual([kq.dungTrang, kq.daDangKyQlcv2, kq.appQlcv2], [false, null, null], 'chưa đặt FB_APP_ID: chưa so được; token của Trang khác');
  kq = await taoGraph({ env: ENV, goiMang: mangGia([['/me?', { error: { message: 'Invalid OAuth access token' } }, false]]) }).kiemTrang('111', 'tok');
  assert.deepStrictEqual([kq.tokenOk, kq.loi], [false, 'Invalid OAuth access token']);
});

test('GET /:id/kiem: giải mã token ở máy chủ, trả kết quả, KHÔNG trả token; kênh khác → 400; không thấy → 404', async (t) => {
  const KN = '40000000-0000-0000-0000-000000000004';
  const m = mangGia([['/subscribed_apps', { data: [{ id: '42', name: 'QLCV2', subscribed_fields: ['messages'] }] }], ['/me?', { id: '111', name: 'Trang A' }]]);
  const url = await moMay(t, { db: dbGia({ 'from:ket_noi_kenh': { kenh: 'facebook', tai_khoan: '111' } }), quanTri: dbGia({ lay_token_kenh: maHoa('page-tok-bi-mat', ENV) }), goiMang: m });
  const r = await fetch(`${url}/${KN}/kiem`);
  const ra = await r.text();
  assert.strictEqual(r.status, 200);
  assert.ok(!ra.includes('page-tok-bi-mat'), 'không lộ token');
  assert.strictEqual(JSON.parse(ra).daDangKyQlcv2, true);
  assert.ok(m.goi.every((x) => x.url.includes('access_token=page-tok-bi-mat')), 'gọi Facebook bằng token đã giải mã');
  const url2 = await moMay(t, { db: dbGia({ 'from:ket_noi_kenh': { kenh: 'zalo', tai_khoan: '1' } }), quanTri: dbGia(), goiMang: mangGia([]) });
  assert.strictEqual((await fetch(`${url2}/${KN}/kiem`)).status, 400);
  const url3 = await moMay(t, { db: dbGia(), quanTri: dbGia(), goiMang: mangGia([]) });
  assert.strictEqual((await fetch(`${url3}/${KN}/kiem`)).status, 404);
});
