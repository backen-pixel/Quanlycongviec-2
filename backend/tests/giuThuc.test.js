// Giữ thức (Render Free): gọi đúng địa chỉ công khai, lỗi mạng không làm sập, tắt được, mặc định chỉ bật ở production.
const test = require('node:test');
const assert = require('node:assert');
const { diaChiGoi, goiMotLuot, batGiuThuc } = require('../src/giuThuc');

test('diaChiGoi: web + API riêng (API_URL_GOC thắng địa chỉ Render), bỏ trùng, bỏ giá trị không phải URL', () => {
  assert.deepStrictEqual(diaChiGoi({ APP_URL: 'https://qlcv2.onrender.com/', API_URL_GOC: 'https://be.beppro.io.vn', RENDER_EXTERNAL_URL: 'https://qlcv2-api.onrender.com' }),
    ['https://qlcv2.onrender.com/api/suc-khoe', 'https://be.beppro.io.vn/api/suc-khoe']);
  assert.deepStrictEqual(diaChiGoi({ APP_URL: 'https://a.vn', RENDER_EXTERNAL_URL: 'https://a.vn' }), ['https://a.vn/api/suc-khoe']);
  assert.deepStrictEqual(diaChiGoi({ APP_URL: 'khong-phai-url' }), []);
});

test('goiMotLuot: báo từng địa chỉ; lỗi mạng / hết giờ không ném ra', async () => {
  const kq = await goiMotLuot(['https://ok/api/suc-khoe', 'https://hong/api/suc-khoe'], async (url) => {
    if (url.includes('hong')) throw Object.assign(new Error('x'), { name: 'TimeoutError' });
    return { ok: true, status: 200 };
  });
  assert.deepStrictEqual(kq, [{ url: 'https://ok/api/suc-khoe', ok: true, ma: 200 }, { url: 'https://hong/api/suc-khoe', ok: false, ma: 'timeout' }]);
});

test('batGiuThuc: dev mặc định tắt; production bật 10 phút; GIU_THUC_PHUT=0 tắt; thiếu địa chỉ thì không bật', () => {
  const ghi = []; const log = { log: (s) => ghi.push(s), warn: () => {} };
  batGiuThuc({ env: { APP_URL: 'https://a.vn' }, log });
  assert.strictEqual(ghi.length, 0, 'máy dev không tự gọi');
  const dung = batGiuThuc({ env: { NODE_ENV: 'production', APP_URL: 'https://a.vn' }, log });
  assert.match(ghi[0], /a\.vn\/api\/suc-khoe mỗi 10 phút/);
  dung();
  batGiuThuc({ env: { NODE_ENV: 'production', APP_URL: 'https://a.vn', GIU_THUC_PHUT: '0' }, log });
  batGiuThuc({ env: { NODE_ENV: 'production' }, log });
  assert.strictEqual(ghi.length, 1);
});
