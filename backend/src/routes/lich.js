const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const gio = z.string().regex(/^\d{2}:\d{2}(:\d{2})?$/, 'Giờ không hợp lệ');
// 350 (T-473 6): L4 thứ Bảy đủ công — cùng mặc định DB (lich_lam_viec.cong_ngay và cong_trong_khoang từ 050)
const MAC_DINH = { cong_ngay: [0, 1, 1, 1, 1, 1, 1], gio_vao: '08:00:00', gio_ra: '17:00:00', nghi_trua_phut: 60 };

// Lịch làm việc + ngày lễ của một năm. Chưa lưu lịch → trả mặc định (DB cũng dùng đúng mặc định này).
router.get('/', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, nam: z.coerce.number().int().min(2000).max(2100).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const nam = p.data.nam || new Date().getFullYear();
  const [lich, le, mau] = await Promise.all([
    req.db.from('lich_lam_viec').select('*').eq('cong_ty_id', p.data.cong_ty_id).maybeSingle(),
    req.db.from('ngay_le').select('ngay, ten').eq('cong_ty_id', p.data.cong_ty_id).gte('ngay', `${nam}-01-01`).lte('ngay', `${nam}-12-31`).order('ngay'),
    req.db.from('ngay_le_mau').select('ngay').gte('ngay', `${nam}-01-01`).lte('ngay', `${nam}-12-31`),
  ]);
  const loi = lich.error || le.error || mau.error;
  if (loi) return traLoi(res, loi);
  res.json({ lich: lich.data ? { ...lich.data, cong_ngay: lich.data.cong_ngay.map(Number) } : { ...MAC_DINH, mac_dinh: true },
    ngay_le: le.data, nam, co_mau: mau.data.length > 0 });
});

const Lich = z.object({
  cong_ty_id: Uuid,
  cong_ngay: z.array(z.union([z.literal(0), z.literal(0.5), z.literal(1)])).length(7),
  gio_vao: gio, gio_ra: gio, nghi_trua_phut: z.number().int().min(0).max(240),
});
router.put('/', async (req, res) => {
  const p = Lich.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { cong_ty_id, ...d } = p.data;
  // không dùng upsert: cột cong_ty_id không được cấp quyền UPDATE
  const sua = await req.db.from('lich_lam_viec').update(d).eq('cong_ty_id', cong_ty_id).select('cong_ty_id');
  if (sua.error) return traLoi(res, sua.error);
  if (!sua.data.length) {
    const them = await req.db.from('lich_lam_viec').insert({ cong_ty_id, ...d });
    if (them.error) return traLoi(res, them.error);
  }
  res.json({ ok: true });
});

router.post('/ngay-le', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, ngay, ten: z.string().trim().min(1, 'Nhập tên ngày lễ').max(200) }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { error } = await req.db.from('ngay_le').insert(p.data);
  if (error) return traLoi(res, error);
  res.status(201).json({ ok: true });
});

router.delete('/ngay-le', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, ngay }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.from('ngay_le').delete().eq('cong_ty_id', p.data.cong_ty_id).eq('ngay', p.data.ngay).select('ngay');
  if (error) return traLoi(res, error);
  if (!data.length) return res.status(403).json({ loi: 'Bạn không có quyền xoá ngày lễ này' });
  res.json({ ok: true });
});

// Nạp ngày lễ quốc gia của một năm từ bảng mẫu (bỏ qua ngày đã có).
router.post('/ngay-le/nap-mau', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, nam: z.number().int().min(2000).max(2100) }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { cong_ty_id, nam } = p.data;
  const mau = await req.db.from('ngay_le_mau').select('ngay, ten').gte('ngay', `${nam}-01-01`).lte('ngay', `${nam}-12-31`);
  if (mau.error) return traLoi(res, mau.error);
  if (!mau.data.length) return res.status(404).json({ loi: `Chưa có ngày lễ mẫu năm ${nam} — thêm tay từng ngày` });
  const { error } = await req.db.from('ngay_le').upsert(mau.data.map((m) => ({ cong_ty_id, ...m })), { onConflict: 'cong_ty_id,ngay', ignoreDuplicates: true });
  if (error) return traLoi(res, error);
  res.json({ ok: true, so_ngay: mau.data.length });
});

module.exports = router;
