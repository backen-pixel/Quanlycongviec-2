/**
 * Cài đặt module (CRM dùng trước): nguồn lead, hạn xử lý theo giai đoạn (054). Giai đoạn vẫn đi qua /luong/module.
 * Đọc: thành viên HST (RLS); ghi: RPC chỉ quản trị HST (hàm SQL kiểm). Ở đây chỉ kiểm hình dạng dữ liệu.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';

router.get('/nguon', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_nguon').select('id, ma, ten, thu_tu, dang_dung').eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsNguon = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ ma: z.string().regex(/^[a-z_]{1,30}$/, 'Mã nguồn chỉ gồm chữ thường a–z và _ (tối đa 30)'),
    ten: z.string().trim().min(1, 'Nhập tên nguồn').max(60), dang_dung: z.boolean().optional() })).max(50),
});
router.put('/nguon', async (req, res) => {
  const p = DsNguon.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_module_nguon', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.get('/han', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_buoc').select('id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang')
    .eq('module_id', m.data).eq('dang_hoat_dong', true).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsHan = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ buoc_id: Uuid, han_ngay: z.number().int().min(0).max(365).nullable() })).max(30),
});
router.put('/han', async (req, res) => {
  const p = DsHan.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_han_buoc', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
