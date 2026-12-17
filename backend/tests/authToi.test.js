// GET /api/auth/toi: giữ nguyên hành vi khi gộp 6 câu thành MỘT lần gọi toi_day_du (625) — tài khoản bị chặn xét TRƯỚC (403 / phải đổi mật khẩu),
// lỗi → 503 không cho qua (K3), dữ liệu trả về đúng hình; đếm số ĐỢT gọi nối tiếp tới CSDL. Phần SQL của hàm: database/tests/625_toi_day_du.test.sql.
const test = require('node:test');
const assert = require('node:assert');
const authRouter = require('../src/routes/auth');

const lop = authRouter.stack.find((l) => l.route?.path === '/toi' && l.route.methods.get);
const [dau, xuLy] = lop.route.stack;

const NV = { id: 'nv1', ma_nv: 'NV001', ho_ten: 'Người Thử', email: 'thu@t.local', trang_thai: 'dang_lam', he_sinh_thai_id: 'h1' };
const CT = [{ id: 'c1', ma: 'a', ten: 'Công ty A', loai: 'cong_ty', he_sinh_thai_id: 'h1', he_sinh_thai: { id: 'h1', ma: 'h', ten: 'H', phan_he: ['hrm'] } }];
const TT_ON = { co_ho_so: true, ho_ten: 'Người Thử', email: 'thu@t.local', phai_doi_mat_khau: false, bi_khoa: false, nghi_viec: false };
const DU = { tinh_trang: TT_ON, nhan_vien: NV, cong_ty: CT, quyen: { c1: ['nhan_vien.xem', 'crm.xem'], c2: ['crm.xem'] }, vai_tro: { c1: 'quan_tri' }, quan_tri_he_sinh_thai: ['h1'] };
const ok = (data) => ({ data, error: null });
const loi = (code, message = 'x') => ({ data: null, error: { code, message } });

/** Chạy handler với CSDL giả trả `kq` cho hàm toi_day_du. Trả { ma, than, goi (tên các câu đã gọi), dot (số đợt nối tiếp: câu gọi khi không còn câu nào đang chờ mở đợt mới) }. */
async function chay(kq = ok(DU)) {
  const goi = []; let dangCho = 0; let dot = 0;
  const cau = (ten) => {
    goi.push(ten); if (dangCho++ === 0) dot++;
    return new Promise((r) => setTimeout(r, 5)).then(() => { dangCho--; return kq; });
  };
  let ma = 200; let than = null;
  const res = { status(m) { ma = m; return this; }, json(b) { than = b; return this; } };
  const cu = console.error; console.error = () => {};   // các nhánh lỗi có ghi log
  try { await xuLy.handle({ db: { rpc: cau, from: cau }, user: { id: 'u1' } }, res, (e) => { throw e || new Error('không được gọi next'); }); } finally { console.error = cu; }
  return { ma, than, goi, dot };
}

test('/auth/toi đi qua canDangNhap', () => assert.strictEqual(dau.name, 'canDangNhap'));

test('tài khoản dùng được: trả đủ nhân viên, công ty, quyền theo công ty, vai trò, HST quản trị — MỘT lần gọi toi_day_du (trước là 6 câu, 3 đợt nối tiếp)', async () => {
  const r = await chay();
  assert.strictEqual(r.ma, 200);
  assert.deepStrictEqual(r.than, {
    nhan_vien: NV, cong_ty: CT,
    quyen: { c1: ['nhan_vien.xem', 'crm.xem'], c2: ['crm.xem'] },
    vai_tro: { c1: 'quan_tri' },
    quan_tri_he_sinh_thai: ['h1'],
  });
  assert.deepStrictEqual(r.goi, ['toi_day_du']);
  assert.strictEqual(r.dot, 1);
});

test('tài khoản bị chặn xét TRƯỚC: 403 đúng câu, không trả dữ liệu — kể cả khi hàm lỡ trả kèm dữ liệu', async () => {
  for (const [tt, mau] of [
    [{ co_ho_so: false }, /chưa được gắn hồ sơ/],
    [{ ...TT_ON, bi_khoa: true }, /đã bị khoá/],
    [{ ...TT_ON, nghi_viec: true }, /nghỉ việc/],
  ]) {
    for (const d of [{ tinh_trang: tt }, { ...DU, tinh_trang: tt }]) {
      const r = await chay(ok(d));
      assert.strictEqual(r.ma, 403);
      assert.match(r.than.loi, mau);
      assert.deepStrictEqual(Object.keys(r.than), ['loi']);
    }
  }
});

test('phải đổi mật khẩu: 200 chỉ có tên + email, không công ty / quyền / vai trò — kể cả khi hàm lỡ trả kèm dữ liệu', async () => {
  const tt = { ...TT_ON, phai_doi_mat_khau: true };
  for (const d of [{ tinh_trang: tt }, { ...DU, tinh_trang: tt }]) {
    const r = await chay(ok(d));
    assert.strictEqual(r.ma, 200);
    assert.deepStrictEqual(r.than, { phai_doi_mat_khau: true, nhan_vien: { ho_ten: 'Người Thử', email: 'thu@t.local' }, cong_ty: [], quyen: {}, vai_tro: {}, quan_tri_he_sinh_thai: [] });
  }
});

test('K3: hàm lỗi (có đọc quyền) → 503, không cho qua; 42501 → 403; chưa áp migration 625 / trả rỗng → 503', async () => {
  for (const kq of [loi('XX000'), loi('57014'), loi('PGRST202', 'Could not find the function public.toi_day_du'), ok(null), ok({})]) {
    const r = await chay(kq);
    assert.strictEqual(r.ma, 503);
    assert.deepStrictEqual(r.than, { loi: 'Không kiểm được quyền, thử lại sau', ma: 'THU_LAI_SAU' });
  }
  const r = await chay(loi('42501'));
  assert.strictEqual(r.ma, 403);
  assert.ok(!('nhan_vien' in r.than));
});

test('RLS không trả hồ sơ của chính mình → 403', async () => {
  const r = await chay(ok({ ...DU, nhan_vien: null }));
  assert.strictEqual(r.ma, 403);
  assert.match(r.than.loi, /chưa được cấp quyền hoặc đã bị khoá/);
  assert.deepStrictEqual(Object.keys(r.than), ['loi']);
});
