/** Hạn thẻ (415, 417): đề nghị đổi hạn có duyệt hai chiều + hạn chốt của khách trên deal. Quyền do hàm SQL quyết. */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const chay = async (res, ham, thamSo, ma = 200) => {
  const { data, error } = await res.req.db.rpc(ham, thamSo);
  if (error) return traLoi(res, error);
  res.status(ma).json(data ?? { ok: true });
};
const kiem = (res, schema, x) => { const p = schema.safeParse(x); if (!p.success) res.status(400).json({ loi: loiDau(p) }); return p.success ? p.data : null; };

// 415: đề nghị chờ tôi duyệt; gửi đề nghị từ thẻ Sản xuất / Lắp đặt; duyệt / từ chối
router.get('/de-nghi', (req, res) => chay(res, 'ds_de_nghi_doi_han', {}));
router.post('/de-nghi', (req, res) => {
  const p = kiem(res, z.object({ ban_ghi_id: Uuid, han_moi: Ngay, ly_do: z.string().trim().min(3, 'Ghi lý do (từ 3 ký tự)').max(500, 'Lý do tối đa 500 ký tự'),
    ben_tre: z.enum(['khach', 'noi_bo', 'ben_thu_ba'], { message: 'Bên gây trễ không hợp lệ' }).optional() }).strict(), req.body);
  if (p) chay(res, 'gui_de_nghi_doi_han', { p_the: p.ban_ghi_id, p_han_moi: p.han_moi, p_ly_do: p.ly_do, p_ben_tre: p.ben_tre || null }, 201);
});
// 612: Sale (PM) đề nghị xưởng xếp lại ngày xong của lệnh Sản xuất; xưởng duyệt / từ chối qua POST /de-nghi/:id như trên
router.post('/de-nghi-xep-lenh', (req, res) => {
  const p = kiem(res, z.object({ ban_ghi_id: Uuid, ngay: Ngay, ly_do: z.string().trim().min(3, 'Ghi lý do (từ 3 ký tự)').max(500, 'Lý do tối đa 500 ký tự') }).strict(), req.body);
  if (p) chay(res, 'gui_de_nghi_xep_lenh', { p_the: p.ban_ghi_id, p_ngay: p.ngay, p_ly_do: p.ly_do }, 201);
});
router.post('/de-nghi/:id', (req, res) => {
  const p = kiem(res, z.object({ id: Uuid, dong_y: z.boolean(), tra_loi: z.string().trim().max(300, 'Trả lời tối đa 300 ký tự').optional() }).strict(), { ...req.body, id: req.params.id });
  if (p) chay(res, 'duyet_de_nghi_doi_han', { p_id: p.id, p_dong_y: p.dong_y, p_tra_loi: p.tra_loi || null });
});

// 445: trang Hạn (/du-an/han) — mốc sắp tới của một công ty, đề nghị tôi đã gửi, lịch sử gia hạn. Chỉ đọc, hàm SQL lọc thẻ mình xem được.
router.get('/de-nghi/toi-gui', (req, res) => chay(res, 'ds_de_nghi_toi_gui', {}));
router.get('/sap-toi', (req, res) => {
  const p = kiem(res, z.object({ cong_ty_id: Uuid, sap: z.coerce.number().int().min(0).max(60, 'Số ngày sắp tới từ 0 đến 60').default(7) }), req.query);
  if (p) chay(res, 'ds_han_sap_toi', { p_cong_ty: p.cong_ty_id, p_sap: p.sap });
});
router.get('/lich-su', (req, res) => {
  const p = kiem(res, z.object({ cong_ty_id: Uuid, ngay: z.coerce.number().int().min(1).max(366, 'Khoảng xem từ 1 đến 366 ngày').default(30) }), req.query);
  if (p) chay(res, 'lich_su_gia_han', { p_cong_ty: p.cong_ty_id, p_ngay: p.ngay });
});

// 417: hạn chốt của khách trên deal — xem / thêm, sửa, đánh dấu chốt (id có = sửa) / xoá
router.get('/khach/:deal', (req, res) => {
  const p = kiem(res, Uuid, req.params.deal);
  if (p) chay(res, 'ds_han_chot_khach', { p_deal: p });
});
router.post('/khach/:deal', (req, res) => {
  const p = kiem(res, z.object({ deal: Uuid, id: Uuid.optional(), noi_dung: z.string().trim().max(200, 'Nội dung tối đa 200 ký tự').optional(),
    han: Ngay.optional(), xong: z.boolean().optional() }).strict(), { ...req.body, deal: req.params.deal });
  if (p) chay(res, 'luu_han_chot_khach', { p_deal: p.deal, p_id: p.id || null, p_noi_dung: p.noi_dung || null, p_han: p.han || null, p_xong: p.xong ?? null });
});
router.delete('/khach/muc/:id', (req, res) => {
  const p = kiem(res, Uuid, req.params.id);
  if (p) chay(res, 'xoa_han_chot_khach', { p_id: p });
});

module.exports = router;
