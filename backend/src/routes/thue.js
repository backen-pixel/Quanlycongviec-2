const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();

// Biểu thuế, giảm trừ gia cảnh, lương tối thiểu vùng — mọi mốc hiệu lực (mới nhất trước).
router.get('/', async (req, res) => {
  const [cs, bac, ltt, bh] = await Promise.all([
    req.db.from('chinh_sach_thue_tncn').select('*').order('tu_ngay', { ascending: false }),
    req.db.from('bac_thue_tncn').select('tu_ngay, bac, den, thue_suat').order('bac'),
    req.db.from('luong_toi_thieu_vung').select('*').order('tu_ngay', { ascending: false }).order('vung'),
    req.db.from('tham_so_bao_hiem').select('*').order('tu_ngay', { ascending: false }),
  ]);
  const loi = cs.error || bac.error || ltt.error || bh.error;
  if (loi) return traLoi(res, loi);
  res.json({
    chinh_sach: cs.data.map((c) => ({ ...c, bac: bac.data.filter((b) => b.tu_ngay === c.tu_ngay) })),
    luong_toi_thieu: ltt.data,
    bao_hiem: bh.data,
  });
});

const Tinh = z.object({
  thu_nhap: z.coerce.number().min(0).max(1e12),
  so_npt: z.coerce.number().int().min(0).max(50).default(0),
  cach: z.enum(['luy_tien', 'khau_tru', 'khong_cu_tru']).default('luy_tien'),
  ngay: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
});
router.post('/tinh', async (req, res) => {
  const p = Tinh.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Thu nhập hoặc số người phụ thuộc không hợp lệ' });
  const d = p.data;
  const { data, error } = await req.db.rpc('tinh_thue_tncn', {
    p_thu_nhap: d.thu_nhap, p_so_npt: d.so_npt, p_cach: d.cach, ...(d.ngay && { p_ngay: d.ngay }),
  });
  if (error) return traLoi(res, error);
  res.json(data);
});

module.exports = router;
