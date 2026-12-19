/**
 * Hành trình deal (CRM → Sản xuất → Lắp đặt), tạo thẻ Sản xuất từ deal, phát sinh trên thẻ (130).
 * Quyền do hàm SQL quyết (xem / sua / xem_nhay_cam / chot của thẻ). Ở đây chỉ kiểm hình dạng.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const sai = (req) => Object.values(req.params).some((x) => !Uuid.safeParse(x).success);
const khong = (res) => res.status(404).json({ loi: 'Không tìm thấy' });

async function goi(res, ten, thamSo, ma = 200) {
  const { data, error } = await res.req.db.rpc(ten, thamSo);
  if (error) return traLoi(res, error);
  res.status(ma).json(data ?? { ok: true });
}

router.get('/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'hanh_trinh_ban_ghi', { p_id: req.params.id })));
// 260: bàn giao Sản xuất — xưởng (công ty có module Sản xuất trong HST), trường (Phân loại…), ngày lắp; buoc_id = chuyển deal sang cột đó luôn
router.get('/:id/xuong', (req, res) => (sai(req) ? khong(res) : goi(res, 'ds_cong_ty_xuong', { p_deal: req.params.id })));
// 490: đợt thanh toán đã tới hạn chưa thu đủ (không số tiền) — hộp bàn giao hiện khung đỏ; { coc: null | 'đợt "…" (hạn …) chưa thu đủ' }
router.get('/:id/coc', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data, error } = await req.db.rpc('coc_ban_giao', { p_deal: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ coc: data ?? null, don: await donChoXuong(req) });
});
// 645: thẻ CRM này có phải đơn của công ty khác không → nút "Lệnh sản xuất"; null = thẻ thường / không có quyền bàn giao / CSDL chưa áp 645
router.get('/:id/don', async (req, res) => {
  if (sai(req)) return khong(res);
  const { data } = await req.db.rpc('don_cua_the', { p_the: req.params.id });
  res.json(data ?? null);
});
// 645: đơn đã gửi sang CRM của xưởng đang ở đâu (câu chữ, không tiền). CSDL chưa áp 645 → null, hộp bàn giao chạy như cũ.
async function donChoXuong(req) {
  const { data } = await req.db.rpc('don_cho_xuong', { p_deal: req.params.id });
  return data ?? null;
}
const BanGiao = z.object({
  cong_ty_id: Uuid.nullish(),
  ngay_lap: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày lắp không hợp lệ').nullish(),
  gio_lap: z.string().regex(/^\d{2}:\d{2}$/, 'Giờ lắp không hợp lệ').nullish(),   // 279
  so_ngay_lap: z.number().int().min(1, 'Số ngày lắp 1–30').max(30, 'Số ngày lắp 1–30').nullish(),
  uu_tien: z.enum(['thap', 'thuong', 'cao']).nullish(),   // 281: đèn ưu tiên cho xưởng
  truong: z.record(Uuid, z.union([z.string().max(1000), z.number(), z.array(z.string().max(100)).max(50), z.null()])).optional(),
  buoc_id: Uuid.nullish(),
  thanh_vien: z.array(Uuid).max(30).optional(),   // 293: người của đội xưởng CRM giữ lại; không gửi = cả đội
  ly_do_coc: z.string().trim().max(500, 'Lý do tối đa 500 ký tự').nullish(),   // 490: đợt đã tới hạn chưa thu đủ → bắt lý do (SQL kiểm)
}).strict();
router.post('/:id/san-xuat', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = BanGiao.safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, ...du } = p.data;
  const { data, error } = await req.db.rpc('tao_the_san_xuat', { p_deal: req.params.id, p_cong_ty: ct ?? null,
    p_du_lieu: Object.fromEntries(Object.entries(du).filter(([, v]) => v != null)) });
  if (error) return traLoi(res, error);
  // 645: id null = chờ duyệt theo quy trình, hoặc đơn vừa vào CRM của xưởng (don có chữ)
  res.status(201).json({ id: data, ...(data == null && { don: await donChoXuong(req) }) });
});

// 295: Sale đổi xưởng / phân loại khi xưởng chưa tiếp nhận (đổi tại chỗ thẻ Sản xuất của deal); null = giữ
const DoiSx = z.object({
  cong_ty_id: Uuid.nullish(),
  phan_loai: z.string().trim().min(1).max(100).nullish(),
  ly_do: z.string({ required_error: 'Ghi lý do đổi' }).trim().min(3, 'Ghi lý do đổi').max(500),
}).strict();
router.post('/:id/doi-san-xuat', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = DoiSx.safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('doi_ban_giao_sx', { p_deal: req.params.id, p_cong_ty: p.data.cong_ty_id ?? null,
    p_phan_loai: p.data.phan_loai ?? null, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

// 402: Sale đổi đơn vị lắp khi đơn vị cũ chưa tiếp nhận (đổi tại chỗ thẻ Lắp đặt của deal)
const DoiLd = z.object({
  cong_ty_id: Uuid,
  ly_do: z.string({ required_error: 'Ghi lý do đổi' }).trim().min(3, 'Ghi lý do đổi').max(500),
}).strict();
router.post('/:id/doi-lap-dat', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = DoiLd.safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('doi_don_vi_lap', { p_deal: req.params.id, p_cong_ty: p.data.cong_ty_id, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});

// 262: bàn giao Lắp đặt từ thẻ Sản xuất — đơn vị lắp đặt (công ty có module Lắp đặt), ngày giao; buoc_id = chuyển thẻ SX sang cột đó luôn
router.get('/:id/lap-dat', (req, res) => (sai(req) ? khong(res) : goi(res, 'ds_cong_ty_ldvc', { p_sx: req.params.id })));
const BanGiaoLd = z.object({
  cong_ty_id: Uuid.nullish(),
  ngay_giao: z.string({ required_error: 'Chọn ngày giao hàng' }).regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày giao không hợp lệ'),
  gio_giao: z.string().regex(/^\d{2}:\d{2}$/, 'Giờ lấy hàng không hợp lệ').nullish(),   // 298
  ghi_chu: z.string().max(1000, 'Ghi chú tối đa 1000 ký tự').nullish(),
  buoc_id: Uuid.nullish(),
  phu_trach_id: Uuid.nullish(),   // 573: người lắp nhận lệnh (vòng 12 L1)
}).strict();
router.post('/:id/lap-dat', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = BanGiaoLd.safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, ...du } = p.data;
  const { data, error } = await req.db.rpc('tao_the_ldvc', { p_sx: req.params.id, p_cong_ty: ct ?? null,
    p_du_lieu: Object.fromEntries(Object.entries(du).filter(([, v]) => v != null)) });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});
// 278: bảng lịch của hộp Kế hoạch SX & VC/LĐ — số đếm lắp / lấy hàng theo ngày của xưởng + đơn vị lắp đang chọn
router.get('/:id/lich-ke-hoach', async (req, res) => {
  if (sai(req)) return khong(res);
  const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
  const p = z.object({ xuong: Uuid.optional(), ld: Uuid.optional(), tu: Ngay, den: Ngay }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('lich_ke_hoach', { p_deal: req.params.id, p_xuong: p.data.xuong ?? null, p_ld: p.data.ld ?? null, p_tu: p.data.tu, p_den: p.data.den });
  if (error) return traLoi(res, error);
  res.json(data);
});
// 613: các đơn trong một ngày của lịch kế hoạch — tên chỉ với deal mình xem được, còn lại là số 'khac' (hàm SQL quyết)
router.get('/:id/lich-ke-hoach/ngay', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ xuong: Uuid.optional(), ld: Uuid.optional(), ngay: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ') }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('don_ngay_ke_hoach', { p_deal: req.params.id, p_xuong: p.data.xuong ?? null, p_ld: p.data.ld ?? null, p_ngay: p.data.ngay });
  if (error) return traLoi(res, error);
  res.json(data);
});
// 271: kế hoạch VC / LĐ từ deal — đơn vị lắp, ngày lấy hàng, ghi chú VC; tạo trước thẻ Lắp đặt từ thẻ Sản xuất của deal (quyền sửa deal)
const KeHoachLd = z.object({
  cong_ty_id: Uuid,
  ngay_giao: z.string({ required_error: 'Chọn ngày lấy hàng' }).regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày lấy hàng không hợp lệ'),
  gio_giao: z.string().regex(/^\d{2}:\d{2}$/, 'Giờ lấy hàng không hợp lệ').nullish(),   // 281
  ghi_chu: z.string().max(1000, 'Ghi chú tối đa 1000 ký tự').nullish(),
  phu_trach_id: Uuid.nullish(),   // 574: người lắp nhận lệnh (vòng 13 L1)
}).strict();
router.post('/:id/ke-hoach-lap-dat', async (req, res) => {
  if (sai(req)) return khong(res);
  const p = KeHoachLd.safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id: ct, ...du } = p.data;
  const { data, error } = await req.db.rpc('ke_hoach_ldvc', { p_deal: req.params.id, p_cong_ty: ct,
    p_du_lieu: Object.fromEntries(Object.entries(du).filter(([, v]) => v != null && v !== '')) });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// Việc giao chéo (170): tạo thẻ Không gian chung cùng công ty, nối với thẻ này. Quyền: xem thẻ nguồn + khong_gian_chung.tao.
const GiaoCheo = z.object({
  tieu_de: z.string().trim().min(1, 'Nhập việc cần làm').max(300),
  mo_ta: z.string().trim().max(5000).nullish(),
  phu_trach_id: Uuid.nullish(),
  han_chot: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').nullish(),
  uu_tien: z.enum(['thap', 'thuong', 'cao']).optional(),
  truong: z.record(Uuid, z.union([z.string().max(1000), z.number(), z.array(z.string().max(100)).max(50), z.null()])).optional(),   // mảng = trường chọn nhiều, như banGhi.js
}).strict();
// Lịch hẹn / sự kiện từ thẻ (230): tạo thẻ module Sự kiện cùng công ty, nối với thẻ này — ngày diễn ra bắt buộc. Quyền: xem thẻ nguồn + su_kien.tao.
const SuKien = GiaoCheo.extend({
  tieu_de: z.string({ required_error: 'Nhập tiêu đề lịch hẹn', invalid_type_error: 'Nhập tiêu đề lịch hẹn' }).trim().min(1, 'Nhập tiêu đề lịch hẹn').max(300),
  han_chot: z.string({ required_error: 'Chọn ngày diễn ra', invalid_type_error: 'Chọn ngày diễn ra' }).regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ'),
});
for (const [duong, ham, Khuon] of [['giao-cheo', 'tao_viec_giao_cheo', GiaoCheo], ['su-kien', 'tao_su_kien_tu_the', SuKien]]) {
  router.post(`/:id/${duong}`, async (req, res) => {
    if (sai(req)) return khong(res);
    const p = Khuon.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const { data, error } = await req.db.rpc(ham, { p_nguon: req.params.id, p_du_lieu: p.data });
    if (error) return traLoi(res, error);
    res.status(201).json({ id: data });
  });
}
// trường (loại, giờ, địa điểm) của các sự kiện đã tạo từ thẻ — bổ sung cho lien_ket của chi tiết thẻ
router.get('/:id/su-kien', (req, res) => (sai(req) ? khong(res) : goi(res, 'ds_su_kien_the', { p_nguon: req.params.id })));

router.get('/:id/phat-sinh',(req, res) => (sai(req) ? khong(res) : goi(res, 'ds_phat_sinh_ban_ghi', { p_ban_ghi: req.params.id })));

const PhatSinh = z.object({
  loai_id: Uuid,
  co_phi: z.boolean(),
  so_tien: z.number().positive('Số tiền phải lớn hơn 0').max(1e14).nullish(),
  ngay: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ').optional(),
  ghi_chu: z.string().trim().max(1000).nullish(),
  giam: z.boolean().optional(),   // 425 (2.5): phát sinh giảm — so_tien là số giảm, ghi_chu là lý do (SQL bắt ≥ 3 ký tự)
  so_ngay_han: z.number().int().min(1, 'Số ngày ảnh hưởng hạn từ 1 đến 365').max(365, 'Số ngày ảnh hưởng hạn từ 1 đến 365').nullish(),   // 425 (2.7)
  cho_khach: z.boolean().optional(),   // 483: có phí, chờ khách đồng ý — chưa lập hoá đơn
  dao_id: Uuid.nullish(),   // 493: phát sinh giảm đảo phát sinh tăng này (ghi_phat_sinh_dao)
}).strict().refine((d) => !(d.co_phi || d.giam) || d.so_tien, 'Phát sinh có phí / giảm cần số tiền');
router.post('/:id/phat-sinh', (req, res) => {
  if (sai(req)) return khong(res);
  const p = PhatSinh.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { so_tien, dao_id, ...d } = p.data;
  const du = { ...d, ...((d.co_phi || d.giam) && { so_tien }) };
  if (dao_id) return d.giam ? goi(res, 'ghi_phat_sinh_dao', { p_ban_ghi: req.params.id, p_du_lieu: du, p_dao: dao_id }, 201)
    : res.status(400).json({ loi: 'Chỉ phát sinh giảm mới đảo được phát sinh khác' });
  return goi(res, 'ghi_phat_sinh', { p_ban_ghi: req.params.id, p_du_lieu: du }, 201);
});

router.delete('/phat-sinh/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'xoa_phat_sinh', { p_id: req.params.id })));
// 483: khách đồng ý phát sinh đang chờ → lập hoá đơn (trả id hoá đơn)
router.post('/phat-sinh/:id/dong-y', (req, res) => (sai(req) ? khong(res) : goi(res, 'dong_y_phat_sinh', { p_id: req.params.id })));
// 465 (#9): gia hạn theo phát sinh — bên gây trễ người dùng chọn, mỗi phát sinh một lần; hạn mới do máy chủ tính. Trả { id thẻ: 'ok' | lỗi }
const GiaHanPs = z.object({
  ben_tre: z.enum(['khach', 'noi_bo', 'ben_thu_ba'], { message: 'Chọn bên gây trễ' }),
  the: z.array(Uuid).min(1, 'Chọn thẻ để gia hạn').max(50),
}).strict();
router.post('/phat-sinh/:id/gia-han', (req, res) => {
  if (sai(req)) return khong(res);
  const p = GiaHanPs.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'gia_han_theo_phat_sinh', { p_phat_sinh: req.params.id, p_ben_tre: p.data.ben_tre, p_the: p.data.the });
});
// 493: rút +N ngày đã gia hạn theo phát sinh tăng sau khi phát sinh đó bị đảo. Trả { id thẻ: 'ok' | lỗi }
router.post('/phat-sinh/:id/rut-han', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ the: z.array(Uuid).min(1, 'Chọn thẻ để rút hạn').max(50) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'rut_han_theo_phat_sinh', { p_phat_sinh: req.params.id, p_the: p.data.the });
});

// 471: sự cố công trình trên thẻ Lắp đặt — báo theo mức (điều phối luôn; Sale khi ảnh hưởng / thiếu hàng; xưởng khi thiếu hàng); không xoá, chỉ đóng
router.post('/:id/su-co', (req, res) => {
  if (sai(req)) return khong(res);
  const { muc, can_xuong: canXuong = false, ...con } = req.body || {};   // 507: "cần xưởng xử lý" — báo quản đốc thẻ Sản xuất
  const m = z.enum(['tai_cho', 'anh_huong', 'thieu_hang'], { message: 'Chọn mức sự cố' }).safeParse(muc);
  const x = z.boolean({ message: 'Ô "Cần xưởng xử lý" không hợp lệ' }).safeParse(canXuong);
  const p = PhatSinh.safeParse(con);
  if (!m.success || !x.success || !p.success) return res.status(400).json({ loi: loiDau(!m.success ? m : !x.success ? x : p) });
  const { so_tien, ...d } = p.data;
  return goi(res, 'bao_su_co', { p_ban_ghi: req.params.id, p_du_lieu: { ...d, ...((d.co_phi || d.giam) && { so_tien }), muc: m.data, can_xuong: x.data } }, 201);
});
router.get('/:id/su-co', (req, res) => (sai(req) ? khong(res) : goi(res, 'trang_thai_su_co', { p_ban_ghi: req.params.id })));
router.post('/phat-sinh/:id/dong', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ cach_xu_ly: z.string().trim().min(3, 'Ghi cách xử lý (ít nhất 3 ký tự)').max(1000) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'dong_su_co', { p_id: req.params.id, p_cach: p.data.cach_xu_ly });
});
// 495: xưởng xác nhận tạo đơn làm lại từ sự cố (tên điền sẵn, sửa được) — quyền "Đơn phát sinh / Đặt xưởng khác" do hàm SQL kiểm
router.post('/phat-sinh/:id/don-lam-lai', async (req, res) => {
  if (sai(req)) return khong(res);
  // 535: ngay_lap = ngày lắp lần 2 (trống = theo deal); ngày đã qua do hàm SQL chặn
  const p = z.object({ tieu_de: z.string().trim().max(300, 'Tên tối đa 300 ký tự').optional(),
    ngay_lap: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày lắp không hợp lệ').nullish(),
    // 543: hạng mục làm lại (tên, số lượng…) — chép thành dòng của đơn mới
    hang_muc: z.array(z.object({ ten: z.string().trim().min(1).max(200), so_luong: z.number().positive().max(1e6),
      don_vi: z.string().trim().max(30).optional(), quy_cach: z.string().trim().max(200).optional(), mau_vat_lieu: z.string().trim().max(100).optional() }).strict())
      .max(50).nullish() }).strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('tao_don_lam_lai', { p_su_co: req.params.id, p_tieu_de: p.data.tieu_de || null, p_ngay_lap: p.data.ngay_lap || null,
    p_hang_muc: p.data.hang_muc?.length ? p.data.hang_muc : null });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// 538: phiếu phát sinh liên vai — ô của từng vai (việc có người giữ, hạn), tự đóng theo sự việc; đọc không có số tiền
const VAI_O = ['sale_y_khach', 'ke_toan', 'xuong', 'lich_lap', 'sale_gia_han', 'sale_bao_khach'];
router.get('/:id/phat-sinh-o', (req, res) => (sai(req) ? khong(res) : goi(res, 'o_phat_sinh_the', { p_the: req.params.id })));
router.get('/:id/phat-sinh-dang-mo', (req, res) => (sai(req) ? khong(res) : goi(res, 'phat_sinh_dang_mo', { p_the: req.params.id })));
router.post('/:id/phat-sinh-o/xem', (req, res) => (sai(req) ? khong(res) : goi(res, 'xem_o_phat_sinh_the', { p_the: req.params.id })));   // 542
router.get('/:id/the-du-an', (req, res) => (sai(req) ? khong(res) : goi(res, 'the_trong_du_an', { p_the: req.params.id })));   // 542
router.get('/:id/thanh-vien-du-an', (req, res) => (sai(req) ? khong(res) : goi(res, 'thanh_vien_du_an_the', { p_the: req.params.id })));   // 539: người trong chuỗi dự án cho hộp phân công
router.post('/phat-sinh/:id/o', (req, res) => {
  if (sai(req)) return khong(res);
  // 542: chọn thẻ cụ thể trong dự án + lời ghi cho người giữ ô
  const p = z.object({ vai: z.enum(VAI_O, { message: 'Vai không hợp lệ' }), the: Uuid.nullish(), ghi: z.string().trim().max(2000).nullish() })
    .strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'them_o_phat_sinh', { p_ps: req.params.id, p_vai: p.data.vai, p_the: p.data.the || null, p_ghi: p.data.ghi || null }, 201);
});
router.post('/phat-sinh/o/:viec/dong', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ ly_do: z.string().trim().min(10, 'Ghi lý do (ít nhất 10 ký tự)').max(500) }).strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'dong_o_phat_sinh', { p_viec: req.params.viec, p_ly_do: p.data.ly_do });
});
router.post('/phat-sinh/o/:viec/xem', (req, res) => (sai(req) ? khong(res) : goi(res, 'xem_o_phat_sinh', { p_viec: req.params.viec })));
// PS14: nối đơn phát sinh / đơn làm lại SX (:id) với phiếu
router.post('/:id/noi-phat-sinh', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ phat_sinh_id: Uuid }).strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'noi_don_phat_sinh', { p_sx: req.params.id, p_ps: p.data.phat_sinh_id });
});

module.exports = router;
