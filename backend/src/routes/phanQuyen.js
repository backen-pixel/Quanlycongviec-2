/** Vai trò & ma trận quyền theo hệ sinh thái. Đọc: ai thấy HST; sửa: chỉ quản trị HST (hàm SQL kiểm). */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const PHAM_VI = ['ca_nhan', 'tham_gia', 'phong_ban', 'khu_vuc', 'cong_ty'];
// T-454 K4: đổi ma trận phải ghi lý do (hàm SQL cũng kiểm; kiểm ở đây để trả 400 sớm, rõ câu)
const LyDo = z.string({ required_error: 'Nhập lý do đổi (từ 5 ký tự)', invalid_type_error: 'Nhập lý do đổi (từ 5 ký tự)' }).trim().min(5, 'Nhập lý do đổi (từ 5 ký tự)').max(500);
const Ma = z.string().trim().regex(/^[a-z][a-z0-9_]{1,39}$/, 'Mã vai trò: chữ thường không dấu, số, gạch dưới (2–40 ký tự)');

router.get('/', async (req, res) => {
  const hst = Uuid.safeParse(req.query.he_sinh_thai_id);
  if (!hst.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái' });
  const db = req.db;
  const [vt, vq, q, tv] = await Promise.all([
    db.from('vai_tro').select('ma, ten, mo_ta, he_thong, thu_tu').eq('he_sinh_thai_id', hst.data).order('thu_tu').order('ten'),
    db.from('vai_tro_quyen').select('vai_tro, quyen, pham_vi').eq('he_sinh_thai_id', hst.data),
    db.from('quyen').select('ma, nhom, ten, mo_ta, thu_tu, ap_pham_vi, module').order('thu_tu'),
    db.from('v_nhan_vien').select('vai_tro').eq('he_sinh_thai_id', hst.data).eq('con_lam', true).neq('trang_thai', 'nghi_viec'),
  ]);
  const loi = [vt, vq, q, tv].find((r) => r.error)?.error;
  if (loi) return traLoi(res, loi);
  const dem = {}; for (const r of tv.data) dem[r.vai_tro] = (dem[r.vai_tro] || 0) + 1;
  res.json({
    vai_tro: vt.data.map((v) => ({ ...v, so_nguoi: dem[v.ma] || 0, // { mã quyền: phạm vi }
    quyen: Object.fromEntries(vq.data.filter((x) => x.vai_tro === v.ma).map((x) => [x.quyen, x.pham_vi])) })),
    quyen: q.data,
  });
});

const VaiTro = z.object({ ma: Ma, ten: z.string().trim().min(1, 'Nhập tên vai trò').max(100), mo_ta: z.string().trim().max(300).optional(),
  chep_tu: Ma.optional(), ly_do: LyDo });

// Lịch sử phiên bản ma trận (chỉ quản trị HST — hàm SQL kiểm). Đặt TRƯỚC các route có :ma.
router.get('/phien-ban/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.rpc('xem_ma_tran_phien_ban', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/:hst/lich-su', async (req, res) => {
  const q = z.object({ trang: z.coerce.number().int().min(1).max(10000).default(1), so_dong: z.coerce.number().int().min(1).max(100).default(20) }).safeParse(req.query);
  if (!q.success || !Uuid.safeParse(req.params.hst).success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.rpc('lich_su_ma_tran', { p_hst: req.params.hst, p_trang: q.data.trang, p_so_dong: q.data.so_dong });
  if (error) return traLoi(res, error);
  res.json({ tong: data[0]?.tong ?? 0, phien_ban: data.map(({ tong, ...r }) => r) });
});

router.post('/:hst', async (req, res) => {
  const p = VaiTro.safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.hst).success) return res.status(400).json({ loi: p.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const db = req.db; const d = p.data;
  const { data: daCo } = await db.from('vai_tro').select('ma').eq('he_sinh_thai_id', req.params.hst).eq('ma', d.ma).maybeSingle();
  if (daCo) return res.status(409).json({ loi: 'Mã vai trò đã tồn tại' });
  const { error } = await db.rpc('luu_vai_tro', { p_hst: req.params.hst, p_ma: d.ma, p_ten: d.ten, p_mo_ta: d.mo_ta ?? null, p_ly_do: d.ly_do });
  if (error) return traLoi(res, error);
  if (d.chep_tu) { // "Nhân bản quyền": chép quyền của vai trò khác
    const { data: q } = await db.from('vai_tro_quyen').select('quyen, pham_vi').eq('he_sinh_thai_id', req.params.hst).eq('vai_tro', d.chep_tu);
    const { error: e2 } = await db.rpc('dat_quyen_vai_tro', { p_hst: req.params.hst, p_ma: d.ma,
      p_quyen: Object.fromEntries((q || []).map((r) => [r.quyen, r.pham_vi])), p_ly_do: d.ly_do });
    if (e2) return traLoi(res, e2);
  }
  res.status(201).json({ ok: true });
});

router.patch('/:hst/:ma', async (req, res) => {
  const p = z.object({ ten: z.string().trim().min(1).max(100), mo_ta: z.string().trim().max(300).optional(), ly_do: LyDo }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues.find((i) => i.path[0] === 'ly_do')?.message || 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('luu_vai_tro', { p_hst: req.params.hst, p_ma: req.params.ma, p_ten: p.data.ten, p_mo_ta: p.data.mo_ta ?? null, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.put('/:hst/:ma/quyen', async (req, res) => {
  // mã quyền → phạm vi; hàm SQL kiểm mã có thật và quyền cấp công ty chỉ nhận 'cong_ty'
  const p = z.object({ quyen: z.record(z.string().max(60), z.enum(PHAM_VI)), ly_do: LyDo }).safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.hst).success) return res.status(400).json({ loi: p.error?.issues.find((i) => i.path[0] === 'ly_do')?.message || 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('dat_quyen_vai_tro', { p_hst: req.params.hst, p_ma: req.params.ma, p_quyen: p.data.quyen, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.delete('/:hst/:ma', async (req, res) => {
  const ly = LyDo.safeParse(req.body?.ly_do ?? req.query.ly_do);
  if (!Uuid.safeParse(req.params.hst).success || !ly.success) return res.status(400).json({ loi: ly.error?.issues[0].message || 'Dữ liệu không hợp lệ' });
  const { error } = await req.db.rpc('xoa_vai_tro', { p_hst: req.params.hst, p_ma: req.params.ma, p_ly_do: ly.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

module.exports = router;
