/**
 * Dòng hàng thẻ (085) + chứng từ bán hàng (086): báo giá → đơn → hoá đơn, đợt thanh toán, khoản thu, công nợ.
 * 191: chiết khấu tổng + điều khoản khi lập báo giá, ghi chú / điều khoản khi chuyển, diễn giải dòng, lọc báo giá hết hạn, xoá báo giá nháp.
 * Tiền là dữ liệu nhạy cảm: mọi quyền (xem_nhay_cam / sua / chot của thẻ) do hàm SQL quyết. Ở đây chỉ kiểm hình dạng.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { GiaTriQc } = require('./hangHoa');

const router = express.Router();
const Uuid = z.string().uuid();
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const Tien = z.number().min(0).max(1e14);
const VanBan = z.string().max(2000, 'Tối đa 2000 ký tự');
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const sai = (req) => Object.values(req.params).some((x) => !Uuid.safeParse(x).success);
const khong = (res) => res.status(404).json({ loi: 'Không tìm thấy' });

async function goi(res, ten, thamSo, ma = 200) {
  const { data, error } = await res.req.db.rpc(ten, thamSo);
  if (error) return traLoi(res, error);
  res.status(ma).json(data ?? { ok: true });
}

// ── Theo thẻ ──
const Dong = z.object({
  hang_hoa_id: Uuid.nullish(),
  ten: z.string().trim().max(255).nullish(),
  mo_ta: z.string().trim().max(1000, 'Diễn giải tối đa 1000 ký tự').nullish(),
  don_vi: z.string().trim().max(30).nullish(),
  so_luong: z.number().positive('Số lượng phải lớn hơn 0').max(1e10),
  don_gia: Tien.nullish(),
  chiet_khau: z.number().min(0).max(100, 'Chiết khấu 0–100%').optional(),
  thue: z.number().min(0).max(100, 'Thuế 0–100%').optional(),
  // 250: nhóm hạng mục, quy cách, hệ số, hàng tặng, khoá thành tiền (như QLCV1 / file Excel báo giá)
  nhom: z.string().trim().max(200, 'Tên nhóm tối đa 200 ký tự').nullish(),
  quy_cach: z.string().trim().max(200, 'Quy cách tối đa 200 ký tự').nullish(),
  he_so: z.number().positive('Hệ số phải lớn hơn 0').max(1e6).optional(),
  tang: z.boolean().optional(),
  thanh_tien_khoa: Tien.nullish(),
  gia_von: Tien.nullish(),   // 258: giá vốn / đơn vị — không gửi = lấy của hàng hoá
  quy_cach_ct: z.object({ nhom_id: Uuid, gt: GiaTriQc }).strict().nullish(),   // 563: giá trị điền theo mẫu của nhóm
}).strict().refine((d) => d.hang_hoa_id || d.ten, 'Mỗi dòng cần chọn hàng hoặc nhập tên');

router.get('/ban-ghi/:id/dong', (req, res) => (sai(req) ? khong(res) : goi(res, 'ds_dong_ban_ghi', { p_ban_ghi: req.params.id })));

router.put('/ban-ghi/:id/dong', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ ds: z.array(Dong).max(200, 'Tối đa 200 dòng hàng') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'luu_dong_ban_ghi', { p_ban_ghi: req.params.id, p_ds: p.data.ds });
});

router.get('/ban-ghi/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'ds_chung_tu_ban_ghi', { p_ban_ghi: req.params.id })));

router.post('/ban-ghi/:id/bao-gia', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({
    han: Ngay.nullish(), ghi_chu: VanBan.nullish(), dieu_khoan: VanBan.nullish(),
    chiet_khau: Tien.optional(), chiet_khau_kieu: z.enum(['tien', 'phan_tram']).optional(),
  }).strict().refine((d) => d.chiet_khau_kieu !== 'phan_tram' || (d.chiet_khau ?? 0) <= 100, 'Chiết khấu tổng 0–100%').safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  return goi(res, 'tao_bao_gia', { p_ban_ghi: req.params.id, p_han: d.han ?? null, p_ghi_chu: d.ghi_chu ?? null, p_dieu_khoan: d.dieu_khoan ?? null,
    p_chiet_khau: d.chiet_khau ?? 0, p_chiet_khau_kieu: d.chiet_khau_kieu ?? 'tien' }, 201);
});

const Dot = z.object({ id: Uuid.optional(), ten: z.string().trim().min(1, 'Nhập tên đợt').max(100),
  so_tien: z.number().positive('Số tiền đợt phải lớn hơn 0').max(1e14), han: Ngay.nullish() }).strict();
router.put('/ban-ghi/:id/dot', (req, res) => {
  if (sai(req)) return khong(res);
  // 481: dời / bỏ hạn / xoá đợt đã tới hạn khi chưa thu đủ → SQL bắt ly_do (≥ 10 ký tự)
  const p = z.object({ ds: z.array(Dot).max(20, 'Tối đa 20 đợt'), ly_do: z.string().trim().max(500).optional() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'luu_dot_tt', { p_ban_ghi: req.params.id, p_ds: p.data.ds, ...(p.data.ly_do && { p_ly_do: p.data.ly_do }) });
});

// ── Danh sách theo công ty (trang Báo giá / Đơn / Hoá đơn / Công nợ) ──
const Loc = z.object({
  cong_ty_id: Uuid, loai: z.enum(['bao_gia', 'don_hang', 'hoa_don']),
  trang_thai: z.string().regex(/^[a-z_]{1,20}$/).optional(), tu: Ngay.optional(), den: Ngay.optional(),
  tim: z.string().max(100).optional(), con_no: z.enum(['1', 'true']).optional(), het_han: z.enum(['1', 'true']).optional(),
});
router.get('/', (req, res) => {
  const p = Loc.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id, loai, con_no, het_han, ...loc } = p.data;
  return goi(res, 'ds_chung_tu', { p_cong_ty: cong_ty_id, p_loai: loai, p_loc: { ...loc, ...(con_no && { con_no: true }), ...(het_han && { het_han: true }) } });
});

// 533: deal đã chốt chưa có hoá đơn (chỉ deal người gọi được xem tiền — SQL lọc)
router.get('/deal-chua-hoa-don', (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  return goi(res, 'ds_deal_chua_hoa_don', { p_cong_ty: ct.data });
});

// 561: trang Kế toán — phải thu theo tuổi nợ, lãi gộp dự án (chỉ deal người gọi được xem tiền — SQL lọc)
for (const [duong, ham] of [['/phai-thu', 'ke_toan_phai_thu'], ['/lai-gop', 'ke_toan_lai_gop']]) {
  router.get(duong, (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    return goi(res, ham, { p_cong_ty: ct.data });
  });
}

// ── Một chứng từ ──
router.get('/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'chi_tiet_chung_tu', { p_id: req.params.id })));

router.post('/:id/chuyen', (req, res) => {
  if (sai(req)) return khong(res);
  // 489: ly_do — bắt buộc (SQL kiểm) khi báo giá đã hết hạn
  const p = z.object({ han: Ngay.nullish(), ghi_chu: VanBan.nullish(), dieu_khoan: VanBan.nullish(), ly_do: z.string().trim().max(500).nullish() })
    .strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'chuyen_chung_tu', { p_id: req.params.id, p_han: p.data.han ?? null, p_ghi_chu: p.data.ghi_chu ?? null,
    p_dieu_khoan: p.data.dieu_khoan ?? null, p_ly_do: p.data.ly_do || null }, 201);
});

// Xoá báo giá còn nháp (SQL kiểm quyền sửa thẻ + trạng thái, ghi nhật ký)
router.delete('/:id', (req, res) => (sai(req) ? khong(res) : goi(res, 'xoa_bao_gia_nhap', { p_id: req.params.id })));

router.patch('/:id', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ trang_thai: z.string().regex(/^[a-z_]{1,20}$/, 'Trạng thái không hợp lệ') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'doi_trang_thai_chung_tu', { p_id: req.params.id, p_trang_thai: p.data.trang_thai });
});

// 254: sửa đơn hàng / hoá đơn sau khi tạo — khoá nào gửi thì sửa; dong = thay cả danh sách (SQL kiểm trạng thái, quyền, tổng ≥ đã thu)
router.put('/:id', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({
    han: Ngay.nullish(), ngay: Ngay.optional(), ghi_chu: VanBan.nullish(), dieu_khoan: VanBan.nullish(),
    chiet_khau: Tien.optional(), chiet_khau_kieu: z.enum(['tien', 'phan_tram']).optional(),
    dong: z.array(Dong).min(1, 'Chứng từ phải có ít nhất một dòng hàng').max(200, 'Tối đa 200 dòng hàng').optional(),
    ly_do: z.string().trim().max(500).optional(),   // 481: hạ tổng hoá đơn đã có khoản thu → SQL bắt lý do
  }).strict().refine((d) => d.chiet_khau_kieu !== 'phan_tram' || (d.chiet_khau ?? 0) <= 100, 'Chiết khấu tổng 0–100%').safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'sua_chung_tu', { p_id: req.params.id, p_du_lieu: p.data });
});

router.post('/:id/thu', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({
    so_tien: z.number().positive('Số tiền thu phải lớn hơn 0').max(1e14), ngay: Ngay.optional(),
    hinh_thuc: z.enum(['tien_mat', 'chuyen_khoan', 'khac']).optional(), dot_id: Uuid.nullish(), ghi_chu: z.string().max(1000).nullish(),
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return goi(res, 'ghi_khoan_thu', { p_hoa_don: req.params.id, p_du_lieu: p.data }, 201);
});

// 560: khoản thu sai thì đảo (dòng âm trỏ dòng gốc), không xoá; lý do ≥ 10 ký tự do SQL kiểm, báo người chốt tiền
router.post('/thu/:id/dao', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ ly_do: z.string().trim().max(500, 'Lý do tối đa 500 ký tự') }).safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: 'Đảo khoản thu cần ghi lý do' });
  return goi(res, 'dao_khoan_thu', { p_id: req.params.id, p_ly_do: p.data.ly_do }, 201);
});

// 611: kế toán xác nhận khoản thu — CHỈ ĐÁNH DẤU (không đổi cách tính tiền). Quyền (xem tiền + chốt, không tự xác nhận khoản mình ghi) do SQL kiểm.
router.get('/ban-ghi/:id/xac-nhan-thu', (req, res) => (sai(req) ? khong(res) : goi(res, 'ds_xac_nhan_khoan_thu', { p_ban_ghi: req.params.id })));
router.post('/thu/:id/xac-nhan', (req, res) => {
  if (sai(req)) return khong(res);
  const p = z.object({ bo: z.boolean().optional() }).strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  return goi(res, 'xac_nhan_khoan_thu', { p_id: req.params.id, p_bo: p.data.bo === true });
});

module.exports = router;
