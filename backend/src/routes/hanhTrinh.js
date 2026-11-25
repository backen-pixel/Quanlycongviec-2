/**
 * Hành trình deal (CRM → Sản xuất → Lắp đặt), tạo thẻ Sản xuất từ deal, phát sinh trên thẻ (130).
 * Quyền do hàm SQL quyết (xem / sua / xem_nhay_cam / chot của thẻ). Ở đây chỉ kiểm hình dạng.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const sai = (req) => Object.values(req.params).some((x) => !Uuid.safeParse(x).success);
const khong = (res) => res.status(404).json({ loi: 'Không tìm thấy' });

async function goi(res, ten, thamSo, ma = 200) {
  const { data, error } = await res.req.db.rpc(ten, thamSo);
  if (error) return traLoi(res, error);
  res.status(ma).json(data ?? { ok: true });
}

router.get('/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'hanh_trinh_ban_ghi', { p_id: req.params.id })));
router.post('/:id/san-xuat', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('tao_the_san_xuat', { p_deal: req.params.id });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// Việc giao chéo (170): tạo thẻ Không gian chung cùng công ty, nối với thẻ này. Quyền: xem thẻ nguồn + khong_gian_chung.tao.
const GiaoCheo = z.object({
  tieu_de: z.string().trim().min(1, 'Nhập việc cần làm').max(300),
  mo_ta: z.string().trim().max(5000).nullish(),
  phu_trach_id: Uuid.nullish(),
  han_chot: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').nullish(),
  uu_tien: z.enum(['thap', 'thuong', 'cao']).optional(),
  truong: z.record(Uuid, z.union([z.string().max(1000), z.number(), z.null()])).optional(),
}).strict();
router.post('/:id/giao-cheo', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = GiaoCheo.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('tao_viec_giao_cheo', { p_nguon: req.params.id, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

router.get('/:id/phat-sinh',(req, res) => (sai(req) ? khong(res) : goi(res, 'ds_phat_sinh_ban_ghi', { p_ban_ghi: req.params.id })));

const PhatSinh = z.object({
  loai_id: Uuid,
  co_phi: z.boolean(),
  so_tien: z.number().positive('Số tiền phải lớn hơn 0').max(1e14).nullish(),
  ngay: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').optional(),
  ghi_chu: z.string().trim().max(1000).nullish(),
}).strict().refine((d) => !d.co_phi || d.so_tien, 'Phát sinh có phí cần số tiền');
router.post('/:id/phat-sinh', (req, res) => {
  if (sai(req)) return khong(res);
  const p = PhatSinh.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { so_tien, ...d } = p.data;
  return goi(res, 'ghi_phat_sinh', { p_ban_ghi: req.params.id, p_du_lieu: { ...d, ...(d.co_phi && { so_tien }) } }, 201);
});

router.delete('/phat-sinh/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'xoa_phat_sinh', { p_id: req.params.id })));

module.exports = router;
