/**
 * Báo cáo hằng ngày (migration 027). Mọi kiểm quyền / phạm vi nằm trong hàm SQL; route chỉ kiểm hình dạng dữ liệu.
 *   GET  /cua-toi?cong_ty_id&ngay   phiếu của tôi (tạo nếu chưa có), số tự động tạm tính trước giờ chốt
 *   PUT  /:id                       lưu / nộp phiếu của tôi
 *   GET  /nhom?cong_ty_id&ngay      người trong phạm vi xem (quyền bao_cao_ngay.xem) + trạng thái phiếu
 *   GET  /:id · POST /:id/nhan-xet  xem phiếu người khác, nhận xét
 *   GET  /mau · POST /mau · PUT /mau/:id   mẫu báo cáo theo vai trò (quyền to_chuc.sua)
 *   GET  /crm/ma-tran?cong_ty_id&tu&den[&nhan_vien_id] · GET /crm/lich-su?cong_ty_id&nhan_vien_id&ngay   (150, 267)
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày dạng YYYY-MM-DD');
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const so = z.union([z.number().min(0).max(999999), z.literal(''), z.null()]).optional();
const chu = (n) => z.string().max(n).nullable().optional();

const Dong = z.union([
  z.object({ id: Uuid, xoa: z.literal(true) }).strict(),
  z.object({ id: Uuid, ke_hoach: so, ket_qua: so, ke_hoach_ghi_chu: chu(1000), ket_qua_ghi_chu: chu(1000), nhan: z.string().trim().min(1).max(200).optional() }).strict(),
  z.object({ phan: z.enum(['cong_viec', 'mai_dao', 'de_xuat']), nhan: z.string().trim().min(1).max(200), ke_hoach: so, ket_qua: so,
    ke_hoach_ghi_chu: chu(1000), ket_qua_ghi_chu: chu(1000) }).strict(),
]);
const Luu = z.object({ dong: z.array(Dong).max(80).default([]), ghi_chu: chu(2000), nop: z.boolean().default(false) });

const Muc = z.object({
  id: Uuid.optional(), phan: z.enum(['cong_viec', 'mai_dao', 'de_xuat']), nhan: z.string().trim().min(1, 'Mục cần có tên').max(200),
  module_id: Uuid.nullable().optional(), buoc_id: Uuid.nullable().optional(), kieu_ket_qua: z.enum(['vao_buoc', 'tao_moi', 'tuong_tac']).nullable().optional(),
});
const Gio = z.string().regex(/^\d{2}:\d{2}(:\d{2})?$/, 'Giờ dạng HH:mm');
const Mau = z.object({
  cong_ty_id: Uuid, ten: z.string().trim().min(1, 'Nhập tên mẫu').max(120), vai_tro: z.array(z.string().max(60)).max(30),
  gio_ke_hoach: Gio, gio_ket_qua: Gio, dang_dung: z.boolean().default(true), muc: z.array(Muc).max(60),
}).refine((m) => m.gio_ket_qua > m.gio_ke_hoach, { message: 'Giờ chốt kết quả phải sau giờ chốt kế hoạch' });

const congTyNgay = (q) => z.object({ cong_ty_id: Uuid, ngay: Ngay }).safeParse(q);

router.get('/cua-toi', async (req, res) => {
  const p = congTyNgay(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('bcn_cua_toi', { p_cong_ty: p.data.cong_ty_id, p_ngay: p.data.ngay });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/nhom', async (req, res) => {
  const p = congTyNgay(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('bcn_nhom', { p_cong_ty: p.data.cong_ty_id, p_ngay: p.data.ngay });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 150: CRM — ma trận người × ngày, dòng thời gian việc trong ngày của một người (phạm vi bao_cao_ngay.xem)
router.get('/crm/ma-tran', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, tu: Ngay, den: Ngay, nhan_vien_id: Uuid.optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('bcn_crm_ma_tran', { p_cong_ty: p.data.cong_ty_id, p_tu: p.data.tu, p_den: p.data.den, ...(p.data.nhan_vien_id && { p_nv: p.data.nhan_vien_id }) }); // 267: một người (tuần của tôi); không gửi p_nv khi xem cả nhóm để CSDL chưa áp 267 vẫn chạy
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/crm/lich-su', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, nhan_vien_id: Uuid, ngay: Ngay }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('bcn_crm_lich_su', { p_cong_ty: p.data.cong_ty_id, p_nv: p.data.nhan_vien_id, p_ngay: p.data.ngay });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/mau', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('bcn_ds_mau', { p_cong_ty: ct.data });
  if (error) return traLoi(res, error);
  res.json(data);
});

async function luuMau(req, res, id) {
  const p = Mau.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, ...duLieu } = p.data;
  const { data, error } = await req.db.rpc('bcn_luu_mau', { p_cong_ty: ct, p_id: id, p_du_lieu: duLieu });
  if (error) return traLoi(res, error);
  res.json({ id: data });
}
router.post('/mau', (req, res) => luuMau(req, res, null));
router.put('/mau/:id', (req, res) => (Uuid.safeParse(req.params.id).success ? luuMau(req, res, req.params.id) : res.status(404).json({ loi: 'Không tìm thấy' })));

router.get('/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { data, error } = await req.db.rpc('bcn_xem', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.put('/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = Luu.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('bcn_luu', { p_id: req.params.id, p_dong: p.data.dong, p_ghi_chu: p.data.ghi_chu ?? null, p_nop: p.data.nop });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/:id/nhan-xet', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = z.object({ noi_dung: z.string().trim().min(1, 'Nhập nhận xét').max(2000) }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('bcn_nhan_xet', { p_id: req.params.id, p_noi_dung: p.data.noi_dung });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
