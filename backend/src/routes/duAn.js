/**
 * Phân hệ Dự án (285, docs/22 P2): chi tiết một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt.
 * Chỉ đọc. Quyền do hàm SQL quyết (từng phần theo quyền xem của từng thẻ); ở đây chỉ kiểm hình dạng id.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();

router.get('/:deal', async (req, res) => {
  if (!Uuid.safeParse(req.params.deal).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { data, error } = await req.db.rpc('chi_tiet_du_an', { p_deal: req.params.deal });
  if (error) return traLoi(res, error);
  res.json(data);
});

module.exports = router;
