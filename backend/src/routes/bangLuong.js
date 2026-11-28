const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { taoCsv } = require('../helpers/csv');

const router = express.Router();
const Uuid = z.string().uuid();
const Thang = z.string().regex(/^\d{4}-\d{2}(-\d{2})?$/, 'Tháng không hợp lệ').transform((s) => `${s.slice(0, 7)}-01`);
const Ky = z.object({ cong_ty_id: Uuid, thang: Thang });

// Mỗi lần gọi là một lần XEM bảng lương được ghi nhật ký trong DB.
router.get('/', async (req, res) => {
  const p = Ky.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc tháng' });
  const { data, error } = await req.db.rpc('xem_ky_luong', { p_cong_ty: p.data.cong_ty_id, p_thang: p.data.thang });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/cua-toi', async (req, res) => {
  const { data, error } = await req.db.rpc('phieu_luong_cua_toi');
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/tinh', async (req, res) => {
  const p = Ky.extend({ lay_lai_ho_so: z.boolean().optional() }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc tháng' });
  // lay_lai_ho_so = true: lấy lại lương / mức đóng BH / cách tính thuế HIỆN TẠI; mặc định giữ ảnh chụp của phiếu đã có (050)
  const { data, error } = await req.db.rpc('tinh_ky_luong', { p_cong_ty: p.data.cong_ty_id, p_thang: p.data.thang, ...(p.data.lay_lai_ho_so ? { p_lay_lai_ho_so: true } : {}) });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

const So = z.coerce.number().int().min(0).max(1e11);
router.patch('/phieu/:id', async (req, res) => {
  const p = z.object({
    phu_cap_chiu_thue: So.optional(), phu_cap_khong_chiu_thue: So.optional(), thuong: So.optional(), khau_tru_khac: So.optional(),
    tien_an_giua_ca: So.optional(), huu_tri_tu_nguyen: So.optional(),
    ghi_chu: z.string().trim().max(500).nullable().optional(),
  }).strict().safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Số tiền không hợp lệ' });
  const { error } = await req.db.rpc('sua_phieu_luong', { p_id: req.params.id, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:ky/chot', async (req, res) => {
  if (!Uuid.safeParse(req.params.ky).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('chot_ky_luong', { p_ky: req.params.ky });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:ky/mo-chot', async (req, res) => {
  const p = z.object({ ly_do: z.string().trim().min(5, 'Ghi lý do mở khoá').max(500) }).safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.ky).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('mo_chot_ky_luong', { p_ky: req.params.ky, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const COT_CSV = [['ma_nv', 'Mã NV'], ['ho_ten', 'Họ tên'], ['luong_thoa_thuan', 'Lương thoả thuận'], ['cong_huong_luong', 'Công hưởng lương'],
  ['nghi_co_luong', 'Nghỉ có lương'], ['nghi_khong_luong', 'Nghỉ không lương'], ['luong_theo_cong', 'Lương theo công'],
  ['phu_cap_chiu_thue', 'Phụ cấp chịu thuế'], ['phu_cap_khong_chiu_thue', 'Phụ cấp không chịu thuế'], ['tien_an_giua_ca', 'Tiền ăn giữa ca'], ['thuong', 'Thưởng'],
  ['muc_dong_bh', 'Mức đóng BH'], ['bh_nld', 'BH người lao động'], ['so_npt', 'Người phụ thuộc'], ['thu_nhap_chiu_thue', 'Thu nhập chịu thuế'],
  ['huu_tri_tu_nguyen', 'Hưu trí tự nguyện'], ['thue_tncn', 'Thuế TNCN'], ['doan_phi', 'Đoàn phí'], ['khau_tru_khac', 'Khấu trừ khác'], ['thuc_linh', 'Thực lĩnh'], ['bh_dn', 'BH doanh nghiệp'], ['kpcd', 'KPCĐ'],
  ['chi_phi_dn', 'Chi phí doanh nghiệp'], ['ghi_chu', 'Ghi chú']];
router.get('/xuat', async (req, res) => {
  const p = Ky.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc tháng' });
  const { data, error } = await req.db.rpc('xem_ky_luong', { p_cong_ty: p.data.cong_ty_id, p_thang: p.data.thang });
  if (error) return traLoi(res, error);
  res.set('Content-Type', 'text/csv; charset=utf-8');
  res.set('Content-Disposition', `attachment; filename="bang-luong-${p.data.thang.slice(0, 7)}.csv"`);
  res.send(taoCsv(COT_CSV, data.phieu));
});

module.exports = router;
