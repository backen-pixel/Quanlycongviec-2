/** Bản ghi chung của mọi module (CRM, Sản xuất, LĐVC, module tự tạo). Quyền + phạm vi do hàm SQL quyết (015). */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { traMangCoTran, catCoTran } = require('../helpers/danhSach');
const { Khach } = require('./khachHang');

const router = express.Router();
const Uuid = z.string().uuid();
const ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const id404 = (req, res) => (Uuid.safeParse(req.params.id).success ? null : res.status(404).json({ loi: 'Không tìm thấy' }));

// Module công ty đang chọn tham gia (cong_ty_module — "khối" cũ), đang dùng. Web lọc thêm theo quyền "<ma>.xem".
router.get('/module', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const c = await req.db.from('cong_ty').select('he_sinh_thai_id').eq('id', ct.data).maybeSingle();
  if (c.error) return traLoi(res, c.error);
  if (!c.data) return res.status(404).json({ loi: 'Không tìm thấy công ty' });
  const hoi = (cot) => req.db.from('module')
    .select(`id, ma, ten, mo_ta, mau, thu_tu${cot}, buoc:module_buoc(id, ten, loai, thu_tu, dang_hoat_dong, nhom, chuyen_sang, pipeline_id, ma_chuan, han_ngay, bat_han, tao_lich_hen, cho_tra_ve, doanh_thu, mau, tao_san_xuat, so_ngay_truoc_lap, tao_ldvc, cong_giao_hang, dong_het_viec, dong_bo_crm),
      pipeline:module_pipeline!module_pipeline_module_id_he_sinh_thai_id_fkey(id, ten, cong_ty_id, khu_vuc_id, phan_loai, dang_hoat_dong), cong_ty_module!inner(cong_ty_id)`)
    .eq('he_sinh_thai_id', c.data.he_sinh_thai_id).eq('dang_hoat_dong', true).eq('cong_ty_module.cong_ty_id', ct.data)
    .order('thu_tu').order('ten');
  let { data, error } = await hoi(', chuc_nang, dieu_kien_deal, tin_mau_binh_luan');
  // shortcut: DB chưa áp 246 (tin_mau_binh_luan) / 244 (dieu_kien_deal) / 029 (chuc_nang) thì trả như cũ — bỏ khi mọi DB đã qua 246
  if (error?.code === '42703') ({ data, error } = await hoi(', chuc_nang, dieu_kien_deal'));
  if (error?.code === '42703') ({ data, error } = await hoi(', chuc_nang'));
  if (error?.code === '42703') ({ data, error } = await hoi(''));
  if (error) return traLoi(res, error);
  res.json(data.map(({ cong_ty_module: _, pipeline, ...m }) => {
    const pl = pipelineCuaCongTy(pipeline, ct.data);
    const co = new Set(pl.map((p) => p.id));
    return { ...m, pipeline: pl, buoc: m.buoc.filter((b) => b.dang_hoat_dong && co.has(b.pipeline_id)).sort((a, b) => a.thu_tu - b.thu_tu) };
  }));
});

const TRAN_NGUOI = 1000;
const TRAN_NGUOI_HST = 3000;   // 282: quản trị HST xem người cả hệ sinh thái
const TRAN_DS_BAN_GHI = 5000; // khớp hàm SQL ds_ban_ghi (590 / 597): trả tối đa trần + 1 dòng
/** Pipeline công ty dùng (110): riêng của công ty / khu vực + pipeline "chung" (của công ty nếu có, không thì mặc định HST).
 *  Chung đứng đầu. Bước của pipeline khác (công ty khác) không trả về. */
function pipelineCuaCongTy(ds, congTyId) {
  const dung = ds.filter((p) => p.dang_hoat_dong && (!p.cong_ty_id || p.cong_ty_id === congTyId));
  const chung = dung.find((p) => p.cong_ty_id && !p.khu_vuc_id) || dung.find((p) => !p.cong_ty_id);
  return [chung, ...dung.filter((p) => p.khu_vuc_id).sort((a, b) => a.ten.localeCompare(b.ten, 'vi'))]
    .filter(Boolean).map(({ id, ten, khu_vuc_id }) => ({ id, ten, khu_vuc_id }));
}
router.pipelineCuaCongTy = pipelineCuaCongTy;

// 487: deal / khách đang chạy không có người giữ (chưa giao, phụ trách nghỉ / rời công ty) — chỉ quản trị HST (SQL chặn)
router.get('/khong-nguoi-giu', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.rpc('deal_khong_nguoi_giu', { p_cong_ty: ct.data });
  if (error) return traLoi(res, error);
  res.json(data);
});

// Người chọn được làm phụ trách / tham gia: đồng nghiệp mình xem được (RLS nhan_vien.xem) còn làm việc ở công ty.
router.get('/nguoi', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  const hst = Uuid.safeParse(req.query.he_sinh_thai_id);   // 282: quản trị HST thêm người công ty khác — cả hệ sinh thái (RLS lọc)
  if (!ct.success && !hst.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  // 249: thêm phòng ban / khu vực / chức danh để hộp Thêm thành viên lọc như QLCV1; trần + 1 để báo đã cắt (K11)
  // 282: một công ty trần TRAN_NGUOI (1000); cả hệ sinh thái trần TRAN_NGUOI_HST (3000) — vượt trần vẫn báo đã cắt
  const tran = ct.success ? TRAN_NGUOI : TRAN_NGUOI_HST;
  const q = req.db.from('v_nhan_vien').select('id, ho_ten, ma_nv, cong_ty_id, phong_ban_id, phong_ban, khu_vuc_id, khu_vuc, chuc_danh');
  // cả HST: chỉ dòng còn làm ở công ty đó (người đã rời công ty không hiện dưới tên công ty cũ)
  const { data, error } = await (ct.success ? q.eq('cong_ty_id', ct.data) : q.eq('he_sinh_thai_id', hst.data).eq('con_lam', true))
    .neq('trang_thai', 'nghi_viec').order('ho_ten').limit(tran + 1);
  if (error) return traLoi(res, error);
  traMangCoTran(res, data, tran);
});

// Tên khu vực của công ty (cả khu vực đã ngừng — thẻ cũ còn trỏ tới) để thẻ Kanban ghi khu vực như QLCV1. RLS: thành viên công ty.
// Ô tìm lead / deal trên thanh đầu trang: theo tên / SĐT trong tiêu đề hoặc #số, mọi công ty người dùng xem được (RLS lọc), mới cập nhật trước
// 298: lịch lấy hàng – lắp (tra_lap_dat: thẻ Lắp đặt xem được, có giờ, số ngày lắp, người tham gia) — tối đa 62 ngày
router.get('/lich-lap', async (req, res) => {
  const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
  const p = z.object({ tu: Ngay, den: Ngay }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  if ((Date.parse(p.data.den) - Date.parse(p.data.tu)) / 864e5 > 62 || p.data.den < p.data.tu) return res.status(400).json({ loi: 'Khoảng ngày tối đa 62 ngày' });
  const { data, error } = await req.db.rpc('tra_lap_dat', { p_tu: p.data.tu, p_den: p.data.den });
  if (error) return traLoi(res, error);
  res.json(data);
});
// 297: thùng rác — thẻ đã xoá trong các HST mình quản trị (hàm SQL chặn người không phải quản trị HST)
router.get('/thung-rac', async (req, res) => {
  const p = z.object({ module: z.string().regex(/^[a-z0-9_]{1,40}$/).optional(), tim: z.string().trim().max(100).optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('ds_the_da_xoa', { p_module_ma: p.data.module ?? null, p_tim: p.data.tim || null });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.get('/tim', async (req, res) => {
  const p = z.object({ module: z.string().regex(/^[a-z0-9_]{1,40}$/), q: z.string().trim().min(1).max(100) }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Nhập từ khoá' });
  const q = p.data.q.replace(/[,()*%\\]/g, ' ').trim();   // ký tự đặc biệt của bộ lọc PostgREST
  if (!q) return res.json([]);
  const so = /^#?\d{1,9}$/.test(q) ? Number(q.replace('#', '')) : null;
  const sdt = q.replace(/[\s.]/g, '');   // "0903 114 863" → khớp tiêu đề "Tên — 0903114863"
  const dk = [`tieu_de.ilike.*${q}*`, /^\d{6,}$/.test(sdt) && sdt !== q && `tieu_de.ilike.*${sdt}*`, so != null && `so.eq.${so}`].filter(Boolean).join(',');
  const { data, error } = await req.db.from('ban_ghi')
    .select('id, so, tieu_de, cong_ty_id, ket_thuc_luc, cap_nhat_luc, cong_ty:cong_ty(ten), buoc:module_buoc(ten, nhom, loai), module:module!inner(ma)')
    .eq('module.ma', p.data.module).or(dk).order('cap_nhat_luc', { ascending: false }).limit(20);
  if (error) return traLoi(res, error);
  res.json(data.map(({ module: _, cong_ty: c, buoc: b, ...x }) => ({ ...x, cong_ty: c?.ten, buoc: b?.ten, nhom: b?.nhom, loai: b?.loai })));
});

// 272: Kế hoạch sản xuất — lịch xưởng của một công ty (tối đa 93 ngày) + sức làm mỗi ngày
const NgayKh = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
router.get('/ke-hoach-xuong', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, tu: NgayKh, den: NgayKh }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('ke_hoach_xuong', { p_cong_ty: p.data.cong_ty_id, p_tu: p.data.tu, p_den: p.data.den });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.put('/suc-lam', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, so: z.number().int().min(1, 'Sức làm 1–999').max(999, 'Sức làm 1–999').nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_suc_lam', { p_cong_ty: p.data.cong_ty_id, p_so: p.data.so });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.get('/khu-vuc', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const { data, error } = await req.db.from('khu_vuc').select('id, ten').eq('cong_ty_id', ct.data).order('ten');
  if (error) return traLoi(res, error);
  res.json(data);
});

// gon=1 (màn Kanban / Danh sách): bỏ khoá có giá trị rỗng (null, false, [], {}) — bên nhận coi thiếu khoá = rỗng. Giữ số 0 (giá trị 0 đ khác "chưa có giá").
// Chỉ gọt sau khi ds_ban_ghi đã chạy: quyền và nhật ký xem tiền trong hàm không đổi. Đo dev 17/12 (574 thẻ CRM): 494 → 320 kB.
const gonThe = (b) => Object.fromEntries(Object.entries(b).filter(([, v]) => !(v == null || v === false || (typeof v === 'object' && !Object.keys(v).length))));
router.get('/', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, module_id: Uuid, chi_mo: z.literal('1').optional(), gon: z.literal('1').optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc module' });
  // 195: chi_mo=1 → { ds, so_an }: bỏ thẻ đã kết thúc trước tháng này (trừ pipeline Khách); không có → mảng mọi thẻ như cũ
  const { data, error } = await req.db.rpc('ds_ban_ghi', { p_cong_ty: p.data.cong_ty_id, p_module: p.data.module_id, ...(p.data.chi_mo && { p_chi_mo: true }) });
  if (error) return traLoi(res, error);
  // 597: ds_ban_ghi trả tối đa trần + 1 thẻ (590). Không chi_mo → mảng; có chi_mo → { ds, so_an }: cắt ds, báo qua header như mảng
  const gon = (ds) => (p.data.gon ? ds.map(gonThe) : ds);
  if (Array.isArray(data)) return traMangCoTran(res, gon(data), TRAN_DS_BAN_GHI);
  const { du_lieu, da_cat } = catCoTran(data.ds, TRAN_DS_BAN_GHI);
  res.set('X-Tran-Dong', String(TRAN_DS_BAN_GHI));
  if (da_cat) res.set('X-Da-Cat', '1');
  res.json({ ...data, ds: gon(du_lieu) });
});

// Tổng quan module (047, 052): số liệu, phễu theo giai đoạn, nguồn, người phụ trách, quá hạn — chỉ thẻ người xem thấy.
// Có tu + den (YYYY-MM-DD) → số theo kỳ đó và kỳ liền trước; không có → tháng này.
router.get('/tong-quan', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, module_id: Uuid, tu: ngay.optional(), den: ngay.optional() }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu công ty hoặc module, hoặc ngày kỳ sai' });
  const { cong_ty_id, module_id, tu, den } = p.data;
  const { data, error } = await req.db.rpc('tong_quan_module', { p_cong_ty: cong_ty_id, p_module: module_id, ...(tu && den ? { p_tu: tu, p_den: den } : {}) });
  if (error) return traLoi(res, error);
  res.json(data);   // 597 (S-1): /tong-quan là số liệu tổng hợp, không phải danh sách có trần — trả nguyên như main
});

const Truong = {
  tieu_de: z.string().trim().min(1, 'Nhập tiêu đề').max(300),
  mo_ta: z.string().trim().max(5000).nullable(),
  phu_trach_id: Uuid.nullable(),
  han_chot: ngay.nullable(),
  uu_tien: z.enum(['thap', 'thuong', 'cao']),
  gia_tri: z.number().int().min(0).max(1e15).nullable(),
};
// Trường tự thêm (075): { id trường: giá trị }. Ở đây chỉ kiểm hình dạng; kiểu theo từng trường do chuan_truong kiểm.
const GiaTriTruong = z.record(Uuid, z.union([z.string().max(1000), z.number(), z.array(z.string().max(100)).max(50), z.null()]))
  .refine((o) => Object.keys(o).length <= 50, 'Tối đa 50 trường');
router.post('/', async (req, res) => {
  const p = z.object({ cong_ty_id: Uuid, module_id: Uuid, buoc_id: Uuid.optional(), truong: GiaTriTruong.optional(), ...Truong })
    .partial({ mo_ta: true, phu_trach_id: true, han_chot: true, uu_tien: true, gia_tri: true }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { cong_ty_id, module_id, ...du } = p.data;
  const { data, error } = await req.db.rpc('tao_ban_ghi', { p_cong_ty: cong_ty_id, p_module: module_id, p_du_lieu: du });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// Thao tác hàng loạt (120): mỗi thẻ đi qua hàm một-thẻ nên quyền kiểm từng thẻ. Trả { thanh_cong, tu_choi, loi: [{ id, loi }] }.
const HangLoat = z.discriminatedUnion('viec', [
  z.object({ viec: z.literal('phu_trach'), du_lieu: z.object({ phu_trach_id: Uuid.nullable() }).strict() }),
  z.object({ viec: z.literal('tham_gia'), du_lieu: z.object({ nguoi: z.array(Uuid).min(1, 'Chọn người tham gia').max(20) }).strict() }),
  z.object({ viec: z.literal('buoc'), du_lieu: z.object({ buoc_id: Uuid, ly_do: z.string().trim().max(500).optional() }).strict() }),
  z.object({ viec: z.literal('han'), du_lieu: z.object({ han_chot: ngay.nullable() }).strict() }),
]).and(z.object({ ids: z.array(Uuid).min(1, 'Chưa chọn thẻ nào').max(200, 'Tối đa 200 thẻ một lần') }));
router.post('/hang-loat', async (req, res) => {
  const p = HangLoat.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('thao_tac_hang_loat', { p_ids: p.data.ids, p_viec: p.data.viec, p_du_lieu: p.data.du_lieu });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.get('/:id', async (req, res) => {
  if (id404(req, res)) return;
  const [{ data, error }, ql] = await Promise.all([req.db.rpc('chi_tiet_ban_ghi', { p_id: req.params.id }),
    req.db.rpc('quan_ly_thanh_vien_the', { p_id: req.params.id })]);
  // 545: ai thêm / bỏ / đổi vai thành viên; CSDL chưa có 545 thì giữ như cũ (theo quyền sửa) — hàm SQL vẫn là chỗ chặn
  if (data?.quyen) data.quyen.thanh_vien = ql.error ? !!data.quyen.sua : !!ql.data;
  if (error?.code === '42501') {
    // 244: thẻ đã xoá ngoài phạm vi mọi người; quản trị HST vẫn mở được bằng link (banner "Đã xoá" + Khôi phục)
    const x = await req.db.rpc('the_da_xoa', { p_the: req.params.id });
    if (!x.error && x.data) return res.json(x.data);
  }
  if (error) return traLoi(res, error);
  res.json(data);
});

// ── Thao tác thẻ (244) ──
// Điều kiện trước khi thành Deal: { dieu_kien: [...], thieu: [...] } — giao diện hỏi trước khi bấm "Sang Deal"
router.get('/:id/dieu-kien-deal', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('kiem_dieu_kien_deal', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

const LyDo = z.string().trim().min(3, 'Ghi lý do (ít nhất 3 ký tự)').max(500, 'Lý do tối đa 500 ký tự');
// Công ty chọn được khi chuyển thẻ (cùng HST, đã dùng module, mình có quyền sửa ở đó)
router.get('/:id/cong-ty-nhan', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('cong_ty_nhan_the', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/:id/chuyen-cong-ty-the', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ cong_ty_id: Uuid, khu_vuc_id: Uuid.nullish(), phu_trach_id: Uuid.nullish(), ly_do: LyDo }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('chuyen_cong_ty_the', { p_the: req.params.id, p_cong_ty: p.data.cong_ty_id,
    p_khu_vuc: p.data.khu_vuc_id ?? null, p_phu_trach: p.data.phu_trach_id ?? null, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json(data);
});

// 572: lead / deal tạo nhầm công ty — người quản lý thẻ tự đổi (không cần quyền ở công ty nhận), có lịch sử và khôi phục. Quyền do hàm SQL quyết.
router.get('/:id/doi-cong-ty', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('cong_ty_nhan_crm', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/:id/doi-cong-ty', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ cong_ty_id: Uuid, khu_vuc_id: Uuid.nullish(), ly_do: LyDo }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('doi_cong_ty_crm', { p_the: req.params.id, p_cong_ty: p.data.cong_ty_id,
    p_khu_vuc: p.data.khu_vuc_id ?? null, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});
router.get('/:id/doi-cong-ty/gan-nhat', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('doi_cong_ty_crm_gan_nhat', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data ?? null);
});
router.post('/:id/doi-cong-ty/khoi-phuc', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ly_do: LyDo }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('khoi_phuc_doi_cong_ty_crm', { p_the: req.params.id, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Xoá thẻ: không xoá cứng — đánh dấu đã xoá kèm lý do; chan_sdt = thêm SĐT khách vào danh sách Số chặn
router.post('/:id/xoa', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ly_do: LyDo, chan_sdt: z.boolean().default(false) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('xoa_the', { p_the: req.params.id, p_ly_do: p.data.ly_do, p_chan_sdt: p.data.chan_sdt });
  if (error) return traLoi(res, error);
  res.json(data);
});
// 297: thẻ đã kết thúc còn việc chưa xong — đóng các việc đã chọn, kèm lý do
router.post('/:id/dong-viec-con-mo', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ids: z.array(Uuid).min(1, 'Chưa chọn việc nào').max(200), ly_do: LyDo }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('dong_viec_con_mo', { p_the: req.params.id, p_ids: p.data.ids, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ so: data });
});
// 404: nhắc phụ trách thẻ — người xem được thẻ, hoặc Sale của deal gốc nhắc thẻ Sản xuất / Lắp đặt công ty khác (nhac_chuoi kiểm)
router.post('/:id/nhac-chuoi', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ loi_nhan: z.string().trim().max(300, 'Lời nhắn tối đa 300 ký tự').optional() }).strict().safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('nhac_chuoi', { p_the: req.params.id, p_loi_nhan: p.data.loi_nhan || null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.post('/:id/khoi-phuc', async (req, res) => {
  if (id404(req, res)) return;
  const { error } = await req.db.rpc('khoi_phuc_the', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

router.patch('/:id', async (req, res) => {
  if (id404(req, res)) return;
  // khu_vuc_id: sua_ban_ghi kiểm phạm vi của vị trí mới; khu vực có pipeline riêng thì trigger đưa thẻ sang giai đoạn tương ứng (110)
  // 241: han_gio = giờ của hạn chót (HH:MM, null = cả ngày); không có hạn chót thì sua_ban_ghi bỏ giờ
  // 296: ly_do + ben_tre = lý do gia hạn khi hạn chót đổi (vào nhật ký thẻ)
  const p = z.object({ ...Truong, khu_vuc_id: Uuid.nullable(), han_gio: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Giờ không hợp lệ').nullable(),
    ly_do: z.string().trim().max(500, 'Lý do tối đa 500 ký tự'), ben_tre: z.enum(['khach', 'noi_bo', 'ben_thu_ba'], { message: 'Bên gây trễ không hợp lệ' }) })
    .partial().strict().safeParse(req.body);
  if (!p.success || !Object.keys(p.data).length) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('sua_ban_ghi', { p_id: req.params.id, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// 260: ngày lắp — đặt ở deal (thẻ Sản xuất nhận theo, hạn tính lại); tiếp nhận lệnh ở thẻ Sản xuất; hạng mục không giá (thẻ ngoài CRM)
const NgayDb = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày không hợp lệ');
router.put('/:id/ngay-lap', async (req, res) => {
  if (id404(req, res)) return;
  // 416: đổi ngày lắp đã hẹn bắt lý do (+ bên gây trễ khi dời muộn) — hàm SQL kiểm
  const p = z.object({ ngay_lap: NgayDb.nullable(), ly_do: z.string().trim().max(500, 'Lý do tối đa 500 ký tự').optional(),
    ben_tre: z.enum(['khach', 'noi_bo', 'ben_thu_ba'], { message: 'Bên gây trễ không hợp lệ' }).optional() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_ngay_lap', { p_id: req.params.id, p_ngay: p.data.ngay_lap, p_ly_do: p.data.ly_do || null, p_ben_tre: p.data.ben_tre || null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 531: sửa ngày lắp riêng của đơn làm lại (thẻ Sản xuất có ngày lắp lần 2) — luôn có lý do; quyền do hàm SQL kiểm
router.put('/:id/ngay-lap-rieng', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ngay_lap: NgayDb, ly_do: z.string().trim().min(3, 'Đổi ngày lắp cần ghi lý do (từ 3 ký tự)').max(500, 'Lý do tối đa 500 ký tự') })
    .strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_ngay_lap_rieng', { p_id: req.params.id, p_ngay: p.data.ngay_lap, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 416: xem trước ảnh hưởng khi dời ngày lắp (?ngay= trống = bỏ ngày)
router.get('/:id/ngay-lap/xem-truoc', async (req, res) => {
  if (id404(req, res)) return;
  const n = NgayDb.optional().safeParse(req.query.ngay || undefined);
  if (!n.success) return res.status(400).json({ loi: loiDau(n) });
  const { data, error } = await req.db.rpc('xem_truoc_ngay_lap', { p_id: req.params.id, p_ngay: n.data || null });
  if (error) return traLoi(res, error);
  // 496: đội lắp của deal đã có bao nhiêu đơn khác ngày đó (chỉ số, chia buổi)
  const d = await req.db.rpc('doi_lap_ngay', { p_deal: req.params.id, p_ngay: n.data || null });
  if (d.error) return traLoi(res, d.error);
  res.json({ ...data, doi_lap: d.data || [] });
});
// 262: ngày giao (thẻ Lắp đặt), trạng thái cổng giao hàng, ghi đè cổng (quyền chốt + lý do ≥ 10 ký tự — hàm SQL kiểm)
router.put('/:id/ngay-giao', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ngay_giao: NgayDb }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_ngay_giao', { p_id: req.params.id, p_ngay: p.data.ngay_giao });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 470: lưu ngày + giờ lấy hàng một lần (nút Lưu); đổi lịch đã hẹn bắt lý do — hàm SQL kiểm, báo cả đội, gộp tin
router.put('/:id/lich-giao', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ngay_giao: NgayDb.nullable(), gio_giao: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Giờ không hợp lệ').nullable(),
    ly_do: z.string().trim().max(500, 'Lý do tối đa 500 ký tự').optional() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_lich_giao', { p_id: req.params.id, p_ngay: p.data.ngay_giao, p_gio: p.data.gio_giao, p_ly_do: p.data.ly_do || null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 495–497 (Lắp đặt): tình hình thẻ, nghiệm thu khi còn việc mở, giao không thành, sự cố chờ xưởng, giờ lắp của đội, địa chỉ lắp / số đo / mã màu.
//   Quyền và luật do hàm SQL quyết; ở đây chỉ kiểm hình dạng.
async function rpcJson(req, res, ten, thamSo) {
  const { data, error } = await req.db.rpc(ten, thamSo);
  if (error) return traLoi(res, error);
  res.json(data ?? { ok: true });
}
const Gio = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Giờ không hợp lệ');
router.get('/:id/tinh-hinh-lap', (req, res) => id404(req, res) || rpcJson(req, res, 'tinh_hinh_lap', { p_the: req.params.id }));
router.get('/:id/su-co-cho-xuong', (req, res) => id404(req, res) || rpcJson(req, res, 'su_co_cho_xuong', { p_sx: req.params.id }));
router.get('/:id/thong-tin-lap', (req, res) => id404(req, res) || rpcJson(req, res, 'thong_tin_lap', { p_the: req.params.id }));
// 536: cờ cọc của thẻ Sản xuất cùng công ty với deal — 'da_thu' | 'chua_thu' | null (khác công ty / chưa có đợt), không số tiền
router.get('/:id/coc', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('coc_the_sx', { p_sx: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ coc: data ?? null });
});
router.post('/:id/nghiem-thu', (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ buoc_id: Uuid, ly_do: z.string().trim().min(10, 'Ghi lý do (ít nhất 10 ký tự)').max(500, 'Lý do tối đa 500 ký tự') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return rpcJson(req, res, 'nghiem_thu_co_ly_do', { p_id: req.params.id, p_buoc: p.data.buoc_id, p_ly_do: p.data.ly_do });
});
router.post('/:id/giao-khong-thanh', (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ hang_ve: z.enum(['xuong', 'kho_doi'], { message: 'Chọn hàng về đâu' }), ly_do: LyDo, ngay_moi: NgayDb.nullish() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return rpcJson(req, res, 'giao_khong_thanh', { p_the: req.params.id, p_hang_ve: p.data.hang_ve, p_ly_do: p.data.ly_do, p_ngay_moi: p.data.ngay_moi || null });
});
router.put('/:id/gio-lap', (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ gio_lap: Gio.nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return rpcJson(req, res, 'dat_gio_lap_the', { p_the: req.params.id, p_gio: p.data.gio_lap });
});
router.put('/:id/thong-tin-lap', (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({
    dia_chi_lap: z.string().trim().max(500, 'Địa chỉ lắp tối đa 500 ký tự').nullable().optional(),
    so_do: z.string().trim().max(1000, 'Số đo tối đa 1000 ký tự').nullable().optional(),
    ma_mau: z.string().trim().max(300, 'Mã màu tối đa 300 ký tự').nullable().optional(),
    ly_do: z.string().trim().max(500, 'Lý do tối đa 500 ký tự').optional(),
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { ly_do: ly, ...du } = p.data;
  if (!Object.keys(du).length) return res.status(400).json({ loi: 'Chưa có gì để lưu' });
  return rpcJson(req, res, 'dat_thong_tin_lap', { p_deal: req.params.id, p_du_lieu: du, p_ly_do: ly || null });
});
// 299: tab Thu mua của deal — danh sách cần mua phân tích từ dòng hàng / báo giá (phụ kiện, đá, kính, thiết bị) + trạng thái yêu cầu;
//   gửi mua sớm (chưa bàn giao xưởng) các dòng đã chọn, bắt lý do — quyền do hàm SQL quyết
router.get('/:id/du-kien-mua', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('du_kien_mua', { p_deal: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/:id/gui-mua-som', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ dong_ids: z.array(Uuid).min(1, 'Chưa chọn dòng nào').max(200), ly_do: LyDo }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('gui_mua_som', { p_deal: req.params.id, p_dong: p.data.dong_ids, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.status(201).json({ so: data });
});
// 298: giờ lấy hàng trên thẻ Lắp đặt (null = bỏ giờ); SĐT khách của lệnh lắp — mỗi lần xem ghi nhật ký (đội lắp không thấy SĐT trong mô tả)
router.put('/:id/gio-giao', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ gio_giao: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Giờ không hợp lệ').nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_gio_giao', { p_id: req.params.id, p_gio: p.data.gio_giao });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.get('/:id/sdt-khach', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('xem_sdt_lenh_lap', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ sdt: data });
});
// 274: thông tin lệnh (deal, Sale, đơn gốc, lắp đặt, đơn con); đơn phát sinh / đặt xưởng khác từ thẻ Sản xuất
router.get('/:id/lenh', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('thong_tin_lenh', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.get('/:id/xuong-khac', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('ds_xuong_khac', { p_sx: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/:id/sx-con', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({
    kieu: z.enum(['phat_sinh', 'xuong_khac'], { message: 'Kiểu không hợp lệ' }),
    cong_ty_id: Uuid.nullish(),
    tieu_de: z.string().trim().max(300, 'Tên tối đa 300 ký tự').nullish(),
    ghi_chu: z.string().trim().max(1000, 'Ghi chú tối đa 1000 ký tự').nullish(),
    dong_ids: z.array(Uuid).max(500).nullish(),
    // 491: dòng hạng mục mới (không giá), ngày lắp lần 2 + hạn xưởng xong riêng
    dong: z.array(z.object({ ten: z.string().trim().min(1, 'Nhập tên hạng mục').max(255), so_luong: z.number().positive('Số lượng phải > 0').max(1e9).optional(),
      don_vi: z.string().trim().max(30).nullish(), quy_cach: z.string().trim().max(200).nullish(), mau_vat_lieu: z.string().trim().max(100).nullish() }).strict()).max(50).nullish(),
    ngay_lap: NgayDb.nullish(),
    han_chot: NgayDb.nullish(),
  }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { kieu, ...du } = p.data;
  const { data, error } = await req.db.rpc('tao_sx_con', { p_sx: req.params.id, p_kieu: kieu,
    p_du_lieu: Object.fromEntries(Object.entries(du).filter(([, v]) => v != null && v !== '' && !(Array.isArray(v) && !v.length))) });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});
// 279: giờ lắp + số ngày lắp (đặt ở deal, thẻ SX / LĐ nhận theo, lịch hẹn dời theo)
router.put('/:id/lich-lap', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ gio_lap: z.string().regex(/^\d{2}:\d{2}$/, 'Giờ lắp không hợp lệ').nullable(),
    so_ngay_lap: z.number().int().min(1, 'Số ngày lắp 1–30').max(30, 'Số ngày lắp 1–30').nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_lich_lap', { p_id: req.params.id, p_gio: p.data.gio_lap, p_so_ngay: p.data.so_ngay_lap });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 272: ngày xưởng dự kiến xong (trang Kế hoạch sản xuất); null = bỏ xếp. 603: đổi ngày đã xếp phải có lý do (hàm SQL bắt), Sale được báo
router.put('/:id/ngay-xong', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ngay: NgayDb.nullable(), ly_do: z.string().max(500).optional() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('xep_ngay_xong', { p_id: req.params.id, p_ngay: p.data.ngay, p_ly_do: p.data.ly_do ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.get('/:id/cong', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('trang_thai_cong', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/:id/ghi-de-cong', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ buoc_id: Uuid, ly_do: z.string().trim().min(10, 'Ghi lý do ghi đè (ít nhất 10 ký tự)').max(500) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('ghi_de_cong_giao', { p_id: req.params.id, p_buoc: p.data.buoc_id, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 505–506: nhãn "Tạm dừng" / "Chưa qua cổng" của các thẻ (Kanban) — { id: cảnh báo }, chỉ thẻ người gọi xem được
router.post('/canh-bao', (req, res) => {
  const p = z.object({ ids: z.array(Uuid).max(500) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return rpcJson(req, res, 'canh_bao_lenh', { p_ids: p.data.ids });
});
// 505: tạm dừng / mở lại lệnh ở deal (thẻ Sản xuất / Lắp đặt cùng công ty khoá theo)
router.post('/:id/tam-dung', (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ly_do: z.enum(['cho_coc', 'khach_hoan', 'bot', 'huy'], { message: 'Chọn lý do tạm dừng' }),
    ghi_chu: z.string().trim().max(500, 'Ghi chú tối đa 500 ký tự').nullish() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return rpcJson(req, res, 'tam_dung_lenh', { p_deal: req.params.id, p_ly_do: p.data.ly_do, p_ghi_chu: p.data.ghi_chu || null });
});
router.post('/:id/mo-lai', (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ly_do: LyDo }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  return rpcJson(req, res, 'mo_lai_lenh', { p_deal: req.params.id, p_ly_do: p.data.ly_do });
});
// 264: yêu cầu vật tư của thẻ Sản xuất (quyền sửa thẻ tạo; xem thẻ thì đọc) — xử lý mua ở /api/thu-mua
router.get('/:id/vat-tu', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('ds_yeu_cau_vat_tu', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
// 268: phân tích hạng mục (báo giá / đơn hàng đã chụp khi bàn giao) → yêu cầu mua phụ kiện / đá chưa có (không tạo trùng)
router.post('/:id/vat-tu/tu-bao-gia', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('yc_mua_tu_hang_muc', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ so: data });
});
router.post('/:id/vat-tu', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ ds: z.array(z.object({ hang_hoa_id: Uuid.nullish(), ten: z.string().trim().max(300).nullish(), don_vi: z.string().trim().max(30).nullish(),
    so_luong: z.number({ invalid_type_error: 'Số lượng phải là số' }).positive('Số lượng phải > 0').max(1e9), can_ngay: NgayDb.nullish(),
    ghi_chu: z.string().trim().max(1000).nullish() }).strict().refine((x) => x.hang_hoa_id || x.ten, 'Chọn hàng hoá hoặc nhập tên vật tư')).min(1).max(50) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('tao_yeu_cau_vat_tu', { p_ban_ghi: req.params.id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.status(201).json({ so: data });
});
router.post('/:id/tiep-nhan', async (req, res) => {
  if (id404(req, res)) return;
  const { error } = await req.db.rpc('tiep_nhan_the', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
// 567: người quản lý thẻ Sản xuất đổi xưởng / phân loại (kể cả sau tiếp nhận) — lựa chọn, rồi đổi; null = giữ. Quyền do hàm SQL quyết.
router.get('/:id/doi-xuong', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('lua_chon_doi_xuong', { p_the: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
const DoiXuong = z.object({
  cong_ty_id: Uuid.nullish(),
  phan_loai: z.string().trim().min(1).max(100).nullish(),
  ly_do: z.string({ required_error: 'Ghi lý do đổi' }).trim().min(3, 'Ghi lý do đổi').max(500),
}).strict();
router.post('/:id/doi-xuong', async (req, res) => {
  if (id404(req, res)) return;
  const p = DoiXuong.safeParse(req.body || {});
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('doi_xuong_the_sx', { p_the: req.params.id, p_cong_ty: p.data.cong_ty_id ?? null,
    p_phan_loai: p.data.phan_loai ?? null, p_ly_do: p.data.ly_do });
  if (error) return traLoi(res, error);
  res.json({ id: data });
});
// 491: màu / mã vật liệu của một hạng mục thẻ Sản xuất / Lắp đặt (id dòng); trống = xoá
router.put('/hang-muc/:id/mau', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ mau_vat_lieu: z.string().trim().max(100, 'Màu / mã vật liệu tối đa 100 ký tự').nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('sua_mau_hang_muc', { p_dong: req.params.id, p_mau: p.data.mau_vat_lieu });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.get('/:id/hang-muc', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('ds_hang_muc', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.post('/:id/chuyen-buoc', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ buoc_id: Uuid, ly_do: z.string().trim().max(500).optional() }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('chuyen_buoc', { p_id: req.params.id, p_buoc: p.data.buoc_id, p_ly_do: p.data.ly_do ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const NoiDungBl = z.string().trim().min(1, 'Nhập nội dung').max(5000);
const KetQuaBl = z.string().trim().max(500, 'Kết quả tối đa 500 ký tự').nullish();
router.post('/:id/binh-luan', async (req, res) => {
  if (id404(req, res)) return;
  // nhac: id người được @nhắc (188) — hàm SQL bỏ người không xem được thẻ rồi gửi thông báo
  // 225: loai / ket_qua = hoạt động (gọi điện, gặp mặt…); tep = id tệp đã tải qua POST /:id/tep (hàm SQL chỉ giữ tệp của thẻ này);
  //      tat_ca = có "@Tất cả" → nhắc phụ trách + người tham gia
  const p = z.object({
    noi_dung: NoiDungBl, nhac: z.array(Uuid).max(20).default([]),
    loai: z.enum(['ghi_chu', 'goi_dien', 'gap_mat', 'email', 'zalo', 'bao_gia']).default('ghi_chu'), ket_qua: KetQuaBl,
    tep: z.array(Uuid).max(10, 'Mỗi bình luận tối đa 10 tệp').default([]), tat_ca: z.boolean().default(false),
  }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('binh_luan_ban_ghi', { p_id: req.params.id, p_noi_dung: p.data.noi_dung, p_nhac: p.data.nhac,
    p_loai: p.data.loai, p_ket_qua: p.data.ket_qua ?? null, p_tep: p.data.tep, p_tat_ca: p.data.tat_ca });
  if (error) return traLoi(res, error);
  res.status(201).json({ ok: true });
});

// Sửa / xoá bình luận (225): hàm SQL chỉ cho người viết còn xem được thẻ. ket_qua bỏ trống = xoá kết quả.
router.patch('/:id/binh-luan/:bl', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ noi_dung: NoiDungBl, ket_qua: KetQuaBl }).strict().safeParse(req.body);
  if (!Uuid.safeParse(req.params.bl).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('sua_binh_luan_ban_ghi', { p_id: req.params.bl, p_noi_dung: p.data.noi_dung, p_ket_qua: p.data.ket_qua ?? null });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});
router.delete('/:id/binh-luan/:bl', async (req, res) => {
  if (id404(req, res)) return;
  if (!Uuid.safeParse(req.params.bl).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const { error } = await req.db.rpc('xoa_binh_luan_ban_ghi', { p_id: req.params.bl });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Gợi ý khi gõ @ trong bình luận (188): người cùng công ty xem được thẻ, trừ mình
router.get('/:id/nguoi-nhac', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('nguoi_nhac_ban_ghi', { p_id: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

router.put('/:id/nguoi', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ nguoi: z.array(Uuid).max(50) }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_nguoi_ban_ghi', { p_id: req.params.id, p_nguoi: p.data.nguoi });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// 249: thành viên thẻ kèm vai (Chịu trách nhiệm / Tham gia / Giám sát / Xem) — thêm nhiều người, đổi vai, bỏ người
const VaiThe = z.enum(['chiu_trach_nhiem', 'tham_gia', 'giam_sat', 'theo_doi'], { message: 'Vai thành viên không hợp lệ' });
router.put('/:id/thanh-vien', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ them: z.array(z.object({ nhan_vien_id: Uuid, vai: VaiThe }).strict()).max(50, 'Tối đa 50 người một lần').default([]),
    bo: z.array(Uuid).max(50).default([]) }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_thanh_vien_the', { p_id: req.params.id, p_them: p.data.them, p_bo: p.data.bo });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Trường tự thêm (075) + nhãn (076) ──
router.put('/:id/truong', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ truong: GiaTriTruong }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_truong_ban_ghi', { p_id: req.params.id, p_truong: p.data.truong });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Id nhãn đang gắn thẻ (RLS ban_ghi_nhan: xem được thẻ thì xem được).
router.get('/:id/nhan', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.from('ban_ghi_nhan').select('nhan_id').eq('ban_ghi_id', req.params.id);
  if (error) return traLoi(res, error);
  res.json(data.map((x) => x.nhan_id));
});

router.put('/:id/nhan', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ nhan: z.array(Uuid).max(20, 'Tối đa 20 nhãn mỗi thẻ') }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('dat_nhan_ban_ghi', { p_id: req.params.id, p_nhan: p.data.nhan });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// ── Khối Khách + Hội thoại (029, 030) ──
// Khách của thẻ (RLS doi_tac: xem được thẻ gắn khách thì xem được khách) + định danh kênh.
router.get('/:id/khach', async (req, res) => {
  if (id404(req, res)) return;
  const b = await req.db.from('ban_ghi').select('doi_tac_id').eq('id', req.params.id).maybeSingle();
  if (b.error) return traLoi(res, b.error);
  if (!b.data) return res.status(404).json({ loi: 'Không tìm thấy' });
  if (!b.data.doi_tac_id) return res.json(null);
  const { data, error } = await req.db.from('doi_tac')
    .select('id, cong_ty_id, loai, ten, sdt, email, dia_chi, ghi_chu, ma_so_thue, ten_cong_ty, nguon, tao_luc, trung_voi_doi_tac_id, an_danh_luc, kenh:doi_tac_kenh(kenh, ten_hien_thi)')
    .eq('id', b.data.doi_tac_id).maybeSingle();
  if (error) return traLoi(res, error);
  res.json(data);
});

// cùng hình dạng với PATCH /khach-hang/:id: thêm tên công ty + MST (190), nguồn (210)
const KhachSua = Khach.partial().strict();

router.patch('/:id/khach', async (req, res) => {
  if (id404(req, res)) return;
  const p = KhachSua.safeParse(req.body);
  if (!p.success || !Object.keys(p.data).length) return res.status(400).json({ loi: loiDau(p) });
  const b = await req.db.from('ban_ghi').select('cong_ty_id, doi_tac_id').eq('id', req.params.id).maybeSingle();
  if (b.error) return traLoi(res, b.error);
  if (!b.data?.doi_tac_id) return res.status(404).json({ loi: 'Thẻ chưa gắn khách' });
  const { error } = await req.db.rpc('luu_doi_tac', { p_cong_ty: b.data.cong_ty_id, p_id: b.data.doi_tac_id, p_du_lieu: p.data });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Lịch sử thẻ kèm tiêu đề / mô tả cũ, mới (584, PII-3): nhật ký chung (nhat_ky) không còn giá trị này; DB chỉ trả cho người xem được thẻ.
router.get('/:id/lich-su', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('lich_su_ban_ghi', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json({ du_lieu: data });
});

// ── Chuyển lead Marketing chung → CRM của công ty (031) ──
router.get('/:id/cong-ty-nhan-lead', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('cong_ty_nhan_lead', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});
router.post('/:id/chuyen-cong-ty', async (req, res) => {
  if (id404(req, res)) return;
  const p = z.object({ cong_ty_id: Uuid }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Chọn công ty nhận' });
  const { data, error } = await req.db.rpc('chuyen_lead_cong_ty', { p_ban_ghi: req.params.id, p_cong_ty: p.data.cong_ty_id });
  if (error) return traLoi(res, error);
  res.status(201).json({ id: data });
});

// Tin nhắn với khách mà người hỏi xem được (theo thẻ của từng tin), cũ → mới.
router.get('/:id/hoi-thoai', async (req, res) => {
  if (id404(req, res)) return;
  const { data, error } = await req.db.rpc('hoi_thoai_cua_the', { p_ban_ghi: req.params.id });
  if (error) return traLoi(res, error);
  res.json(data);
});

module.exports = router;
