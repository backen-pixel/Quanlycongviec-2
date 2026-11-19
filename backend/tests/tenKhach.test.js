// Tên khách (038): khách mới hỏi tên trên kênh trước khi ghi; hỏi lỗi vẫn ghi tin; khách cũ bổ sung dần (Facebook, Zalo).
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('crypto');
const { maHoa } = require('../src/helpers/maHoa');
const { ghiTokenZalo } = require('../src/helpers/zaloApi');
const { xuLyTinVao, boSungTenKhach } = require('../src/luong/tinVao');

const ENV = { KHOA_TOKEN_KENH: crypto.randomBytes(32).toString('base64') };
const suKien = { sender: { id: 'psid-1' }, recipient: { id: 'P1' }, timestamp: 1, message: { mid: 'm.1', text: 'Báo giá' } };

const moi = (token) => [{ kenh: 'facebook', tai_khoan: 'P1', ma: 'psid-1', token }];   // khach_can_ten_nhieu: khách mới
function dbGia(tra = {}) {
  const goi = [];
  return { goi, rpc: async (ten, p) => { goi.push([ten, p]); return { data: tra[ten] ?? null }; } };
}
const tham = (db, ten) => db.goi.filter(([x]) => x === ten).map(([, p]) => p);
function mang(phanHoi) {
  const goi = [];
  const f = async (url, o = {}) => { goi.push({ url: String(url), headers: o.headers || {} }); return phanHoi(String(url)); };
  f.goi = goi;
  return f;
}
const ok = (d) => ({ ok: true, json: async () => d });

test('khách mới Facebook: hỏi tên bằng token Trang đã giải mã, ghi tin kèm tên, đánh dấu đã hỏi', async () => {
  const db = dbGia({ tin_vao_nhat: [{ id: 'v1', kenh: 'facebook', tai_khoan: 'P1', du_lieu: suKien }], khach_can_ten_nhieu: moi(maHoa('tok-trang', ENV)) });
  const goiMang = mang(() => ok({ name: 'Nguyễn Lan', id: 'psid-1' }));
  await xuLyTinVao({ db, env: ENV, goiMang });
  assert.match(goiMang.goi[0].url, /\/psid-1\?fields=name%2Cfirst_name%2Clast_name&access_token=tok-trang/);
  assert.deepStrictEqual(tham(db, 'khach_can_ten_nhieu')[0].p_ds, [{ kenh: 'facebook', tai_khoan: 'P1', ma: 'psid-1' }]);
  const g = tham(db, 'ghi_tin_vao')[0];
  assert.deepStrictEqual([g.p_id, g.p_tham.p_ten_khach, g.p_hoi_ten, g.p_loi_ten], ['v1', 'Nguyễn Lan', true, null], 'ghi + tên trong một lần gọi');
});

test('hỏi tên lỗi (thiếu quyền Meta) → tin vẫn ghi, tên rỗng, DB hẹn hỏi lại; khách cũ → không gọi Facebook', async () => {
  const db = dbGia({ tin_vao_nhat: [{ id: 'v1', kenh: 'facebook', tai_khoan: 'P1', du_lieu: suKien }], khach_can_ten_nhieu: moi(maHoa('tok', ENV)) });
  await xuLyTinVao({ db, env: ENV, goiMang: mang(() => ({ ok: false, json: async () => ({ error: { message: '(#200) Missing permission' } }) })) });
  const g = tham(db, 'ghi_tin_vao')[0];
  assert.deepStrictEqual([g.p_tham.p_ten_khach, g.p_hoi_ten], [null, true], 'tin vẫn ghi, ghi "đã hỏi" để hẹn lại');
  assert.match(g.p_loi_ten, /Missing permission/, 'lý do lỗi vào nhật ký');
  const cu = dbGia({ tin_vao_nhat: [{ id: 'v2', kenh: 'facebook', tai_khoan: 'P1', du_lieu: suKien }], khach_can_ten_nhieu: [] });
  const m = mang(() => { throw new Error('không được gọi'); });
  await xuLyTinVao({ db: cu, env: ENV, goiMang: m });
  assert.strictEqual(m.goi.length, 0);
  assert.strictEqual(tham(cu, 'ghi_tin_vao')[0].p_hoi_ten, false);
});

test('bổ sung tên khách cũ: Zalo user/detail bằng access token; Trang Facebook báo lỗi → bỏ khách còn lại của Trang đó trong lượt', async () => {
  const tkZalo = ghiTokenZalo({ a: 'A1', r: 'R1', h: new Date(Date.now() + 3600e3).toISOString(), s: 'sec' }, ENV);
  const db = dbGia({ khach_thieu_ten: [
    { kenh: 'zalo', tai_khoan: 'OA1', ma: 'u-9', token: tkZalo },
    { kenh: 'facebook', tai_khoan: 'P1', ma: 'psid-2', token: maHoa('tok', ENV) },
    { kenh: 'facebook', tai_khoan: 'P1', ma: 'psid-3', token: maHoa('tok', ENV) },
  ] });
  const goiMang = mang((url) => (url.includes('openapi.zalo.me') ? ok({ error: 0, data: { display_name: 'Trần Hoa' } }) : { ok: false, json: async () => ({ error: { message: 'x' } }) }));
  assert.strictEqual(await boSungTenKhach({ db, env: ENV, goiMang }), 3);
  assert.strictEqual(goiMang.goi.filter((g) => g.url.includes('graph.facebook.com')).length, 2, 'psid-2: hồ sơ + hội thoại; psid-3 không hỏi nữa');
  const z = goiMang.goi.find((g) => g.url.includes('openapi.zalo.me'));
  assert.match(z.url, /\/v3\.0\/oa\/user\/detail\?data=%7B%22user_id%22%3A%22u-9%22%7D/);
  assert.strictEqual(z.headers.access_token, 'A1');
  assert.deepStrictEqual(tham(db, 'dat_ten_khach').map((p) => [p.p_ma, p.p_ten, p.p_loi]), [['u-9', 'Trần Hoa', null], ['psid-2', null, 'x']],
    'lỗi cũng ghi kèm lý do (nhật ký); psid-3 bỏ qua');
  assert.strictEqual(await boSungTenKhach({ db: dbGia(), env: {}, goiMang }), 0, 'chưa có KHOA_TOKEN_KENH: không làm gì');
});

test('Facebook chưa duyệt quyền hồ sơ → lấy tên từ người tham gia hội thoại của Trang', async () => {
  const db = dbGia({ tin_vao_nhat: [{ id: 'v1', kenh: 'facebook', tai_khoan: 'P1', du_lieu: suKien }], khach_can_ten_nhieu: moi(maHoa('tok', ENV)) });
  const goiMang = mang((url) => (url.includes('/P1/conversations')
    ? ok({ data: [{ participants: { data: [{ id: 'P1', name: 'Trang A' }, { id: 'psid-1', name: 'Phạm Thu' }] } }] })
    : { ok: false, json: async () => ({ error: { message: '(#200) Business Asset User Profile Access required' } }) }));
  await xuLyTinVao({ db, env: ENV, goiMang });
  assert.ok(goiMang.goi[1].url.includes('/P1/conversations?platform=messenger&user_id=psid-1&fields=participants'));
  assert.strictEqual(tham(db, 'ghi_tin_vao')[0].p_tham.p_ten_khach, 'Phạm Thu', 'tên khách, không lấy tên Trang');
});

test('song song theo Trang: Trang chậm không chặn Trang khác; tin cùng Trang giữ thứ tự; khách nhắn 2 tin chỉ hỏi tên 1 lần', async () => {
  const tin = (trang, mid, psid = 'psid-1') => ({ id: mid, kenh: 'facebook', tai_khoan: trang,
    du_lieu: { sender: { id: psid }, recipient: { id: trang }, timestamp: 1, message: { mid, text: 'x' } } });
  let moA;
  const choA = new Promise((r) => { moA = r; });
  const thuTu = [];
  const db = { goi: [], rpc: async (ten, p) => {
    db.goi.push([ten, p]);
    if (ten === 'tin_vao_nhat') return { data: [tin('A', 'a1'), tin('A', 'a2'), tin('B', 'b1'), tin('B', 'b2')] };
    if (ten === 'khach_can_ten_nhieu') return { data: [{ kenh: 'facebook', tai_khoan: 'B', ma: 'psid-1', token: maHoa('tok', ENV) }] };
    if (ten === 'ghi_tin_vao') {
      if (p.p_id === 'a1') await choA;            // Trang A đang chậm
      thuTu.push(p.p_id);
      if (p.p_id === 'b2') moA();                  // B xong hết trong lúc A còn chờ
    }
    return { data: {} };
  } };
  const goiMang = mang(() => ok({ name: 'Khách B' }));
  assert.strictEqual(await xuLyTinVao({ db, env: ENV, goiMang }), 4);
  assert.deepStrictEqual(thuTu, ['b1', 'b2', 'a1', 'a2'], 'B không chờ A; trong A giữ thứ tự');
  assert.strictEqual(goiMang.goi.length, 1, 'khách của B nhắn 2 tin: hỏi tên 1 lần');
  assert.deepStrictEqual(db.goi.filter(([t]) => t === 'ghi_tin_vao').map(([, p]) => [p.p_id, p.p_hoi_ten]).sort(),
    [['a1', false], ['a2', false], ['b1', true], ['b2', false]]);
});
