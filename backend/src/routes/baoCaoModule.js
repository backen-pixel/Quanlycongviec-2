/**
 * Báo cáo module theo kỳ (migration 053, CRM dùng trước) + báo cáo quản trị (160). Mọi kiểm quyền / phạm vi nằm trong hàm SQL;
 * route chỉ kiểm hình dạng dữ liệu.
 *   GET /?cong_ty_id&module_id&tu&den            tổng, theo người / khu vực / nguồn / giai đoạn (ma_chuan) / ngày (≤ 366 ngày, DB chặn)
 *   GET /nhan-vien?cong_ty_id&module_id&tu&den   mỗi người: lead nhận, chuyển Deal / Khách, chốt, thua, giá trị, tỉ lệ
 *   GET /khu-vuc?cong_ty_id&module_id&tu&den     như /nhan-vien nhưng mỗi khu vực của thẻ một dòng (200, drill Tổng quan tổ chức)
 *   GET /the?…&chi_so&nguoi&khu_vuc              thẻ của một ô (drill); nguoi = id nhân viên | 'chua_giao', khu_vuc = id | 'chua_co'; bỏ trống = mọi
 *   GET /to-chuc?module_id&tu&den                mọi công ty trong HST người xem được xem module
 *   GET /rui-ro?cong_ty_id&module_id&dung_ngay&sap&gia_tri_tu   thẻ đứng lâu, deal sắp hạn, chưa giao, chưa liên hệ
 */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();
const Ngay = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Ngày dạng YYYY-MM-DD');
const Ky = z.object({ cong_ty_id: Uuid, module_id: Uuid, tu: Ngay, den: Ngay });
const ChiSo = z.enum(['lead_nhan', 'chuyen_deal', 'chuyen_khach', 'chot', 'thua', 'dang_mo', 'len_deal', 'len_khach']);
const Drill = Ky.extend({ chi_so: ChiSo, nguoi: z.union([Uuid, z.literal('chua_giao')]).optional(), khu_vuc: z.union([Uuid, z.literal('chua_co')]).optional() });
const ToChuc = Ky.omit({ cong_ty_id: true });
const RuiRo = z.object({
  cong_ty_id: Uuid, module_id: Uuid,
  dung_ngay: z.coerce.number().int().min(1).max(365).default(14),
  sap: z.coerce.number().int().min(0).max(60).default(3),
  gia_tri_tu: z.coerce.number().min(0).max(1e15).default(0),
});

/** Kiểm query bằng schema rồi gọi RPC với tham số do `thamSo` dựng. */
const goi = (schema, ham, thamSo) => async (req, res) => {
  const p = schema.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0]?.message || 'Dữ liệu không hợp lệ' });
  const { data, error } = await req.db.rpc(ham, thamSo(p.data));
  if (error) return traLoi(res, error);
  res.json(data);
};
const ky = (q) => ({ p_cong_ty: q.cong_ty_id, p_module: q.module_id, p_tu: q.tu, p_den: q.den });

router.get('/', goi(Ky, 'bao_cao_module', ky));
router.get('/nhan-vien', goi(Ky, 'bao_cao_nhan_vien', ky));
router.get('/khu-vuc', goi(Ky, 'bao_cao_khu_vuc', ky));
router.get('/the', goi(Drill, 'bao_cao_ds_the', (q) => ({ ...ky(q), p_chi_so: q.chi_so, p_nguoi: q.nguoi ?? null, p_khu_vuc: q.khu_vuc ?? null })));
router.get('/to-chuc', goi(ToChuc, 'bao_cao_to_chuc', (q) => ({ p_module: q.module_id, p_tu: q.tu, p_den: q.den })));
router.get('/rui-ro', goi(RuiRo, 'bao_cao_rui_ro', (q) => ({
  p_cong_ty: q.cong_ty_id, p_module: q.module_id, p_dung_ngay: q.dung_ngay, p_sap: q.sap, p_gia_tri_tu: q.gia_tri_tu,
})));

module.exports = router;
