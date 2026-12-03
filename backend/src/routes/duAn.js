/**
 * Phân hệ Dự án (285, docs/22 P2): chi tiết một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt.
 * Chỉ đọc. Quyền do hàm SQL quyết (từng phần theo quyền xem của từng thẻ); ở đây chỉ kiểm hình dạng id.
 * /:deal/giai-doan (403): mỗi thẻ của chuỗi đang ở giai đoạn tóm tắt nào (1–5); cột thật chỉ khi xem được thẻ.
 * /:deal/tien (286): tiền của dự án — cổng "Xem giá trị tiền" của deal nằm trong hàm tien_du_an; không có quyền → 403, không trả số nào.
 * /:deal/quyen (422): { sua } — trang dự án chỉ hiện Giao việc / Gia hạn khi sửa được deal.
 * /:deal/dieu-khien (450): đề nghị đổi hạn đang chờ + phát sinh ảnh hưởng hạn cho bảng điều khiển — chỉ thẻ mình xem đủ / đề nghị mình gửi.
 * /:deal/so (422): sổ quyết định / rủi ro / biên bản họp của dự án — chỉ người xem được deal đọc, ghi (hàm SQL kiểm). Chỉ thêm, không sửa / xoá.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();

for (const [duong, ham] of [['/:deal', 'chi_tiet_du_an'], ['/:deal/tien', 'tien_du_an'], ['/:deal/giai-doan', 'giai_doan_du_an'],
  ['/:deal/quyen', 'quyen_du_an'], ['/:deal/so', 'ds_nhat_ky_du_an'], ['/:deal/dieu-khien', 'dieu_khien_du_an']]) {
  router.get(duong, async (req, res) => {
    if (!Uuid.safeParse(req.params.deal).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const { data, error } = await req.db.rpc(ham, { p_deal: req.params.deal });
    if (error) return traLoi(res, error);
    res.json(data);
  });
}

const GhiSo = z.object({ loai: z.enum(['quyet_dinh', 'rui_ro', 'hop'], { message: 'Loại ghi không hợp lệ' }),
  noi_dung: z.string().trim().min(1, 'Nhập nội dung').max(2000, 'Nội dung tối đa 2000 ký tự') }).strict();
router.post('/:deal/so', async (req, res) => {
  if (!Uuid.safeParse(req.params.deal).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = GhiSo.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { data, error } = await req.db.rpc('ghi_nhat_ky_du_an', { p_deal: req.params.deal, p_loai: p.data.loai, p_noi_dung: p.data.noi_dung });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

module.exports = router;
