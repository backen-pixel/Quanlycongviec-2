const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { traMangCoTran, quaLon } = require('../helpers/danhSach');

const router = express.Router();
const Uuid = z.string().uuid();
const ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const COT = 'id, nhan_vien_id, cong_ty_id, loai, tu_ngay, den_ngay, nua_ngay, so_ngay, ly_do, trang_thai, duyet_luc, ghi_chu_duyet, tao_luc, '
  + 'nhan_vien:nhan_vien!don_nghi_nhan_vien_id_fkey(ho_ten, ma_nv), nguoi_duyet:nhan_vien!don_nghi_nguoi_duyet_fkey(ho_ten)';

// Đơn thấy được trong công ty (RLS: của mình + người trong phạm vi duyệt / người tính lương).
router.get('/', async (req, res) => {
  const p = z.object({
    cong_ty_id: Uuid, trang_thai: z.enum(['cho_duyet', 'da_duyet', 'tu_choi', 'da_huy']).optional(),
    tu: ngay.optional(), den: ngay.optional(),
  }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  let q = req.db.from('don_nghi').select(COT).eq('cong_ty_id', p.data.cong_ty_id);
  if (p.data.trang_thai) q = q.eq('trang_thai', p.data.trang_thai);
  if (p.data.tu) q = q.gte('den_ngay', p.data.tu);
  if (p.data.den) q = q.lte('tu_ngay', p.data.den);
  const { data, error } = await q.order('tu_ngay', { ascending: false }).limit(501);
  if (error) return traLoi(res, error);
  traMangCoTran(res, data, 500);
});

// Đồng nghiệp vắng (đơn đã duyệt): chỉ tên + ngày, không loại nghỉ / lý do. Mọi thành viên công ty.
router.get('/vang', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, tu: ngay, den: ngay }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc khoảng ngày' });
  const { data, error } = await req.db.rpc('lich_vang', { p_cong_ty: p.data.cong_ty_id, p_tu: p.data.tu, p_den: p.data.den });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/so-du', async (req, res) => {
  const p = z.object({ nhan_vien_id: Uuid, nam: z.coerce.number().int().min(2000).max(2100).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.rpc('so_du_phep', { p_nv: p.data.nhan_vien_id, ...(p.data.nam && { p_nam: p.data.nam }) });
  if (error) return traLoi(res, error);
  res.json(data);
});

const Don = z.object({
  cong_ty_id: Uuid,
  loai: z.enum(['phep_nam', 'viec_rieng', 'khong_luong', 'om_dau', 'thai_san']),
  tu_ngay: ngay, den_ngay: ngay,
  nua_ngay: z.preprocess((v) => (v === '' ? null : v), z.enum(['sang', 'chieu']).nullable().optional()),
  ly_do: z.string().trim().max(1000).optional(),
});
router.post('/', async (req, res) => {
  const p = Don.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const d = p.data;
  const { data, error } = await req.db.rpc('gui_don_nghi', {
    p_cong_ty: d.cong_ty_id, p_loai: d.loai, p_tu: d.tu_ngay, p_den: d.den_ngay, p_nua_ngay: d.nua_ngay ?? null, p_ly_do: d.ly_do ?? null,
  });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

router.post('/:id/duyet', async (req, res) => {
  const p = z.object({ dong_y: z.boolean(), ghi_chu: z.string().trim().max(500).optional() }).safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('duyet_don_nghi', { p_id: req.params.id, p_dong_y: p.data.dong_y, p_ghi_chu: p.data.ghi_chu ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:id/huy', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('huy_don_nghi', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
