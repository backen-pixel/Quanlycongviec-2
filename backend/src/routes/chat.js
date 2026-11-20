/** Chat (017). Gửi / đọc qua hàm SQL; nhận tin tức thì qua Supabase Realtime (kênh riêng "nv:<id>", quyền kiểm trong DB). */
const express = require('express');
const { z } = require('zod');
const config = require('../config');
const { traLoi } = require('../helpers/loiSupabase');
const { traMangCoTran, quaLon } = require('../helpers/danhSach');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const id404 = (req, res) => (Uuid.safeParse(req.params.id).success ? null : res.status(404).json({ loi: 'Không tìm thấy' }));

// Địa chỉ + khoá công khai (publishable) để trình duyệt nối Realtime — không phải bí mật.
router.get('/cau-hinh', (req, res) => res.json({ url: config.supabaseUrl, key: config.supabasePublishableKey }));

router.get('/', async (req, res) => {
  const { data, error } = await req.db.rpc('ds_hoi_thoai');
  if (error) return traLoi(res, error);
  res.json(data);
});

// Người nhắn được: đồng nghiệp mình xem được hồ sơ (RLS nhan_vien.xem), còn làm việc.
router.get('/nguoi', async (req, res) => {
  const { data, error } = await req.db.from('nhan_vien').select('id, ho_ten, ma_nv')
    .is('da_an_danh_luc', null).neq('trang_thai', 'nghi_viec').order('ho_ten').limit(2001);
  if (error) return traLoi(res, error);
  traMangCoTran(res, data, 2000);
});

router.post('/truc-tiep', async (req, res) => {
  const p = z.object({ nhan_vien_id: Uuid }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Chọn người để nhắn' });
  const { data, error } = await req.db.rpc('mo_chat_truc_tiep', { p_nv: p.data.nhan_vien_id });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

router.post('/nhom', async (req, res) => {
  const p = z.object({ ten: z.string().trim().min(1, 'Đặt tên nhóm').max(120), thanh_vien: z.array(Uuid).min(1, 'Chọn ít nhất 1 người').max(200) }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('tao_nhom_chat', { p_ten: p.data.ten, p_thanh_vien: p.data.thanh_vien });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

router.get('/:id/tin', async (req, res) => {
  if (id404(req, res)) return;
  const truoc = z.string().datetime({ offset: true }).optional().safeParse(req.query.truoc);
  if (!truoc.success) return res.status(400).json({ loi: 'Mốc thời gian không hợp lệ' });
  const { data, error } = await req.db.rpc('tin_nhan_hoi_thoai', { p_id: req.params.id, p_truoc: truoc.data ?? null, p_so: 40 });
  if (error) return traLoi(res, error);
  res.json(data);
});

const Tep = z.object({ duong: z.string().min(3).max(500), ten: z.string().trim().max(200).optional() });
router.post('/:id/tin', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({
    noi_dung: z.string().max(4000, 'Tin nhắn tối đa 4.000 ký tự').optional().nullable(),
    tra_loi_id: Uuid.optional().nullable(),
    tep: z.array(Tep).max(10, 'Tối đa 10 tệp mỗi tin').optional(),
    nhac: z.array(Uuid).max(200).optional(),
    chuyen_tiep: z.boolean().optional(),
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  const { data, error } = await req.db.rpc('gui_tin_nhan', { p_id: req.params.id, p_noi_dung: d.noi_dung ?? null, p_tra_loi: d.tra_loi_id ?? null,
    p_tep: d.tep ?? [], p_nhac: d.nhac ?? [], p_chuyen_tiep: d.chuyen_tiep ?? false });
  if (error) return traLoi(res, error);
  res.status(201).json(data);
});

router.get('/:id/thong-tin', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('thong_tin_hoi_thoai', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/:id/tim', async (req, res) => {
  if (id404(req, res)) return;
  const q = z.string().trim().max(100).safeParse(req.query.q ?? '');
  if (!q.success) return res.status(400).json({ loi: 'Từ khoá quá dài' });
  const { data, error } = await req.db.rpc('tim_tin_nhan', { p_id: req.params.id, p_tu_khoa: q.data });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.patch('/:id', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ten: z.string().trim().min(1, 'Đặt tên nhóm').max(120) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('doi_ten_nhom', { p_id: req.params.id, p_ten: p.data.ten });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:id/thanh-vien', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ nhan_vien: z.array(Uuid).min(1, 'Chọn người để thêm').max(200) }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('them_vao_nhom', { p_id: req.params.id, p_nv: p.data.nhan_vien });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.delete('/:id/thanh-vien/:nv', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success || !Uuid.safeParse(req.params.nv).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('bo_khoi_nhom', { p_id: req.params.id, p_nv: req.params.nv });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Thao tác trên MỘT tin
const tin404 = (req, res) => (Uuid.safeParse(req.params.tin).success ? null : res.status(404).json({ loi: 'Không tìm thấy tin nhắn' }));
router.post('/tin/:tin/cam-xuc', async (req, res) => {
  if (tin404(req, res)) return;
  const p = z.object({ cam_xuc: z.enum(['👍', '❤️', '😂', '😮', '😢', '🙏']).nullable() }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Cảm xúc không hợp lệ' });
  const { data, error } = await req.db.rpc('tha_cam_xuc', { p_tin: req.params.tin, p_cam_xuc: p.data.cam_xuc });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/tin/:tin/thu-hoi', async (req, res) => {
  if (tin404(req, res)) return;
  const { data, error } = await req.db.rpc('thu_hoi_tin', { p_tin: req.params.tin });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/tin/:tin/ghim', async (req, res) => {
  if (tin404(req, res)) return;
  const p = z.object({ ghim: z.boolean() }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('ghim_tin', { p_tin: req.params.tin, p_ghim: p.data.ghim });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:id/da-doc', async (req, res) => {
  if (id404(req, res)) return;
  const { error } = await req.db.rpc('danh_dau_da_doc', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
