/**
 * Tổng quan dự án — số của từng phần ERP (288, docs/23 nhóm B: Sản xuất, Giao – lắp, Phát sinh, lịch tổng, dòng cần xử lý).
 * Chỉ đọc. Quyền do hàm SQL quyết (phần thiếu quyền trả null, không lỗi); ở đây chỉ kiểm hình dạng tham số.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();

router.get('/', async (req, res) => {
  if (!Uuid.safeParse(req.query.cong_ty_id).success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('tong_quan_erp', { p_cong_ty: req.query.cong_ty_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

module.exports = router;
