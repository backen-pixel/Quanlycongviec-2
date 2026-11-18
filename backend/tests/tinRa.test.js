// Thợ gửi tin trả lời khách (033): gửi qua Send API bằng token đã giải mã, báo mã tin thật; thiếu khách / token / kênh lạ → báo lỗi.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const { maHoa } = require('../src/helpers/maHoa');
const { guiTinRa } = require('../src/luong/tinRa');

const ENV = { KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64'), FB_APP_ID: '42', FB_APP_SECRET: 's' };

test('guiTinRa: gửi đúng người nhận + nội dung + token; báo mã tin; lỗi thì báo lỗi để DB hẹn lại', async () => {
  const goi = [];
  const db = { rpc: async (ten, p) => {
    goi.push([ten, p]);
    if (ten === 'tin_ra_nhat') return { data: [
      { id: 'a', kenh: 'facebook', ma_khach: 'psid-1', token: maHoa('page-tok', ENV), noi_dung: 'Chào anh' },
      { id: 'b', kenh: 'facebook', ma_khach: null, token: maHoa('page-tok', ENV), noi_dung: 'x' },
      { id: 'c', kenh: 'tiktok', ma_khach: 'u', token: 'v1:x', noi_dung: 'x' },
      { id: 'd', kenh: 'facebook', ma_khach: 'psid-2', token: maHoa('page-tok', ENV), noi_dung: 'loi' },
    ] };
    return { data: null };
  } };
  const mang = [];
  const goiMang = async (url, o) => {
    const body = new URLSearchParams(String(o.body));
    mang.push({ url, body });
    if (JSON.parse(body.get('recipient')).id === 'psid-2') return { ok: false, json: async () => ({ error: { message: '(#10) Ngoài khung 24 giờ' } }) };
    return { ok: true, json: async () => ({ recipient_id: 'psid-1', message_id: 'mid.ok' }) };
  };
  assert.strictEqual(await guiTinRa({ db, env: ENV, goiMang }), 4);
  assert.strictEqual(mang[0].url, 'https://graph.facebook.com/me/messages');
  assert.deepStrictEqual(JSON.parse(mang[0].body.get('message')), { text: 'Chào anh' });
  assert.strictEqual(mang[0].body.get('messaging_type'), 'RESPONSE');
  assert.strictEqual(mang[0].body.get('access_token'), 'page-tok');
  const xong = goi.filter(([t]) => t === 'tin_ra_xong').map(([, p]) => [p.p_id, p.p_ma_tin, p.p_loi]);
  assert.deepStrictEqual(xong, [
    ['a', 'mid.ok', null],
    ['b', null, 'Không tìm thấy id khách trên kênh'],
    ['c', null, 'Chưa hỗ trợ gửi tin qua tiktok'],
    ['d', null, '(#10) Ngoài khung 24 giờ'],
  ]);
});

test('guiTinRa: chưa cấu hình Facebook → không nhặt tin (tin nằm chờ, không bị đánh lỗi)', async () => {
  const goi = [];
  assert.strictEqual(await guiTinRa({ db: { rpc: async (t) => { goi.push(t); return { data: [] }; } }, env: {} }), 0);
  assert.strictEqual(goi.length, 0);
});
