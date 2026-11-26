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
    cho_duyet: [{ id: 'y', trang_thai: 'cho' }],
    dong_thoi_gian: [{ loai: 'binh_luan', noi_dung: 'sđt khách 0987 654 321', id: 'bl-ma-noi-bo', cua_toi: true, loai_hd: 'goi_dien', ket_qua: 'Hẹn đo',
      tep: [{ id: 'tep-ma-noi-bo', ten: 'ban-ve.pdf', duong: 'b1/kho/ban-ve.pdf', loai: 'application/pdf' }] }],
  };
  const chuoi = { select: () => chuoi, eq: () => chuoi, in: () => chuoi,
    limit: async () => ({ data: [{ id: 'b1', so: 7, phu_trach_id: null, module: { ten: 'CRM', ma: 'crm' }, buoc: { ten: 'Báo giá' } }] }) };
  chuoi.in = async () => ({ data: [] });
  const db = { rpc: async () => ({ data: chiTiet }), from: () => chuoi };
  const ra = await THEO_TEN.viec_dang_mo.chay({ db, banGhiId: 'b1', congTyId: 'ct1' }, {});
  assert.ok(!ra.includes('150000000') && !ra.includes('gia_tri') && !ra.includes('xem_tien'), 'không lộ tiền');
  assert.ok(!ra.includes('0912345678') && !ra.includes('0987 654 321') && ra.includes('[SĐT]'));
  assert.ok(!ra.includes('ma-noi-bo') && !ra.includes('b1/kho') && !ra.includes('cua_toi'), 'dòng bình luận (226) không mang id / đường kho');
  assert.ok(ra.includes('"tep":["ban-ve.pdf"]') && ra.includes('"loai_hd":"goi_dien"') && ra.includes('Hẹn đo'), 'giữ tên tệp, loại hoạt động, kết quả');
  assert.ok(ra.includes('"giai_doan":"Báo giá"') && ra.includes('"link":"/modules/crm?record=b1"'));
  assert.match(await THEO_TEN.viec_dang_mo.chay({ db }, {}), /không mở việc nào/);
});
