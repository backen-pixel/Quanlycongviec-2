// Chạy: node --test frontend/src/lib/apiLamMoi.test.js
// K3 (soát vòng 1): mở app khi token quá hạn mà bước làm mới token gặp 5xx / mất mạng thì GIỮ phiên, báo "thử lại".
// Chạy interceptor THẬT của api.js với adapter giả (không mạng, không máy chủ).
import test from 'node:test';
import assert from 'node:assert/strict';
import axios, { AxiosError } from 'axios';

const kho = () => { const m = new Map(); return { getItem: (k) => (m.has(k) ? m.get(k) : null), setItem: (k, v) => m.set(k, String(v)), removeItem: (k) => m.delete(k), has: (k) => m.has(k) }; };
const local = kho(); const session = kho(); const chuyenTrang = [];
Object.defineProperty(globalThis, 'localStorage', { value: local, configurable: true });
Object.defineProperty(globalThis, 'sessionStorage', { value: session, configurable: true });
Object.defineProperty(globalThis, 'window', { value: { location: { assign: (u) => chuyenTrang.push(u) }, dispatchEvent: () => true }, configurable: true });
const { default: api } = await import('./api.js');
const { xuLyLoiTaiToi } = await import('./cuaGhi.js');

function loiHttp(config, status, data = {}) {
  return new AxiosError('x', status >= 500 ? 'ERR_BAD_RESPONSE' : 'ERR_BAD_REQUEST', config, {}, { status, data, headers: {}, config });
}
const loiMang = (config) => new AxiosError('mất mạng', 'ERR_NETWORK', config, {});
const ok = (config, data) => ({ data, status: 200, statusText: 'OK', headers: {}, config });

/** toi: các lần gọi /auth/toi lần lượt; lamMoi: kết quả của /auth/lam-moi. */
function dung({ toi, lamMoi }) {
  const goi = { toi: 0, lamMoi: 0 };
  api.defaults.adapter = async (config) => {
    if (config.url === '/auth/toi') return toi[goi.toi++](config);
    throw new Error(`gọi lạ: ${config.url}`);
  };
  axios.defaults.adapter = async (config) => { goi.lamMoi++; return lamMoi(config); };
  local.setItem('token', 'cu'); local.setItem('refresh_token', 'rf'); chuyenTrang.length = 0;
  return goi;
}
const het = (config) => { throw loiHttp(config, 401, { loi: 'Phiên hết hạn' }); };

test('làm mới token gặp 503: ném lỗi TẠM (503), giữ phiên, không về trang đăng nhập; mở app thì "thử lại" chứ không "bỏ phiên"', async () => {
  const goi = dung({ toi: [het], lamMoi: (c) => { throw loiHttp(c, 503, { loi: 'bận', ma: 'THU_LAI_SAU' }); } });
  const e = await api.get('/auth/toi').then(() => null, (x) => x);
  assert.equal(e.response.status, 503, 'không được ném lại 401 gốc');
  assert.equal(xuLyLoiTaiToi(e, 0), 'thu_lai');
  assert.equal(local.has('token'), true); assert.equal(local.has('refresh_token'), true);
  assert.deepEqual(chuyenTrang, []); assert.equal(goi.lamMoi, 1);
});

test('làm mới token mất mạng: cũng lỗi tạm, giữ phiên', async () => {
  dung({ toi: [het], lamMoi: (c) => { throw loiMang(c); } });
  const e = await api.get('/auth/toi').then(() => null, (x) => x);
  assert.equal(e.response, undefined);
  assert.equal(xuLyLoiTaiToi(e, 0), 'thu_lai');
  assert.equal(local.has('token'), true); assert.deepEqual(chuyenTrang, []);
});

test('làm mới token bị máy chủ từ chối (401): vẫn bỏ phiên và về trang đăng nhập (đúng ý)', async () => {
  dung({ toi: [het], lamMoi: (c) => { throw loiHttp(c, 401, { loi: 'Refresh token hỏng' }); } });
  const e = await api.get('/auth/toi').then(() => null, (x) => x);
  assert.equal(xuLyLoiTaiToi(e, 0), 'bo_phien');
  assert.equal(local.has('token'), false); assert.deepEqual(chuyenTrang, ['/login']);
});

test('làm mới được thì gửi lại đúng một lần và thành công', async () => {
  const goi = dung({ toi: [het, (c) => ok(c, { nhan_vien: { id: 'n1' } })], lamMoi: (c) => ok(c, { token: 'moi', refresh_token: 'rf2' }) });
  const r = await api.get('/auth/toi');
  assert.equal(r.data.nhan_vien.id, 'n1'); assert.equal(goi.toi, 2); assert.equal(local.getItem('token'), 'moi');
});

// Làm mới TRƯỚC khi gửi: token JWT đã / sắp hết hạn thì không đợi 401 (mở app sau một đêm, cả loạt request của một màn).
const jwt = (giayConLai) => 'h.' + Buffer.from(JSON.stringify({ exp: Math.floor(Date.now() / 1000) + giayConLai })).toString('base64url') + '.k';
function dungJwt(token, lamMoi) {
  const goi = { toi: [], lamMoi: 0 };
  api.defaults.adapter = async (config) => { goi.toi.push(config.headers.Authorization); return ok(config, { nhan_vien: { id: 'n1' } }); };
  axios.defaults.adapter = async (config) => { goi.lamMoi++; return lamMoi(config); };
  local.setItem('token', token); local.setItem('refresh_token', 'rf'); chuyenTrang.length = 0;
  return goi;
}

test('token đã hết hạn: làm mới trước, gửi một lần với token mới, không có lượt 401; nhiều request cùng lúc chỉ làm mới một lần', async () => {
  const moi = jwt(3600);
  const goi = dungJwt(jwt(-60), (c) => ok(c, { token: moi, refresh_token: 'rf2' }));
  await Promise.all([api.get('/auth/toi'), api.get('/auth/toi'), api.get('/auth/toi')]);
  assert.equal(goi.lamMoi, 1);
  assert.deepEqual(goi.toi, [`Bearer ${moi}`, `Bearer ${moi}`, `Bearer ${moi}`]);
});

test('token còn hạn dài, hoặc không đọc được hạn: không làm mới trước', async () => {
  for (const token of [jwt(3600), 'khong-phai-jwt']) {
    const goi = dungJwt(token, () => { throw new Error('không được làm mới'); });
    await api.get('/auth/toi');
    assert.equal(goi.lamMoi, 0); assert.deepEqual(goi.toi, [`Bearer ${token}`]);
  }
});

test('token còn dưới 30 giây cũng làm mới trước; làm mới hỏng (503) thì vẫn gửi token cũ, không đăng xuất', async () => {
  const cu = jwt(10);
  const goi = dungJwt(cu, (c) => { throw loiHttp(c, 503, { loi: 'bận' }); });
  await api.get('/auth/toi');
  assert.equal(goi.lamMoi, 1); assert.deepEqual(goi.toi, [`Bearer ${cu}`]);
  assert.equal(local.getItem('token'), cu); assert.deepEqual(chuyenTrang, []);
});

// (soát PR #36) đồng hồ máy người dùng lệch: tính hạn theo tuổi thọ token (exp − iat) và lúc nhận token trên máy này (token_luc)
const jwtMayChu = (lechGiay, tuoiGiay = 3600) => { const iat = Math.floor(Date.now() / 1000) - lechGiay;
  return 'h.' + Buffer.from(JSON.stringify({ iat, exp: iat + tuoiGiay })).toString('base64url') + '.k'; };

test('đồng hồ máy chạy NHANH 3 giờ: token vừa nhận vẫn còn hạn, không làm mới trước mỗi lần gọi', async () => {
  const t = jwtMayChu(3 * 3600);   // máy chủ cấp lúc "3 giờ trước" theo đồng hồ máy này
  const goi = dungJwt(t, () => { throw new Error('không được làm mới'); });
  local.setItem('token_luc', String(Date.now()));
  await api.get('/auth/toi'); await api.get('/auth/toi');
  assert.equal(goi.lamMoi, 0); assert.deepEqual(goi.toi, [`Bearer ${t}`, `Bearer ${t}`]);
});

test('đồng hồ máy chạy CHẬM 3 giờ: nhận token đã hơn 1 giờ thì vẫn làm mới trước', async () => {
  const moi = jwtMayChu(0);
  const goi = dungJwt(jwtMayChu(-3 * 3600), (c) => ok(c, { token: moi, refresh_token: 'rf2' }));
  local.setItem('token_luc', String(Date.now() - 3601 * 1000));
  await api.get('/auth/toi');
  assert.equal(goi.lamMoi, 1); assert.deepEqual(goi.toi, [`Bearer ${moi}`]);
  assert.ok(Math.abs(Number(local.getItem('token_luc')) - Date.now()) < 5000, 'làm mới xong ghi lại lúc nhận token');
});
