/**
 * KPI module (migration 100, CRM dùng trước). Mọi kiểm quyền nằm trong hàm SQL; route chỉ kiểm hình dạng dữ liệu.
 *   GET  /quy-tac?module_id                              quy tắc điểm (RLS: thành viên HST)
 *   PUT  /quy-tac        { module_id, ds }               thay bộ quy tắc (quản trị HST)
 *   GET  /xep-hang?cong_ty_id&module_id&thang[&khu_vuc_id]   xếp hạng người + khu vực trong tháng
 *   GET  /scorecard?cong_ty_id&module_id&thang&nhan_vien_id   một người một tháng
 *   PUT  /muc-tieu       { cong_ty_id, module_id, thang, nhan_vien_id | khu_vuc_id, diem, so_chot }   (quản lý công ty; hai số null = xoá)
 *   POST /tinh-lai       { cong_ty_id, module_id, thang }     đọc lại nhật ký tháng theo quy tắc hiện hành (quản lý công ty; tháng khoá thì DB chặn)
 *   GET  /khoa?cong_ty_id&module_id&thang                 tháng đã khoá chưa, ai khoá, lúc nào (201)
 *   PUT  /khoa           { cong_ty_id, module_id, thang, khoa }   khoá / mở khoá tháng (quản lý công ty)
 *   GET  /so-diem-the?ban_ghi_id                           sổ điểm KPI của một thẻ (202)
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Thang = z.string().regex(/^\d{4}-\d{2}(-\d{2})?$/, 'Tháng dạng YYYY-MM').transform((s) => `${s.slice(0, 7)}-01`);
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const Ky = z.object({ cong_ty_id: Uuid, module_id: Uuid, thang: Thang });

const goi = (ten, tham) => async (req, res) => {
  const { data, error } = await req.db.rpc(ten, tham);
  if (error) return traLoi(res, error);
  res.json(data ?? { ok: true });
};

router.get('/quy-tac', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('kpi_quy_tac').select('id, su_kien, buoc_id, diem, dang_dung').eq('module_id', m.data);
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsQuyTac = z.object({
  module_id: Uuid,
  ds: z.array(z.object({
    su_kien: z.enum(['the_moi', 'vao_buoc', 'chuyen_deal', 'chuyen_khach', 'chot', 'thua']),
    buoc_id: Uuid.nullable().optional(),
    diem: z.number().min(-1000).max(1000),
    dang_dung: z.boolean().optional(),
  }).refine((x) => (x.su_kien === 'vao_buoc') === !!x.buoc_id, 'Quy tắc "vào giai đoạn" cần chọn giai đoạn')).max(60),
});
router.put('/quy-tac', (req, res) => {
  const p = DsQuyTac.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi('luu_kpi_quy_tac', { p_module: p.data.module_id, p_ds: p.data.ds })(req, res);
});

router.get('/xep-hang', (req, res) => {
  const p = Ky.extend({ khu_vuc_id: Uuid.optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, module_id: md, thang, khu_vuc_id: kv } = p.data;
  return goi('kpi_xep_hang', { p_cong_ty: ct, p_module: md, p_thang: thang, p_khu_vuc: kv ?? null })(req, res);
});

router.get('/scorecard', (req, res) => {
  const p = Ky.extend({ nhan_vien_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, module_id: md, thang, nhan_vien_id: nv } = p.data;
  return goi('kpi_scorecard', { p_cong_ty: ct, p_module: md, p_thang: thang, p_nhan_vien: nv })(req, res);
});

const MucTieu = Ky.extend({
  nhan_vien_id: Uuid.nullable().optional(), khu_vuc_id: Uuid.nullable().optional(),
  diem: z.number().min(0).max(1e6).nullable(), so_chot: z.number().int().min(0).max(1e5).nullable(),
}).refine((x) => !x.nhan_vien_id !== !x.khu_vuc_id, 'Chọn một người hoặc một khu vực');
router.put('/muc-tieu', (req, res) => {
  const p = MucTieu.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  return goi('luu_kpi_muc_tieu', { p_cong_ty: d.cong_ty_id, p_module: d.module_id, p_thang: d.thang, p_nhan_vien: d.nhan_vien_id ?? null,
    p_khu_vuc: d.khu_vuc_id ?? null, p_diem: d.diem, p_so_chot: d.so_chot })(req, res);
});

router.post('/tinh-lai', async (req, res) => {
  const p = Ky.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('tinh_lai_kpi', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id, p_thang: p.data.thang });
  if (error) return traLoi(res, error);
  res.json({ so_dong: data });
});

router.get('/khoa', (req, res) => {
  const p = Ky.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi('kpi_trang_thai_khoa', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id, p_thang: p.data.thang })(req, res);
});

router.put('/khoa', (req, res) => {
  const p = Ky.extend({ khoa: z.boolean() }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, module_id: md, thang, khoa } = p.data;
  return goi('kpi_khoa_thang', { p_cong_ty: ct, p_module: md, p_thang: thang, p_khoa: khoa })(req, res);
});

router.get('/so-diem-the', (req, res) => {
  const p = Uuid.safeParse(req.query.ban_ghi_id);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu thẻ' });
  return goi('kpi_so_diem_the', { p_ban_ghi: p.data })(req, res);
});

module.exports = router;
