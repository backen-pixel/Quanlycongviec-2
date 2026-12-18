/**
 * Danh mục hàng hoá (065): hàng dùng chung cả HST (cong_ty_id null) + hàng riêng của công ty đang xem.
 * Đọc: RLS (602: cột gia_von không select thẳng được — giá vốn chỉ qua cửa gia_von_hang_hoa, CSDL kiểm quyền). Ghi: RPC luu_hang_hoa (quản trị HST cho hàng chung; quyền hang_hoa.quan_ly cho hàng riêng). Ở đây chỉ kiểm hình dạng.
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');
const { taoCsv } = require('../helpers/csv');

const router = express.Router();
const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
const PhamVi = z.object({ he_sinh_thai_id: Uuid, cong_ty_id: Uuid });

async function layDs(req, res) {
  const p = PhamVi.safeParse(req.query);
  if (!p.success) { res.status(400).json({ loi: 'Thiếu hệ sinh thái hoặc công ty' }); return null; }
  const { data, error } = await req.db.from('hang_hoa')
    .select('id, cong_ty_id, ma, ten, don_vi, gia_ban, thue, quy_cach, quy_cach_ct, mo_ta, dang_dung, sua_luc, nhom:hang_hoa_nhom(id, ten, quy_cach_mau)')   // 563
    .eq('he_sinh_thai_id', p.data.he_sinh_thai_id).or(`cong_ty_id.is.null,cong_ty_id.eq.${p.data.cong_ty_id}`)
    .order('ma').limit(5000);
  if (error) { traLoi(res, error); return null; }
  // 602: giá vốn chỉ qua cửa gia_von_hang_hoa (crm.xem_nhay_cam / thu_mua.xem / hang_hoa.quan_ly); null / lỗi / sai hình dạng = không có quyền
  //   → không trả khoá gia_von (giao diện biết để không gửi gia_von khi lưu, máy chủ tự lấy giá vốn hàng hoá).
  const { data: von, error: loiVon } = await req.db.rpc('gia_von_hang_hoa', { p_hst: p.data.he_sinh_thai_id, p_cong_ty: p.data.cong_ty_id });
  if (loiVon) console.warn('gia_von_hang_hoa:', loiVon.code || loiVon.message);
  const coVon = !loiVon && von !== null && typeof von === 'object' && !Array.isArray(von);
  return { ds: coVon ? data.map((h) => ({ ...h, gia_von: von[h.id] ?? null })) : data, coVon };
}

router.get('/', async (req, res) => {
  const kq = await layDs(req, res);
  if (kq) res.json(kq.ds);
});

const COT_CSV = [['ma', 'Mã'], ['ten', 'Tên hàng'], ['nhom', 'Nhóm'], ['don_vi', 'Đơn vị'], ['gia_ban', 'Giá bán'],
  ['gia_von', 'Giá vốn'], ['thue', 'VAT %'], ['quy_cach', 'Quy cách'], ['mo_ta', 'Mô tả'], ['dang_dung', 'Đang dùng'], ['pham_vi', 'Phạm vi']];   // 252: VAT, quy cách
router.get('/csv', async (req, res) => {
  const kq = await layDs(req, res);
  if (!kq) return;
  const { ds, coVon } = kq;
  res.set('Content-Type', 'text/csv; charset=utf-8');
  res.set('Content-Disposition', 'attachment; filename="hang-hoa.csv"');
  res.send(taoCsv(coVon ? COT_CSV : COT_CSV.filter(([k]) => k !== 'gia_von'), ds.map((h) => ({ ...h, nhom: h.nhom?.ten, dang_dung: h.dang_dung ? 'Có' : 'Không',
    pham_vi: h.cong_ty_id ? 'Riêng công ty' : 'Dùng chung' }))));
});

// 563: giá trị quy cách theo mẫu {mã trường: chữ / số}; khuôn đầy đủ do CSDL kiểm (quy_cach_gt_hop_le, quy_cach_mau_hop_le).
const MaTruong = z.string().regex(/^[a-z0-9_]{1,30}$/, 'Mã trường chỉ gồm chữ thường không dấu, số, _ (tối đa 30)');
const GiaTriQc = z.record(MaTruong, z.union([z.string().max(100, 'Giá trị quy cách tối đa 100 ký tự'), z.number()]))
  .refine((o) => Object.keys(o).length <= 20, 'Tối đa 20 trường quy cách');
const MauQc = z.object({
  truong: z.array(z.object({
    ma: MaTruong,
    nhan: z.string().trim().min(1, 'Nhập nhãn trường').max(50, 'Nhãn tối đa 50 ký tự'),
    kieu: z.enum(['so', 'chon', 'chu']),
    don_vi: z.string().trim().max(20, 'Đơn vị tối đa 20 ký tự').nullish(),
    lua_chon: z.array(z.string().trim().min(1).max(100, 'Lựa chọn tối đa 100 ký tự')).max(50, 'Tối đa 50 lựa chọn').nullish(),
    cho_go_khac: z.boolean().optional(),
    bat_buoc: z.boolean().optional(),
  }).strict()).min(1, 'Mẫu cần ít nhất 1 trường').max(20, 'Tối đa 20 trường'),
  he_so: z.object({ kieu: z.enum(['cai', 'm_dai', 'm2']), a: MaTruong.nullish(), b: MaTruong.nullish() }).strict()
    .refine((h) => h.kieu === 'cai' || (h.a && (h.kieu !== 'm2' || h.b)), 'Chọn trường số đo để tính hệ số (m dài: trường A; m²: trường A và B)').optional(),
}).strict();

// 563: nhóm hàng kèm mẫu quy cách (chung + của công ty đang xem)
router.get('/nhom', async (req, res) => {
  const p = PhamVi.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu hệ sinh thái hoặc công ty' });
  const { data, error } = await req.db.from('hang_hoa_nhom').select('id, ten, cong_ty_id, quy_cach_mau')
    .eq('he_sinh_thai_id', p.data.he_sinh_thai_id).or(`cong_ty_id.is.null,cong_ty_id.eq.${p.data.cong_ty_id}`)
    .order('ten').limit(1000);
  if (error) return traLoi(res, error);
  res.json(data);
});

router.put('/nhom/:id/mau', async (req, res) => {
  if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
  const p = z.object({ mau: MauQc.nullable() }).strict().safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { error } = await req.db.rpc('luu_mau_quy_cach', { p_nhom: req.params.id, p_mau: p.data.mau });
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

const Dong = z.object({
  id: Uuid.optional(),
  ma: z.string().trim().regex(/^[A-Za-z0-9._/-]{1,50}$/, 'Mã hàng chỉ gồm chữ không dấu, số và . _ / - (tối đa 50)'),
  ten: z.string().trim().min(1, 'Nhập tên hàng').max(255),
  don_vi: z.string().trim().max(30).optional(),
  gia_ban: z.number().min(0, 'Giá bán không âm').max(1e14).optional(),
  gia_von: z.number().min(0, 'Giá vốn không âm').max(1e14).nullable().optional(),   // 258
  thue: z.number().min(0).max(100, 'VAT 0–100%').optional(),   // 252
  quy_cach: z.string().trim().max(200, 'Quy cách tối đa 200 ký tự').optional(),
  quy_cach_ct: GiaTriQc.nullable().optional(),   // 563: {} / null = bỏ giá trị mặc định
  nhom: z.string().trim().max(100).optional(),
  mo_ta: z.string().max(2000).optional(),
  dang_dung: z.boolean().optional(),
});
const Luu = z.object({ he_sinh_thai_id: Uuid, cong_ty_id: Uuid.nullable(), ds: z.array(Dong).min(1).max(2000, 'Mỗi lần tối đa 2000 dòng') });

router.put('/', async (req, res) => {
  const p = Luu.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: loiDau(p) });
  const { data, error } = await req.db.rpc('luu_hang_hoa', { p_hst: p.data.he_sinh_thai_id, p_cong_ty: p.data.cong_ty_id, p_ds: p.data.ds });
  if (error) return traLoi(res, error);
  res.json({ so_dong: data });
});

module.exports = router;
module.exports.GiaTriQc = GiaTriQc;
