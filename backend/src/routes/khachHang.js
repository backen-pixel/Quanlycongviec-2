/**
 * Khách hàng (doi_tac) — trang Khách của CRM (070), gộp khách trùng SĐT (071), số điện thoại chặn (072), gắn khách vào thẻ (029),
 * MST / tên công ty khách (190), chứng từ + công nợ của khách (192).
 * Quyền do hàm SQL quyết (xem_duoc_doi_tac / sua_duoc_doi_tac / quản trị HST); ở đây chỉ kiểm hình dạng dữ liệu.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const id404 = (req, res) => (Uuid.safeParse(req.params.id).success ? null : res.status(404).json({ loi: 'Không tìm thấy' }));

const Khach = z.object({
  ten: z.string().trim().min(1, 'Nhập tên khách').max(200),
  sdt: z.string().trim().max(30).nullable(),
  email: z.string().trim().email('Email không hợp lệ').max(200).nullable().or(z.literal('').transform(() => null)),
  dia_chi: z.string().trim().max(500).nullable(),
  ghi_chu: z.string().trim().max(2000).nullable(),
  ma_so_thue: z.string().trim().regex(/^(\d{10}(-\d{3})?|\d{12})$/, 'MST gồm 10 số, 10 số-3 số (chi nhánh) hoặc 12 số').nullable()
    .or(z.literal('').transform(() => null)),
  ten_cong_ty: z.string().trim().max(200).nullable(),
  // 210: mã nguồn theo danh mục Cài đặt → Nguồn (khi sửa, luu_doi_tac kiểm có trong danh mục); null = bỏ nguồn
  nguon: z.string().regex(/^[a-z_]{1,30}$/, 'Nguồn không hợp lệ').nullable(),
});

const Loc = z.object({
  cong_ty_id: Uuid,
  tim: z.string().max(100).optional(),
  nguon: z.string().regex(/^[a-z_]{1,30}$/).optional(),
  loai: z.enum(['khach', 'ncc']).optional(),
  the: z.enum(['co', 'chua']).optional(),
  trung: z.enum(['1']).optional(),
  trang: z.coerce.number().int().min(1).max(10000).default(1),
});
const CO = 50;

router.get('/', async (req, res) => {
  const p = Loc.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id, tim, trang, trung, ...loc } = p.data;
  const { data, error } = await req.db.rpc('ds_doi_tac', {
    p_cong_ty: cong_ty_id, p_tim: tim || '', p_loc: { ...loc, ...(trung && { trung: true }) }, p_tu: (trang - 1) * CO, p_so: CO,
  });
  if (error) return traLoi(res, error);
  res.json({ ...data, co: CO });
});

// Tìm nhanh để gắn vào thẻ (tối đa 20)
router.get('/tim', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, q: z.string().max(100).default('') }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('tim_doi_tac', { p_cong_ty: p.data.cong_ty_id, p_tu_khoa: p.data.q });
  if (error) return traLoi(res, error);
  res.json(data);
});

// Gắn / gỡ (doi_tac_id null) khách cho thẻ — cần quyền sửa thẻ (gan_doi_tac)
router.put('/gan', async (req, res) => {
  const p = z.object({ ban_ghi_id: Uuid, doi_tac_id: Uuid.nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('gan_doi_tac', { p_ban_ghi: p.data.ban_ghi_id, p_doi_tac: p.data.doi_tac_id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Số điện thoại chặn (quản trị HST) — đặt trước /:id ──
router.get('/sdt-chan', async (req, res) => {
  const h = Uuid.safeParse(req.query.he_sinh_thai_id);
  if (!h.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái' });
  const { data, error } = await req.db.from('sdt_chan').select('id, sdt, ghi_chu, tao_luc, nguoi:nhan_vien(ho_ten)')
    .eq('he_sinh_thai_id', h.data).order('tao_luc', { ascending: false }).limit(1000);
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/sdt-chan', async (req, res) => {
  const p = z.object({ he_sinh_thai_id: Uuid, sdt: z.string().trim().min(8, 'Nhập số điện thoại').max(30),
    ghi_chu: z.string().trim().max(300).nullable().optional() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('chan_sdt', { p_hst: p.data.he_sinh_thai_id, p_sdt: p.data.sdt, p_ghi_chu: p.data.ghi_chu ?? null });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});
router.delete('/sdt-chan/:id', async (req, res) => {
  if (id404(req, res)) return;
  const { error } = await req.db.rpc('bo_chan_sdt', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Thêm khách; có ban_ghi_id thì gắn luôn vào thẻ đó
router.post('/', async (req, res) => {
  const p = Khach.partial({ sdt: true, email: true, dia_chi: true, ghi_chu: true, ma_so_thue: true, ten_cong_ty: true, nguon: true })
    .extend({ cong_ty_id: Uuid, ban_ghi_id: Uuid.optional() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id, ban_ghi_id, ...du } = p.data;
  const { data: id, error } = await req.db.rpc('luu_doi_tac', { p_cong_ty: cong_ty_id, p_id: null, p_du_lieu: du });
  if (error) return traLoi(res, error);
  if (ban_ghi_id) {
    const g = await req.db.rpc('gan_doi_tac', { p_ban_ghi: ban_ghi_id, p_doi_tac: id });
    if (g.error) return traLoi(res, g.error);
  }
  res.status(201).json({ id });
});

router.get('/:id', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('chi_tiet_doi_tac', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  if (!data) return res.status(404).json({ loi: 'Không tìm thấy khách' });
  res.json(data);
});

// Báo giá / đơn / hoá đơn + công nợ của khách (192) — chỉ thẻ mình được xem tiền; không quyền tiền → { xem_tien: false }
router.get('/:id/chung-tu', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('chung_tu_doi_tac', { p_doi_tac: req.params.id });
  if (error) return traLoi(res, error);
  if (!data) return res.status(404).json({ loi: 'Không tìm thấy khách' });
  res.json(data);
});

router.patch('/:id', async (req, res) => {
  if (id404(req, res)) return;
  const p = Khach.partial().strict().safeParse(req.body);
  if (!p.success || !Object.keys(p.data).length) return res.status(400).json({ loi: loiDau(p) });
  const d = await req.db.from('doi_tac').select('cong_ty_id').eq('id', req.params.id).maybeSingle();
  if (d.error) return traLoi(res, d.error);
  if (!d.data) return res.status(404).json({ loi: 'Không tìm thấy khách' });
  const { error } = await req.db.rpc('luu_doi_tac', { p_cong_ty: d.data.cong_ty_id, p_id: req.params.id, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Gộp các khách trùng SĐT vào khách này (xoá bản bỏ — không hoàn tác)
router.post('/:id/gop', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ bo: z.array(Uuid).min(1, 'Chọn khách để gộp').max(20, 'Mỗi lần gộp tối đa 20 khách') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('gop_doi_tac', { p_giu: req.params.id, p_bo: p.data.bo });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.Khach = Khach;   // banGhi.js dùng lại cho PATCH /ban-ghi/:id/khach
module.exports = router;
