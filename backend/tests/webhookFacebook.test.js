// Webhook Facebook: chữ ký, xác minh đăng ký, tách sự kiện, ghi hàng đợi; thợ đọc tin (vào / echo / tệp) và báo kết quả.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const express = require('express');
const { taoRouter, dungChuKy, tachSuKienFacebook } = require('../src/routes/webhook');
const { xuLyTinVao, docFacebook } = require('../src/luong/tinVao');
const { kiemTokenTrang } = require('../src/routes/ketNoi');

const BI_MAT = 'app-secret-thu';
const ky = (s) => `sha256=${crypto.createHmac('sha256', BI_MAT).update(s).digest('hex')}`;
const BODY = {
  object: 'page',
  entry: [{ id: '111', time: 1, messaging: [
    { sender: { id: 'psid-1' }, recipient: { id: '111' }, timestamp: 1763452800000, message: { mid: 'm.1', text: 'Cho hỏi giá' } },
    { sender: { id: 'psid-1' }, recipient: { id: '111' }, timestamp: 1, read: { watermark: 1 } },
  ] }],
};

function dbGia() {
  const goi = [];
  return { goi, rpc: async (ten, p) => { goi.push([ten, p]); return { data: true }; } };
}

async function moMay(t, opts) {
  const app = express();
  app.use('/api/webhooks', taoRouter(opts));
  const may = app.listen(0);
  t.after(() => may.close());
  return `http://127.0.0.1:${may.address().port}/api/webhooks/facebook`;
}

test('dungChuKy: đúng / sai / thiếu / thiếu bí mật', () => {
  const s = Buffer.from('{"a":1}');
  assert.ok(dungChuKy(s, ky(s), BI_MAT));
  assert.ok(!dungChuKy(s, ky('{"a":2}'), BI_MAT));
  assert.ok(!dungChuKy(s, undefined, BI_MAT));
  assert.ok(!dungChuKy(s, 'sha256=abc', BI_MAT));
  assert.ok(!dungChuKy(s, ky(s), ''));
});

test('tachSuKienFacebook: chỉ lấy tin nhắn có mid, bỏ "đã xem" và body không phải page', () => {
  assert.deepStrictEqual(tachSuKienFacebook(BODY).map((x) => [x.taiKhoan, x.maSuKien]), [['111', 'm.1']]);
  assert.deepStrictEqual(tachSuKienFacebook({ object: 'user' }), []);
  assert.deepStrictEqual(tachSuKienFacebook(null), []);
});

test('HTTP GET: xác minh đăng ký đúng token thì trả challenge, sai thì 403', async (t) => {
  const url = await moMay(t, { db: dbGia, env: { FB_VERIFY_TOKEN: 'xac-minh', FB_APP_SECRET: BI_MAT } });
  const ok = await fetch(`${url}?hub.mode=subscribe&hub.verify_token=xac-minh&hub.challenge=12345`);
  assert.strictEqual(ok.status, 200);
  assert.strictEqual(await ok.text(), '12345');
  assert.strictEqual((await fetch(`${url}?hub.mode=subscribe&hub.verify_token=sai&hub.challenge=1`)).status, 403);
});

test('HTTP POST: sai chữ ký 401, chưa cấu hình 503, đúng thì ghi từng tin vào hàng đợi', async (t) => {
  const db = dbGia();
  const url = await moMay(t, { db: () => db, env: { FB_APP_SECRET: BI_MAT } });
  const s = JSON.stringify(BODY);
  const gui = (chuKy) => fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Hub-Signature-256': chuKy }, body: s });
  const ghiTin = () => db.goi.filter(([ten]) => ten === 'nhan_tin_vao');   // bỏ lời đọc khoá HST (app_kenh_tat_ca)
  assert.strictEqual((await gui(ky('khac'))).status, 401);
  assert.strictEqual(ghiTin().length, 0);
  const r = await gui(ky(s));
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(ghiTin(), [['nhan_tin_vao', { p_kenh: 'facebook', p_tai_khoan: '111', p_ma_su_kien: 'm.1', p_du_lieu: BODY.entry[0].messaging[0] }]]);

  const url2 = await moMay(t, { db: dbGia, env: {} });
  assert.strictEqual((await fetch(url2, { method: 'POST', body: s })).status, 503);
});

test('HTTP POST: một sự kiện lỗi dữ liệu (có SQLSTATE) bị bỏ, vẫn 200; lỗi không mã (mất DB) → 500 để Meta gửi lại', async (t) => {
  const s = JSON.stringify({ object: 'page', entry: [{ id: '111', messaging: [
    { sender: { id: 'a' }, message: { mid: 'to-qua' } }, { sender: { id: 'b' }, message: { mid: 'ok' } }] }] });
  const goi = [];
  const db = { rpc: async (ten, p) => { goi.push(p.p_ma_su_kien); return p.p_ma_su_kien === 'to-qua' ? { error: { code: '23514', message: 'check' } } : { data: true }; } };
  const url = await moMay(t, { db: () => db, env: { FB_APP_SECRET: BI_MAT } });
  const gui = () => fetch(url, { method: 'POST', headers: { 'X-Hub-Signature-256': ky(s) }, body: s });
  assert.strictEqual((await gui()).status, 200);
  assert.deepStrictEqual(goi, ['to-qua', 'ok']);
  const url2 = await moMay(t, { db: () => ({ rpc: async () => ({ error: { message: 'fetch failed' } }) }), env: { FB_APP_SECRET: BI_MAT } });
  assert.strictEqual((await fetch(url2, { method: 'POST', headers: { 'X-Hub-Signature-256': ky(s) }, body: s })).status, 500);
});

test('kiemTokenTrang: đúng Trang → null; khác Trang / Facebook từ chối / mất mạng → câu lỗi', async () => {
  const tl = (ok, body) => async () => ({ ok, json: async () => body });
  assert.strictEqual(await kiemTokenTrang('tok', '111', tl(true, { id: '111' })), null);
  assert.match(await kiemTokenTrang('tok', '111', tl(true, { id: '999' })), /không phải của Trang/);
  assert.match(await kiemTokenTrang('tok', '111', tl(false, { error: {} })), /không nhận token/);
  assert.match(await kiemTokenTrang('tok', '111', async () => { throw new Error('ENOTFOUND'); }), /Không gọi được Facebook/);
});

test('docFacebook: echo thiếu người nhận bị chặn (không thành khách "undefined"); URL tệp không phải https bị bỏ', () => {
  assert.throws(() => docFacebook('111', { sender: { id: '111' }, timestamp: 1, message: { mid: 'e', is_echo: true } }), /thiếu người gửi/);
  const r = docFacebook('111', { sender: { id: 'p' }, timestamp: 1, message: { mid: 'x', attachments: [{ type: 'file', payload: { url: 'javascript:alert(1)' } }] } });
  assert.deepStrictEqual(r.p_tep, [{ loai: 'file', url: null }]);
});

test('docFacebook: tin khách → vào; Page tự gửi (echo) → ra, khách là người nhận; tệp giữ loại + URL', () => {
  const vao = docFacebook('111', BODY.entry[0].messaging[0]);
  assert.strictEqual(vao.p_chieu, 'vao');
  assert.strictEqual(vao.p_ma_khach, 'psid-1');
  assert.strictEqual(vao.p_noi_dung, 'Cho hỏi giá');
  assert.strictEqual(vao.p_luc, new Date(1763452800000).toISOString());
  const echo = docFacebook('111', { sender: { id: '111' }, recipient: { id: 'psid-1' }, timestamp: 2,
    message: { mid: 'm.2', is_echo: true, attachments: [{ type: 'image', payload: { url: 'https://x/y.jpg' } }] } });
  assert.strictEqual(echo.p_chieu, 'ra');
  assert.strictEqual(echo.p_ma_khach, 'psid-1');
  assert.strictEqual(echo.p_noi_dung, null);
  assert.deepStrictEqual(echo.p_tep, [{ loai: 'image', url: 'https://x/y.jpg' }]);
  assert.throws(() => docFacebook('111', { message: { mid: 'm.3' } }), /thiếu người gửi/);
});

test('xuLyTinVao: mỗi tin một lần gọi ghi_tin_vao (ghi + báo xong trong DB); kênh lạ báo lỗi ngay; nhặt lỗi thì ném', async () => {
  const goi = [];
  const db = { rpc: async (ten, p) => {
    goi.push([ten, p]);
    if (ten === 'tin_vao_nhat') return { data: [
      { id: 1, kenh: 'facebook', tai_khoan: '111', du_lieu: BODY.entry[0].messaging[0] },
      { id: 2, kenh: 'tiktok', tai_khoan: 'oa', du_lieu: {} },
      { id: 3, kenh: 'facebook', tai_khoan: '111', du_lieu: { sender: { id: 'p' }, timestamp: 1, message: { mid: 'loi' } } },
    ] };
    return { data: {} };
  } };
  assert.strictEqual(await xuLyTinVao({ db }), 3);
  assert.deepStrictEqual(goi.filter(([t]) => t === 'ghi_tin_vao').map(([, p]) => [p.p_id, p.p_tham.p_ma_tin]), [[1, BODY.entry[0].messaging[0].message.mid], [3, 'loi']],
    'tin đọc được: DB ghi + báo xong / hẹn lại trong một lần gọi');
  assert.deepStrictEqual(goi.filter(([t]) => t === 'tin_vao_xong').map(([, p]) => [p.p_id, p.p_loi]), [[2, 'Chưa hỗ trợ kênh tiktok']], 'không đọc được: báo lỗi ngay');
  assert.ok(!goi.some(([t]) => t === 'ghi_tin_khach' || t === 'khach_can_ten'), 'không còn gọi lẻ');
  await assert.rejects(xuLyTinVao({ db: { rpc: async () => ({ error: { message: 'mất kết nối' } }) } }), /mất kết nối/);
});

test('HTTP POST: nhận tin xong thì kích xử lý ngay (sau khi đã trả lời Meta); chữ ký sai thì không kích', async (t) => {
  let n = 0;
  const url = await moMay(t, { db: dbGia, env: { FB_APP_SECRET: BI_MAT }, kich: () => { n++; } });
  const s = JSON.stringify(BODY);
  assert.strictEqual((await fetch(url, { method: 'POST', headers: { 'X-Hub-Signature-256': ky('khac') }, body: s })).status, 401);
  assert.strictEqual(n, 0);
  assert.strictEqual((await fetch(url, { method: 'POST', headers: { 'X-Hub-Signature-256': ky(s) }, body: s })).status, 200);
  assert.strictEqual(n, 1);
});
