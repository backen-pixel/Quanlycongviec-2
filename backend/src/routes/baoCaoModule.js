/**
 * Báo cáo module theo kỳ (migration 053, CRM dùng trước). Mọi kiểm quyền / phạm vi nằm trong hàm SQL; route chỉ kiểm hình dạng dữ liệu.
 *   GET /?cong_ty_id&module_id&tu&den   tổng, theo người / khu vực / nguồn / ngày trong kỳ [tu, den] (≤ 366 ngày, DB chặn)
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày dạng YYYY-MM-DD');
const Ky = z.object({ cong_ty_id: Uuid, module_id: Uuid, tu: Ngay, den: Ngay });

router.get('/', async (req, res) => {
  const p = Ky.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0]?.message || 'Dữ liệu không hợp lệ' });
  const { cong_ty_id: ct, module_id: md, tu, den } = p.data;
  const { data, error } = await req.db.rpc('bao_cao_module', { p_cong_ty: ct, p_module: md, p_tu: tu, p_den: den });
  if (error) return traLoi(res, error);
  res.json(data);
});

module.exports = router;
