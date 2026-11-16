/** Nhật ký kiểm toán + tổng quan (App Hub). Mọi số đều đếm thật trong phạm vi RLS cho phép thấy. */
const express = require('express');
const { z } = require('zod');
const { traLoi } = require('../helpers/loiSupabase');

const router = express.Router();
const Uuid = z.string().uuid();

/** nhat_ky.nguoi (id tài khoản) → họ tên; nhan_vien_id → họ tên người bị tác động. */
async function ganTen(db, dong) {
  const auth = [...new Set(dong.map((r) => r.nguoi).filter(Boolean))];
  const nv = [...new Set(dong.map((r) => r.nhan_vien_id).filter(Boolean))];
  const [a, b] = await Promise.all([
    auth.length ? db.from('nhan_vien').select('auth_user_id, ho_ten').in('auth_user_id', auth) : { data: [] },
    nv.length ? db.from('nhan_vien').select('id, ho_ten, ma_nv').in('id', nv) : { data: [] },
  ]);
  const tenAuth = Object.fromEntries((a.data || []).map((r) => [r.auth_user_id, r.ho_ten]));
  const tenNv = Object.fromEntries((b.data || []).map((r) => [r.id, `${r.ho_ten} (${r.ma_nv})`]));
  return dong.map(({ nguoi, ...r }) => ({ ...r, nguoi: nguoi ? tenAuth[nguoi] || 'Người dùng khác' : 'Hệ thống', doi_tuong: tenNv[r.nhan_vien_id] || null }));
}

const LOAI = { dang_nhap: ['hanh_dong', 'DANG_NHAP'], dang_nhap_sai: ['hanh_dong', 'DANG_NHAP_SAI'], xem: ['hanh_dong', 'XEM'], thay_doi: null };

router.get('/nhat-ky', async (req, res) => {
  const p = z.object({
    loai: z.enum(Object.keys(LOAI)).optional(), trang: z.coerce.number().int().min(1).max(1000).optional(),
    cong_ty_id: Uuid.optional(),
  }).safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  const trang = p.data.trang || 1; const SO = 30;
  let q = req.db.from('nhat_ky').select('id, luc, nguoi, bang, hanh_dong, truoc, sau, ly_do, nhan_vien_id, cong_ty_id', { count: 'exact' });
  if (p.data.loai === 'thay_doi') q = q.in('hanh_dong', ['INSERT', 'UPDATE', 'DELETE']);
  else if (p.data.loai) q = q.eq(...LOAI[p.data.loai]);
  const { data, error, count } = await q.order('luc', { ascending: false }).range((trang - 1) * SO, trang * SO - 1);
  if (error) return traLoi(res, error);
  res.json({ du_lieu: await ganTen(req.db, data), tong: count, trang, so_dong: SO });
});

router.get('/tong-quan', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const db = req.db; const c = ct.data;
  const homNay = new Date(); homNay.setHours(0, 0, 0, 0);
  const dem = (bang, fn) => fn(db.from(bang).select('*', { count: 'exact', head: true }));
  const r = await Promise.all([
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).neq('trang_thai', 'nghi_viec')),
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).eq('trang_thai', 'thu_viec')),
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).eq('trang_thai', 'nghi_viec')),
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).neq('trang_thai', 'nghi_viec').eq('co_tai_khoan', true)),
    dem('phong_ban', (q) => q.eq('cong_ty_id', c).eq('dang_hoat_dong', true)),
    dem('khu_vuc', (q) => q.eq('cong_ty_id', c).eq('dang_hoat_dong', true)),
    dem('chuc_danh', (q) => q.eq('cong_ty_id', c).eq('dang_hoat_dong', true)),
    dem('nhat_ky', (q) => q.eq('hanh_dong', 'DANG_NHAP').gte('luc', homNay.toISOString())),
    dem('nhat_ky', (q) => q.eq('hanh_dong', 'DANG_NHAP_SAI').gte('luc', homNay.toISOString())),
    db.from('nhat_ky').select('id, luc, nguoi, bang, hanh_dong, truoc, sau, ly_do, nhan_vien_id').order('luc', { ascending: false }).limit(8),
    db.from('cong_ty').select('he_sinh_thai_id').eq('id', c).maybeSingle(),
  ]);
  const loi = r.find((x) => x.error)?.error;
  if (loi) return traLoi(res, loi);
  const [dangLam, thuViec, nghi, coTk, pb, kv, cd, dangNhap, dangNhapSai, nk, ctRow] = r;
  const vt = ctRow.data ? await db.from('vai_tro').select('ma', { count: 'exact', head: true }).eq('he_sinh_thai_id', ctRow.data.he_sinh_thai_id) : { count: 0 };
  res.json({
    nhan_su: { dang_lam: dangLam.count, thu_viec: thuViec.count, nghi_viec: nghi.count, co_tai_khoan: coTk.count },
    to_chuc: { phong_ban: pb.count, khu_vuc: kv.count, chuc_danh: cd.count, vai_tro: vt.count },
    // RLS lọc theo quyền nhat_ky.xem: người không có quyền nhận 0 — giao diện tự ẩn ô này theo coQuyen
    dang_nhap_hom_nay: dangNhap.count,
    dang_nhap_sai_hom_nay: dangNhapSai.count,
    hoat_dong: await ganTen(db, nk.data),
  });
});

module.exports = router;
