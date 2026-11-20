// Danh mục công cụ AI: tên không trùng, định nghĩa gửi mô hình khớp schema kiểm đầu vào, đầu vào xấu bị chặn.
const test = require('node:test');
const assert = require('node:assert');
const { THEO_TEN, DINH_NGHIA } = require('../src/ai/congCu');

test('mỗi công cụ có tên riêng, mô tả, schema và hàm chạy', () => {
  const ten = DINH_NGHIA.map((d) => d.name);
  assert.strictEqual(new Set(ten).size, ten.length);
  for (const d of DINH_NGHIA) {
    assert.ok(d.description.length > 20, d.name);
    assert.strictEqual(d.input_schema.additionalProperties, false, d.name);
    assert.strictEqual(typeof THEO_TEN[d.name].chay, 'function');
    assert.ok(!('schema' in d) && !('chay' in d), 'không gửi hàm / zod cho mô hình');
  }
});

test('đầu vào do mô hình sinh ra được kiểm trước khi chạy', () => {
  assert.ok(!THEO_TEN.lich_vang.schema.safeParse({ tu: '1/11/2026', den: '2026-11-30' }).success);
  assert.ok(THEO_TEN.lich_vang.schema.safeParse({ tu: '2026-11-01', den: '2026-11-30' }).success);
  assert.ok(!THEO_TEN.tim_nhan_vien.schema.safeParse({}).success);
  assert.ok(!THEO_TEN.phep_cua_toi.schema.safeParse({ nam: 'năm nay' }).success);
});

test('viec_dang_mo: bỏ giá trị tiền và mã nội bộ, che SĐT trong bình luận', async () => {
  const chiTiet = {
    cong_ty_id: 'ct1', so: 7, tieu_de: 'Tủ bếp chị Lan', mo_ta: 'Gọi 0912345678', gia_tri: 150000000, phu_trach: 'An', han_chot: '2026-12-01',
    nguoi: [{ id: 'n1', ho_ten: 'Bình', vai: 'tham_gia' }], quyen: { sua: true, chuyen_buoc: false, xem_tien: true },
    lien_ket: [{ id: 'x', module_ma: 'sx', mo_duoc: true, chieu: 'di', module: 'Sản xuất', buoc: 'Cắt' }],
    cho_duyet: [{ id: 'y', trang_thai: 'cho' }], dong_thoi_gian: [{ loai: 'binh_luan', noi_dung: 'sđt khách 0987 654 321' }],
  };
  const chuoi = { select: () => chuoi, eq: () => chuoi, in: () => chuoi,
    limit: async () => ({ data: [{ id: 'b1', so: 7, phu_trach_id: null, module: { ten: 'CRM', ma: 'crm' }, buoc: { ten: 'Báo giá' } }] }) };
  chuoi.in = async () => ({ data: [] });
  const db = { rpc: async () => ({ data: chiTiet }), from: () => chuoi };
  const ra = await THEO_TEN.viec_dang_mo.chay({ db, banGhiId: 'b1', congTyId: 'ct1' }, {});
  assert.ok(!ra.includes('150000000') && !ra.includes('gia_tri') && !ra.includes('xem_tien'), 'không lộ tiền');
  assert.ok(!ra.includes('0912345678') && !ra.includes('0987 654 321') && ra.includes('[SĐT]'));
  assert.ok(ra.includes('"giai_doan":"Báo giá"') && ra.includes('"link":"/modules/crm?record=b1"'));
  assert.match(await THEO_TEN.viec_dang_mo.chay({ db }, {}), /không mở việc nào/);
});

// AI-4 / B11: ban_ghi_id do client gửi — thẻ công ty khác không được đọc, liên kết sang công ty khác bị bỏ
function dbViec(congTyThe, lienKet = []) {
  const chiTiet = { cong_ty_id: congTyThe, so: 1, tieu_de: 'Thẻ', mo_ta: '', phu_trach: null, nguoi: [], quyen: { sua: false, chuyen_buoc: false },
    lien_ket: lienKet, cho_duyet: [], dong_thoi_gian: [] };
  const chuoi = { select: () => chuoi, eq: () => chuoi, limit: async () => ({ data: [] }), in: async () => ({ data: [] }) };
  return { rpc: async () => ({ data: chiTiet }), from: () => chuoi };
}

test('viec_dang_mo: thẻ thuộc công ty khác công ty đã qua ai_bat_dau → từ chối, không lộ dữ liệu', async () => {
  const ra = await THEO_TEN.viec_dang_mo.chay({ db: dbViec('ctB'), banGhiId: 'b1', congTyId: 'ctA', congTy: 'A' }, {});
  assert.strictEqual(ra, 'Việc đang mở thuộc công ty khác — chuyển công ty rồi hỏi lại.');
});

test('viec_dang_mo: quy_trinh chỉ giữ thẻ liên kết cùng công ty', async () => {
  const lk = [{ id: 'x1', module_ma: 'a', mo_duoc: true, chieu: 'di', module: 'Sản xuất', cong_ty: 'A', tieu_de: 'cùng công ty' },
    { id: 'x2', module_ma: 'b', mo_duoc: true, chieu: 'di', module: 'Lắp đặt', cong_ty: 'B', tieu_de: 'công ty khác' }];
  const ra = await THEO_TEN.viec_dang_mo.chay({ db: dbViec('ctA', lk), banGhiId: 'b1', congTyId: 'ctA', congTy: 'A' }, {});
  assert.ok(ra.includes('cùng công ty') && !ra.includes('công ty khác'));
});
