/** Hộp thư mạng xã hội (033): danh sách hội thoại, đọc, trả lời khách. Quyền do hàm SQL kiểm (xem / sửa thẻ lead). */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { traMangCoTran, quaLon } = require('../helpers/danhSach');
const { kichTinNhan } = require('../luong/thoChayNen');

const router = express.Router();
const Uuid = z.string().uuid();
const id404 = (req, res) => (Uuid.safeParse(req.params.id).success ? null : res.status(404).json({ loi: 'Không tìm thấy' }));

// Lọc (044): Trang / OA, công ty nhận lead, đã / chưa có lead
const Loc = { ket_noi_id: Uuid.optional(), cong_ty_nhan_id: Uuid.optional() };
router.get('/', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, tim: z.string().trim().max(100).optional(), chua_doc: z.enum(['1', '0']).optional(),
    kenh: z.enum(['facebook', 'zalo']).optional(), ...Loc, lead: z.enum(['co', 'chua']).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  const { data, error } = await req.db.rpc('hop_thu', { p_cong_ty: p.data.cong_ty_id, p_tim: p.data.tim || null, p_chua_doc: p.data.chua_doc === '1',
    p_kenh: p.data.kenh ?? null, p_ket_noi: p.data.ket_noi_id ?? null, p_cong_ty_nhan: p.data.cong_ty_nhan_id ?? null, p_lead: p.data.lead ?? null });
  if (error) return traLoi(res, error);
  traMangCoTran(res, data, 100); // hàm SQL hop_thu (362) trả tối đa 101 dòng
});

// Thông số hộp thư (044): tổng / chưa đọc / có lead / chờ / có tên / có SĐT / hôm nay + theo Trang, theo công ty
router.get('/thong-so', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, kenh: z.enum(['facebook', 'zalo']).optional(), ...Loc }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  const { data, error } = await req.db.rpc('hop_thu_thong_so', { p_cong_ty: p.data.cong_ty_id, p_kenh: p.data.kenh ?? null,
    p_ket_noi: p.data.ket_noi_id ?? null, p_cong_ty_nhan: p.data.cong_ty_nhan_id ?? null });
  if (error) return traLoi(res, error);
  res.json(data);
});

// Danh bạ: khách đã nhắn qua kênh mà mình xem được (50 / trang)
router.get('/danh-ba', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, kenh: z.enum(['facebook', 'zalo']), tim: z.string().trim().max(100).optional(),
    bo_qua: z.coerce.number().int().min(0).max(100000).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc kênh' });
  const { data, error } = await req.db.rpc('danh_ba_kenh', { p_cong_ty: p.data.cong_ty_id, p_kenh: p.data.kenh, p_tim: p.data.tim || null, p_bo_qua: p.data.bo_qua ?? 0 });
  if (error) return traLoi(res, error);
  res.json(data);
});

const KhachSua = z.object({
  cong_ty_id: Uuid,
  ten: z.string().trim().min(1, 'Nhập tên khách').max(200).optional(),
  sdt: z.string().trim().max(30).nullable().optional(),
  email: z.string().trim().email('Email không hợp lệ').max(200).nullable().or(z.literal('').transform(() => null)).optional(),
  ghi_chu: z.string().trim().max(2000).nullable().optional(),
}).strict();
router.patch('/khach/:id', async (req, res) => {
  if (id404(req, res)) return;
  const p = KhachSua.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { cong_ty_id: ct, ...duLieu } = p.data;
  const { error } = await req.db.rpc('luu_doi_tac', { p_cong_ty: ct, p_id: req.params.id, p_du_lieu: duLieu });  // sua_duoc_doi_tac kiểm quyền
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.get('/:id', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('hop_thu_chi_tiet', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/:id/da-doc', async (req, res) => {
  if (id404(req, res)) return;
  const { error } = await req.db.rpc('hop_thu_da_doc', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.post('/:id/gui', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ noi_dung: z.string().trim().min(1, 'Nhập tin nhắn').max(2000, 'Tin nhắn tối đa 2000 ký tự') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { data, error } = await req.db.rpc('gui_tin_khach', { p_hoi_thoai: req.params.id, p_noi_dung: p.data.noi_dung });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
  kichTinNhan();   // gửi ngay qua Facebook / Zalo, không chờ lượt 15 giây
});

// Ẩn danh khách (356, PII-5) — KHÔNG hoàn tác. Chỉ quản trị hệ sinh thái (DB kiểm). Phải gõ đúng tên khách hiện tại để xác nhận;
// DB ẩn danh cả bản chép ở công ty nhận, xoá nội dung tin / tên kênh, thay tiêu đề thẻ.
router.post('/khach/:id/an-danh', async (req, res) => {
  const p = z.object({ ly_do: z.string().trim().min(5, 'Ghi căn cứ ẩn danh (ví dụ: đơn yêu cầu xoá dữ liệu ngày …)').max(500), xac_nhan: z.string().trim() }).strict().safeParse(req.body);
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const { data: k, error: e1 } = await req.db.from('doi_tac').select('ten').eq('id', req.params.id).maybeSingle();
  if (e1) return traLoi(res, e1);
  if (!k) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (p.data.xac_nhan !== k.ten) return res.status(400).json({ loi: `Gõ đúng tên khách "${k.ten}" để xác nhận` });
  const { error } = await req.db.rpc('an_danh_khach', { p_doi_tac: req.params.id, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
