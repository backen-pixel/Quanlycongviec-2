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

test('mỗi lượt: chốt báo cáo ngày, nhắc hạn, tin vào, rồi quy trình; các bước đầu lỗi vẫn chạy tiếp quy trình', async () => {
  const goi = [];
  const loi = { bcn_chot_den_han: 'chưa áp 027', bcn_nhac_chua_nop: 'chưa áp 267', nhac_han_crm: 'chưa áp 185', tin_vao_nhat: 'chưa áp 030' };
  const db = { rpc: async (ten) => { goi.push(ten); return loi[ten] ? { error: { message: loi[ten] } } : { data: [] }; } };
  assert.strictEqual(await chayMotLuot({ db, guiEmail: null, appUrl: '' }), 0);
  assert.deepStrictEqual(goi, ['bcn_chot_den_han', 'bcn_nhac_chua_nop', 'bcn_chot_crm_cuoi_ngay', 'nhac_han_crm', 'nhac_han_chot_khach', 'nhac_dot_qua_han', 'nhac_phat_sinh', 'nhac_tiep_nhan_quan_ly', 'nhac_de_nghi_cho', 'nhac_du_an_tre', 'tin_vao_nhat', 'luong_chay_den_han']);
});

test('DB lỗi thì ném ra (thợ ghi log, lượt sau thử lại)', async () => {
  const db = { rpc: async () => ({ error: { message: 'mất kết nối' } }) };
  await assert.rejects(chayMotLuot({ db, guiEmail: null, appUrl: '' }), /mất kết nối/);
});

test('kichTinNhan: thợ chưa bật → bỏ qua; đã bật → xử lý tin vào + gửi tin ngay; kích dồn lúc đang chạy → chạy thêm đúng 1 vòng', async () => {
  delete require.cache[require.resolve('../src/luong/thoChayNen')];   // trạng thái module mới, chưa bật thợ
  const tho = require('../src/luong/thoChayNen');
  assert.strictEqual(tho.kichTinNhan(), false, 'chưa bật thợ (máy dev) thì không làm gì');
  const goi = [];
  let mo;
  const cho = new Promise((r) => { mo = r; });
  const db = { rpc: async (ten) => {
    goi.push(ten);
    if (ten === 'tin_vao_nhat' && goi.filter((x) => x === 'tin_vao_nhat').length === 1) await cho;   // vòng đầu chậm
    return { data: [] };
  } };
  const dung = tho.batDau({ db, guiEmail: null, appUrl: 'https://x', moiMs: 3_600_000 });
  await new Promise((r) => setImmediate(r));
  goi.length = 0;                                   // bỏ lượt định kỳ đầu tiên
  assert.strictEqual(tho.kichTinNhan(), true);
  tho.kichTinNhan(); tho.kichTinNhan();             // dồn lúc đang chạy
  mo();
  await new Promise((r) => setTimeout(r, 50));
  dung();
  assert.strictEqual(goi.filter((x) => x === 'tin_vao_nhat').length, 2, 'vòng đầu + đúng 1 vòng bù cho các lần kích dồn');
});
