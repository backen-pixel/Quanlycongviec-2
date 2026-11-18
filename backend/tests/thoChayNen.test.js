// Thợ chạy nền quy trình: gửi email việc DB trả về, báo đúng kết quả (thành công / lỗi gửi / chưa cấu hình SMTP).
const test = require('node:test');
const assert = require('node:assert');
const { chayMotLuot, taoGuiEmail } = require('../src/luong/thoChayNen');

function dbGia(viec) {
  const goi = [];
  return {
    goi,
    rpc: async (ten, thamSo) => {
      goi.push([ten, thamSo]);
      return ten === 'luong_chay_den_han' ? { data: viec } : { data: null };
    },
  };
}
const VIEC = [
  { id: 'v1', den: [{ email: 'a@x.vn' }, { email: 'b@x.vn' }], noi_dung: 'Đơn đã chốt — [CRM #3] Tủ bếp', duong_dan: '/m/crm?mo=b3' },
  { id: 'v2', den: [{ email: 'c@x.vn' }], noi_dung: 'Nhắc', duong_dan: '/m/crm?mo=b4' },
];

test('gửi từng việc, kèm đường dẫn mở việc, báo số người đã gửi; lỗi gửi báo lại để DB hẹn thử lại', async () => {
  const db = dbGia(VIEC);
  const daGui = [];
  const guiEmail = async (den, tieuDe, noiDung) => {
    if (den.includes('c@x.vn')) throw new Error('SMTP 550');
    daGui.push({ den, tieuDe, noiDung });
  };
  assert.strictEqual(await chayMotLuot({ db, guiEmail, appUrl: 'https://qlcv.vn' }), 2);
  assert.deepStrictEqual(daGui[0].den, ['a@x.vn', 'b@x.vn']);
  assert.match(daGui[0].tieuDe, /^\[QLCV2\] Đơn đã chốt/);
  assert.match(daGui[0].noiDung, /Mở việc: https:\/\/qlcv\.vn\/modules\/crm\?record=b3/);   // link DB kiểu cũ đổi sang đường tiếng Anh
  const bao = db.goi.filter(([t]) => t === 'luong_xong_email').map(([, p]) => p);
  assert.deepStrictEqual(bao, [{ p_id: 'v1', p_loi: null, p_so_gui: 2 }, { p_id: 'v2', p_loi: 'SMTP 550', p_so_gui: null }]);
});

test('chưa cấu hình SMTP: không gửi, báo lỗi rõ cho từng việc', async () => {
  assert.strictEqual(taoGuiEmail({}), null);
  const db = dbGia(VIEC.slice(0, 1));
  await chayMotLuot({ db, guiEmail: null, appUrl: '' });
  assert.match(db.goi.find(([t]) => t === 'luong_xong_email')[1].p_loi, /chưa cấu hình gửi email/);
});

test('mỗi lượt: chốt báo cáo ngày, tin vào, rồi quy trình; hai bước đầu lỗi vẫn chạy tiếp quy trình', async () => {
  const goi = [];
  const loi = { bcn_chot_den_han: 'chưa áp 027', tin_vao_nhat: 'chưa áp 030' };
  const db = { rpc: async (ten) => { goi.push(ten); return loi[ten] ? { error: { message: loi[ten] } } : { data: [] }; } };
  assert.strictEqual(await chayMotLuot({ db, guiEmail: null, appUrl: '' }), 0);
  assert.deepStrictEqual(goi, ['bcn_chot_den_han', 'tin_vao_nhat', 'luong_chay_den_han']);
});

test('DB lỗi thì ném ra (thợ ghi log, lượt sau thử lại)', async () => {
  const db = { rpc: async () => ({ error: { message: 'mất kết nối' } }) };
  await assert.rejects(chayMotLuot({ db, guiEmail: null, appUrl: '' }), /mất kết nối/);
});
