/**
 * Danh mục hàng hoá (065): hàng dùng chung cả HST (cong_ty_id null) + hàng riêng của công ty đang xem.
 * Đọc: RLS. Ghi: RPC luu_hang_hoa (quản trị HST cho hàng chung; quyền hang_hoa.quan_ly cho hàng riêng). Ở đây chỉ kiểm hình dạng.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { taoCsv } = require('../helpers/csv');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const PhamVi = z.object({ he_sinh_thai_id: Uuid, cong_ty_id: Uuid });

async function layDs(req, res) {
  const p = PhamVi.safeParse(req.query);
  if (!p.success) { res.status(400).json({ loi: 'Thiếu hệ sinh thái hoặc công ty' }); return null; }
  const { data, error } = await req.db.from('hang_hoa')
    .select('id, cong_ty_id, ma, ten, don_vi, gia_ban, gia_von, thue, quy_cach, mo_ta, dang_dung, sua_luc, nhom:hang_hoa_nhom(id, ten)')
    .eq('he_sinh_thai_id', p.data.he_sinh_thai_id).or(`cong_ty_id.is.null,cong_ty_id.eq.${p.data.cong_ty_id}`)
    .order('ma').limit(5000);
  if (error) { traLoi(res, error); return null; }
  return data;
}

router.get('/', async (req, res) => {
  const ds = await layDs(req, res);
  if (ds) res.json(ds);
});

const COT_CSV = [['ma', 'Mã'], ['ten', 'Tên hàng'], ['nhom', 'Nhóm'], ['don_vi', 'Đơn vị'], ['gia_ban', 'Giá bán'],
  ['gia_von', 'Giá vốn'], ['thue', 'VAT %'], ['quy_cach', 'Quy cách'], ['mo_ta', 'Mô tả'], ['dang_dung', 'Đang dùng'], ['pham_vi', 'Phạm vi']];   // 252: VAT, quy cách
router.get('/csv', async (req, res) => {
  const ds = await layDs(req, res);
  if (!ds) return;
  res.set('Content-Type', 'text/csv; charset=utf-8');
  res.set('Content-Disposition', 'attachment; filename="hang-hoa.csv"');
  res.send(taoCsv(COT_CSV, ds.map((h) => ({ ...h, nhom: h.nhom?.ten, dang_dung: h.dang_dung ? 'Có' : 'Không',
    pham_vi: h.cong_ty_id ? 'Riêng công ty' : 'Dùng chung' }))));
});

const Dong = z.object({
  id: Uuid.optional(),
  ma: z.string().trim().regex(/^[A-Za-z0-9._/-]{1,50}$/, 'Mã hàng chỉ gồm chữ không dấu, số và . _ / - (tối đa 50)'),
  ten: z.string().trim().min(1, 'Nhập tên hàng').max(255),
  don_vi: z.string().trim().max(30).optional(),
  gia_ban: z.number().min(0, 'Giá bán không âm').max(1e14).optional(),
  gia_von: z.number().min(0, 'Giá vốn không âm').max(1e14).nullable().optional(),   // 258
  thue: z.number().min(0).max(100, 'VAT 0–100%').optional(),   // 252
  quy_cach: z.string().trim().max(200, 'Quy cách tối đa 200 ký tự').optional(),
  nhom: z.string().trim().max(100).optional(),
  mo_ta: z.string().max(2000).optional(),
  dang_dung: z.boolean().optional(),
});
const Luu = z.object({ he_sinh_thai_id: Uuid, cong_ty_id: Uuid.nullable(), ds: z.array(Dong).min(1).max(2000, 'Mỗi lần tối đa 2000 dòng') });

router.put('/', async (req, res) => {
  const p = Luu.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('luu_hang_hoa', { p_hst: p.data.he_sinh_thai_id, p_cong_ty: p.data.cong_ty_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ so_dong: data });
});

module.exports = router;
