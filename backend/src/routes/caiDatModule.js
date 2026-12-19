/**
 * Cài đặt module (CRM dùng trước): nguồn lead, hạn xử lý theo giai đoạn (054), trường tự thêm (075), bộ nhãn (076), người mặc định theo giai đoạn (120), mẫu việc theo giai đoạn (140), lý do thua (181). Giai đoạn vẫn đi qua /luong/module.
 * Đọc: thành viên HST (RLS); ghi: RPC chỉ quản trị HST (hàm SQL kiểm). Ở đây chỉ kiểm hình dạng dữ liệu.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';

router.get('/nguon', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_nguon').select('id, ma, ten, thu_tu, dang_dung').eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsNguon = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ ma: z.string().regex(/^[a-z_]{1,30}$/, 'Mã nguồn chỉ gồm chữ thường a–z và _ (tối đa 30)'),
    ten: z.string().trim().min(1, 'Nhập tên nguồn').max(60), dang_dung: z.boolean().optional() })).max(50),
});
router.put('/nguon', async (req, res) => {
  const p = DsNguon.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_module_nguon', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// 244: điều kiện bắt buộc trước khi thẻ thành Deal (rỗng = không kiểm). Đọc qua GET /ban-ghi/module (dieu_kien_deal).
router.put('/dieu-kien-deal', async (req, res) => {
  const p = z.object({ module_id: Uuid, ds: z.array(z.enum(['khach', 'sdt', 'dia_chi', 'khu_vuc', 'phu_trach'], { message: 'Điều kiện không hợp lệ' })).max(5) })
    .strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_dieu_kien_deal', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// 246: tin mẫu trả lời nhanh ở ô bình luận thẻ (tối đa 12 câu, mỗi câu ≤ 200 ký tự). Đọc qua GET /ban-ghi/module (tin_mau_binh_luan).
router.put('/tin-mau-binh-luan', async (req, res) => {
  const p = z.object({ module_id: Uuid, ds: z.array(z.string().trim().min(1, 'Tin mẫu không được trống').max(200, 'Mỗi tin mẫu tối đa 200 ký tự'))
    .max(12, 'Tối đa 12 tin mẫu') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_tin_mau_binh_luan', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Giai đoạn của MỘT pipeline (110): ?pipeline_id=…, không có thì pipeline mặc định của module — không bao giờ trộn nhiều pipeline.
router.get('/han', async (req, res) => {
  const p = z.object({ module_id: Uuid, pipeline_id: Uuid.optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu module' });
  let q = req.db.from('module_buoc').select('id, ten, loai, thu_tu, han_ngay, nhom, chuyen_sang, ma_chuan, bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap, tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm, pipeline:module_pipeline!inner(id, cong_ty_id)')
    .eq('module_id', p.data.module_id).eq('dang_hoat_dong', true).order('thu_tu');
  q = p.data.pipeline_id ? q.eq('pipeline_id', p.data.pipeline_id) : q.is('pipeline.cong_ty_id', null);
  const { data, error } = await q;
  if (error) return traLoi(res, error);
  res.json(data.map(({ pipeline: _, ...b }) => b));
});

// ── Pipeline theo công ty / khu vực (110): danh sách; tạo = chép pipeline đang áp cho chỗ đó; sửa giai đoạn của một pipeline ──
// Công ty đã bật module (cong_ty_module) — chỉ những công ty này hiện ở bộ lọc / chọn công ty của module (CRM, Xưởng…)
router.get('/cong-ty', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('cong_ty_module').select('cong_ty:cong_ty!inner(id, ten)').eq('module_id', m.data);
  if (error) return traLoi(res, error);
  res.json(data.map((x) => x.cong_ty).sort((a, b) => a.ten.localeCompare(b.ten, 'vi')));
});

router.get('/pipeline', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_pipeline')
    .select('id, ten, cong_ty_id, khu_vuc_id, phan_loai, cong_ty:cong_ty(ten), khu_vuc:khu_vuc(ten)').eq('module_id', m.data).eq('dang_hoat_dong', true);
  if (error) return traLoi(res, error);
  const ds = data.map(({ cong_ty: c, khu_vuc: k, ...p }) => ({ ...p, cong_ty_ten: c?.ten || null, khu_vuc_ten: k?.ten || null }));
  // mặc định trước, rồi theo công ty, chung công ty trước khu vực
  ds.sort((a, b) => (!!a.cong_ty_id - !!b.cong_ty_id) || (a.cong_ty_ten || '').localeCompare(b.cong_ty_ten || '', 'vi')
    || (!!a.khu_vuc_id - !!b.khu_vuc_id) || (a.khu_vuc_ten || '').localeCompare(b.khu_vuc_ten || '', 'vi')
    || (!!a.phan_loai - !!b.phan_loai) || (a.phan_loai || '').localeCompare(b.phan_loai || '', 'vi'));
  res.json(ds);
});

router.post('/pipeline', async (req, res) => {
  const p = z.object({ module_id: Uuid, cong_ty_id: Uuid, khu_vuc_id: Uuid.nullable().optional(), ten: z.string().trim().max(120).optional(),
    phan_loai: z.string().trim().min(1).max(100).nullable().optional() })   // 292: pipeline theo phân loại; trống = mọi loại
    .strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  const { data, error } = await req.db.rpc('tao_pipeline', { p_module: d.module_id, p_cong_ty: d.cong_ty_id, p_khu_vuc: d.khu_vuc_id ?? null, p_ten: d.ten || null,
    p_phan_loai: d.phan_loai ?? null });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// 238: chép pipeline sang chỗ khác (công ty / khu vực, kể cả công ty khác); đích đã có pipeline riêng thì thay bộ giai đoạn
router.post('/pipeline/sao-chep', async (req, res) => {
  const p = z.object({ nguon_id: Uuid, cong_ty_id: Uuid, khu_vuc_id: Uuid.nullable().optional(), ten: z.string().trim().max(120).optional() })
    .strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  const { data, error } = await req.db.rpc('sao_chep_pipeline', { p_nguon: d.nguon_id, p_cong_ty: d.cong_ty_id, p_khu_vuc: d.khu_vuc_id ?? null, p_ten: d.ten || null });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

// 238: xoá pipeline riêng của công ty / khu vực — thẻ về pipeline đang áp cho chỗ đó
router.delete('/pipeline/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_pipeline', { p_pipeline: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const BuocPipeline = z.object({
  ten: z.string().trim().max(120).optional(),
  buoc: z.array(z.object({ id: Uuid.optional(), ten: z.string().trim().min(1, 'Nhập tên giai đoạn').max(120),
    loai: z.enum(['bat_dau', 'thuong', 'thang', 'huy']), nhom: z.enum(['lead', 'deal', 'khach']).nullable().optional(),
    chuyen_sang: z.enum(['deal', 'khach']).nullable().optional(),
    // 241: cờ giai đoạn — bắt đặt hạn khi vào, tự mở tạo lịch hẹn, cho trả về Lead / Deal, tính doanh thu
    bat_han: z.boolean().optional(), tao_lich_hen: z.boolean().optional(), cho_tra_ve: z.boolean().optional(),
    doanh_thu: z.enum(['du_kien', 'da_ky', 'hoan_thanh'], { message: 'Loại doanh thu không hợp lệ' }).nullable().optional(),
    mau: z.enum(['xam', 'lam', 'cham', 'tim', 'hong', 'do', 'cam', 'vang', 'xanh', 'luc'], { message: 'Màu giai đoạn không hợp lệ' }).nullable().optional(),   // 259
    tao_san_xuat: z.boolean().optional(),   // 260: deal vào cột này phải bàn giao Sản xuất (chỉ giai đoạn Deal — hàm SQL kiểm)
    ma_chuan: z.string().regex(/^[a-z0-9_]{1,40}$/, 'Mã chuẩn chỉ gồm chữ thường a–z, số và _ (tối đa 40)').optional() }).strict()).min(1).max(30),
}).strict();
router.put('/pipeline/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = BuocPipeline.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_pipeline', { p_pipeline: req.params.id, p_ten: p.data.ten || null, p_buoc: p.data.buoc });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const DsHan = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ buoc_id: Uuid, han_ngay: z.number().int().min(0).max(365).nullable(),
    so_ngay_truoc_lap: z.number().int().min(0, 'Số ngày trước lắp 0–365').max(365, 'Số ngày trước lắp 0–365').nullable().optional() })).max(30),   // 260
});
// 262: cờ giai đoạn của Sản xuất / Lắp đặt — bàn giao Lắp đặt, cổng giao hàng, đóng hết việc, đồng bộ deal (mã chuẩn giai đoạn CRM)
const DsCoErp = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ buoc_id: Uuid, tao_ldvc: z.boolean().optional(), cong_giao_hang: z.boolean().optional(), dong_het_viec: z.boolean().optional(),
    dong_bo_crm: z.string().regex(/^[a-z0-9_]{1,40}$/, 'Mã giai đoạn CRM không hợp lệ').nullable().optional() }).strict()).max(30),
});
router.put('/co-erp', async (req, res) => {
  const p = DsCoErp.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_co_buoc_erp', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.get('/giai-doan-crm', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.rpc('giai_doan_crm_dong_bo', { p_module: m.data });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 403: 5 giai đoạn tóm tắt của module — tên (mặc định theo loại module) + từng cột của một pipeline: gd hiệu lực (cờ, không thì tự đoán), co = cờ đã đặt
router.get('/giai-doan-tt', async (req, res) => {
  const p = z.object({ module_id: Uuid, pipeline_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu module / pipeline' });
  const [ten, gd] = await Promise.all([req.db.rpc('ten_gd_tt', { p_module: p.data.module_id }), req.db.rpc('gd_tt_pipeline', { p_pipeline: p.data.pipeline_id })]);
  if (ten.error || gd.error) return traLoi(res, ten.error || gd.error);
  res.json({ ten: ten.data, gd: gd.data });
});
// chỉ quản trị HST (luu_giai_doan_tt kiểm); gd null = bỏ cờ, về tự đoán
const GiaiDoanTt = z.object({ module_id: Uuid, ten: z.array(z.string().trim().min(1, 'Nhập tên giai đoạn').max(60)).length(5).optional(),
  ds: z.array(z.object({ buoc_id: Uuid, gd: z.number().int().min(1).max(5).nullable() }).strict()).max(200).optional() }).strict();
router.put('/giai-doan-tt', async (req, res) => {
  const p = GiaiDoanTt.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_giai_doan_tt', { p_module: p.data.module_id, p_ten: p.data.ten ?? null, p_ds: p.data.ds ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// 610: chặng trục chính (trước bàn giao xưởng) của từng cột CRM trong một pipeline; lưu chỉ quản trị HST (luu_chang_truc kiểm), chang null = bỏ cờ
router.get('/chang-truc', async (req, res) => {
  const p = z.object({ module_id: Uuid, pipeline_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu module / pipeline' });
  const { data, error } = await req.db.from('module_buoc').select('id, chang_truc')
    .eq('module_id', p.data.module_id).eq('pipeline_id', p.data.pipeline_id).eq('dang_hoat_dong', true);
  if (error) return traLoi(res, error);
  res.json(data);
});
const ChangTruc = z.object({ module_id: Uuid,
  ds: z.array(z.object({ buoc_id: Uuid, chang: z.enum(['coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve']).nullable() }).strict()).max(200) }).strict();
router.put('/chang-truc', async (req, res) => {
  const p = ChangTruc.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_chang_truc', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.put('/han', async (req, res) => {
  const p = DsHan.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_han_buoc', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Trường tự thêm (075) + bộ nhãn (076): thay cả danh sách; dòng có id là sửa, không id là thêm ──
const KIEU_TRUONG = ['chu', 'so', 'tien', 'ngay', 'chon_mot', 'chon_nhieu'];
router.get('/truong', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_truong').select('id, ten, kieu, lua_chon, bat_buoc, thu_tu').eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsTruong = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ id: Uuid.optional(), ten: z.string().trim().min(1, 'Nhập tên trường').max(60),
    kieu: z.enum(KIEU_TRUONG).optional(), lua_chon: z.array(z.string().trim().min(1, 'Lựa chọn không được trống').max(100)).max(50).optional(),
    bat_buoc: z.boolean().optional() }).strict().refine((t) => t.id || t.kieu, 'Chọn kiểu cho trường mới')).max(50),
});
router.put('/truong', async (req, res) => {
  const p = DsTruong.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_module_truong', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.get('/nhan', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_nhan').select('id, ten, mau, thu_tu').eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsNhan = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ id: Uuid.optional(), ten: z.string().trim().min(1, 'Nhập tên nhãn').max(40),
    mau: z.enum(['xanh', 'vang', 'do', 'lam', 'xam', 'den']).optional() }).strict()).max(50),
});
router.put('/nhan', async (req, res) => {
  const p = DsNhan.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_module_nhan', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Người mặc định theo giai đoạn (120), theo công ty: thẻ vào giai đoạn chưa có phụ trách thì giao người đầu, người còn lại tham gia ──
router.get('/nguoi-mac-dinh', async (req, res) => {
  const p = z.object({ module_id: Uuid, cong_ty_id: Uuid }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu module hoặc công ty' });
  const { data, error } = await req.db.from('module_buoc_nguoi').select('buoc_id, nhan_vien_id, thu_tu, module_buoc!inner(module_id)')
    .eq('cong_ty_id', p.data.cong_ty_id).eq('module_buoc.module_id', p.data.module_id).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data.map(({ module_buoc: _, ...d }) => d));
});

const DsNguoiMacDinh = z.object({
  module_id: Uuid,
  cong_ty_id: Uuid,
  ds: z.array(z.object({ buoc_id: Uuid, nguoi: z.array(Uuid).max(10, 'Tối đa 10 người mỗi giai đoạn') }).strict()).max(30),
});
router.put('/nguoi-mac-dinh', async (req, res) => {
  const p = DsNguoiMacDinh.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_nguoi_mac_dinh', { p_module: p.data.module_id, p_cong_ty: p.data.cong_ty_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Thành viên dự án của xưởng (293): CRM bàn giao Sản xuất thì đội này vào thẻ SX (dự án) ──
router.get('/sx-thanh-vien', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.from('sx_thanh_vien').select('nhan_vien_id').eq('cong_ty_id', ct.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data.map((r) => r.nhan_vien_id));
});
const DsSxThanhVien = z.object({ cong_ty_id: Uuid, ds: z.array(Uuid).max(30, 'Tối đa 30 người') }).strict();
router.put('/sx-thanh-vien', async (req, res) => {
  const p = DsSxThanhVien.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_sx_thanh_vien', { p_cong_ty: p.data.cong_ty_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Mẫu việc theo giai đoạn (140): gắn ma_chuan, dùng chung mọi pipeline; thẻ vào giai đoạn tự sinh việc ──
router.get('/viec-mau', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_viec_mau').select('id, bo_id, ma_chuan, tieu_de, mo_ta, han_ngay, nguoi_lam_id, checklist, chan_chuyen, thu_tu, han_gio, nguoi_cung_lam, can_minh_chung, uu_tien, loai_tep, form, up_bao_gia')
    .eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const LoaiTep = z.array(z.enum(['anh', 'pdf', 'excel', 'ban_ve', 'video'], { message: 'Loại tệp minh chứng không hợp lệ' })).max(5);
const ViecMau = z.object({
  module_id: Uuid,
  ma_chuan: z.string().regex(/^[a-z0-9_]{1,40}$/, 'Chọn giai đoạn'),
  tieu_de: z.string().trim().min(1, 'Nhập tên việc').max(300),
  mo_ta: z.string().trim().max(2000).nullable().optional(),
  han_ngay: z.number().int().min(0).max(365, 'Hạn tối đa 365 ngày').nullable().optional(),
  nguoi_lam_id: Uuid.nullable().optional(),
  checklist: z.array(z.string().trim().min(1, 'Mục checklist trống').max(300)).max(50, 'Checklist tối đa 50 mục').optional(),
  chan_chuyen: z.boolean().optional(),   // 180: việc phải xong mới chuyển tiếp / chốt được
  bo_id: Uuid.optional(),                // 236: bộ mẫu; bỏ trống = bộ mặc định cùng loại
  // 240: giờ hạn, người cùng làm mặc định, cần minh chứng, ưu tiên mặc định
  han_gio: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Giờ không hợp lệ').nullable().optional(),
  nguoi_cung_lam: z.array(Uuid).max(20, 'Tối đa 20 người cùng làm').optional(),
  can_minh_chung: z.boolean().optional(),
  uu_tien: z.enum(['thap', 'thuong', 'cao'], { message: 'Ưu tiên không hợp lệ' }).optional(),
  loai_tep: LoaiTep.optional(),   // 241: loại tệp minh chứng bắt buộc khi xong
  up_bao_gia: z.boolean().optional(),   // 253: việc sinh từ mẫu có nút Úp báo giá
  form: z.record(z.string(), z.unknown()).nullable().optional(),   // 242: form điền khi làm việc — SQL kiem_form kiểm, null = bỏ form
}).strict();
const luuViecMau = async (req, res, id) => {
  const p = ViecMau.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { module_id: m, ...d } = p.data;
  const { data, error } = await req.db.rpc('luu_viec_mau', { p_module: m, p_id: id, p_du_lieu: d });
  if (error) return traLoi(res, error);
  res.status(id ? 200 : 201).json({ id: data });
};
router.post('/viec-mau', (req, res) => luuViecMau(req, res, null));

// ── Bộ mẫu việc (236): bộ có tên theo loại lead / deal / chung; bộ mặc định = tự sinh khi có lead về / khi chuyển Deal ──
router.get('/viec-bo', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_viec_bo').select('id, loai, ten, mac_dinh, thu_tu, cong_ty_id, khu_vuc_id, tuan_tu, phan_loai').eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});
const ViecBo = z.object({
  module_id: Uuid,
  ten: z.string().trim().min(1, 'Nhập tên bộ').max(120, 'Tên bộ tối đa 120 ký tự'),
  loai: z.enum(['lead', 'deal', 'chung'], { message: 'Loại bộ không hợp lệ' }).optional(),
  mac_dinh: z.boolean().optional(),
  cong_ty_id: Uuid.nullable().optional(),   // 237: chỗ áp dụng (chỉ khi thêm); trống = dùng chung mọi công ty
  khu_vuc_id: Uuid.nullable().optional(),
  phan_loai: z.string().trim().min(1).max(100).nullable().optional(),   // 291: giá trị trường "Phân loại" (chỉ khi thêm); trống = mọi loại
  tuan_tu: z.boolean().optional(),          // 240: hạn tuần tự — xong việc trước mới tính hạn việc sau
}).strict();
const luuViecBo = async (req, res, id) => {
  const p = ViecBo.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  if (!id && !p.data.loai) return res.status(400).json({ loi: 'Chọn loại bộ' });
  const { module_id: m, ...d } = p.data;
  const { data, error } = await req.db.rpc('luu_viec_bo', { p_module: m, p_id: id, p_du_lieu: d });
  if (error) return traLoi(res, error);
  res.status(id ? 200 : 201).json({ id: data });
};
router.post('/viec-bo', (req, res) => luuViecBo(req, res, null));
router.put('/viec-bo/:id', (req, res) => (Uuid.safeParse(req.params.id).success ? luuViecBo(req, res, req.params.id) : res.status(404).json({ loi: 'Không tìm thấy' })));
router.delete('/viec-bo/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_viec_bo', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.put('/viec-mau/:id', (req, res) => (Uuid.safeParse(req.params.id).success ? luuViecMau(req, res, req.params.id) : res.status(404).json({ loi: 'Không tìm thấy' })));
router.delete('/viec-mau/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_viec_mau', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Bộ mẫu dự án theo ô luồng × chặng (649, docs/modules/bo-mau-luoi-truc.md): RLS đọc mẫu công ty mình; lưu / xoá chỉ quản trị HST (SQL kiểm) ──
router.get('/du-an-viec-mau', async (req, res) => {
  const c = Uuid.safeParse(req.query.cong_ty_id);
  if (!c.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.from('du_an_viec_mau').select('id, cong_ty_id, phan_loai, luong, chang, tieu_de, mo_ta, han_ngay, vai, thu_tu')
    .eq('cong_ty_id', c.data).order('thu_tu').order('tao_luc');
  if (error) return traLoi(res, error);
  res.json(data);
});
const MauDuAn = z.object({
  cong_ty_id: Uuid.optional(),   // bắt buộc khi thêm (SQL kiểm); sửa thì lấy theo mẫu
  phan_loai: z.string().trim().max(100).nullable().optional(),
  luong: z.enum(['hua', 'tien'], { message: 'Chọn luồng Hứa hoặc Công nợ' }),
  chang: z.enum(['coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve', 'san_xuat', 'cho_giao', 'dang_lap', 'cho_thu_tien', 'hoan_thanh'], { message: 'Chọn chặng' }),
  tieu_de: z.string().trim().min(1, 'Nhập tên việc').max(300),
  mo_ta: z.string().trim().max(2000).nullable().optional(),
  han_ngay: z.number().int().min(0).max(365, 'Hạn tối đa 365 ngày').optional(),
  vai: z.enum(['phu_trach', 'ke_toan'], { message: 'Vai làm không hợp lệ' }).optional(),
  thu_tu: z.number().int().min(0).max(10000).optional(),
}).strict();
const luuMauDuAn = async (req, res, id) => {
  const p = MauDuAn.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('luu_du_an_viec_mau', { p_id: id, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.status(id ? 200 : 201).json({ id: data });
};
router.post('/du-an-viec-mau', (req, res) => luuMauDuAn(req, res, null));
router.put('/du-an-viec-mau/:id', (req, res) => (Uuid.safeParse(req.params.id).success ? luuMauDuAn(req, res, req.params.id) : res.status(404).json({ loi: 'Không tìm thấy' })));
router.delete('/du-an-viec-mau/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_du_an_viec_mau', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Loại phát sinh (130): thay cả danh sách; dòng có id là sửa, không id là thêm ──
router.get('/phat-sinh-loai', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const hoi = (cot) => req.db.from('module_phat_sinh_loai').select(`id, ten, co_phi, dang_dung, thu_tu, han_ngay${cot}`).eq('module_id', m.data).order('thu_tu');
  let { data, error } = await hoi(', nguoi_phu_trach');
  // shortcut: DB chưa áp 247 (thiếu nguoi_phu_trach) thì trả như cũ — bỏ khi mọi DB đã qua 247
  if (error?.code === '42703') ({ data, error } = await hoi(''));
  if (error) return traLoi(res, error);
  res.json(data.map((x) => ({ nguoi_phu_trach: [], ...x })));
});

const DsPhatSinhLoai = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ id: Uuid.optional(), ten: z.string().trim().min(1, 'Nhập tên loại phát sinh').max(60),
    co_phi: z.boolean().optional(), dang_dung: z.boolean().optional(),
    han_ngay: z.number().int().min(0, 'Hạn mặc định 0–365 ngày').max(365, 'Hạn mặc định 0–365 ngày').nullish(),   // 245
    nguoi_phu_trach: z.array(Uuid).max(10, 'Tối đa 10 người chịu trách nhiệm').optional() }).strict()).max(50, 'Tối đa 50 loại'),   // 247
});
router.put('/phat-sinh-loai', async (req, res) => {
  const p = DsPhatSinhLoai.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_module_phat_sinh_loai', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Lý do thua / huỷ (181): danh mục gợi ý khi đưa thẻ vào cột huỷ; thay cả danh sách như loại phát sinh ──
router.get('/ly-do', async (req, res) => {
  const m = Uuid.safeParse(req.query.module_id);
  if (!m.success) return res.status(400).json({ loi: 'Thiếu module' });
  const { data, error } = await req.db.from('module_ly_do').select('id, ten, dang_dung, thu_tu').eq('module_id', m.data).order('thu_tu');
  if (error) return traLoi(res, error);
  res.json(data);
});

const DsLyDo = z.object({
  module_id: Uuid,
  ds: z.array(z.object({ id: Uuid.optional(), ten: z.string().trim().min(1, 'Nhập lý do').max(100), dang_dung: z.boolean().optional() }).strict())
    .max(50, 'Tối đa 50 lý do'),
});
router.put('/ly-do', async (req, res) => {
  const p = DsLyDo.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_module_ly_do', { p_module: p.data.module_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
