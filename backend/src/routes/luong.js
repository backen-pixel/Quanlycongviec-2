/** Quy trình (luồng) và danh mục module theo hệ sinh thái. Đọc: thành viên HST (RLS); ghi: quản trị HST (hàm SQL kiểm). */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Mau = z.enum(['xanh', 'cam', 'luc', 'tim', 'hong', 'xam']);
const Ten = z.string().trim().min(1, 'Nhập tên').max(120);
// Đồ thị chỉ kiểm hình dạng ở đây; luật nối (cổng, module cùng HST…) do kiem_tra_luong() trong DB quyết.
const DoThi = z.object({
  nut: z.array(z.object({ id: z.string().max(60), loai: z.string().max(20), x: z.number(), y: z.number(),
    module_id: Uuid.optional().nullable(), cau_hinh: z.record(z.any()).optional() })).max(200),
  canh: z.array(z.object({ id: z.string().max(80), tu: z.string().max(60), tu_cong: z.string().max(60).nullable(),
    den: z.string().max(60), cau_hinh: z.record(z.any()).optional() })).max(400),
});
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';

router.get('/module', async (req, res) => {
  const hst = Uuid.safeParse(req.query.he_sinh_thai_id);
  if (!hst.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái' });
  const { data, error } = await req.db.from('module')
    .select(`id, ma, ten, mo_ta, mau, co_san, dang_hoat_dong, thu_tu, buoc:module_buoc(id, ten, loai, thu_tu, dang_hoat_dong, nhom, chuyen_sang, ma_chuan,
      pipeline:module_pipeline!inner(cong_ty_id)), cong_ty_module(cong_ty_id)`)
    .eq('he_sinh_thai_id', hst.data).is('buoc.pipeline.cong_ty_id', null).order('thu_tu').order('ten');
  if (error) return traLoi(res, error);
  // 110: giai đoạn của pipeline MẶC ĐỊNH (canvas nối cổng theo bước này; pipeline khu vực khớp theo ma_chuan)
  res.json(data.map(({ cong_ty_module: ct, ...m }) => ({ ...m, cong_ty_ids: ct.map((x) => x.cong_ty_id),
    buoc: m.buoc.filter((b) => b.dang_hoat_dong).sort((a, b) => a.thu_tu - b.thu_tu).map(({ pipeline: _, ...b }) => b) })));
});

const Module = z.object({
  he_sinh_thai_id: Uuid, ten: Ten, mo_ta: z.string().trim().max(300).optional().nullable(), mau: Mau.optional(),
  dang_hoat_dong: z.boolean().optional(),
  // nhom / chuyen_sang (056): CRM chia pipeline Lead / Deal / Khách; thiếu khoá thì DB giữ giá trị đang lưu
  buoc: z.array(z.object({ id: Uuid.optional(), ten: Ten, loai: z.enum(['bat_dau', 'thuong', 'thang', 'huy']),
    nhom: z.enum(['lead', 'deal', 'khach']).nullable().optional(), chuyen_sang: z.enum(['deal', 'khach']).nullable().optional() })).min(1).max(30),
});
async function luuModule(req, res, id) {
  const p = Module.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  const { data, error } = await req.db.rpc('luu_module', { p_hst: d.he_sinh_thai_id, p_id: id, p_ten: d.ten, p_mo_ta: d.mo_ta ?? null,
    p_mau: d.mau ?? null, p_buoc: d.buoc, p_dang_hoat_dong: d.dang_hoat_dong ?? true });
  if (error) return traLoi(res, error);
  res.status(id ? 200 : 201).json({ id: data });
}
router.post('/module', (req, res) => luuModule(req, res, null));
router.put('/module/:id', (req, res) => (Uuid.safeParse(req.params.id).success ? luuModule(req, res, req.params.id) : res.status(404).json({ loi: 'Không tìm thấy' })));

// ── Khối (031): công ty thuộc khối nào thì dùng module của khối đó; Marketing là khối chung (đơn vị "Marketing chung").
// Đọc: thành viên HST (RLS); ghi: quản trị HST (hàm SQL kiểm). cong_ty_module tự tính trong DB.
router.get('/khoi', async (req, res) => {
  const hst = Uuid.safeParse(req.query.he_sinh_thai_id);
  if (!hst.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái' });
  const [k, c] = await Promise.all([
    req.db.from('khoi').select('id, ma, ten, loai, thu_tu, khoi_module(module_id), cong_ty_khoi(cong_ty_id)').eq('he_sinh_thai_id', hst.data).order('thu_tu').order('ten'),
    req.db.from('cong_ty').select('id, ma, ten, loai').eq('he_sinh_thai_id', hst.data).eq('dang_hoat_dong', true).order('ten'),
  ]);
  const e = k.error || c.error;
  if (e) return traLoi(res, e);
  res.json({
    khoi: k.data.map(({ khoi_module: km, cong_ty_khoi: ck, ...x }) => ({ ...x, module_ids: km.map((r) => r.module_id), cong_ty_ids: ck.map((r) => r.cong_ty_id) })),
    cong_ty: c.data,
  });
});
router.post('/khoi', async (req, res) => {
  const p = z.object({ he_sinh_thai_id: Uuid, ten: z.string().trim().min(1, 'Nhập tên khối').max(100) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('luu_khoi', { p_hst: p.data.he_sinh_thai_id, p_id: null, p_ten: p.data.ten });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});
router.put('/khoi/:id', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  const p = z.object({
    he_sinh_thai_id: Uuid, ten: z.string().trim().min(1, 'Nhập tên khối').max(100).optional(),
    module_ids: z.array(Uuid).max(100).optional(), cong_ty_ids: z.array(Uuid).max(500).optional(),
  }).strict().safeParse(req.body);
  if (!id.success) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  if (p.data.ten) {
    const r = await req.db.rpc('luu_khoi', { p_hst: p.data.he_sinh_thai_id, p_id: id.data, p_ten: p.data.ten });
    if (r.error) return traLoi(res, r.error);
  }
  if (p.data.module_ids || p.data.cong_ty_ids) {
    const r = await req.db.rpc('dat_khoi', { p_khoi: id.data, p_module: p.data.module_ids ?? null, p_cong_ty: p.data.cong_ty_ids ?? null });
    if (r.error) return traLoi(res, r.error);
  }
  res.json({ ok: true });
});
router.delete('/khoi/:id', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  if (!id.success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_khoi', { p_id: id.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Chạy luồng (023): việc chờ tôi duyệt, thông báo của tôi ──
router.get('/cho-duyet', async (req, res) => {
  const { data, error } = await req.db.rpc('ds_cho_duyet');
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/cho-duyet/:id', async (req, res) => {
  const id = Uuid.safeParse(req.params.id);
  const p = z.object({ dong_y: z.boolean(), ly_do: z.string().trim().max(500).optional() }).safeParse(req.body);
  if (!id.success) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('duyet_luong', { p_id: id.data, p_dong_y: p.data.dong_y, p_ly_do: p.data.ly_do ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.get('/thong-bao', async (req, res) => {
  const [ds, chuaDoc] = await Promise.all([
    req.db.from('thong_bao').select('id, noi_dung, ban_ghi_id, da_doc_luc, tao_luc, ban_ghi(module(ma))').order('tao_luc', { ascending: false }).limit(30),
    req.db.from('thong_bao').select('id', { count: 'exact', head: true }).is('da_doc_luc', null),
  ]);
  const loi = ds.error || chuaDoc.error;
  if (loi) return traLoi(res, loi);
  res.json({ chua_doc: chuaDoc.count, du_lieu: ds.data.map(({ ban_ghi: bg, ...r }) => ({ ...r, module_ma: bg?.module?.ma || null })) });
});
// 440: thông báo của mình gom theo dự án (deal gốc); ?deal= chỉ một dự án. Đã đọc theo nhóm: deal null = nhóm "Khác".
// 629: /dem → chỉ { chua_doc, gap } cho nút chuông (hỏi định kỳ); danh sách đầy đủ chỉ tải khi mở chuông.
const docThongBaoDuAn = (ham) => async (req, res) => {
  const deal = req.query.deal ? Uuid.safeParse(req.query.deal) : { success: true, data: null };
  if (!deal.success) return res.status(400).json({ loi: 'Dự án không hợp lệ' });
  const { data, error } = await req.db.rpc(ham, { p_deal: deal.data });
  if (error) return traLoi(res, error);
  res.json(data);
};
router.get('/thong-bao/du-an', docThongBaoDuAn('thong_bao_du_an'));
router.get('/thong-bao/du-an/dem', docThongBaoDuAn('thong_bao_du_an_dem'));
router.post('/thong-bao/du-an/da-doc', async (req, res) => {
  const deal = req.body?.deal ? Uuid.safeParse(req.body.deal) : { success: true, data: null };
  if (!deal.success) return res.status(400).json({ loi: 'Dự án không hợp lệ' });
  const { data, error } = await req.db.rpc('danh_dau_thong_bao_du_an', { p_deal: deal.data });
  if (error) return traLoi(res, error);
  res.json({ so: data });
});
router.post('/thong-bao/da-doc', async (req, res) => {
  const id = req.body?.id ? Uuid.safeParse(req.body.id) : { success: true, data: null };
  if (!id.success) return res.status(400).json({ loi: 'Thông báo không hợp lệ' });
  const { error } = await req.db.rpc('danh_dau_thong_bao', { p_id: id.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Nhật ký chạy (025): của một việc (ai xem được việc thì xem được) ──
const COT_NHAT_KY = 'id, nut_id, loai_nut, ket_qua, chi_tiet, luc';
router.get('/nhat-ky', async (req, res) => {
  const bg = Uuid.safeParse(req.query.ban_ghi_id);
  if (!bg.success) return res.status(400).json({ loi: 'Thiếu việc' });
  const { data, error } = await req.db.from('luong_nhat_ky').select(COT_NHAT_KY).eq('ban_ghi_id', bg.data)
    .order('luc', { ascending: false }).order('id', { ascending: false }).limit(100);
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/', async (req, res) => {
  const hst = Uuid.safeParse(req.query.he_sinh_thai_id);
  if (!hst.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái' });
  const { data, error } = await req.db.from('luong')
    .select('id, ten, mo_ta, sua_luc, ban_nhap, phien_ban:luong_phien_ban(so, phat_hanh_luc)')
    .eq('he_sinh_thai_id', hst.data).eq('dang_hoat_dong', true).order('sua_luc', { ascending: false });
  if (error) return traLoi(res, error);
  res.json(data.map(({ ban_nhap, phien_ban, ...l }) => {
    const moi = phien_ban.sort((a, b) => b.so - a.so)[0] || null;
    const modules = ban_nhap.nut.filter((n) => n.loai === 'module').map((n) => n.module_id);
    return { ...l, so_nut: ban_nhap.nut.length, module_ids: modules, phien_ban_moi: moi };
  }));
});

router.get('/:id', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { data, error } = await req.db.from('luong')
    .select('id, he_sinh_thai_id, ten, mo_ta, ban_nhap, sua_luc, phien_ban:luong_phien_ban(so, phat_hanh_luc, do_thi)')
    .eq('id', req.params.id).maybeSingle();
  if (error) return traLoi(res, error);
  if (!data) return res.status(404).json({ loi: 'Không tìm thấy' });
  const ds = data.phien_ban.sort((a, b) => b.so - a.so);
  // "có thay đổi chưa phát hành" so theo nội dung, không theo thời gian
  const chuaPhatHanh = !ds[0] || JSON.stringify(ds[0].do_thi) !== JSON.stringify(data.ban_nhap);
  res.json({ ...data, phien_ban: ds.map(({ do_thi, ...v }) => v), chua_phat_hanh: chuaPhatHanh });
});

// Lần chạy gần đây của mọi phiên bản một quy trình (canvas). RLS: quản lý HST thấy hết, người khác chỉ việc mình xem được.
router.get('/:id/lan-chay', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const pb = await req.db.from('luong_phien_ban').select('id, so').eq('luong_id', req.params.id);
  if (pb.error) return traLoi(res, pb.error);
  if (!pb.data.length) return res.json([]);
  const soPb = Object.fromEntries(pb.data.map((p) => [p.id, p.so]));
  const { data, error } = await req.db.from('luong_nhat_ky')
    .select(`${COT_NHAT_KY}, luong_phien_ban_id, ban_ghi(id, so, tieu_de, module(ma, ten))`)
    .in('luong_phien_ban_id', Object.keys(soPb)).order('luc', { ascending: false }).order('id', { ascending: false }).limit(150);
  if (error) return traLoi(res, error);
  res.json(data.map(({ luong_phien_ban_id: p, ban_ghi: b, ...r }) => ({ ...r, phien_ban: soPb[p],
    ban_ghi: b && { id: b.id, so: b.so, tieu_de: b.tieu_de, module: b.module?.ten, module_ma: b.module?.ma } })));
});

router.post('/', async (req, res) => {
  const p = z.object({ he_sinh_thai_id: Uuid, ten: Ten, mo_ta: z.string().trim().max(300).optional() }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('luu_luong', { p_hst: p.data.he_sinh_thai_id, p_id: null, p_ten: p.data.ten,
    p_mo_ta: p.data.mo_ta ?? null, p_do_thi: null });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

router.put('/:id', async (req, res) => {
  const p = z.object({ he_sinh_thai_id: Uuid, ten: Ten.optional(), mo_ta: z.string().trim().max(300).optional(), do_thi: DoThi.optional() })
    .safeParse(req.body);
  if (!p.success || !Uuid.safeParse(req.params.id).success) return res.status(400).json({ loi: loiDau(p) });
  const d = p.data;
  const { error } = await req.db.rpc('luu_luong', { p_hst: d.he_sinh_thai_id, p_id: req.params.id, p_ten: d.ten ?? null,
    p_mo_ta: d.mo_ta ?? null, p_do_thi: d.do_thi ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true, sua_luc: new Date().toISOString() });
});

router.post('/:id/kiem-tra', async (req, res) => {
  const p = z.object({ he_sinh_thai_id: Uuid, do_thi: DoThi }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('kiem_tra_luong', { p_hst: p.data.he_sinh_thai_id, p_do_thi: p.data.do_thi });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/:id/phat-hanh', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { data, error } = await req.db.rpc('phat_hanh_luong', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ so: data });
});

module.exports = router;
