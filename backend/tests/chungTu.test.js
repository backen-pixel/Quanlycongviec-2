// Chứng từ (085, 086): route gọi đúng hàm SQL với đúng tham số; dữ liệu sai → 400; id sai → 404; lỗi quyền SQL → 403 giữ câu.
const test = require('node:test');
const assert = require('node:assert');
const express = require('express');
const chungTu = require('../src/routes/chungTu');

const ID = '10000000-0000-0000-0000-000000000001';
const CT = '20000000-0000-0000-0000-000000000002';

function chay(t, loi) {
  const goi = [];
  const app = express();
  app.use(express.json());
  app.use((req, _r, next) => {
    req.db = { rpc: async (ten, p) => (goi.push([ten, p]), loi ? { error: loi } : { data: ten === 'luu_dot_tt' ? null : { ok: ten } }) };
    next();
  });
  app.use('/c', chungTu);
  const may = app.listen(0);
  t.after(() => may.close());
  const url = `http://127.0.0.1:${may.address().port}/c`;
  const gui = (duong, method = 'GET', body) => fetch(url + duong, { method, headers: { 'content-type': 'application/json' }, body: body && JSON.stringify(body) });
  return { goi, gui };
}

test('dòng hàng: PUT gọi luu_dong_ban_ghi; số lượng 0, chiết khấu > 100, dòng không tên không hàng → 400', async (t) => {
  const { goi, gui } = chay(t);
  const ds = [{ ten: 'Tủ', mo_ta: 'Gỗ MDF', so_luong: 2, don_gia: 1000, chiet_khau: 10, thue: 8 }];
  assert.strictEqual((await gui(`/ban-ghi/${ID}/dong`, 'PUT', { ds })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_dong_ban_ghi', { p_ban_ghi: ID, p_ds: ds }]);
  for (const sai of [{ ten: 'x', so_luong: 0 }, { ten: 'x', so_luong: 1, chiet_khau: 101 }, { so_luong: 1 }, { ten: 'x', so_luong: 1, la: 1 }, { ten: 'x', so_luong: 1, mo_ta: 'a'.repeat(1001) }]) {
    assert.strictEqual((await gui(`/ban-ghi/${ID}/dong`, 'PUT', { ds: [sai] })).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui('/ban-ghi/khong-phai-uuid/dong')).status, 404);
  // 250: nhóm, quy cách, hệ số, hàng tặng, khoá thành tiền
  const ds2 = [{ ten: 'Tủ bếp', nhom: 'I. TỦ BẾP', quy_cach: 'Ngang 3650', so_luong: 3.65, don_gia: 5800000, he_so: 1.2, tang: false, thanh_tien_khoa: 21170000 }];
  assert.strictEqual((await gui(`/ban-ghi/${ID}/dong`, 'PUT', { ds: ds2 })).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['luu_dong_ban_ghi', { p_ban_ghi: ID, p_ds: ds2 }]);
  for (const sai of [{ ten: 'x', so_luong: 1, he_so: 0 }, { ten: 'x', so_luong: 1, thanh_tien_khoa: -1 }, { ten: 'x', so_luong: 1, nhom: 'a'.repeat(201) }, { ten: 'x', so_luong: 1, tang: 'co' }]) {
    assert.strictEqual((await gui(`/ban-ghi/${ID}/dong`, 'PUT', { ds: [sai] })).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual(goi.length, 2);
});

test('báo giá / chuyển / trạng thái / thu / xoá thu gọi đúng hàm', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/ban-ghi/${ID}/bao-gia`, 'POST', { han: '2026-12-31' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['tao_bao_gia', { p_ban_ghi: ID, p_han: '2026-12-31', p_ghi_chu: null, p_dieu_khoan: null, p_chiet_khau: 0, p_chiet_khau_kieu: 'tien' }]);
  await gui(`/ban-ghi/${ID}/bao-gia`, 'POST', { ghi_chu: 'g', dieu_khoan: 'Cọc 50%', chiet_khau: 10, chiet_khau_kieu: 'phan_tram' });
  assert.deepStrictEqual(goi.at(-1), ['tao_bao_gia', { p_ban_ghi: ID, p_han: null, p_ghi_chu: 'g', p_dieu_khoan: 'Cọc 50%', p_chiet_khau: 10, p_chiet_khau_kieu: 'phan_tram' }]);
  for (const sai of [{ chiet_khau: 120, chiet_khau_kieu: 'phan_tram' }, { chiet_khau: -1 }, { chiet_khau_kieu: 'usd' }, { dieu_khoan: 'x'.repeat(2001) }]) {
    assert.strictEqual((await gui(`/ban-ghi/${ID}/bao-gia`, 'POST', sai)).status, 400, JSON.stringify(sai));
  }
  assert.strictEqual((await gui(`/${ID}/chuyen`, 'POST', {})).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['chuyen_chung_tu', { p_id: ID, p_han: null, p_ghi_chu: null, p_dieu_khoan: null, p_ly_do: null }]);
  await gui(`/${ID}/chuyen`, 'POST', { han: '2027-01-15', ghi_chu: 'CK trước', dieu_khoan: 'Một lần' });
  assert.deepStrictEqual(goi.at(-1), ['chuyen_chung_tu', { p_id: ID, p_han: '2027-01-15', p_ghi_chu: 'CK trước', p_dieu_khoan: 'Một lần', p_ly_do: null }]);
  await gui(`/${ID}/chuyen`, 'POST', { ly_do: ' Khách giữ giá cũ, đã báo quản lý ' });
  assert.strictEqual(goi.at(-1)[1].p_ly_do, 'Khách giữ giá cũ, đã báo quản lý');
  await gui(`/${ID}`, 'DELETE');
  assert.deepStrictEqual(goi.at(-1), ['xoa_bao_gia_nhap', { p_id: ID }]);
  assert.strictEqual((await gui('/khong-phai-uuid', 'DELETE')).status, 404);
  await gui(`/${ID}`, 'PATCH', { trang_thai: 'da_gui' });
  assert.deepStrictEqual(goi.at(-1), ['doi_trang_thai_chung_tu', { p_id: ID, p_trang_thai: 'da_gui' }]);
  assert.strictEqual((await gui(`/${ID}/thu`, 'POST', { so_tien: 5000, hinh_thuc: 'tien_mat' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['ghi_khoan_thu', { p_hoa_don: ID, p_du_lieu: { so_tien: 5000, hinh_thuc: 'tien_mat' } }]);
  assert.strictEqual((await gui(`/${ID}/thu`, 'POST', { so_tien: -1 })).status, 400);
  assert.strictEqual((await gui(`/${ID}/thu`, 'POST', { so_tien: 1, hinh_thuc: 'bitcoin' })).status, 400);
  await gui(`/deal-chua-hoa-don?cong_ty_id=${ID}`);   // 533
  assert.deepStrictEqual(goi.at(-1), ['ds_deal_chua_hoa_don', { p_cong_ty: ID }]);
  assert.strictEqual((await gui('/deal-chua-hoa-don')).status, 400);
  for (const [duong, ham] of [['phai-thu', 'ke_toan_phai_thu'], ['lai-gop', 'ke_toan_lai_gop']]) {   // 561
    await gui(`/${duong}?cong_ty_id=${ID}`);
    assert.deepStrictEqual(goi.at(-1), [ham, { p_cong_ty: ID }]);
    assert.strictEqual((await gui(`/${duong}`)).status, 400);
  }
  assert.strictEqual((await gui(`/thu/${ID}/dao`, 'POST')).status, 400);   // 560: thiếu lý do
  assert.strictEqual((await gui(`/thu/${ID}/dao`, 'POST', { ly_do: 'Ghi nhầm khoản thu' })).status, 201);
  assert.deepStrictEqual(goi.at(-1), ['dao_khoan_thu', { p_id: ID, p_ly_do: 'Ghi nhầm khoản thu' }]);
  assert.strictEqual((await gui(`/thu/${ID}`, 'DELETE', { ly_do: 'Ghi nhầm khoản thu' })).status, 404);   // không còn đường xoá
  await gui(`/ban-ghi/${ID}/xac-nhan-thu`);   // 611: đánh dấu kế toán xác nhận
  assert.deepStrictEqual(goi.at(-1), ['ds_xac_nhan_khoan_thu', { p_ban_ghi: ID }]);
  await gui(`/thu/${ID}/xac-nhan`, 'POST');
  assert.deepStrictEqual(goi.at(-1), ['xac_nhan_khoan_thu', { p_id: ID, p_bo: false }]);
  await gui(`/thu/${ID}/xac-nhan`, 'POST', { bo: true });
  assert.deepStrictEqual(goi.at(-1), ['xac_nhan_khoan_thu', { p_id: ID, p_bo: true }]);
  assert.strictEqual((await gui(`/thu/${ID}/xac-nhan`, 'POST', { bo: 'co' })).status, 400);
  assert.strictEqual((await gui('/thu/abc/xac-nhan', 'POST')).status, 404);
  const r = await gui(`/ban-ghi/${ID}/dot`, 'PUT', { ds: [{ ten: 'Cọc', so_tien: 100 }] });
  assert.deepStrictEqual([r.status, await r.json()], [200, { ok: true }]);
  assert.deepStrictEqual(goi.at(-1), ['luu_dot_tt', { p_ban_ghi: ID, p_ds: [{ ten: 'Cọc', so_tien: 100 }] }]);
  await gui(`/ban-ghi/${ID}/dot`, 'PUT', { ds: [], ly_do: ' Khách xin lùi cọc ' });   // 481
  assert.deepStrictEqual(goi.at(-1), ['luu_dot_tt', { p_ban_ghi: ID, p_ds: [], p_ly_do: 'Khách xin lùi cọc' }]);
});

test('danh sách: loại bắt buộc, con_no / het_han → true, tham số lạ bị chặn', async (t) => {
  const { goi, gui } = chay(t);
  assert.strictEqual((await gui(`/?cong_ty_id=${CT}&loai=hoa_don&con_no=1&tim=chị`)).status, 200);
  assert.deepStrictEqual(goi.at(-1), ['ds_chung_tu', { p_cong_ty: CT, p_loai: 'hoa_don', p_loc: { tim: 'chị', con_no: true } }]);
  await gui(`/?cong_ty_id=${CT}&loai=bao_gia&het_han=1`);
  assert.deepStrictEqual(goi.at(-1), ['ds_chung_tu', { p_cong_ty: CT, p_loai: 'bao_gia', p_loc: { het_han: true } }]);
  assert.strictEqual((await gui(`/?cong_ty_id=${CT}&loai=phieu_chi`)).status, 400);
  assert.strictEqual((await gui(`/?cong_ty_id=${CT}&loai=bao_gia&tu=hom-nay`)).status, 400);
});

test('lỗi quyền từ SQL → 403 giữ câu tiếng Việt', async (t) => {
  const { gui } = chay(t, { code: '42501', message: 'Cần quyền "Xem giá trị tiền" của thẻ này' });
  const r = await gui(`/${ID}`);
  assert.deepStrictEqual([r.status, (await r.json()).loi], [403, 'Cần quyền "Xem giá trị tiền" của thẻ này']);
});

test('254: sửa đơn / hoá đơn — PUT /:id gọi sua_chung_tu với đúng khoá; dòng rỗng, CK % > 100, khoá lạ → 400', async (t) => {
  const { goi, gui } = chay(t);
  const than = { han: '2027-01-15', ghi_chu: 'Giao trước Tết', chiet_khau: 5, chiet_khau_kieu: 'phan_tram', dong: [{ ten: 'Tủ bếp', so_luong: 2, don_gia: 1000 }] };
  assert.strictEqual((await gui(`/${ID}`, 'PUT', than)).status, 200);
  assert.strictEqual(goi.at(-1)[0], 'sua_chung_tu');
  assert.strictEqual(goi.at(-1)[1].p_id, ID);
  assert.strictEqual(goi.at(-1)[1].p_du_lieu.ghi_chu, 'Giao trước Tết');
  assert.strictEqual(goi.at(-1)[1].p_du_lieu.dong.length, 1);
  assert.strictEqual((await gui(`/${ID}`, 'PUT', { ghi_chu: null })).status, 200, 'chỉ sửa đầu phiếu');
  assert.ok(!('dong' in goi.at(-1)[1].p_du_lieu), 'không gửi dòng → không có khoá dong');
  for (const sai of [{ dong: [] }, { chiet_khau: 150, chiet_khau_kieu: 'phan_tram' }, { trang_thai: 'huy' }, { han: '15/01/2027' }]) {
    assert.strictEqual((await gui(`/${ID}`, 'PUT', sai)).status, 400, JSON.stringify(sai));
  }
  await gui(`/${ID}`, 'PUT', { dong: [{ ten: 'Tủ bếp', so_luong: 1, don_gia: 500 }], ly_do: 'Khách bớt hàng theo phụ lục' });   // 481
  assert.strictEqual(goi.at(-1)[1].p_du_lieu.ly_do, 'Khách bớt hàng theo phụ lục');
  assert.strictEqual((await gui('/khong-phai-uuid', 'PUT', {})).status, 404);
});
