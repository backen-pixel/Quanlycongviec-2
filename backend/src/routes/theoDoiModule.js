/**
 * Theo dõi module (CRM dùng trước, phiên E docs/14 #6): hạn theo giai đoạn (082), chăm sóc sau bán (081), ghim thẻ (080),
 * nhắc người phụ trách (186), việc của tôi (189), quản lý phát sinh (248).
 * Quyền do hàm SQL kiểm (xem thẻ / quản trị HST); ở đây chỉ kiểm hình dạng dữ liệu.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Cap = z.object({ cong_ty_id: Uuid, module_id: Uuid });
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';

const HoiHan = Cap.extend({ sap: z.coerce.number().int().min(0).max(60).default(7) });
router.get('/han', async (req, res) => {
  const p = HoiHan.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty / module hoặc số ngày sắp hạn sai (0–60)' });
  const { data, error } = await req.db.rpc('theo_doi_han', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id, p_sap: p.data.sap });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/cham-soc', async (req, res) => {
  const p = Cap.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty / module' });
  const { data, error } = await req.db.rpc('ds_cham_soc', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

const GhiChu = z.object({ ghi_chu: z.string().trim().max(1000, 'Ghi chú tối đa 1000 ký tự').optional() });
router.post('/cham-soc/:id', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  const p = GhiChu.safeParse(req.body ?? {});
  if (!id.success || !p.success) return res.status(400).json({ loi: p.success ? 'Thẻ không hợp lệ' : loiDau(p) });
  const { data, error } = await req.db.rpc('danh_dau_cham_soc', { p_id: id.data, p_ghi_chu: p.data.ghi_chu || null });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

const Nguong = z.object({ module_id: Uuid, ngay: z.number().int().min(1, 'Số ngày từ 1 đến 365').max(365, 'Số ngày từ 1 đến 365') });
router.put('/cham-soc-ngay', async (req, res) => {
  const p = Nguong.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_cham_soc_ngay', { p_module: p.data.module_id, p_ngay: p.data.ngay });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// 410: ngưỡng tự nhắc — quá hạn bao nhiêu ngày thì báo quản lý; bàn giao bao nhiêu giờ chưa tiếp nhận thì nhắc (quản trị HST)
const NguongNhac = z.object({ module_id: Uuid,
  leo_thang_ngay: z.number().int().min(1, 'Số ngày báo quản lý từ 1 đến 60').max(60, 'Số ngày báo quản lý từ 1 đến 60'),
  tiep_nhan_gio: z.number().int().min(1, 'Số giờ chờ tiếp nhận từ 1 đến 720').max(720, 'Số giờ chờ tiếp nhận từ 1 đến 720') });
router.get('/nguong-nhac', async (req, res) => {
  const id = Uuid.safeParse(req.query.module_id);
  if (!id.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module').select('leo_thang_ngay, tiep_nhan_gio').eq('id', id.data).maybeSingle();
  if (error) return traLoi(res, error);
  if (!data) return res.status(404).json({ loi: 'Không tìm thấy module' });
  res.json(data);
});
router.put('/nguong-nhac', async (req, res) => {
  const p = NguongNhac.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_nguong_nhac',
    { p_module: p.data.module_id, p_leo_thang_ngay: p.data.leo_thang_ngay, p_tiep_nhan_gio: p.data.tiep_nhan_gio });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const Ghim = z.object({ ghim: z.boolean() });
router.put('/ghim/:id', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  const p = Ghim.safeParse(req.body);
  if (!id.success || !p.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('ghim_ban_ghi', { p_id: id.data, p_ghim: p.data.ghim });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Nút "Nhắc" ở Theo dõi hạn (186): hàm SQL kiểm quyền xem từng thẻ
const Nhac = z.object({ ids: z.array(Uuid).min(1, 'Chọn ít nhất một thẻ').max(100, 'Nhắc tối đa 100 thẻ một lần') }).strict();
router.post('/nhac', async (req, res) => {
  const p = Nhac.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('nhac_the', { p_ids: [...new Set(p.data.ids)] });
  if (error) return traLoi(res, error);
  res.json({ so: data });
});

// Việc của tôi (189): việc chưa xong tôi làm, trên thẻ còn mở của công ty đang chọn
router.get('/viec-cua-toi', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('viec_cua_toi', { p_cong_ty: p.data.cong_ty_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 420: Việc tôi giao (vai=giao) · Việc tôi giám sát (vai=giam_sat) — việc chưa xong trên thẻ mình xem được của công ty đang chọn
router.get('/viec-theo-vai', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, vai: z.enum(['giao', 'giam_sat']) }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty / vai' });
  const { data, error } = await req.db.rpc('viec_theo_vai', { p_cong_ty: p.data.cong_ty_id, p_vai: p.data.vai });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 248: trang Quản lý phát sinh — mọi việc phát sinh trên các thẻ của module ở công ty; nhắc người nhận một việc
// 265: không module_id = phân hệ Dự án — mọi module + thẻ liên kết ở công ty khác (quyền từng thẻ do hàm SQL quyết)
router.get('/phat-sinh', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, module_id: Uuid.optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty / module' });
  const { data, error } = await req.db.rpc('ds_phat_sinh', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id ?? null });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 266: Tổng quan dự án — deal đã bàn giao + thẻ liên kết (quyền từng thẻ do hàm SQL quyết, thẻ không xem được chỉ tóm tắt)
// 421: cua_toi=1 → chỉ dự án mình phụ trách deal, lọc theo id ở máy chủ (không theo họ tên)
router.get('/du-an', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, cua_toi: z.enum(['1']).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc(p.data.cua_toi ? 'ds_du_an_cua_toi' : 'ds_du_an', { p_cong_ty: p.data.cong_ty_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 610: số deal đang ở các chặng trước bàn giao xưởng (Cọc … Chốt bản vẽ) cho dải hành trình — theo quyền xem từng deal, không có tiền
router.get('/du-an/chang-truc', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('dem_chang_truc', { p_cong_ty: p.data.cong_ty_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 287: hàng đợi "Cần xử lý hôm nay" của Tổng quan dự án — từng dòng theo quyền xem thẻ gây ra nó (hàm SQL quyết), không có tiền
router.get('/du-an/can-xu-ly', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('du_an_can_xu_ly', { p_cong_ty: p.data.cong_ty_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 640: màn Tổng quan dự án lấy { ds, can } trong MỘT lần gọi — máy chủ chỉ tính ds_du_an một lần (trước là /du-an + /du-an/can-xu-ly, tính hai lần)
router.get('/du-an/tong-quan', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, cua_toi: z.enum(['1']).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('du_an_tong_quan', { p_cong_ty: p.data.cong_ty_id, p_cua_toi: !!p.data.cua_toi });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 255: trang Giao việc CRM — mọi việc trên các thẻ của module ở công ty (nhắc dùng chung POST /phat-sinh/:viec/nhac)
router.get('/viec-nhom', async (req, res) => {
  const p = Cap.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty / module' });
  const { data, error } = await req.db.rpc('ds_viec_nhom', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 256: lịch hẹn / lịch lắp đặt của công ty trong khoảng ngày (thẻ module Sự kiện + thẻ gốc, khách)
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
router.get('/lich-su-kien', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, tu: Ngay, den: Ngay }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('lich_su_kien', { p_cong_ty: p.data.cong_ty_id, p_tu: p.data.tu, p_den: p.data.den });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 257: người tham gia / phụ trách sự kiện Xác nhận / Từ chối (null = bỏ phản hồi)
router.post('/su-kien/:id/phan-hoi', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  if (!id.success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = z.object({ trang_thai: z.enum(['xac_nhan', 'tu_choi']).nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Phản hồi không hợp lệ' });
  const { error } = await req.db.rpc('phan_hoi_su_kien', { p_id: id.data, p_trang_thai: p.data.trang_thai });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/phat-sinh/:viec/nhac', async (req, res) => {
  const p = Uuid.safeParse(req.params.viec);
  if (!p.success) return res.status(400).json({ loi: 'Mã việc không hợp lệ' });
  const { data, error } = await req.db.rpc('nhac_viec_phat_sinh', { p_viec: p.data });
  if (error) return traLoi(res, error);
  res.json({ da_gui: data });
});

module.exports = router;
