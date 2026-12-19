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

// docs/13 TT7, docs/38 hệ Tư tưởng: công cụ AI chỉ đọc. Thêm công cụ gọi một hàm SQL mới thì phải tự tay thêm tên hàm vào đây
// sau khi đã đọc thân hàm và chắc nó không ghi nghiệp vụ.
const HAM_DOC = ['chi_tiet_ban_ghi', 'co_quyen', 'ds_cho_duyet', 'ds_du_an', 'ds_phat_sinh', 'du_an_can_xu_ly', 'giai_doan_du_an', 'hst_toi_quan_tri',
  'ke_hoach_xuong', 'lich_vang', 'so_du_phep', 'tra_lap_dat', 'tra_san_xuat', 'tra_ton_kho', 'tra_vat_tu_cho'];
const TEN_CAM = /luong|quyen|tai_khoan|mat_khau|cccd|xoa|an_danh|cau_hinh|thu_tien|chi_tien|chiet_khau|gui_khach|nhan_khach|ngoai_le/;

test('danh sách cấm: công cụ chỉ gọi hàm đọc đã biết, không ghi bảng, không có tên thuộc vùng cấm', () => {
  const ma = require('node:fs').readFileSync(require.resolve('../src/ai/congCu'), 'utf8');
  const ham = [...new Set([...ma.matchAll(/\.rpc\(\s*'([a-z_0-9]+)'/g)].map((m) => m[1]))];
  assert.ok(ham.length >= 10, 'đọc được tên hàm');
  assert.deepStrictEqual(ham.filter((h) => !HAM_DOC.includes(h)), [], 'hàm SQL mới trong congCu.js — kiểm là hàm chỉ đọc rồi thêm vào HAM_DOC');
  assert.ok(!/\.rpc\(\s*[^'\s]/.test(ma), 'tên hàm SQL phải viết thẳng, không lấy từ biến');
  assert.ok(!/\.(insert|update|upsert|delete)\(/.test(ma), 'công cụ AI không ghi bảng');
  for (const d of DINH_NGHIA) assert.ok(!TEN_CAM.test(d.name), `${d.name}: tên thuộc vùng cấm (lương, quyền, tài khoản, xoá, tiền, gửi khách…)`);
  const guiThe = DINH_NGHIA.filter((d) => /gui\?\.\(/.test(String(THEO_TEN[d.name].chay))).map((d) => d.name);
  assert.ok(guiThe.every((t) => ['huong_dan', 'de_xuat_giao_viec', 'de_xuat_nhac'].includes(t)), `công cụ lạ gửi thẻ cho web: ${guiThe}`);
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

// 7.1: trợ lý trả lời câu PM hay hỏi về dự án — mọi công cụ gọi hàm SQL bằng token người hỏi (ctx.db), công ty đang hỏi, không tiền
const DU_AN = [
  { id: 'd1', so: 12, tieu_de: 'Tủ bếp chị Lan', khach: 'Trần Thị Lan', phu_trach: 'An', buoc: 'Chốt', dang_chay: true, tre: false, chang7: 'cho_xuong_nhan',
    du_bao: 'nguy_co', han_dang_chay: '2027-03-20', so_ngay: 2, xuong: 'Hucabi', phat_sinh_mo: 0,
    the: [{ id: 's1', so: 3, tieu_de: 'SX tủ bếp chị Lan', cong_ty: 'Hucabi', module_ma: 'san_xuat', mo_duoc: false }] },
  { id: 'd2', so: 13, tieu_de: 'Cửa nhôm anh Bình 0912345678', khach: 'Lê Bình', phu_trach: 'An', dang_chay: true, tre: true, chang7: 'san_xuat',
    du_bao: 'tre', so_ngay: 4, phat_sinh_mo: 1, the: [] },
  { id: 'd3', so: 9, tieu_de: 'Tủ áo chị Lan', khach: 'Trần Thị Lan', dang_chay: false, tre: false, chang7: 'xong', the: [] },
];

test('7.1 du_an: lọc theo chặng (xưởng chưa tiếp nhận), trả chặng / dự báo bằng chữ, link trang dự án', async () => {
  const goi = [];
  const db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: DU_AN }) };
  const ra = JSON.parse(await THEO_TEN.du_an.chay({ db, congTyId: 'ct1' }, { chang: 'cho_xuong_nhan' }));
  assert.deepStrictEqual(goi[0], ['ds_du_an', { p_cong_ty: 'ct1' }]);
  assert.deepStrictEqual(ra.du_an.map((p) => p.deal), ['#12 Tủ bếp chị Lan']);
  assert.strictEqual(ra.du_an[0].chang, 'Chờ xưởng nhận');
  assert.strictEqual(ra.du_an[0].du_bao, 'Nguy cơ trễ');
  assert.strictEqual(ra.du_an[0].link, '/projects/d1');
  const xong = JSON.parse(await THEO_TEN.du_an.chay({ db, congTyId: 'ct1' }, { chang: 'xong' }));
  assert.deepStrictEqual(xong.du_an.map((p) => p.deal), ['#9 Tủ áo chị Lan'], 'chặng xong tự gồm dự án đã xong');
  assert.ok(!THEO_TEN.du_an.schema.safeParse({ chang: 'dang_lam' }).success, 'chặng lạ bị chặn');
});

test('7.1 can_xu_ly_du_an: gọi du_an_can_xu_ly của công ty đang hỏi, nhãn bằng chữ, đếm theo loại, lọc loại, link thẻ / dự án, che SĐT', async () => {
  const goi = [];
  const dong = [
    { loai: 'tre', deal_id: 'd2', so: 13, tieu_de: 'Cửa nhôm anh Bình 0912345678', khach: 'Lê Bình', phan: 'san_xuat', the_id: 's9', mo_duoc: true, nguoi: 'Tú', so_ngay: 4 },
    { loai: 'xuong_chua_nhan', deal_id: 'd1', so: 12, tieu_de: 'Tủ bếp chị Lan', khach: 'Trần Thị Lan', phan: 'san_xuat', the_id: 's1', mo_duoc: false, nguoi: null, so_ngay: 2 },
    { loai: 'chot_chua_ban_giao', deal_id: 'd4', so: 20, tieu_de: 'Bếp anh Hải', khach: null, phan: 'crm', the_id: 'd4', mo_duoc: true, nguoi: 'An', so_ngay: 5 },
  ];
  const db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: dong }) };
  const s = await THEO_TEN.can_xu_ly_du_an.chay({ db, congTyId: 'ct1' }, {});
  assert.deepStrictEqual(goi[0], ['du_an_can_xu_ly', { p_cong_ty: 'ct1' }]);
  assert.ok(!s.includes('0912345678') && s.includes('[SĐT]'), s);
  const ra = JSON.parse(s);
  assert.deepStrictEqual(ra.theo_loai, { tre: 1, xuong_chua_nhan: 1, chot_chua_ban_giao: 1 });
  assert.deepStrictEqual(ra.dong.map((r) => r.can_lam), ['Trễ 4 ngày', 'Xưởng chưa nhận 2 ngày', 'Chốt 5 ngày, chưa bàn giao']);
  assert.deepStrictEqual(ra.dong.map((r) => r.link), ['/modules/san_xuat?record=s9', '/projects/d1', '/projects/d4'], 'thẻ không mở được / chính deal → trang dự án');
  const loc = JSON.parse(await THEO_TEN.can_xu_ly_du_an.chay({ db, congTyId: 'ct1' }, { loai: 'xuong_chua_nhan' }));
  assert.deepStrictEqual(loc.dong.map((r) => r.deal), ['#12 Tủ bếp chị Lan']);
  assert.ok(!THEO_TEN.can_xu_ly_du_an.schema.safeParse({ loai: 'xoa' }).success);
  assert.match(await THEO_TEN.can_xu_ly_du_an.chay({ db: { rpc: async () => ({ data: [] }) }, congTyId: 'ct1' }, {}), /Không có việc gì/);
});

test('7.1 giai_doan_du_an: tìm deal, khớp nhiều thì hỏi lại, một dự án thì gọi giai_doan_du_an(deal) và đọc 5 giai đoạn', async () => {
  const goi = [];
  const gd = [
    { id: 'd1', module_ma: 'crm', ten: ['Tiếp nhận', 'Tư vấn', 'Thiết kế – báo giá', 'Chốt – cọc', 'Khách'], gd: 4, ket_thuc: false,
      cot: [{ ten: 'Báo giá', gd: 3, dang: false }, { ten: 'Đã cọc', gd: 4, dang: true }] },
    { id: 's1', module_ma: 'san_xuat', ten: ['Tiếp nhận', 'Chuẩn bị', 'Gia công', 'Kiểm tra – đóng gói', 'Xong'], gd: 1, ket_thuc: false, cot: null },
  ];
  const db = { rpc: async (ten, p) => (goi.push([ten, p]), { data: ten === 'ds_du_an' ? DU_AN : gd }) };
  const nhieu = JSON.parse(await THEO_TEN.giai_doan_du_an.chay({ db, congTyId: 'ct1' }, { tu_khoa: 'chi lan' }));
  assert.ok(nhieu.can_chon && nhieu.du_an.length === 2, 'hai dự án của chị Lan → hỏi lại');
  assert.strictEqual(goi.length, 1, 'chưa gọi giai_doan_du_an khi chưa rõ dự án');
  const ra = JSON.parse(await THEO_TEN.giai_doan_du_an.chay({ db, congTyId: 'ct1' }, { tu_khoa: '#12' }));
  assert.deepStrictEqual(goi.at(-1), ['giai_doan_du_an', { p_deal: 'd1' }]);
  assert.strictEqual(ra.chang, 'Chờ xưởng nhận');
  assert.deepStrictEqual(ra.khau[0], { khau: 'CRM', the: '#12 Tủ bếp chị Lan', giai_doan: '4/5 Chốt – cọc', cac_giai_doan: gd[0].ten, cot_dang_dung: 'Đã cọc', xong: false });
  assert.deepStrictEqual([ra.khau[1].khau, ra.khau[1].the, ra.khau[1].giai_doan, ra.khau[1].chi_tom_tat], ['Sản xuất', '#3 SX tủ bếp chị Lan', '1/5 Tiếp nhận', true]);
  assert.match(await THEO_TEN.giai_doan_du_an.chay({ db, congTyId: 'ct1' }, { tu_khoa: 'không ai' }), /Không có dự án nào khớp/);
  assert.ok(!THEO_TEN.giai_doan_du_an.schema.safeParse({}).success);
});

test('de_xuat_*: chỉ gửi thẻ đề xuất cho web, không ghi gì; thiếu quyền sửa / người lạ / thẻ không xem được thì không đề xuất', async () => {
  const goi = []; const gui = []; const T = '10000000-0000-0000-0000-000000000001'; const N = '20000000-0000-0000-0000-000000000002';
  const bang = { nhan_vien: [{ id: N, ho_ten: 'Thử Sản Xuất' }], ban_ghi: [{ id: T, so: 7, tieu_de: 'Tủ bếp anh A 0912345678', phu_trach_id: N }] };
  const tu = (ten) => ({ select: () => ({ in: async (_c, ids) => ({ data: bang[ten].filter((r) => ids.includes(r.id)) }) }) });
  const db = (sua) => ({ rpc: async (ten, p) => (goi.push([ten, p]), { data: { so: 7, tieu_de: 'Tủ bếp anh A 0912345678', quyen: { sua } } }), from: tu });
  const ctx = (sua) => ({ db: db(sua), gui: (su, d) => gui.push([su, d]) });
  const gv = THEO_TEN.de_xuat_giao_viec;
  assert.match(await gv.chay(ctx(false), { the_id: T, tieu_de: 'Đo lại' }), /không có quyền sửa/);
  assert.match(await gv.chay(ctx(true), { the_id: T, tieu_de: 'Đo lại', nguoi_lam_id: '30000000-0000-0000-0000-000000000003' }), /Không thấy người làm/);
  assert.strictEqual(gui.length, 0, 'chưa đủ điều kiện thì không hiện đề xuất');
  assert.match(await gv.chay(ctx(true), { the_id: T, tieu_de: 'Đo lại', nguoi_lam_id: N, han: '2026-12-20' }), /CHƯA giao/);
  assert.deepStrictEqual(gui[0][1].du_lieu, { tieu_de: 'Đo lại', nguoi_lam_id: N, han: '2026-12-20', mo_ta: null });
  assert.ok(gui[0][1].the.tieu_de.includes('[SĐT]') && gui[0][1].nguoi_lam === 'Thử Sản Xuất', 'che SĐT, kèm tên người làm');
  assert.ok(goi.every(([ten]) => ten === 'chi_tiet_ban_ghi'), 'chỉ đọc, không gọi hàm ghi');
  assert.match(await THEO_TEN.de_xuat_nhac.chay(ctx(true), { the_ids: [T, T] }), /CHƯA nhắc/);
  assert.strictEqual(gui[1][1].the.length, 1);
  assert.strictEqual(gui[1][1].the[0].phu_trach, 'Thử Sản Xuất');
  assert.match(await THEO_TEN.de_xuat_nhac.chay(ctx(true), { the_ids: ['40000000-0000-0000-0000-000000000004'] }), /Không thấy thẻ/);
  assert.ok(!THEO_TEN.de_xuat_nhac.schema.safeParse({ the_ids: Array(11).fill(T) }).success, 'tối đa 10 thẻ');
  assert.ok(!gv.schema.safeParse({ the_id: T, tieu_de: 'x', han: '20/12/2026' }).success, 'hạn sai dạng');
});
