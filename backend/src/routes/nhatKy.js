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
  // đếm ước tính: đếm chính xác hơn 1 triệu dòng qua RLS mất ~8 giây (chạm statement timeout → 500); giao diện ghi "số ước tính"
  let q = req.db.from('nhat_ky').select('id, luc, nguoi, bang, hanh_dong, truoc, sau, ly_do, nhan_vien_id, cong_ty_id', { count: 'estimated' });
  if (p.data.loai === 'thay_doi') q = q.in('hanh_dong', ['INSERT', 'UPDATE', 'DELETE']);
  else if (p.data.loai) q = q.eq(...LOAI[p.data.loai]);
  const { data, error, count } = await q.order('luc', { ascending: false }).range((trang - 1) * SO, trang * SO - 1);
  if (error) return traLoi(res, error);
  res.json({ du_lieu: await ganTen(req.db, data), tong: count, trang, so_dong: SO });
});

// ── Nhật ký tiền (050) và nhật ký cá nhân (579): chỉ quản trị hệ sinh thái; RLS của bảng cũng chặn, đây là cổng thứ hai + trả 403 rõ ràng ──
// Số tài khoản trong nhat_ky_tien đã che còn 4 số cuối LÚC GHI (trigger 050); route chỉ đọc, không mở thêm.
const LocNk = z.object({
  nhan_vien_id: Uuid.optional(),
  trang: z.coerce.number().int().min(1).max(10000).optional(),
  so_dong: z.coerce.number().int().refine((n) => [10, 20, 50, 100].includes(n)).optional(),
});

async function docNhatKyRieng(req, res, bang, cot, ganNguoi) {
  const p = LocNk.safeParse(req.query);
  if (!p.success) return res.status(400).json({ loi: 'Bộ lọc không hợp lệ' });
  const qt = await req.db.rpc('hst_toi_quan_tri');
  if (qt.error) return traLoi(res, qt.error);
  if (!(qt.data || []).length) return res.status(403).json({ loi: 'Chỉ quản trị hệ sinh thái' });
  const trang = p.data.trang || 1; const soDong = p.data.so_dong || 20;
  let q = req.db.from(bang).select(cot, { count: 'exact' });
  if (p.data.nhan_vien_id) q = q.eq('nhan_vien_id', p.data.nhan_vien_id);
  const { data, error, count } = await q.order('luc', { ascending: false }).order('id', { ascending: false }).range((trang - 1) * soDong, trang * soDong - 1);
  if (error) return traLoi(res, error);
  const ids = [...new Set(data.flatMap((r) => [r.nhan_vien_id, ganNguoi && r.nguoi_nv]).filter(Boolean))];
  const nv = ids.length ? await req.db.from('nhan_vien').select('id, ho_ten, ma_nv').in('id', ids) : { data: [] };
  if (nv.error) return traLoi(res, nv.error);
  const ten = Object.fromEntries(nv.data.map((r) => [r.id, `${r.ho_ten} (${r.ma_nv})`]));
  const du_lieu = data.map(({ nguoi: _n, ...r }) => ({ ...r, doi_tuong: ten[r.nhan_vien_id] || null, ...(ganNguoi ? { nguoi_sua: r.nguoi_nv ? ten[r.nguoi_nv] || 'Người dùng khác' : 'Hệ thống' } : {}) }));
  res.json({ du_lieu, tong: count, trang, so_dong: soDong });
}
router.get('/nhat-ky/tien', (req, res) => docNhatKyRieng(req, res, 'nhat_ky_tien', 'id, cong_ty_id, nhan_vien_id, bang, ban_ghi_id, cot, truoc, sau, nguoi, nguoi_nv, luc', true));
router.get('/nhat-ky/ca-nhan', (req, res) => docNhatKyRieng(req, res, 'nhat_ky_ca_nhan', 'id, nhat_ky_id, nhan_vien_id, luc, truoc, sau', false));

// T-454 K7: yêu cầu ghi của chính mình (cửa ghi chuẩn) — trần 25 / tối đa 100, con trỏ next = { sau_luc, sau_id }.
router.get('/yeu-cau-cua-toi', async (req, res) => {
  const q = z.object({ gioi_han: z.coerce.number().int().min(1).max(100).default(25), sau_luc: z.string().datetime({ offset: true }).optional(),
    sau_id: z.string().uuid().optional() }).safeParse(req.query);
  if (!q.success) return res.status(400).json({ loi: 'Dữ liệu không hợp lệ', ma: 'KHONG_HOP_LE' });
  const { data, error } = await req.db.rpc('yeu_cau_cua_toi', { p_gioi_han: q.data.gioi_han, p_sau_luc: q.data.sau_luc ?? null, p_sau_id: q.data.sau_id ?? null });
  if (error) return traLoi(res, error);
  res.json(data);
});

const demTheo = (ds, khoa) => Object.entries(ds.reduce((m, x) => { const k = khoa(x); m[k] = (m[k] || 0) + 1; return m; }, {})).map(([ten, so]) => ({ ten, so }));
const ngayVn = (d) => new Date(d).toLocaleDateString('sv-SE', { timeZone: 'Asia/Ho_Chi_Minh' });
// đủ 14 ngày, kể cả ngày không ai đăng nhập (0)
function dangNhap14(ds, homNay) {
  const dem = demTheo(ds, (x) => ngayVn(x.luc)); const m = Object.fromEntries(dem.map((x) => [x.ten, x.so]));
  return Array.from({ length: 14 }, (_, i) => { const n = ngayVn(homNay.getTime() - (13 - i) * 864e5); return { ngay: n, so: m[n] || 0 }; });
}

router.get('/tong-quan', async (req, res) => {
  const ct = Uuid.safeParse(req.query.cong_ty_id);
  if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
  const db = req.db; const c = ct.data;
  const homNay = new Date(); homNay.setHours(0, 0, 0, 0);
  const dem = (bang, fn) => fn(db.from(bang).select('*', { count: 'exact', head: true }));
  // Vòng 6 G1: người không có nhat_ky.xem ở công ty này → RLS gọi hàm quyền trên MỌI dòng nhật ký, quá 8 giây (statement timeout) → 500.
  // Giao diện chỉ hiện các ô nhật ký khi coQuyen('nhat_ky.xem') của công ty, nên không hỏi CSDL những ô đó.
  // Không chờ nối đuôi (mỗi chặng chờ là một vòng mạng tới Supabase): câu hỏi quyền chạy cùng lúc với các câu không phải nhật ký,
  // chỉ các câu nhật ký chờ nó; tên người nối ngay sau 8 dòng mới nhất; đếm vai trò nối ngay sau câu công ty.
  const quyen = Promise.resolve(db.rpc('co_quyen', { p_cong_ty: c, p_quyen: 'nhat_ky.xem' }));
  const nk0 = (fn) => quyen.then((q) => (q.error ? q : q.data ? fn() : { count: 0, data: [] }));
  const r = await Promise.all([
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).neq('trang_thai', 'nghi_viec')),
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).eq('trang_thai', 'thu_viec')),
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).eq('trang_thai', 'nghi_viec')),
    dem('v_nhan_vien', (q) => q.eq('cong_ty_id', c).neq('trang_thai', 'nghi_viec').eq('co_tai_khoan', true)),
    dem('phong_ban', (q) => q.eq('cong_ty_id', c).eq('dang_hoat_dong', true)),
    dem('khu_vuc', (q) => q.eq('cong_ty_id', c).eq('dang_hoat_dong', true)),
    dem('chuc_danh', (q) => q.eq('cong_ty_id', c).eq('dang_hoat_dong', true)),
    nk0(() => dem('nhat_ky', (x) => x.eq('hanh_dong', 'DANG_NHAP').gte('luc', homNay.toISOString()))),
    nk0(() => dem('nhat_ky', (x) => x.eq('hanh_dong', 'DANG_NHAP_SAI').gte('luc', homNay.toISOString()))),
    nk0(() => db.from('nhat_ky').select('id, luc, nguoi, bang, hanh_dong, truoc, sau, ly_do, nhan_vien_id').order('luc', { ascending: false }).limit(8))
      .then(async (x) => (x.error ? x : { data: await ganTen(db, x.data) })),
    Promise.resolve(db.from('cong_ty').select('he_sinh_thai_id').eq('id', c).maybeSingle())
      .then((x) => (x.error ? x : x.data ? db.from('vai_tro').select('ma', { count: 'exact', head: true }).eq('he_sinh_thai_id', x.data.he_sinh_thai_id) : { count: 0 })),
    db.from('v_nhan_vien').select('phong_ban').eq('cong_ty_id', c).neq('trang_thai', 'nghi_viec'),
    // shortcut: đếm theo ngày ở Node (≤ vài nghìn dòng / 14 ngày với ~100 người); lớn hơn thì chuyển sang hàm SQL group by
    nk0(() => db.from('nhat_ky').select('luc').eq('hanh_dong', 'DANG_NHAP').gte('luc', new Date(homNay.getTime() - 13 * 864e5).toISOString()).limit(5000)),
  ]);
  const loi = r.find((x) => x.error)?.error;
  if (loi) return traLoi(res, loi);
  const [dangLam, thuViec, nghi, coTk, pb, kv, cd, dangNhap, dangNhapSai, nk, vt, nvPb, dn14] = r;
  res.json({
    nhan_su: { dang_lam: dangLam.count, thu_viec: thuViec.count, nghi_viec: nghi.count, co_tai_khoan: coTk.count },
    to_chuc: { phong_ban: pb.count, khu_vuc: kv.count, chuc_danh: cd.count, vai_tro: vt.count },
    // RLS lọc theo quyền nhat_ky.xem: người không có quyền nhận 0 — giao diện tự ẩn ô này theo coQuyen
    dang_nhap_hom_nay: dangNhap.count,
    dang_nhap_sai_hom_nay: dangNhapSai.count,
    hoat_dong: nk.data,
    theo_phong_ban: demTheo(nvPb.data, (x) => x.phong_ban || 'Chưa xếp phòng').sort((a, b) => b.so - a.so),
    dang_nhap_14_ngay: dangNhap14(dn14.data, homNay),
  });
});

module.exports = router;
