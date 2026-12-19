/** Khối Tệp + Việc của thẻ (060, 061) — dùng chung mọi module. Quyền theo thẻ do hàm SQL quyết. */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { dungDauTep, kiemDuoc } = require('../helpers/dauTep');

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
    viec_id: Uuid.nullish(),   // 240: tệp gắn một việc của thẻ (minh chứng)
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  // 488 (bai-hoc #13): tệp minh chứng của việc phải đúng định dạng theo nội dung, không chỉ theo đuôi — sai thì xoá khỏi kho
  if (p.data.viec_id && kiemDuoc(p.data.ten)) {
    const { data: tep, error: loiTai } = await req.db.storage.from('ban_ghi').download(p.data.duong);
    const dau = tep && new Uint8Array(await tep.slice(0, 16).arrayBuffer());
    if (loiTai || !dungDauTep(p.data.ten, dau)) {
      await req.db.storage.from('ban_ghi').remove([p.data.duong]);
      return res.status(400).json({ loi: loiTai ? `Không đọc được "${p.data.ten}" để kiểm minh chứng` : `"${p.data.ten}" không đúng định dạng theo nội dung tệp (chỉ đổi đuôi?) — tải tệp gốc` });
    }
  }
  const { data, error } = await req.db.rpc('them_tep_ban_ghi', { p_ban_ghi: req.params.id, p_duong: p.data.duong, p_ten: p.data.ten, p_ghi_chu: p.data.ghi_chu ?? null,
    p_nhom: p.data.nhom ?? null, p_viec: p.data.viec_id ?? null });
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

// 273: chia sẻ tệp của thẻ CRM sang xưởng / lắp đặt; thẻ Sản xuất / Lắp đặt đọc tệp đã chia sẻ của deal gốc
router.put('/:id/tep/:tep/chia-se', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ chia_se: z.boolean() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('chia_se_tep', { p_id: req.params.tep, p_chia_se: p.data.chia_se });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.get('/:id/tep-crm', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('tep_tu_crm', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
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

// ── Bình luận (243): gửi kèm trả lời theo luồng / riêng tư, cảm xúc, đã xem. Sửa / xoá vẫn ở routes/banGhi.js ──
// Route gửi riêng vì POST /:id/binh-luan (banGhi.js) bỏ trường lạ; cùng luật như route đó + tra_loi_id, rieng.
router.post('/:id/binh-luan/gui', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({
    noi_dung: z.string().trim().min(1, 'Nhập nội dung').max(5000), nhac: z.array(Uuid).max(20).default([]),
    loai: z.enum(['ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia']).default('ghi_chu'),
    ket_qua: z.string().trim().max(500, 'Kết quả tối đa 500 ký tự').nullish(),
    tep: z.array(Uuid).max(10, 'Mỗi bình luận tối đa 10 tệp').default([]), tat_ca: z.boolean().default(false),
    tra_loi_id: Uuid.nullish(), rieng: z.boolean().default(false),
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  const { data, error } = await req.db.rpc('binh_luan_ban_ghi', { p_id: req.params.id, p_noi_dung: d.noi_dung, p_nhac: d.nhac, p_loai: d.loai,
    p_ket_qua: d.ket_qua ?? null, p_tep: d.tep, p_tat_ca: d.tat_ca, p_tra_loi: d.tra_loi_id ?? null, p_rieng: d.rieng });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

const CamXuc = z.enum(['like', 'tim', 'cuoi', 'ngac_nhien', 'buon', 'xong'], { message: 'Cảm xúc không hợp lệ' });
router.post('/:id/binh-luan/:bl/cam-xuc', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ cam_xuc: CamXuc }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('cam_xuc_binh_luan', { p_bl: req.params.bl, p_cam_xuc: p.data.cam_xuc });
  if (error) return traLoi(res, error);
  res.json({ bat: data });
});

// Ghi "đã xem" khi mở tab Bình luận; trả { binh_luan_id, nguoi } = ai đã xem bình luận mới nhất của tôi
router.post('/:id/binh-luan/da-xem', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('da_xem_binh_luan', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

// ── Việc ──
const KhoiPs = z.enum(['crm', 'san_xuat', 'lap_dat'], { message: 'Khối không hợp lệ' });
const Viec = z.object({
  tieu_de: z.string().trim().min(1, 'Nhập tên việc').max(300),
  nguoi_lam_id: Uuid.nullable(),
  han: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').nullable(),
  xong: z.boolean(),
  checklist: z.array(z.object({
    ten: z.string().trim().min(1, 'Mục checklist trống').max(300), xong: z.boolean(),
    nguoi_id: Uuid.nullish(), ghi_chu: z.string().trim().max(500, 'Ghi chú mục checklist tối đa 500 ký tự').nullish(),   // 240
    uu_tien: z.enum(['thap', 'thuong', 'cao'], { message: 'Ưu tiên mục checklist không hợp lệ' }).nullish(),   // 242
    tep: z.array(Uuid).max(20, 'Mỗi mục checklist tối đa 20 tệp').nullish(),
  }).strict()).max(50, 'Checklist tối đa 50 mục'),
  mo_ta: z.string().trim().max(2000, 'Ghi chú tối đa 2000 ký tự').nullable(),
  chan_chuyen: z.boolean(),   // 180
  uu_tien: z.enum(['thap', 'thuong', 'cao'], { message: 'Ưu tiên không hợp lệ' }),   // 215
  // 240: giờ hạn, giám sát, minh chứng, đánh giá, người cùng làm, khôi phục checklist theo mẫu
  han_gio: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Giờ không hợp lệ').nullable(),
  giam_sat_id: Uuid.nullable(),
  can_minh_chung: z.boolean(),
  ket_qua: z.string().trim().max(2000, 'Ghi chú kết quả tối đa 2000 ký tự').nullable(),
  danh_gia: z.enum(['du', 'chua_du'], { message: 'Đánh giá không hợp lệ' }).nullable(),
  nguoi_cung: z.array(Uuid).max(20, 'Tối đa 20 người cùng làm'),
  khoi_phuc_checklist: z.literal(true),
  loai_tep: z.array(z.enum(['anh', 'pdf', 'excel', 'ban_ve', 'video'], { message: 'Loại tệp minh chứng không hợp lệ' })).max(5),   // 241
  up_bao_gia: z.boolean(),   // 253: hiện nút Úp báo giá (nhập Excel → báo giá) trên việc
  form_du_lieu: z.record(z.string(), z.unknown()),   // 242: câu trả lời form — SQL kiểm theo cấu hình form của việc
  // 245: phân công phát sinh — nguồn, khối phân công, khối gây lỗi, loại, bộ phận; bat_dau: Chờ ↔ Đang làm (SQL kiểm ràng buộc giữa các khoá)
  ps_nguon: z.enum(['khach', 'loi_nv'], { message: 'Nguồn phát sinh không hợp lệ' }).nullable(),
  ps_khoi: KhoiPs.nullable(),
  ps_khoi_loi: KhoiPs.nullable(),
  ps_loai_id: Uuid.nullable(),
  phong_ban_id: Uuid.nullable(),
  bat_dau: z.boolean(),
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

// 650: thêm việc vào một ô của lưới trục chính (luồng + chặng). SQL them_viec_o gọi luu_viec_ban_ghi (cùng quyền sửa thẻ) rồi ghi ô;
//      chặng chưa tới → việc chờ chặng. Luồng phải hợp với loại thẻ (SQL kiểm).
const ViecO = z.object({
  chang_truc: z.enum(['coc', 'thiet_ke', 'dam_phan', 'hop_dong', 'chot_ban_ve', 'san_xuat', 'cho_giao', 'dang_lap', 'cho_thu_tien', 'hoan_thanh'], { message: 'Chặng không hợp lệ' }),
  luong: z.enum(['hua', 'tien', 'lam'], { message: 'Luồng không hợp lệ' }),
  tieu_de: z.string().trim().min(1, 'Nhập tên việc').max(300),
  han: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').nullable().optional(),
  mo_ta: z.string().trim().max(2000, 'Ghi chú tối đa 2000 ký tự').nullable().optional(),
}).strict();
router.post('/:id/viec-o', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = ViecO.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { chang_truc: c, luong: l, ...d } = p.data;
  const { data, error } = await req.db.rpc('them_viec_o', { p_the: req.params.id, p_chang: c, p_luong: l, p_du_lieu: d });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// 240: việc đang chặn lần chuyển sang giai đoạn buoc_id (hộp việc chặn) — cùng điều kiện chuyen_buoc
router.get('/:id/viec-chan', async (req, res) => {
  if (sai(req)) return khong(res);
  const b = Uuid.safeParse(req.query.buoc_id);
  if (!b.success) return res.status(400).json({ loi: 'Thiếu giai đoạn' });
  const { data, error } = await req.db.rpc('viec_chan', { p_ban_ghi: req.params.id, p_buoc: b.data });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 240: lưu thứ tự việc trong một nhóm (kéo thả)
router.put('/:id/viec-thu-tu', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ ids: z.array(Uuid).min(1).max(200) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Danh sách việc không hợp lệ' });
  const { error } = await req.db.rpc('xep_viec', { p_ban_ghi: req.params.id, p_ids: p.data.ids });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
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
