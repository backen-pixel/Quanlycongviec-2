/**
 * Thu mua + kho (264): nhà cung cấp, kho, yêu cầu vật tư chờ mua, đơn mua (lập / gửi / NCC xác nhận / huỷ / nhận hàng), tồn kho, sổ kho,
 * xuất kho cho thẻ Sản xuất, kiểm kê. Quyền (thu_mua.*, kho.*) và mọi kiểm nghiệp vụ do hàm SQL quyết; ở đây chỉ kiểm hình dạng.
 * Yêu cầu vật tư của một thẻ: GET / POST /api/ban-ghi/:id/vat-tu (banGhi.js).
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const SoLuong = z.number({ invalid_type_error: 'Số lượng phải là số' }).positive('Số lượng phải > 0').max(1e9);
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const khong = (res) => res.status(404).json({ loi: 'Không tìm thấy' });

async function goi(res, ten, thamSo, ma = 200) {
  const { data, error } = await res.req.db.rpc(ten, thamSo);
  if (error) return traLoi(res, error);
  res.status(ma).json(data ?? { ok: true });
}
// đọc theo công ty: ?cong_ty_id=…
const docCt = (ten, them = () => ({})) => (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  goi(res, ten, { p_cong_ty: ct.data, ...them(req) });
};
const tuyChon = (v) => (Uuid.safeParse(v).success ? v : null);

// ── Nhà cung cấp, kho ──
const Ncc = z.object({
  ten: z.string().trim().min(1, 'Nhập tên nhà cung cấp').max(200),
  sdt: z.string().trim().regex(/^\+?[0-9]{8,15}$/, 'SĐT không hợp lệ').or(z.literal('')).nullish(),
  email: z.string().trim().max(200).nullish(),
  ma_so_thue: z.string().trim().regex(/^([0-9]{10}(-[0-9]{3})?|[0-9]{12})$/, 'Mã số thuế không hợp lệ').or(z.literal('')).nullish(),
  dia_chi: z.string().trim().max(500).nullish(),
  ghi_chu: z.string().trim().max(2000).nullish(),
  dang_dung: z.boolean().optional(),
}).strict();
const Kho = z.object({ ten: z.string().trim().min(1, 'Nhập tên kho').max(120), dia_chi: z.string().trim().max(500).nullish(), dang_dung: z.boolean().optional() }).strict();
function luu(ten, Schema) {
  return async (req, res) => {
    if (req.params.id && !Uuid.safeParse(req.params.id).success) return khong(res);
    const ct = Uuid.safeParse(req.body?.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { cong_ty_id: _c, ...du } = req.body;
    const p = (req.params.id ? Schema.partial() : Schema).safeParse(du);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    goi(res, ten, { p_cong_ty: ct.data, p_id: req.params.id || null, p_du_lieu: p.data }, req.params.id ? 200 : 201);
  };
}
router.get('/ncc', docCt('ds_ncc'));
router.post('/ncc', luu('luu_ncc', Ncc));
router.patch('/ncc/:id', luu('luu_ncc', Ncc));
router.get('/kho', docCt('ds_kho'));
router.post('/kho', luu('luu_kho', Kho));
router.patch('/kho/:id', luu('luu_kho', Kho));

// ── Yêu cầu vật tư, đơn mua ──
router.get('/yeu-cau-cho', docCt('ds_yeu_cau_cho_mua'));
router.post('/yeu-cau/:id/huy', (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return khong(res);
  const p = z.object({ ly_do: z.string().trim().min(3, 'Ghi lý do huỷ').max(500) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  goi(res, 'huy_yeu_cau_vat_tu', { p_id: req.params.id, p_ly_do: p.data.ly_do });
});
// 492: yêu cầu "tạm dừng" (đơn mua đã huỷ) → chờ mua lại
router.post('/yeu-cau/:id/tiep-tuc', (req, res) => (Uuid.safeParse(req.params.id).success ? goi(res, 'tiep_tuc_yeu_cau_vat_tu', { p_id: req.params.id }) : khong(res)));
const DongMua = z.object({
  hang_hoa_id: Uuid.nullish(), ten: z.string().trim().min(1, 'Nhập tên hàng').max(300), don_vi: z.string().trim().max(30).nullish(),
  so_luong: SoLuong, don_gia: z.number().min(0, 'Đơn giá không âm').max(1e13).default(0), yeu_cau_id: Uuid.nullish(),
}).strict();
const DonMua = z.object({
  cong_ty_id: Uuid, ncc_id: Uuid.nullish(), kho_id: Uuid.nullish(), ngay_hen_giao: Ngay.nullish(), ghi_chu: z.string().trim().max(2000).nullish(),
  dong: z.array(DongMua).min(1, 'Đơn mua cần ít nhất một dòng').max(200),
}).strict();
router.get('/don', docCt('ds_don_mua'));
router.get('/don/:id', (req, res) => (Uuid.safeParse(req.params.id).success ? goi(res, 'chi_tiet_don_mua', { p_id: req.params.id }) : khong(res)));
async function luuDon(req, res) {
  if (req.params.id && !Uuid.safeParse(req.params.id).success) return khong(res);
  const p = DonMua.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, ...du } = p.data;
  const { data, error } = await req.db.rpc('luu_don_mua', { p_cong_ty: ct, p_id: req.params.id || null, p_du_lieu: du });
  if (error) return traLoi(res, error);
  res.status(req.params.id ? 200 : 201).json({ id: data });
}
router.post('/don', luuDon);
router.put('/don/:id', luuDon);
router.post('/don/:id/trang-thai', (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return khong(res);
  const p = z.object({ trang_thai: z.enum(['da_gui', 'ncc_xac_nhan', 'huy']), ly_do: z.string().trim().max(500).nullish() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  goi(res, 'doi_trang_thai_don_mua', { p_id: req.params.id, p_trang_thai: p.data.trang_thai, p_ly_do: p.data.ly_do ?? null });
});
// 492: đổi ngày hẹn giao của đơn đã gửi (NCC hẹn lại) — bắt lý do, báo xưởng
router.put('/don/:id/ngay-hen', (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return khong(res);
  const p = z.object({ ngay_hen_giao: Ngay, ly_do: z.string().trim().min(3, 'Ghi lý do đổi ngày hẹn giao').max(500) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  goi(res, 'doi_ngay_hen_giao', { p_id: req.params.id, p_ngay: p.data.ngay_hen_giao, p_ly_do: p.data.ly_do });
});
// 562: mỗi lần nhận là một phiếu — ngày nhận, số phiếu giao / hoá đơn NCC, ghi chú; mỗi dòng số đạt (vào kho) + số lỗi (ghi riêng)
router.post('/don/:id/nhan', (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return khong(res);
  const p = z.object({
    kho_id: Uuid.nullish(),
    ds: z.array(z.object({ dong_id: Uuid, so_luong: z.number().min(0).max(1e9), so_loi: z.number().min(0, 'Số lỗi không âm').max(1e9).optional() }).strict()).min(1).max(200),
    ngay_nhan: Ngay.nullish(), so_chung_tu: z.string().trim().max(100, 'Số chứng từ tối đa 100 ký tự').nullish(), ghi_chu: z.string().trim().max(500).nullish(),
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { kho_id: kho, ds, ...phieu } = p.data;
  goi(res, 'nhan_hang_don_mua', { p_id: req.params.id, p_kho: kho ?? null, p_ds: ds, p_phieu: phieu });
});
// 562: đóng đơn đã về một phần — phần thiếu trở lại "chờ mua"
router.post('/don/:id/dong', (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return khong(res);
  const p = z.object({ ly_do: z.string().trim().min(3, 'Ghi lý do đóng đơn').max(500) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  goi(res, 'dong_don_mua', { p_id: req.params.id, p_ly_do: p.data.ly_do });
});

// ── Kho ──
router.get('/ton', docCt('ton_kho', (req) => ({ p_kho: tuyChon(req.query.kho_id) })));
router.get('/so', docCt('so_kho', (req) => ({ p_kho: tuyChon(req.query.kho_id), p_hang: tuyChon(req.query.hang_hoa_id) })));
router.post('/xuat', (req, res) => {
  const p = z.object({ kho_id: Uuid, ds: z.array(z.object({ hang_hoa_id: Uuid, so_luong: SoLuong }).strict()).min(1).max(100),
    ban_ghi_id: Uuid.nullish(), ghi_chu: z.string().trim().max(500).nullish() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  goi(res, 'xuat_kho', { p_kho: p.data.kho_id, p_ds: p.data.ds, p_ban_ghi: p.data.ban_ghi_id ?? null, p_ghi_chu: p.data.ghi_chu ?? null });
});
router.post('/kiem-ke', (req, res) => {
  const p = z.object({ kho_id: Uuid, hang_hoa_id: Uuid, thuc_te: z.number().min(0, 'Số thực tế không âm').max(1e9),
    ly_do: z.string().trim().min(3, 'Ghi lý do điều chỉnh').max(480) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  goi(res, 'kiem_ke_kho', { p_kho: p.data.kho_id, p_hang: p.data.hang_hoa_id, p_thuc_te: p.data.thuc_te, p_ly_do: p.data.ly_do });
});

module.exports = router;
