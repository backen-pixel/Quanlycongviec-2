const express = require('express');
const { z } = require('zod');
const { traLoi, traLoiQuyen, rongThanhNull } = require('../helpers/loiSupabase');
const { docCuaGhi, goiCuaGhi } = require('../helpers/cuaGhi');
const { quaLon } = require('../helpers/danhSach');
const { taoCsv } = require('../helpers/csv');
const taiKhoan = require('./nhanVienTaiKhoan');
const { supabaseQuanTri } = require('../config/supabase');

const router = express.Router();
const Uuid = z.string().uuid();
const ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const rong = (v) => (v === '' ? undefined : v);
const SAP_XEP = { ma_nv: 'ma_nv', ho_ten: 'ho_ten', ngay_vao: 'ngay_vao', chuc_danh: 'chuc_danh' };

const Loc = z.object({
  cong_ty_id: Uuid,
  phong_ban_id: Uuid.optional(),
  khu_vuc_id: Uuid.optional(),
  chuc_danh_id: Uuid.optional(),
  trang_thai: z.enum(['thu_viec', 'chinh_thuc', 'nghi_viec']).optional(),
  tai_khoan: z.enum(['chua_co', 'bi_khoa']).optional(),
  hien_nghi: z.enum(['0', '1']).optional(),
  q: z.string().trim().max(100).optional(),
  trang: z.coerce.number().int().min(1).max(10000).optional(),
  so_dong: z.coerce.number().int().refine((n) => [10, 20, 50, 100].includes(n)).optional(),
  sap_xep: z.enum(Object.keys(SAP_XEP)).optional(),
  chieu: z.enum(['tang', 'giam']).optional(),
});

function truyVan(db, f, cot = '*', opts) {
  let q = db.from('v_nhan_vien').select(cot, opts).eq('cong_ty_id', f.cong_ty_id);
  for (const k of ['phong_ban_id', 'khu_vuc_id', 'chuc_danh_id', 'trang_thai']) if (f[k]) q = q.eq(k, f[k]);
  if (f.tai_khoan === 'chua_co') q = q.eq('co_tai_khoan', false);
  if (f.tai_khoan === 'bi_khoa') q = q.eq('tai_khoan_bi_khoa', true);
  if (f.hien_nghi !== '1' && f.trang_thai !== 'nghi_viec') q = q.neq('trang_thai', 'nghi_viec');
  if (f.q) {
    const s = f.q.replace(/[%,()*\\]/g, ' '); // bỏ ký tự đặc biệt của cú pháp lọc PostgREST
    q = q.or(['ho_ten', 'ma_nv', 'email', 'so_dien_thoai'].map((c) => `${c}.ilike.%${s}%`).join(','));
  }
  return q.order(SAP_XEP[f.sap_xep] || 'ma_nv', { ascending: f.chieu !== 'giam' });
}

router.get('/', async (req, res) => {
  const p = Loc.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  const f = p.data;
  const trang = f.trang || 1;
  const soDong = f.so_dong || 20;
  // thẻ thống kê: đếm trong cả công ty, không theo bộ lọc
  const dem = (fn) => fn(req.db.from('v_nhan_vien').select('id', { count: 'exact', head: true }).eq('cong_ty_id', f.cong_ty_id));
  const [kq, ...tk] = await Promise.all([
    truyVan(req.db, f, '*', { count: 'exact' }).range((trang - 1) * soDong, trang * soDong - 1),
    dem((q) => q.eq('trang_thai', 'chinh_thuc')),
    dem((q) => q.eq('trang_thai', 'thu_viec')),
    dem((q) => q.eq('trang_thai', 'nghi_viec')),
    dem((q) => q.neq('trang_thai', 'nghi_viec').eq('co_tai_khoan', false)),
    dem((q) => q.neq('trang_thai', 'nghi_viec').eq('tai_khoan_bi_khoa', true)),
    dem((q) => q.eq('trang_thai', 'nghi_viec').gte('ngay_nghi', `${new Date().getFullYear()}-01-01`)),
  ]);
  const loi = kq.error || tk.find((r) => r.error)?.error;
  if (loi) return traLoi(res, loi);
  const [chinh_thuc, thu_viec, nghi_viec, chua_tai_khoan, bi_khoa, nghi_nam_nay] = tk.map((r) => r.count);
  res.json({
    du_lieu: kq.data, tong: kq.count, trang, so_dong: soDong,
    thong_ke: { chinh_thuc, thu_viec, nghi_viec, chua_tai_khoan, bi_khoa, nghi_nam_nay, dang_lam: chinh_thuc + thu_viec },
  });
});

const COT_CSV = [['ma_nv', 'Mã NV'], ['ho_ten', 'Họ và tên'], ['email', 'Email'], ['so_dien_thoai', 'Số điện thoại'],
  ['phong_ban', 'Phòng ban'], ['khu_vuc', 'Khu vực'], ['chuc_danh', 'Chức danh'], ['quan_ly', 'Quản lý trực tiếp'],
  ['vai_tro', 'Vai trò'], ['trang_thai', 'Trạng thái'], ['ngay_vao', 'Ngày vào'], ['ngay_nghi', 'Ngày nghỉ']];

// Xuất CSV theo đúng bộ lọc; ?ids=a,b chỉ xuất người đã chọn.
router.get('/xuat', async (req, res) => {
  const p = Loc.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  let q = truyVan(req.db, p.data);
  const ids = String(req.query.ids || '').split(',').filter((x) => Uuid.safeParse(x).success);
  if (ids.length) q = q.in('id', ids);
  const TRAN_XUAT = 5000;
  const { data, error } = await q.limit(TRAN_XUAT + 1);
  if (error) return traLoi(res, error);
  if (quaLon(res, data, TRAN_XUAT)) return; // CSV không được thiếu dòng âm thầm
  res.set('Content-Type', 'text/csv; charset=utf-8');
  res.set('Content-Disposition', `attachment; filename="nhan-vien-${new Date().toISOString().slice(0, 10)}.csv"`);
  res.send(taoCsv(COT_CSV, data));
});

// Nhập nhiều người từ CSV (frontend đã đọc file thành mảng). Tên phòng ban / khu vực / chức danh khớp theo tên.
const DongNhap = z.object({
  ho_ten: z.string().trim().min(1, 'thiếu họ tên').max(200),
  email: z.preprocess(rong, z.string().trim().email('email sai').optional()),
  so_dien_thoai: z.preprocess(rong, z.string().trim().max(20).optional()),
  ngay_vao: z.preprocess(rong, ngay.optional()),
  phong_ban: z.string().trim().optional(), khu_vuc: z.string().trim().optional(), chuc_danh: z.string().trim().optional(),
});
router.post('/nhap', async (req, res) => {
  const congTy = Uuid.safeParse(req.body?.cong_ty_id);
  const dong = Array.isArray(req.body?.dong) ? req.body.dong : null;
  if (!congTy.success || !dong) return res.status(400).json({ loi: 'Thiếu công ty hoặc dữ liệu' });
  if (dong.length > 500) return res.status(400).json({ loi: 'Tối đa 500 dòng mỗi lần nhập' });
  const db = req.db;
  const [pb, kv, cd] = await Promise.all(['phong_ban', 'khu_vuc', 'chuc_danh'].map((b) =>
    db.from(b).select('id, ten').eq('cong_ty_id', congTy.data).eq('dang_hoat_dong', true)));
  const tim = (ds, ten) => (ten ? ds.data?.find((x) => x.ten.toLowerCase() === ten.toLowerCase())?.id : null);
  const ketQua = [];
  for (const [i, raw] of dong.entries()) { // tuần tự: dễ đọc lỗi từng dòng, 500 dòng là đủ nhanh
    const p = DongNhap.safeParse(raw);
    if (!p.success) { ketQua.push({ dong: i + 2, loi: p.error.issues[0].message }); continue; }
    const d = p.data;
    const thieu = [['phòng ban', d.phong_ban, pb], ['khu vực', d.khu_vuc, kv], ['chức danh', d.chuc_danh, cd]]
      .find(([, ten, ds]) => ten && !tim(ds, ten));
    if (thieu) { ketQua.push({ dong: i + 2, loi: `không có ${thieu[0]} "${thieu[1]}"` }); continue; }
    const { data, error } = await db.rpc('tao_nhan_vien', {
      p_cong_ty: congTy.data, p_ho_ten: d.ho_ten, p_email: d.email ?? null, p_so_dien_thoai: d.so_dien_thoai ?? null,
      p_phong_ban: tim(pb, d.phong_ban), p_khu_vuc: tim(kv, d.khu_vuc), p_chuc_danh: tim(cd, d.chuc_danh),
      p_ngay_vao: d.ngay_vao || new Date().toISOString().slice(0, 10),
    });
    ketQua.push(error ? { dong: i + 2, loi: error.code === '23505' ? 'email đã có' : (error.code === '42501' ? 'không có quyền' : 'lỗi dữ liệu') } : { dong: i + 2, id: data });
  }
  res.json({ thanh_cong: ketQua.filter((r) => r.id).length, loi: ketQua.filter((r) => r.loi) });
});

router.get('/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const db = req.db; const id = req.params.id;
  // 351 (PII-2): 5 cột cá nhân (ngày sinh, giới tính, email cá nhân, quốc tịch, dân tộc) không còn đọc qua bảng — lấy qua hàm
  // xem_ho_so_ca_nhan (chính mình / có xem_rieng_tu / quản trị HST, có nhật ký XEM); không đủ quyền (42501) thì để null.
  const [nv, tv, nk, quanLy, quyenTren, qr, caNhan] = await Promise.all([
    db.from('nhan_vien').select('id, ma_nv, ho_ten, email, so_dien_thoai, '
      + 'trang_thai, ngay_vao, ngay_nghi, he_sinh_thai_id, auth_user_id, tai_khoan_bi_khoa, phai_doi_mat_khau, da_an_danh_luc, phep_nam_co_ban').eq('id', id).maybeSingle(),
    db.from('thanh_vien')
      .select('id, vai_tro, tu_ngay, den_ngay, cong_ty_id, phong_ban_id, khu_vuc_id, chuc_danh_id, quan_ly_id, '
        + 'cong_ty:cong_ty!thanh_vien_cong_ty_id_fkey(ten), phong_ban(ten), khu_vuc(ten), chuc_danh(ten), '
        + 'quan_ly:nhan_vien!thanh_vien_quan_ly_cung_hst(id, ho_ten)')
      .eq('nhan_vien_id', id).order('tu_ngay', { ascending: false }),
    db.from('nhat_ky').select('id, luc, nguoi, bang, hanh_dong, truoc, sau, ly_do').eq('nhan_vien_id', id).order('luc', { ascending: false }).limit(30),
    db.rpc('co_the_quan_ly_tai_khoan', { p_nv: id }),
    db.rpc('quyen_cua_toi_tren_nv', { p_nv: id }),
    db.from('quyen_rieng').select('cong_ty_id, quyen, pham_vi').eq('nhan_vien_id', id),
    db.rpc('xem_ho_so_ca_nhan', { p_nv: id }),
  ]);
  if (quyenTren.error) return traLoiQuyen(res, quyenTren.error);   // không đọc được quyền → 503
  const loi = nv.error || tv.error || nk.error || quanLy.error || qr.error
    || (caNhan.error && caNhan.error.code !== '42501' ? caNhan.error : null);
  if (loi) return traLoi(res, loi);
  if (!nv.data) return res.status(404).json({ loi: 'Không tìm thấy' });
  const cotCaNhan = { ngay_sinh: null, gioi_tinh: null, email_ca_nhan: null, quoc_tich: null, dan_toc: null, ...(caNhan.data || {}) };

  // quyền theo vai trò của người này ở từng công ty (tab Phân quyền)
  const vaiTro = [...new Set(tv.data.filter((t) => !t.den_ngay).map((t) => t.vai_tro))];
  const vq = vaiTro.length ? await db.from('vai_tro_quyen').select('vai_tro, quyen, pham_vi')
    .eq('he_sinh_thai_id', nv.data.he_sinh_thai_id).in('vai_tro', vaiTro) : { data: [] };
  const vt = vaiTro.length ? await db.from('vai_tro').select('ma, ten').eq('he_sinh_thai_id', nv.data.he_sinh_thai_id).in('ma', vaiTro) : { data: [] };

  // nhat_ky.nguoi là id tài khoản → đổi ra họ tên (người không thấy được qua RLS thì để trống)
  const ids = [...new Set(nk.data.map((r) => r.nguoi).filter(Boolean))];
  const ten = {};
  if (ids.length) {
    const { data } = await db.from('nhan_vien').select('auth_user_id, ho_ten').in('auth_user_id', ids);
    for (const r of data || []) ten[r.auth_user_id] = r.ho_ten;
  }
  const { auth_user_id, ...ho } = nv.data;
  res.json({
    ...ho,
    ...cotCaNhan,
    ca_nhan_xem_duoc: !caNhan.error, // false = 5 cột trên là null vì KHÔNG đủ quyền (không phải trống): web đừng cho sửa kẻo ghi đè rỗng
    thanh_vien: tv.data,
    nhat_ky: nk.data.map(({ nguoi, ...r }) => ({ ...r, nguoi: nguoi ? ten[nguoi] || 'Người dùng khác' : 'Hệ thống' })),
    quyen_theo_vai_tro: Object.fromEntries(vaiTro.map((v) => [v, vq.data?.filter((x) => x.vai_tro === v).map(({ quyen, pham_vi }) => ({ quyen, pham_vi })) || []])),
    quyen_rieng: qr.data, // thêm / bớt so với vai trò, theo công ty (pham_vi null = bớt)
    quyen_tren_nv: quyenTren.data, // quyền của người xem trên hồ sơ NÀY (đã tính phạm vi) — web dùng để ẩn / hiện nút
    ten_vai_tro: Object.fromEntries((vt.data || []).map((r) => [r.ma, r.ten])),
    tai_khoan: {
      co: !!auth_user_id, bi_khoa: ho.tai_khoan_bi_khoa, quan_ly_duoc: !!quanLy.data,
      dang_nhap_gan_nhat: nk.data.find((r) => r.hanh_dong === 'DANG_NHAP')?.luc || null,
    },
  });
});

// Quyền riêng của một người ở một công ty — thay cả bộ; chỉ quản lý HST (dat_quyen_rieng kiểm, ghi nhật ký).
const PHAM_VI = z.enum(['ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty']);
router.put('/:id/quyen-rieng', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  const p = z.object({ cong_ty_id: Uuid, quyen: z.record(z.string().max(80), PHAM_VI.nullable()), ly_do: z.string({ required_error: 'Nhập lý do đổi (từ 5 ký tự)', invalid_type_error: 'Nhập lý do đổi (từ 5 ký tự)' }).trim().min(5, 'Nhập lý do đổi (từ 5 ký tự)').max(500) }).safeParse(req.body);
  if (!id.success) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (!p.success || Object.keys(p.data.quyen).length > 300) return res.status(400).json({ loi: p.error?.issues.find((i) => i.path[0] === 'ly_do')?.message || 'Dữ liệu quyền không hợp lệ', ma: 'KHONG_HOP_LE' });
  const g = docCuaGhi(req.body);   // T-454 K7b: version = phiên bản ma trận của HST (GET /phan-quyen trả kèm)
  if (g.loi) return res.status(400).json(g);
  const { data, error } = await goiCuaGhi(req.db, 'dat_quyen_rieng', { p_request_id: g.request_id, p_nv: id.data, p_cong_ty: p.data.cong_ty_id,
    p_version: g.version, p_quyen: p.data.quyen, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true, ...data });
});

const HoSo = {
  ngay_sinh: z.preprocess(rong, ngay.nullable().optional()),
  gioi_tinh: z.preprocess(rong, z.enum(['nam', 'nu', 'khac']).nullable().optional()),
  email_ca_nhan: z.preprocess(rong, z.string().trim().email('Email cá nhân không hợp lệ').nullable().optional()),
  quoc_tich: z.preprocess(rong, z.string().trim().max(100).nullable().optional()),
  dan_toc: z.preprocess(rong, z.string().trim().max(100).nullable().optional()),
};
const RIENG_TU = ['luong', 'dia_chi', 'lien_he_khan_cap', 'cccd', 'ngay_cap_cccd', 'noi_cap_cccd', 'ma_so_thue', 'so_so_bhxh',
  'muc_dong_bhxh', 'ngan_hang', 'so_tai_khoan', 'loai_hop_dong', 'so_hop_dong', 'ngay_ky_hop_dong', 'ngay_het_han_hop_dong',
  'cach_tinh_thue', 'cam_ket_08', 'nam_uy_quyen_qtt', 'doan_vien_cong_doan', 'lao_dong_nuoc_ngoai'];
const RiengTu = z.object(Object.fromEntries(RIENG_TU.map((k) => [k, z.any()]))).partial().strict();

const Them = z.object({
  cong_ty_id: Uuid,
  ho_ten: z.string().trim().min(1, 'Vui lòng nhập họ và tên nhân viên').max(200),
  email: z.preprocess(rong, z.string().trim().email('Email không hợp lệ').optional()),
  so_dien_thoai: z.preprocess(rong, z.string().trim().max(20).optional()),
  phong_ban_id: z.preprocess(rong, Uuid.optional()),
  chuc_danh_id: z.preprocess(rong, Uuid.optional()),
  khu_vuc_id: z.preprocess(rong, Uuid.optional()),
  quan_ly_id: z.preprocess(rong, Uuid.optional()),
  vai_tro: z.string().regex(/^[a-z][a-z0-9_]{1,39}$/).default('nhan_vien'),
  ngay_vao: ngay,
  ho_so: z.object(HoSo).partial().optional(),
  rieng_tu: RiengTu.optional(),
});

router.post('/', async (req, res) => {
  const p = Them.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const d = p.data;
  const riengTu = rongThanhNull(d.rieng_tu || {});
  const { data, error } = await req.db.rpc('tao_nhan_vien', {
    p_cong_ty: d.cong_ty_id, p_ho_ten: d.ho_ten, p_email: d.email ?? null, p_so_dien_thoai: d.so_dien_thoai ?? null,
    p_phong_ban: d.phong_ban_id ?? null, p_chuc_danh: d.chuc_danh_id ?? null, p_khu_vuc: d.khu_vuc_id ?? null,
    p_vai_tro: d.vai_tro, p_ngay_vao: d.ngay_vao, p_quan_ly: d.quan_ly_id ?? null,
    p_ho_so: d.ho_so || null, p_rieng_tu: Object.values(riengTu).some((v) => v != null) ? riengTu : null,
  });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

const Sua = z.object({
  ho_ten: z.string().trim().min(1, 'Vui lòng nhập họ và tên nhân viên').max(200).optional(),
  email: z.preprocess(rong, z.string().trim().email('Email không hợp lệ').nullable().optional()),
  so_dien_thoai: z.preprocess(rong, z.string().trim().max(20).nullable().optional()),
  ngay_vao: ngay.optional(),
  phep_nam_co_ban: z.union([z.literal(12), z.literal(14), z.literal(16)]).optional(),
  ...HoSo,
}).strict();

router.patch('/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = Sua.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { data, error } = await req.db.from('nhan_vien').update(p.data).eq('id', req.params.id).select('id');
  if (error) return traLoi(res, error);
  // RLS lọc mất dòng = không có quyền sửa → không báo "thành công" giả
  if (!data.length) return res.status(403).json({ loi: 'Bạn không có quyền sửa hồ sơ này' });
  res.json({ ok: true });
});

// Mỗi lần gọi là một lần XEM được ghi nhật ký trong DB.
router.get('/:id/rieng-tu', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { data, error } = await req.db.rpc('xem_rieng_tu', { p_nv: req.params.id });
  if (error) return traLoi(res, error);
  res.json(Object.fromEntries(RIENG_TU.map((k) => [k, data?.[k] ?? null])));
});

router.put('/:id/rieng-tu', async (req, res) => {
  const p = RiengTu.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('ghi_rieng_tu', { p_nv: req.params.id, p_du_lieu: rongThanhNull(p.data) });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Thuế TNCN: hồ sơ thuế + người phụ thuộc + vùng lương. Mỗi lần xem được ghi nhật ký trong DB.
router.get('/:id/thue', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { data, error } = await req.db.rpc('xem_thue', { p_nv: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

const NguoiPhuThuoc = z.object({
  ho_ten: z.string().trim().min(1, 'Nhập họ tên người phụ thuộc').max(200),
  quan_he: z.enum(['con', 'vo_chong', 'cha_me', 'cha_me_vo_chong', 'khac']),
  ngay_sinh: z.preprocess(rong, ngay.nullable().optional()),
  so_dinh_danh: z.preprocess(rong, z.string().trim().regex(/^[0-9]{9,13}$/, 'Số định danh / MST gồm 9–13 chữ số').nullable().optional()),
  giam_tru_tu: ngay,
  giam_tru_den: z.preprocess(rong, ngay.nullable().optional()),
  da_dang_ky: z.boolean().optional(),
  ghi_chu: z.preprocess(rong, z.string().trim().max(500).nullable().optional()),
}).strict();
async function luuNpt(req, res, nptId) {
  const p = NguoiPhuThuoc.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.rpc('luu_nguoi_phu_thuoc', { p_nv: req.params.id, p_id: nptId, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.status(nptId ? 200 : 201).json({ id: data });
}
router.post('/:id/nguoi-phu-thuoc', (req, res) => luuNpt(req, res, null));
router.put('/:id/nguoi-phu-thuoc/:npt', (req, res) => {
  if (!Uuid.safeParse(req.params.npt).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  return luuNpt(req, res, req.params.npt);
});
router.delete('/:id/nguoi-phu-thuoc/:npt', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success || !Uuid.safeParse(req.params.npt).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_nguoi_phu_thuoc', { p_nv: req.params.id, p_id: req.params.npt });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const Chuyen = z.object({
  cong_ty_id: Uuid, ngay, ly_do: z.string().trim().max(500).optional(),
  phong_ban_id: z.preprocess(rong, Uuid.nullable().optional()), khu_vuc_id: z.preprocess(rong, Uuid.nullable().optional()),
  chuc_danh_id: z.preprocess(rong, Uuid.nullable().optional()), quan_ly_id: z.preprocess(rong, Uuid.nullable().optional()),
  vai_tro: z.string().regex(/^[a-z][a-z0-9_]{1,39}$/).default('nhan_vien'),
});
router.post('/:id/chuyen-cong-tac', async (req, res) => {
  const p = Chuyen.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const d = p.data;
  const { error } = await req.db.rpc('chuyen_cong_tac', {
    p_nv: req.params.id, p_cong_ty: d.cong_ty_id, p_phong_ban: d.phong_ban_id ?? null, p_khu_vuc: d.khu_vuc_id ?? null,
    p_chuc_danh: d.chuc_danh_id ?? null, p_vai_tro: d.vai_tro, p_quan_ly: d.quan_ly_id ?? null, p_ngay: d.ngay, p_ly_do: d.ly_do ?? null,
  });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Chuyển HẲN sang công ty khác trong MỘT giao dịch (353): mở vị trí ở công ty mới từ ngày hiệu lực và đóng mọi vị trí ở công ty khác
// cùng hệ sinh thái vào ngày hôm trước. Cùng dữ liệu vào như /chuyen-cong-tac (cong_ty_id = công ty MỚI).
router.post('/:id/chuyen-cong-ty', async (req, res) => {
  const p = Chuyen.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const d = p.data;
  const { error } = await req.db.rpc('chuyen_han_cong_ty', {
    p_nv: req.params.id, p_cong_ty_moi: d.cong_ty_id, p_ngay: d.ngay, p_phong_ban: d.phong_ban_id ?? null, p_khu_vuc: d.khu_vuc_id ?? null,
    p_chuc_danh: d.chuc_danh_id ?? null, p_vai_tro: d.vai_tro, p_quan_ly: d.quan_ly_id ?? null, p_ly_do: d.ly_do ?? null,
  });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:id/chinh-thuc', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xac_nhan_chinh_thuc', { p_nv: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// cong_ty_id: nghỉ ở công ty nào (049). Không gửi → DB đóng vị trí ở mọi công ty mà người gọi có quyền sửa người này;
// "nghỉ việc" toàn hồ sơ chỉ khi người đó hết vị trí ở mọi công ty.
router.post('/:id/nghi-viec', async (req, res) => {
  const p = z.object({ ngay, cong_ty_id: z.preprocess(rong, Uuid.nullable().optional()) }).safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Ngày nghỉ hoặc công ty không hợp lệ' });
  const { error } = await req.db.rpc('cho_nghi_viec', { p_nv: req.params.id, p_ngay: p.data.ngay, p_cong_ty: p.data.cong_ty_id ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Ẩn danh hoá người đã nghỉ (NĐ 13/2023) — KHÔNG hoàn tác. Phải gõ đúng mã NV để xác nhận.
router.post('/:id/an-danh', async (req, res) => {
  const p = z.object({ ly_do: z.string().trim().min(5, 'Ghi căn cứ ẩn danh hoá (ví dụ: đơn yêu cầu ngày …)').max(500), xac_nhan: z.string().trim() }).safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const { data: nv } = await req.db.from('nhan_vien').select('ma_nv').eq('id', req.params.id).maybeSingle();
  if (!nv) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (p.data.xac_nhan !== nv.ma_nv) return res.status(400).json({ loi: `Gõ đúng mã nhân viên "${nv.ma_nv}" để xác nhận` });
  const { data: authId, error } = await req.db.rpc('an_danh_hoa', { p_nv: req.params.id, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  // xoá luôn tài khoản Supabase Auth (email nằm ở đó). DB đã gỡ liên kết nên kể cả xoá lỗi, tài khoản cũng không vào được gì.
  if (authId) {
    const { error: e2 } = await supabaseQuanTri().auth.admin.deleteUser(authId);
    if (e2) console.error('[an-danh] xoa auth user', authId, e2.message);
  }
  res.json({ ok: true });
});

router.use('/:id', taiKhoan);

module.exports = router;
