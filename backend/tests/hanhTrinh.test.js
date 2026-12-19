// Hành trình + phát sinh (130): route gọi đúng hàm SQL; dữ liệu sai → 400; id sai → 404; lỗi quyền SQL → 403.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const hanhTrinh = require('../src/routes/hanhTrinh');
const caiDat = require('../src/routes/caiDatModule');

const ID = '10000000-0000-0000-0000-000000000001';
const LOAI = '20000000-0000-0000-0000-000000000002';

function chay(t, loi, tra = {}) {   // tra: { tên hàm: dữ liệu trả } đè mặc định
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    req.db = { rpc: async (ten, p) => (goi.push([ten, p]), loi ? { error: loi } : { data: ten in tra ? tra[ten] : ten === 'tao_the_san_xuat' ? ID : null }) };
    next();
  });
  app.use('/h', hanhTrinh);
  app.use('/c', caiDat);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, gui };
}

test('hành trình + tạo thẻ Sản xuất', async (t) => {
  const { goi, gui } = chay(t);
  await gui(`/h/${ID}`);
  assert.deepStrictEqual(goi.at(-1), ['hanh_trinh_ban_ghi', { p_id: ID }]);
  const r = await gui(`/h/${ID}/san-xuat`, 'POST');
  assert.deepStrictEqual([r.status, await r.json()], [201, { id: ID }]);
  assert.deepStrictEqual(goi.at(-1), ['tao_the_san_xuat', { p_deal: ID, p_cong_ty: null, p_du_lieu: {} }]);
  // 260: bàn giao kèm xưởng, ngày lắp, trường, cột chuyển deal tới; khoá lạ / ngày sai bị chặn trước khi gọi DB
  await gui(`/h/${ID}/san-xuat`, 'POST', { cong_ty_id: LOAI, ngay_lap: '2027-03-20', truong: { [LOAI]: 'Tủ bếp' }, buoc_id: ID });
  assert.deepStrictEqual(goi.at(-1), ['tao_the_san_xuat', { p_deal: ID, p_cong_ty: LOAI,
    p_du_lieu: { ngay_lap: '2027-03-20', truong: { [LOAI]: 'Tủ bếp' }, buoc_id: ID } }]);
  for (const sai of [{ ngay_lap: '20/03/2027' }, { cong_ty_id: 'x' }, { gia: 1 }, { uu_tien: 'vang' }]) {
    assert.strictEqual((await gui(`/h/${ID}/san-xuat`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  await gui(`/h/${ID}/xuong`);
  assert.deepStrictEqual(goi.at(-1), ['ds_cong_ty_xuong', { p_deal: ID }]);
  assert.strictEqual((await gui('/h/abc/san-xuat', 'POST')).status, 404);
  // 262: bàn giao Lắp đặt — bắt ngày giao
  assert.strictEqual((await gui(`/h/${ID}/lap-dat`, 'POST', { cong_ty_id: LOAI })).status, 400);
  await gui(`/h/${ID}/lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', buoc_id: ID });
  assert.deepStrictEqual(goi.at(-1), ['tao_the_ldvc', { p_sx: ID, p_cong_ty: LOAI, p_du_lieu: { ngay_giao: '2027-03-15', buoc_id: ID } }]);
  // 573: người lắp nhận lệnh đi kèm; sai dạng → 400
  await gui(`/h/${ID}/lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', phu_trach_id: ID });
  assert.deepStrictEqual(goi.at(-1), ['tao_the_ldvc', { p_sx: ID, p_cong_ty: LOAI, p_du_lieu: { ngay_giao: '2027-03-15', phu_trach_id: ID } }]);
  assert.strictEqual((await gui(`/h/${ID}/lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', phu_trach_id: 'abc' })).status, 400);
  await gui(`/h/${ID}/lap-dat`);
  assert.deepStrictEqual(goi.at(-1), ['ds_cong_ty_ldvc', { p_sx: ID }]);
  // 271: kế hoạch lắp đặt từ deal — bắt đơn vị + ngày lấy hàng, bỏ ghi chú rỗng, không nhận buoc_id
  assert.strictEqual((await gui(`/h/${ID}/ke-hoach-lap-dat`, 'POST', { ngay_giao: '2027-03-15' })).status, 400);
  assert.strictEqual((await gui(`/h/${ID}/ke-hoach-lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', buoc_id: ID })).status, 400);
  await gui(`/h/${ID}/ke-hoach-lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', gio_giao: '08:00', ghi_chu: '' });
  assert.deepStrictEqual(goi.at(-1), ['ke_hoach_ldvc', { p_deal: ID, p_cong_ty: LOAI, p_du_lieu: { ngay_giao: '2027-03-15', gio_giao: '08:00' } }]);
  assert.strictEqual(goi.length, 8);
  // 574: người lắp đi kèm kế hoạch; sai dạng → 400
  await gui(`/h/${ID}/ke-hoach-lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', phu_trach_id: ID });
  assert.deepStrictEqual(goi.at(-1), ['ke_hoach_ldvc', { p_deal: ID, p_cong_ty: LOAI, p_du_lieu: { ngay_giao: '2027-03-15', phu_trach_id: ID } }]);
  assert.strictEqual((await gui(`/h/${ID}/ke-hoach-lap-dat`, 'POST', { cong_ty_id: LOAI, ngay_giao: '2027-03-15', phu_trach_id: 'abc' })).status, 400);
  // 278: bảng lịch — số đếm theo ngày
  await gui(`/h/${ID}/lich-ke-hoach?xuong=${LOAI}&tu=2027-12-01&den=2027-12-31`);
  assert.deepStrictEqual(goi.at(-1), ['lich_ke_hoach', { p_deal: ID, p_xuong: LOAI, p_ld: null, p_tu: '2027-12-01', p_den: '2027-12-31' }]);
  assert.strictEqual((await gui(`/h/${ID}/lich-ke-hoach?tu=01/12/2027&den=2027-12-31`)).status, 400);
});

test('phát sinh: có phí cần tiền, không phí bỏ tiền, khoá lạ bị chặn', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/h/${ID}/phat-sinh`, 'POST', { loai_id: LOAI, co_phi: true, so_tien: 500000, ghi_chu: ' Kính ' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['ghi_phat_sinh', { p_ban_ghi: ID, p_du_lieu: { loai_id: LOAI, co_phi: true, so_tien: 500000, ghi_chu: 'Kính' } }]);
  await gui(`/h/${ID}/phat-sinh`, 'POST', { loai_id: LOAI, co_phi: false, so_tien: 9 });
  assert.deepStrictEqual(goi.at(-1), ['ghi_phat_sinh', { p_ban_ghi: ID, p_du_lieu: { loai_id: LOAI, co_phi: false } }]);
  for (const sai of [{ loai_id: LOAI, co_phi: true }, { loai_id: LOAI, co_phi: true, so_tien: -5 }, { co_phi: false }, { loai_id: LOAI, co_phi: false, la: 1 },
    { loai_id: LOAI, co_phi: false, ngay: 'mai' }]) {
    assert.strictEqual((await gui(`/h/${ID}/phat-sinh`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  // 425: phát sinh giảm (số dương = số giảm, lý do ở ghi_chu) + số ngày ảnh hưởng hạn
  await gui(`/h/${ID}/phat-sinh`, 'POST', { loai_id: LOAI, co_phi: true, giam: true, so_tien: 2000000, ghi_chu: 'Khách bớt tủ', so_ngay_han: 5 });
  assert.deepStrictEqual(goi.at(-1), ['ghi_phat_sinh', { p_ban_ghi: ID,
    p_du_lieu: { loai_id: LOAI, co_phi: true, giam: true, so_tien: 2000000, ghi_chu: 'Khách bớt tủ', so_ngay_han: 5 } }]);
  for (const sai of [{ loai_id: LOAI, co_phi: false, giam: true }, { loai_id: LOAI, co_phi: false, so_ngay_han: 0 },
    { loai_id: LOAI, co_phi: false, so_ngay_han: 1.5 }, { loai_id: LOAI, co_phi: false, so_ngay_han: 366 }]) {
    assert.strictEqual((await gui(`/h/${ID}/phat-sinh`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  await gui(`/h/${ID}/phat-sinh`);
  assert.deepStrictEqual(goi.at(-1), ['ds_phat_sinh_ban_ghi', { p_ban_ghi: ID }]);
  await gui(`/h/${ID}/phat-sinh`, 'POST', { loai_id: LOAI, co_phi: true, so_tien: 3000000, cho_khach: true });   // 483
  assert.deepStrictEqual(goi.at(-1), ['ghi_phat_sinh', { p_ban_ghi: ID, p_du_lieu: { loai_id: LOAI, co_phi: true, cho_khach: true, so_tien: 3000000 } }]);
  await gui(`/h/phat-sinh/${ID}/dong-y`, 'POST');
  assert.deepStrictEqual(goi.at(-1), ['dong_y_phat_sinh', { p_id: ID }]);
  await gui(`/h/phat-sinh/${ID}`, 'DELETE');
  assert.deepStrictEqual(goi.at(-1), ['xoa_phat_sinh', { p_id: ID }]);
});

test('loại phát sinh (Cài đặt): PUT gọi luu_module_phat_sinh_loai, tên trống → 400', async (t) => {
  const { goi, gui } = chay(t);
  const ds = [{ id: LOAI, ten: 'Thêm kính', co_phi: true }, { ten: 'Sửa lỗi', co_phi: false }];
  assert.strictEqual((await gui('/c/phat-sinh-loai', 'PUT', { module_id: ID, ds })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_module_phat_sinh_loai', { p_module: ID, p_ds: ds }]);
  assert.strictEqual((await gui('/c/phat-sinh-loai', 'PUT', { module_id: ID, ds: [{ ten: ' ' }] })).status, 400);
  // 247: người chịu trách nhiệm theo loại — mảng mã, tối đa 10
  const ds2 = [{ id: LOAI, ten: 'Thêm kính', nguoi_phu_trach: [ID] }];
  assert.strictEqual((await gui('/c/phat-sinh-loai', 'PUT', { module_id: ID, ds: ds2 })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_module_phat_sinh_loai', { p_module: ID, p_ds: ds2 }]);
  assert.strictEqual((await gui('/c/phat-sinh-loai', 'PUT', { module_id: ID, ds: [{ ten: 'X', nguoi_phu_trach: ['abc'] }] })).status, 400);
  assert.strictEqual((await gui('/c/phat-sinh-loai', 'PUT', { module_id: ID, ds: [{ ten: 'X', nguoi_phu_trach: Array(11).fill(ID) }] })).status, 400);
});

test('lỗi quyền từ SQL → 403 giữ câu', async (t) => {
  const { gui } = chay(t, { code: '42501', message: 'Cần quyền sửa deal để tạo thẻ Sản xuất' });
  const r = await gui(`/h/${ID}/san-xuat`, 'POST');
  assert.deepStrictEqual([r.status, (await r.json()).loi], [403, 'Cần quyền sửa deal để tạo thẻ Sản xuất']);
});

test('việc giao chéo (170): gọi tao_viec_giao_cheo, cắt khoảng trắng, chặn khoá lạ / thiếu tiêu đề / id sai', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/h/${ID}/giao-cheo`, 'POST', { tieu_de: ' Đo lại ', phu_trach_id: LOAI, han_chot: '2030-01-05', truong: { [LOAI]: 'Lỗi nhân viên' } });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_viec_giao_cheo', { p_nguon: ID, p_du_lieu: { tieu_de: 'Đo lại', phu_trach_id: LOAI, han_chot: '2030-01-05', truong: { [LOAI]: 'Lỗi nhân viên' } } }]);
  for (const sai of [{}, { tieu_de: ' ' }, { tieu_de: 'x', gia_tri: 5 }, { tieu_de: 'x', han_chot: 'mai' }, { tieu_de: 'x', module_id: ID }]) {
    assert.strictEqual((await gui(`/h/${ID}/giao-cheo`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('/h/abc/giao-cheo', 'POST', { tieu_de: 'x' })).status, 404);
  assert.strictEqual(goi.length, 1);
});

test('lịch hẹn từ thẻ (230): gọi tao_su_kien_tu_the, ngày bắt buộc, chặn khoá lạ / id sai; đọc trường sự kiện; lỗi quyền SQL → 403', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/h/${ID}/su-kien`, 'POST', { tieu_de: ' Khảo sát – Chị Lan ', phu_trach_id: null, han_chot: '2030-01-05', truong: { [LOAI]: 'Khảo sát' } });
  assert.strictEqual(r.status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_su_kien_tu_the', { p_nguon: ID, p_du_lieu: { tieu_de: 'Khảo sát – Chị Lan', phu_trach_id: null, han_chot: '2030-01-05', truong: { [LOAI]: 'Khảo sát' } } }]);
  for (const sai of [{}, { tieu_de: 'x' }, { tieu_de: 'x', han_chot: null }, { tieu_de: ' ', han_chot: '2030-01-05' }, { tieu_de: 'x', han_chot: '2030-01-05', gia_tri: 5 }]) {
    const x = await gui(`/h/${ID}/su-kien`, 'POST', sai);
    assert.strictEqual(x.status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await (await gui(`/h/${ID}/su-kien`, 'POST', { tieu_de: 'x' })).json()).loi, 'Chọn ngày diễn ra');
  assert.strictEqual((await (await gui(`/h/${ID}/su-kien`, 'POST', { tieu_de: 'x', han_chot: null })).json()).loi, 'Chọn ngày diễn ra');
  assert.strictEqual((await (await gui(`/h/${ID}/su-kien`, 'POST', { han_chot: '2030-01-05' })).json()).loi, 'Nhập tiêu đề lịch hẹn');
  assert.strictEqual((await gui('/h/abc/su-kien', 'POST', { tieu_de: 'x', han_chot: '2030-01-05' })).status, 404);
  assert.strictEqual(goi.length, 1);
  // trường chọn nhiều (mảng) đi qua được — form lịch hẹn hiện mọi trường của module Sự kiện
  assert.strictEqual((await gui(`/h/${ID}/su-kien`, 'POST', { tieu_de: 'x', han_chot: '2030-01-05', truong: { [LOAI]: ['A', 'B'] } })).status, 201);
  await gui(`/h/${ID}/su-kien`);
  assert.deepStrictEqual(goi.at(-1), ['ds_su_kien_the', { p_nguon: ID }]);
  assert.strictEqual((await gui('/h/abc/su-kien')).status, 404);
  const cam = chay(t, { code: '42501', message: 'Không có quyền tạo bản ghi ở vị trí này' });
  assert.strictEqual((await cam.gui(`/h/${ID}/su-kien`, 'POST', { tieu_de: 'x', han_chot: '2030-01-05' })).status, 403);
  assert.strictEqual((await cam.gui(`/h/${ID}/su-kien`)).status, 403);
});

// 295: Sale đổi xưởng / phân loại khi xưởng chưa tiếp nhận — gọi doi_ban_giao_sx; bắt lý do; khoá lạ bị chặn
test('đổi bàn giao Sản xuất', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/h/${ID}/doi-san-xuat`, 'POST', { cong_ty_id: LOAI, phan_loai: ' Cửa ', ly_do: 'Nhầm xưởng' });
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(goi.at(-1), ['doi_ban_giao_sx', { p_deal: ID, p_cong_ty: LOAI, p_phan_loai: 'Cửa', p_ly_do: 'Nhầm xưởng' }]);
  await gui(`/h/${ID}/doi-san-xuat`, 'POST', { phan_loai: 'Cửa', ly_do: 'Nhầm loại' });
  assert.deepStrictEqual(goi.at(-1), ['doi_ban_giao_sx', { p_deal: ID, p_cong_ty: null, p_phan_loai: 'Cửa', p_ly_do: 'Nhầm loại' }]);
  const n = goi.length;
  for (const sai of [{ cong_ty_id: LOAI }, { cong_ty_id: LOAI, ly_do: 'a' }, { cong_ty_id: 'x', ly_do: 'Nhầm' }, { ly_do: 'Nhầm', gia: 1 }]) {
    assert.strictEqual((await gui(`/h/${ID}/doi-san-xuat`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, n, 'dữ liệu sai không gọi DB');
  assert.strictEqual((await gui('/h/abc/doi-san-xuat', 'POST', { ly_do: 'Nhầm' })).status, 404);
  // 402: Sale đổi đơn vị lắp
  assert.strictEqual((await gui(`/h/${ID}/doi-lap-dat`, 'POST', { cong_ty_id: LOAI, ly_do: ' Lắp A kín lịch ' })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['doi_don_vi_lap', { p_deal: ID, p_cong_ty: LOAI, p_ly_do: 'Lắp A kín lịch' }]);
  const m = goi.length;
  for (const sai of [{ ly_do: 'Kín lịch' }, { cong_ty_id: LOAI, ly_do: 'a' }, { cong_ty_id: LOAI, ly_do: 'Kín lịch', x: 1 }]) {
    assert.strictEqual((await gui(`/h/${ID}/doi-lap-dat`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, m, 'dữ liệu sai không gọi DB');
});

test('490 / 493: trạng thái cọc, bàn giao kèm lý do cọc, đảo phát sinh, rút hạn', async (t) => {
  const { goi, gui } = chay(t);
  const r = await gui(`/h/${ID}/coc`);
  assert.deepStrictEqual([r.status, await r.json()], [200, { coc: null, don: null }]);
  assert.deepStrictEqual(goi.slice(-2), [['coc_ban_giao', { p_deal: ID }], ['don_cho_xuong', { p_deal: ID }]]);   // 645
  await gui(`/h/${ID}/san-xuat`, 'POST', { cong_ty_id: ID, ngay_lap: '2027-01-20', ly_do_coc: ' Khách hẹn chuyển mai ' });
  assert.deepStrictEqual(goi.at(-1), ['tao_the_san_xuat', { p_deal: ID, p_cong_ty: ID, p_du_lieu: { ngay_lap: '2027-01-20', ly_do_coc: 'Khách hẹn chuyển mai' } }]);
  await gui(`/h/${ID}/phat-sinh`, 'POST', { loai_id: LOAI, co_phi: true, giam: true, so_tien: 12000000, ghi_chu: 'Khách bớt tủ trên', dao_id: LOAI });
  assert.deepStrictEqual(goi.at(-1), ['ghi_phat_sinh_dao', { p_ban_ghi: ID,
    p_du_lieu: { loai_id: LOAI, co_phi: true, giam: true, so_tien: 12000000, ghi_chu: 'Khách bớt tủ trên' }, p_dao: LOAI }]);
  const n = goi.length;
  assert.strictEqual((await gui(`/h/${ID}/phat-sinh`, 'POST', { loai_id: LOAI, co_phi: true, so_tien: 1, dao_id: LOAI })).status, 400, 'chỉ phát sinh giảm mới đảo');
  assert.strictEqual((await gui(`/h/phat-sinh/${ID}/rut-han`, 'POST', { the: [] })).status, 400);
  assert.strictEqual(goi.length, n);
  await gui(`/h/phat-sinh/${ID}/rut-han`, 'POST', { the: [ID] });
  assert.deepStrictEqual(goi.at(-1), ['rut_han_theo_phat_sinh', { p_phat_sinh: ID, p_the: [ID] }]);
});

test('538: ô phiếu phát sinh — đọc, thêm ô, đóng có lý do, đã xem, nối đơn SX; dữ liệu sai bị chặn trước khi gọi DB', async (t) => {
  const { goi, gui } = chay(t);
  await gui(`/h/${ID}/phat-sinh-o`);
  assert.deepStrictEqual(goi.at(-1), ['o_phat_sinh_the', { p_the: ID }]);
  await gui(`/h/${ID}/phat-sinh-dang-mo`);
  assert.deepStrictEqual(goi.at(-1), ['phat_sinh_dang_mo', { p_the: ID }]);
  await gui(`/h/${ID}/thanh-vien-du-an`);
  assert.deepStrictEqual(goi.at(-1), ['thanh_vien_du_an_the', { p_the: ID }]);
  assert.strictEqual((await gui(`/h/phat-sinh/${ID}/o`, 'POST', { vai: 'xuong' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['them_o_phat_sinh', { p_ps: ID, p_vai: 'xuong', p_the: null, p_ghi: null }]);
  await gui(`/h/phat-sinh/o/${ID}/dong`, 'POST', { ly_do: 'Không đụng xưởng nữa' });
  assert.deepStrictEqual(goi.at(-1), ['dong_o_phat_sinh', { p_viec: ID, p_ly_do: 'Không đụng xưởng nữa' }]);
  await gui(`/h/phat-sinh/o/${ID}/xem`, 'POST');
  assert.deepStrictEqual(goi.at(-1), ['xem_o_phat_sinh', { p_viec: ID }]);
  await gui(`/h/${ID}/noi-phat-sinh`, 'POST', { phat_sinh_id: LOAI });
  assert.deepStrictEqual(goi.at(-1), ['noi_don_phat_sinh', { p_sx: ID, p_ps: LOAI }]);
  const n = goi.length;
  assert.strictEqual((await gui(`/h/phat-sinh/${ID}/o`, 'POST', { vai: 'giam_doc' })).status, 400);
  assert.strictEqual((await gui(`/h/phat-sinh/o/${ID}/dong`, 'POST', { ly_do: 'ngắn' })).status, 400);
  assert.strictEqual((await gui(`/h/${ID}/noi-phat-sinh`, 'POST', { phat_sinh_id: 'x' })).status, 400);
  assert.strictEqual((await gui('/h/phat-sinh/o/x/xem', 'POST')).status, 404);
  assert.strictEqual(goi.length, n);
});

test('645: đơn vào CRM của xưởng — bàn giao trả id null kèm câu báo; có thẻ thì không hỏi thêm', async (t) => {
  const { goi, gui } = chay(t, null, { tao_the_san_xuat: null, don_cho_xuong: 'Đơn đã gửi sang CRM của Xưởng' });
  const r = await gui(`/h/${ID}/san-xuat`, 'POST', { cong_ty_id: LOAI, ngay_lap: '2027-03-20' });
  assert.deepStrictEqual([r.status, await r.json()], [201, { id: null, don: 'Đơn đã gửi sang CRM của Xưởng' }]);
  assert.deepStrictEqual(goi.map((g) => g[0]), ['tao_the_san_xuat', 'don_cho_xuong']);
  const c = await gui(`/h/${ID}/coc`);
  assert.deepStrictEqual(await c.json(), { coc: null, don: 'Đơn đã gửi sang CRM của Xưởng' });
  // thẻ đơn ở CRM xưởng: nút "Lệnh sản xuất" hỏi don_cua_the; thẻ thường trả null
  const nut = chay(t, null, { don_cua_the: { cong_ty_dat: 'Bán', ngay_lap: '2027-03-20', co_lenh: false } });
  assert.deepStrictEqual(await (await nut.gui(`/h/${ID}/don`)).json(), { cong_ty_dat: 'Bán', ngay_lap: '2027-03-20', co_lenh: false });
  assert.deepStrictEqual(nut.goi.at(-1), ['don_cua_the', { p_the: ID }]);
  assert.strictEqual(await (await chay(t).gui(`/h/${ID}/don`)).json(), null);
  assert.strictEqual((await nut.gui('/h/abc/don')).status, 404);
  const co = chay(t);   // mặc định: tao_the_san_xuat trả id
  await co.gui(`/h/${ID}/san-xuat`, 'POST');
  assert.deepStrictEqual(co.goi.map((g) => g[0]), ['tao_the_san_xuat']);
});
