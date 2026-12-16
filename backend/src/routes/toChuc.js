/** Cây tổ chức: Hệ sinh thái → Công ty → (Phòng ban | Khu vực | Chức danh). RLS quyết định thấy gì. */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { taoCsv } = require('../helpers/csv');
const TRAN_NGUOI = 5000;

const router = express.Router();
const Ten = z.string().trim().min(1, 'Tên không được trống').max(200);
const Uuid = z.string().uuid();
const rong = (v) => (v === '' ? null : v);

router.get('/cay', async (req, res) => {
  const db = req.db;
  const [hst, ct, pb, kv, cd, nv, qt] = await Promise.all([
    db.from('he_sinh_thai').select('id, ma, ten, quy_mo, nganh_nghe, phan_he').order('ten'),
    db.from('cong_ty').select('id, ma, ten, he_sinh_thai_id, dang_hoat_dong, ma_so_thue, dia_chi, so_dien_thoai, email, vung_luong, ty_le_tnld, ai_bat, ai_han_muc_thang').order('ten'),
    db.from('phong_ban').select('id, ten, cong_ty_id, dang_hoat_dong').order('ten'),
    db.from('khu_vuc').select('id, ma, ten, dia_chi, cong_ty_id, dang_hoat_dong, vung_luong').order('ten'),
    db.from('chuc_danh').select('id, ma, ten, nhom, thu_tu, cong_ty_id, dang_hoat_dong').order('thu_tu').order('ten'),
    // người đang làm mình xem được (RLS nhan_vien.xem) — dựng sơ đồ quản lý 6 cấp ở web
    db.from('v_nhan_vien').select('id, ho_ten, cong_ty_id, phong_ban_id, khu_vuc_id, chuc_danh_id, vai_tro, quan_ly_id')
      .eq('con_lam', true).neq('trang_thai', 'nghi_viec').limit(TRAN_NGUOI + 1),
    // quản lý HST: RLS chỉ cho quản trị HST (và chính người đó) thấy
    db.from('quan_tri_he_sinh_thai').select('he_sinh_thai_id, nhan_vien_id, nv:nhan_vien(ho_ten)'),
  ]);
  const loi = [hst, ct, pb, kv, cd, nv, qt].find((r) => r.error)?.error;
  if (loi) return traLoi(res, loi);
  const daCat = nv.data.length > TRAN_NGUOI;  // vượt trần: báo da_cat, không cắt im (K11)
  if (daCat) nv.data = nv.data.slice(0, TRAN_NGUOI);
  const dem = {}; // số người đang làm theo từng nút
  for (const r of nv.data) for (const k of [r.cong_ty_id, r.phong_ban_id, r.khu_vuc_id, r.chuc_danh_id]) if (k) dem[k] = (dem[k] || 0) + 1;
  res.json({ he_sinh_thai: hst.data, cong_ty: ct.data, phong_ban: pb.data, khu_vuc: kv.data, chuc_danh: cd.data, so_nguoi: dem, da_cat: daCat,
    nguoi: nv.data.map(({ chuc_danh_id: _, ...r }) => r),
    quan_tri_hst: qt.data.map((r) => ({ he_sinh_thai_id: r.he_sinh_thai_id, nhan_vien_id: r.nhan_vien_id, ho_ten: r.nv?.ho_ten })) });
});

// Quản lý HST: thêm / bỏ (hàm SQL kiểm quyền, giữ ít nhất một người, ghi nhật ký)
const QtHst = z.object({ he_sinh_thai_id: Uuid, nhan_vien_id: Uuid });
router.post('/quan-tri-hst', async (req, res) => {
  const p = QtHst.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái hoặc nhân viên' });
  const { error } = await req.db.rpc('them_quan_tri_hst', { p_hst: p.data.he_sinh_thai_id, p_nv: p.data.nhan_vien_id });
  if (error) return traLoi(res, error);
  res.status(201).json({ ok: true });
});
router.delete('/quan-tri-hst/:hst/:nv', async (req, res) => {
  const p = QtHst.safeParse({ he_sinh_thai_id: req.params.hst, nhan_vien_id: req.params.nv });
  if (!p.success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('bo_quan_tri_hst', { p_hst: p.data.he_sinh_thai_id, p_nv: p.data.nhan_vien_id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Chức danh: lưu qua hàm SQL (bắt buộc lý do → nhật ký; không ngừng khi còn người giữ)
const ChucDanh = z.object({
  id: z.preprocess(rong, Uuid.nullable().optional()), cong_ty_id: Uuid, ten: Ten,
  nhom: z.preprocess(rong, z.string().trim().max(100).nullable().optional()),
  ma: z.preprocess(rong, z.string().trim().max(50).nullable().optional()),
  thu_tu: z.coerce.number().int().min(0).max(10000).optional(),
  dang_hoat_dong: z.boolean().default(true),
  ly_do: z.string().trim().min(1, 'Cần ghi lý do điều chỉnh / tạo mới').max(500),
});
router.post('/chuc-danh/luu', async (req, res) => {
  const p = ChucDanh.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const d = p.data;
  const { data, error } = await req.db.rpc('luu_chuc_danh', {
    p_id: d.id ?? null, p_cong_ty: d.cong_ty_id, p_ten: d.ten, p_nhom: d.nhom ?? null, p_ma: d.ma ?? null,
    p_thu_tu: d.thu_tu ?? null, p_dang_hoat_dong: d.dang_hoat_dong, p_ly_do: d.ly_do,
  });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

router.get('/chuc-danh/xuat', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const [cd, nv] = await Promise.all([
    req.db.from('chuc_danh').select('id, ma, ten, nhom, thu_tu, dang_hoat_dong').eq('cong_ty_id', ct.data).order('thu_tu'),
    req.db.from('v_nhan_vien').select('chuc_danh_id').eq('cong_ty_id', ct.data).eq('con_lam', true).neq('trang_thai', 'nghi_viec'),
  ]);
  if (cd.error || nv.error) return traLoi(res, cd.error || nv.error);
  const dem = {}; for (const r of nv.data) if (r.chuc_danh_id) dem[r.chuc_danh_id] = (dem[r.chuc_danh_id] || 0) + 1;
  const dong = cd.data.map((r) => ({ ...r, so_nguoi: dem[r.id] || 0, trang_thai: r.dang_hoat_dong ? 'Đang dùng' : 'Đã ngừng' }));
  res.set('Content-Type', 'text/csv; charset=utf-8');
  res.set('Content-Disposition', 'attachment; filename="chuc-danh.csv"');
  res.send(taoCsv([['ma', 'Mã'], ['ten', 'Tên chức danh'], ['nhom', 'Nhóm'], ['thu_tu', 'Thứ tự'], ['so_nguoi', 'Người giữ'], ['trang_thai', 'Trạng thái']], dong));
});

const Vung = z.number().int().min(1).max(4).nullable(); // vùng lương tối thiểu I–IV

const MAU = {
  'phong-ban': { bang: 'phong_ban', them: z.object({ cong_ty_id: Uuid, ten: Ten }),
    sua: z.object({ ten: Ten.optional(), dang_hoat_dong: z.boolean().optional() }).strict() },
  'chuc-danh': { bang: 'chuc_danh', them: z.object({ cong_ty_id: Uuid, ten: Ten }), sua: null },
  'khu-vuc': { bang: 'khu_vuc',
    them: z.object({ cong_ty_id: Uuid, ten: Ten, ma: z.string().trim().max(50).optional(), dia_chi: z.string().trim().max(500).optional(),
      vung_luong: Vung.optional() }),
    sua: z.object({ ten: Ten.optional(), ma: z.string().trim().max(50).optional(), dia_chi: z.string().trim().max(500).optional(),
      dang_hoat_dong: z.boolean().optional(), vung_luong: Vung.optional() }).strict() },
};

// Thêm phòng ban / khu vực / chức danh nhanh — quyền 'to_chuc.sua' do RLS kiểm.
router.post('/:loai', async (req, res, next) => {
  const m = MAU[req.params.loai];
  if (!m) return next();
  const p = m.them.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { data, error } = await req.db.from(m.bang).insert(p.data).select().single();
  if (error) return traLoi(res, error);
  res.status(201).json(data);
});

router.patch('/:loai/:id', async (req, res, next) => {
  const m = MAU[req.params.loai];
  if (!m?.sua) return next();
  const p = m.sua.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.from(m.bang).update(p.data).eq('id', req.params.id).select('id');
  if (error) return traLoi(res, error);
  if (!data.length) return res.status(403).json({ loi: 'Bạn không có quyền sửa mục này' });
  res.json({ ok: true });
});

const CongTy = z.object({ he_sinh_thai_id: Uuid, ma: z.string().trim().min(1).max(50), ten: Ten });
router.post('/cong-ty', async (req, res) => {
  const p = CongTy.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { data, error } = await req.db.rpc('tao_cong_ty', { p_he_sinh_thai: p.data.he_sinh_thai_id, p_ma: p.data.ma, p_ten: p.data.ten });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// 251: mẫu in chứng từ theo công ty (QLCV1 PDFSettingsPage). Logo: ảnh nhúng png / jpeg / webp (không nhận svg), ≤ ~300KB.
const chuIn = (n) => z.preprocess(rong, z.string().trim().max(n).nullable().optional());
const MauIn = z.object({
  logo: z.preprocess(rong, z.string().max(400_000, 'Logo quá lớn — dùng ảnh ≤ 300KB')
    .regex(/^data:image\/(png|jpeg|webp);base64,[A-Za-z0-9+/=]+$/, 'Logo phải là ảnh PNG / JPG / WebP').nullable().optional()),
  hotline: chuIn(100), website: chuIn(200), ngan_hang: chuIn(500), loi_chao: chuIn(1000), bao_hanh: chuIn(1000),
  tieu_de_bao_gia: chuIn(120), tieu_de_don_hang: chuIn(120), tieu_de_hoa_don: chuIn(120), ky_trai: chuIn(60), ky_phai: chuIn(60),
}).strict();
const SuaCongTy = z.object({
  ten: Ten.optional(), ma: z.string().trim().min(1).max(50).optional(),
  ma_so_thue: z.preprocess(rong, z.string().trim().max(20).nullable().optional()),
  dia_chi: z.preprocess(rong, z.string().trim().max(500).nullable().optional()),
  so_dien_thoai: z.preprocess(rong, z.string().trim().max(20).nullable().optional()),
  email: z.preprocess(rong, z.string().trim().email('Email không hợp lệ').nullable().optional()),
  vung_luong: Vung.optional(),
  ty_le_tnld: z.union([z.literal(0), z.literal(0.3), z.literal(0.5)]).nullable().optional(),
  ai_bat: z.boolean().optional(),
  ai_han_muc_thang: z.number().int().min(0).max(1_000_000_000).optional(),
  mau_in: z.lazy(() => MauIn).optional(),   // 251
}).strict();
router.patch('/cong-ty/:id', async (req, res) => {
  const p = SuaCongTy.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  // ai_bat / ai_han_muc_thang không có quyền UPDATE trực tiếp (583): đi qua hàm dat_ai_cong_ty (đòi to_chuc.sua, trigger ghi nhật ký).
  // Không nguyên tử (hai lệnh riêng): chạy cột thường TRƯỚC (hay lỗi: trùng mã, kiểm DB, RLS 403) rồi mới đổi công tắc / hạn mức AI
  // (đổi chi phí) — lỗi ở cột thì AI không bị đổi. AI chỉ lỗi khi mất quyền giữa hai lệnh (cùng quyền to_chuc.sua) hoặc mất kết nối.
  const { ai_bat: aiBat, ai_han_muc_thang: aiHanMuc, ...cot } = p.data;
  if (Object.keys(cot).length) {
    const { data, error } = await req.db.from('cong_ty').update(cot).eq('id', req.params.id).select('id');
    if (error) return traLoi(res, error);
    if (!data.length) return res.status(403).json({ loi: 'Bạn không có quyền sửa thông tin công ty' });
  }
  if (aiBat !== undefined || aiHanMuc !== undefined) {
    const { error } = await req.db.rpc('dat_ai_cong_ty', { p_cong_ty: req.params.id, p_bat: aiBat ?? null, p_han_muc: aiHanMuc ?? null });
    if (error) return traLoi(res, error);
  }
  res.json({ ok: true });
});

// 251: mẫu in của công ty (không nằm trong cây tổ chức vì logo lớn); RLS cong_ty quyết ai đọc được
router.get('/cong-ty/:id/mau-in', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Mã công ty không hợp lệ' });
  const { data, error } = await req.db.from('cong_ty').select('mau_in').eq('id', req.params.id).maybeSingle();
  if (error) return traLoi(res, error);
  if (!data) return res.status(404).json({ loi: 'Không có công ty này' });
  res.json(data.mau_in || {});
});

module.exports = router;
