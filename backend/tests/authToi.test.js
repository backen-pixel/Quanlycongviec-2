// GET /api/auth/toi: giữ nguyên hành vi khi gộp lượt gọi CSDL — tài khoản bị chặn xét TRƯỚC (403 / phải đổi mật khẩu),
// lỗi đọc quyền → 503 không cho qua (K3), dữ liệu trả về đúng hình; đếm số ĐỢT gọi nối tiếp tới CSDL.
const test = require('node:test');
const assert = require('node:assert');
const authRouter = require('../src/routes/auth');

const lop = authRouter.stack.find((l) => l.route?.path === '/toi' && l.route.methods.get);
const [dau, xuLy] = lop.route.stack;

const NV = { id: 'nv1', ma_nv: 'NV001', ho_ten: 'Người Thử', email: 'thu@t.local', trang_thai: 'dang_lam', he_sinh_thai_id: 'h1' };
const CT = [{ id: 'c1', ma: 'a', ten: 'Công ty A', loai: 'cong_ty', he_sinh_thai_id: 'h1', he_sinh_thai: { id: 'h1', ma: 'h', ten: 'H', phan_he: ['hrm'] } }];
const TT_ON = { co_ho_so: true, ho_ten: 'Người Thử', email: 'thu@t.local', phai_doi_mat_khau: false, bi_khoa: false, nghi_viec: false };
const ok = (data) => ({ data, error: null });
const loi = (code, message = 'x') => ({ data: null, error: { code, message } });
// trả lời mặc định của từng câu; mỗi test đè vài câu
const MAC_DINH = {
  tinh_trang_tai_khoan: ok(TT_ON), nhan_vien: ok(NV), cong_ty: ok(CT),
  quyen_cua_toi: ok([{ cong_ty_id: 'c1', quyen: 'nhan_vien.xem' }, { cong_ty_id: 'c1', quyen: 'crm.xem' }, { cong_ty_id: 'c2', quyen: 'crm.xem' }]),
  hst_toi_quan_tri: ok(['h1']), v_nhan_vien: ok([{ cong_ty_id: 'c1', vai_tro: 'quan_tri' }]),
};

/** Chạy handler với CSDL giả. Trả { ma, than, goi (tên các câu đã gọi), dot (số đợt nối tiếp: câu gọi khi không còn câu nào đang chờ mở đợt mới) }. */
async function chay(de = {}) {
  const kq = { ...MAC_DINH, ...de }; const goi = []; let dangCho = 0; let dot = 0;
  const cau = (ten) => {
    goi.push(ten); if (dangCho++ === 0) dot++;
    const p = new Promise((r) => setTimeout(r, 5)).then(() => { dangCho--; return kq[ten]; });
    const q = new Proxy({}, { get: (_, k) => (k === 'then' ? p.then.bind(p) : () => q) });   // .select().eq()… rồi await
    return q;
  };
  let ma = 200; let than = null;
  const res = { status(m) { ma = m; return this; }, json(b) { than = b; return this; } };
  const cu = console.error; console.error = () => {};   // các nhánh lỗi có ghi log
  try { await xuLy.handle({ db: { rpc: cau, from: cau }, user: { id: 'u1' } }, res, (e) => { throw e || new Error('không được gọi next'); }); } finally { console.error = cu; }
  return { ma, than, goi, dot };
}

test('/auth/toi đi qua canDangNhap', () => assert.strictEqual(dau.name, 'canDangNhap'));

test('tài khoản dùng được: trả đủ nhân viên, công ty, quyền theo công ty, vai trò, HST quản trị — 2 đợt gọi nối tiếp (trước là 3)', async () => {
  const r = await chay();
  assert.strictEqual(r.ma, 200);
  assert.deepStrictEqual(r.than, {
    nhan_vien: NV, cong_ty: CT,
    quyen: { c1: ['nhan_vien.xem', 'crm.xem'], c2: ['crm.xem'] },
    vai_tro: { c1: 'quan_tri' },
    quan_tri_he_sinh_thai: ['h1'],
  });
  assert.strictEqual(r.dot, 2);
});

test('HST quản trị: nhận cả dạng dòng { hst_toi_quan_tri } của PostgREST', async () => {
  const r = await chay({ hst_toi_quan_tri: ok([{ hst_toi_quan_tri: 'h9' }]) });
  assert.deepStrictEqual(r.than.quan_tri_he_sinh_thai, ['h9']);
});

test('tài khoản bị chặn xét TRƯỚC mọi kết quả khác: 403 đúng câu, kể cả khi câu đọc quyền lỗi; không trả dữ liệu', async () => {
  const kem = { quyen_cua_toi: loi('XX000') };   // nếu xét sai thứ tự sẽ ra 503
  for (const [tt, mau] of [
    [{ co_ho_so: false }, /chưa được gắn hồ sơ/],
    [{ ...TT_ON, bi_khoa: true }, /đã bị khoá/],
    [{ ...TT_ON, nghi_viec: true }, /nghỉ việc/],
  ]) {
    const r = await chay({ ...kem, tinh_trang_tai_khoan: ok(tt) });
    assert.strictEqual(r.ma, 403);
    assert.match(r.than.loi, mau);
    assert.deepStrictEqual(Object.keys(r.than), ['loi']);
    assert.ok(!r.goi.includes('v_nhan_vien'));
  }
});

test('phải đổi mật khẩu: 200 chỉ có tên + email, không công ty / quyền / vai trò dù các câu kia có trả gì', async () => {
  const r = await chay({ tinh_trang_tai_khoan: ok({ ...TT_ON, phai_doi_mat_khau: true }) });
  assert.strictEqual(r.ma, 200);
  assert.deepStrictEqual(r.than, { phai_doi_mat_khau: true, nhan_vien: { ho_ten: 'Người Thử', email: 'thu@t.local' }, cong_ty: [], quyen: {}, vai_tro: {}, quan_tri_he_sinh_thai: [] });
  assert.ok(!r.goi.includes('v_nhan_vien'));
});

test('K3: lỗi đọc quyền (quyen_cua_toi / hst_toi_quan_tri) → 503, không cho qua; 42501 → 403', async () => {
  for (const ten of ['quyen_cua_toi', 'hst_toi_quan_tri']) {
    const r = await chay({ [ten]: loi('XX000') });
    assert.strictEqual(r.ma, 503);
    assert.strictEqual(r.than.ma, 'THU_LAI_SAU');
    assert.strictEqual((await chay({ [ten]: loi('42501') })).ma, 403);
  }
});

test('lỗi đọc tình trạng / nhân viên / công ty / vai trò → báo lỗi, không trả dữ liệu', async () => {
  for (const ten of ['tinh_trang_tai_khoan', 'nhan_vien', 'cong_ty', 'v_nhan_vien']) {
    const r = await chay({ [ten]: loi('XX000') });
    assert.strictEqual(r.ma, 500, ten);
    assert.deepStrictEqual(Object.keys(r.than).sort(), ['loi', 'ma']);
    assert.strictEqual((await chay({ [ten]: loi('57014') })).ma, 503, ten);   // máy chủ bận: thử lại được
  }
});

test('RLS không trả hồ sơ của chính mình → 403', async () => {
  const r = await chay({ nhan_vien: ok(null) });
  assert.strictEqual(r.ma, 403);
  assert.match(r.than.loi, /chưa được cấp quyền hoặc đã bị khoá/);
});
