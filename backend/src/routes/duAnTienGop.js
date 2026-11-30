/**
 * Tổng quan dự án — Vật tư – Mua hàng – Kho và Tiền gộp nhiều dự án (docs/23 khối B3, B4; migration 289, 290).
 *   GET /vat-tu?cong_ty_id=   tong_quan_vat_tu: chờ mua, đơn mua trễ, dự án thiếu vật tư sát ngày + dòng "cần xử lý" loại vat_tu_chua_ve
 *   GET /tien?cong_ty_id=     tien_cac_du_an: doanh thu, đã thu, còn phải thu, đợt quá hạn… + dòng "cần xử lý" loại dot_qua_han, lap_xong_chua_thu
 * Chỉ đọc. Quyền (kể cả quyền xem tiền) do hàm SQL quyết; ở đây chỉ kiểm hình dạng tham số.
 * Hàm trả null = người xem không có quyền với khối đó → trả nguyên null để giao diện ẩn khối (không phải lỗi).
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();

for (const [duong, ham] of [['/vat-tu', 'tong_quan_vat_tu'], ['/tien', 'tien_cac_du_an']]) {
  router.get(duong, async (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { data, error } = await req.db.rpc(ham, { p_cong_ty: ct.data });
    if (error) return traLoi(res, error);
    res.json(data ?? null);
  });
}

module.exports = router;
