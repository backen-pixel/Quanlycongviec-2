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

test('260 the_san_xuat / xuong_tre_han: gọi tra_san_xuat bằng token người hỏi, lọc không dấu / #số, bỏ id, che SĐT', async () => {
  const goi = [];
  const ds = [
    { id: 'a1', so: 12, tieu_de: 'Tủ bếp chị Lan', khach: 'Trần Thị Lan', phan_loai: 'Tủ bếp', cong_ty: 'Hucabi', giai_doan: 'Gia công', tre: true },
    { id: 'a2', so: 13, tieu_de: 'Cửa nhôm anh Hùng 0912345678', khach: null, phan_loai: 'Cửa', cong_ty: 'Metalla', giai_doan: 'Bóc tách', tre: false },
  ];
  const db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ds }) };
  const ra1 = await THEO_TEN.the_san_xuat.chay({ db }, { tu_khoa: 'tu bep LAN' });
  assert.deepStrictEqual(goi[0], ['tra_san_xuat', { p_chi_tre: false }]);
  assert.ok(ra1.includes('"so":12') && !ra1.includes('"so":13') && !ra1.includes('"id"') && ra1.includes('/modules/san_xuat?record=a1'), ra1);
  assert.ok((await THEO_TEN.the_san_xuat.chay({ db }, { tu_khoa: '#13' })).includes('[SĐT]'), '#số khớp đúng mã + che SĐT trong tiêu đề');
  const ra2 = await THEO_TEN.xuong_tre_han.chay({ db }, {});
  assert.deepStrictEqual(goi.at(-1), ['tra_san_xuat', { p_chi_tre: true }]);
  assert.ok(ra2.includes('"qua_han":1') && ra2.includes('"toi_han_2_ngay":1'), ra2);
  assert.ok(!THEO_TEN.the_san_xuat.schema.safeParse({ tu_khoa: 'x'.repeat(101) }).success);
});

test('262 lich_lap: mặc định 7 ngày, gọi tra_lap_dat, bỏ id, chặn khoảng ngày sai', async () => {
  const goi = [];
  const db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: [{ id: 'l1', so: 3, tieu_de: 'Lắp chị Lan', ngay_giao: '2027-03-16' }] }) };
  const ra = await THEO_TEN.lich_lap.chay({ db }, { tu: '2027-03-15', den: '2027-03-21' });
  assert.deepStrictEqual(goi[0], ['tra_lap_dat', { p_tu: '2027-03-15', p_den: '2027-03-21' }]);
  assert.ok(ra.includes('"so_the":1') && !ra.includes('"id"') && ra.includes('/modules/ldvc?record=l1'), ra);
  await THEO_TEN.lich_lap.chay({ db }, {});
  const [, p] = goi.at(-1);
  assert.strictEqual((Date.parse(p.p_den) - Date.parse(p.p_tu)) / 864e5, 6, 'mặc định 7 ngày');
  assert.ok(!THEO_TEN.lich_lap.schema.safeParse({ tu: '2027-03-21', den: '2027-03-15' }).success);
  assert.ok(!THEO_TEN.lich_lap.schema.safeParse({ tu: '2027-01-01', den: '2027-06-01' }).success);
});

test('272 ke_hoach_xuong: mọi công ty (null), gom theo ngày, ngày quá tải theo sức làm từng xưởng, chưa xếp / trễ kế hoạch, bỏ id', async () => {
  const goi = [];
  const the = [
    { id: 'x1', so: 1, tieu_de: 'Đơn A', cong_ty_id: 'c1', ngay_xong_kh: '2027-07-13', sua: true },
    { id: 'x2', so: 2, tieu_de: 'Đơn B', cong_ty_id: 'c1', ngay_xong_kh: '2027-07-13', sua: true },
    { id: 'x3', so: 3, tieu_de: 'Đơn C', cong_ty_id: 'c2', ngay_xong_kh: '2027-07-13', sua: true },
    { id: 'x4', so: 4, tieu_de: 'Đơn D', cong_ty_id: 'c1', ngay_xong_kh: null },
    { id: 'x5', so: 5, tieu_de: 'Đơn E', cong_ty_id: 'c2', ngay_xong_kh: '2027-07-01' },
  ];
  const db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: { suc_lam: { c1: 1, c2: 3 }, the } }) };
  const ra = JSON.parse(await THEO_TEN.ke_hoach_xuong.chay({ db }, { tu: '2027-07-12', den: '2027-07-18' }));
  assert.deepStrictEqual(goi[0], ['ke_hoach_xuong', { p_cong_ty: null, p_tu: '2027-07-12', p_den: '2027-07-18' }]);
  assert.deepStrictEqual(ra.ngay_qua_tai, ['2027-07-13'], 'c1 xếp 2 > 1; c2 xếp 1 ≤ 3');
  assert.strictEqual(ra.theo_ngay['2027-07-13'].length, 3);
  assert.deepStrictEqual(ra.chua_xep_hoac_tre_ke_hoach.map((x) => x.so), [4, 5]);
  assert.ok(!JSON.stringify(ra).includes('"id"') && !JSON.stringify(ra).includes('"sua"') && JSON.stringify(ra).includes('/modules/san_xuat?record=x1'));
  assert.ok(!THEO_TEN.ke_hoach_xuong.schema.safeParse({ tu: '2027-01-01', den: '2027-06-01' }).success);
});

test('264 ton_kho / vat_tu_cho: lọc không dấu, bỏ id, có link thẻ', async () => {
  const db = { rpc: async (ten) => ({ data: ten === 'tra_ton_kho'
    ? [{ hang: 'Ván MDF 18mm', ma: 'MDF18', ton: 6 }, { hang: 'Bản lề', ma: 'BL', ton: 20 }]
    : [{ vat_tu: 'Tay nắm', the_id: 's1', the_so: 3, trang_thai: 'da_dat' }] }) };
  const ra1 = await THEO_TEN.ton_kho.chay({ db }, { tu_khoa: 'van mdf' });
  assert.ok(ra1.includes('Ván MDF') && !ra1.includes('Bản lề'), ra1);
  const ra2 = await THEO_TEN.vat_tu_cho.chay({ db }, {});
  assert.ok(ra2.includes('/modules/san_xuat?record=s1') && !ra2.includes('"the_id"'), ra2);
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
