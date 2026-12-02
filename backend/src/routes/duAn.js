/**
 * Phân hệ Dự án (285, docs/22 P2): chi tiết một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt.
 * Chỉ đọc. Quyền do hàm SQL quyết (từng phần theo quyền xem của từng thẻ); ở đây chỉ kiểm hình dạng id.
 * /:deal/giai-doan (403): mỗi thẻ của chuỗi đang ở giai đoạn tóm tắt nào (1–5); cột thật chỉ khi xem được thẻ.
 * /:deal/tien (286): tiền của dự án — cổng "Xem giá trị tiền" của deal nằm trong hàm tien_du_an; không có quyền → 403, không trả số nào.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();

for (const [duong, ham] of [['/:deal', 'chi_tiet_du_an'], ['/:deal/tien', 'tien_du_an'], ['/:deal/giai-doan', 'giai_doan_du_an']]) {
  router.get(duong, async (req, res) => {
    if (!Uuid.safeParse(req.params.deal).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const { data, error } = await req.db.rpc(ham, { p_deal: req.params.deal });
    if (error) return traLoi(res, error);
    res.json(data);
  });
}

module.exports = router;
