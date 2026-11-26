/** Khối Tệp + Việc của thẻ (060, 061) — dùng chung mọi module. Quyền theo thẻ do hàm SQL quyết. */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const sai = (req) => Object.values(req.params).some((x) => !Uuid.safeParse(x).success);
const khong = (res) => res.status(404).json({ loi: 'Không tìm thấy' });

// ── Tệp: trình duyệt tải lên kho "ban_ghi" trước, rồi gửi đường để ghi ──
const NhomTep = z.enum(['yeu_cau', 'ban_ve', 'hinh_anh', 'hop_dong', 'so_do', 'khac'], { message: 'Nhóm tệp không hợp lệ' });
router.get('/:id/tep', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('ds_tep_ban_ghi', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/:id/tep', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({
    duong: z.string().min(1).max(500),
    ten: z.string().trim().min(1, 'Thiếu tên tệp').max(200),
    ghi_chu: z.string().trim().max(1000).nullish(),
    nhom: NhomTep.nullish(),   // 220: không gửi → SQL tự xếp theo loại tệp
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('them_tep_ban_ghi', { p_ban_ghi: req.params.id, p_duong: p.data.duong, p_ten: p.data.ten, p_ghi_chu: p.data.ghi_chu ?? null, p_nhom: p.data.nhom ?? null });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// 220: đổi nhóm / ghi chú của một tệp
router.patch('/:id/tep/:tep', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ nhom: NhomTep, ghi_chu: z.string().trim().max(1000, 'Ghi chú tối đa 1000 ký tự').nullable() }).partial().strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  if (!Object.keys(p.data).length) return res.status(400).json({ loi: 'Không có gì để sửa' });
  const { error } = await req.db.rpc('sua_tep_ban_ghi', { p_id: req.params.tep, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.delete('/:id/tep/:tep', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data: duong, error } = await req.db.rpc('xoa_tep_ban_ghi', { p_id: req.params.tep });
  if (error) return traLoi(res, error);
  // dòng đã xoá nên policy kho cho xoá đối tượng; lỗi ở đây chỉ để lại tệp mồ côi, không báo người dùng
  const kq = await req.db.storage.from('ban_ghi').remove([duong]);
  if (kq.error) console.error('Xoá tệp kho ban_ghi lỗi', duong, kq.error.message);
  res.json({ ok: true });
});

// ── Việc ──
const Viec = z.object({
  tieu_de: z.string().trim().min(1, 'Nhập tên việc').max(300),
  nguoi_lam_id: Uuid.nullable(),
  han: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').nullable(),
  xong: z.boolean(),
  checklist: z.array(z.object({ ten: z.string().trim().min(1, 'Mục checklist trống').max(300), xong: z.boolean() }).strict()).max(50, 'Checklist tối đa 50 mục'),
  mo_ta: z.string().trim().max(2000, 'Ghi chú tối đa 2000 ký tự').nullable(),
  chan_chuyen: z.boolean(),   // 180
  uu_tien: z.enum(['thap', 'thuong', 'cao'], { message: 'Ưu tiên không hợp lệ' }),   // 215
}).partial().strict();

router.get('/:id/viec', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('ds_viec_ban_ghi', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/:id/viec', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = Viec.required({ tieu_de: true }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('luu_viec_ban_ghi', { p_ban_ghi: req.params.id, p_id: null, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// Mẫu việc của giai đoạn hiện tại (140): số việc mẫu còn thiếu, và bù cho đủ
router.get('/:id/viec-mau-thieu', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('dem_viec_mau_thieu', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ thieu: data });
});

router.post('/:id/viec-mau-thieu', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('bu_viec_mau', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ them: data });
});

// Bộ mẫu đã gắn vào thẻ (236); gắn thêm một bộ → sinh ngay việc của bộ đó
router.get('/:id/viec-bo', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.from('ban_ghi_viec_bo').select('bo_id').eq('ban_ghi_id', req.params.id);
  if (error) return traLoi(res, error);
  res.json(data.map((x) => x.bo_id));
});

router.post('/:id/viec-bo', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ bo_id: Uuid }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Chọn bộ mẫu' });
  const { data, error } = await req.db.rpc('gan_bo_viec', { p_ban_ghi: req.params.id, p_bo: p.data.bo_id });
  if (error) return traLoi(res, error);
  res.json({ them: data });
});

router.patch('/:id/viec/:viec', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = Viec.safeParse(req.body);
  if (!p.success || !Object.keys(p.data).length) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_viec_ban_ghi', { p_ban_ghi: req.params.id, p_id: req.params.viec, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.delete('/:id/viec/:viec', async (req, res) => {
  if (sai(req)) return khong(res);
  const { error } = await req.db.rpc('xoa_viec_ban_ghi', { p_id: req.params.viec });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
