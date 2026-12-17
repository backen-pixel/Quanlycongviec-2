const express = require('express');
const rateLimit = require('express-rate-limit');
const { z } = require('zod');
const config = require('../config');
const { supabaseMoi, supabaseCua, supabaseQuanTri } = require('../config/supabase');
const { canDangNhap, claims, loiTam } = require('../middleware/auth');
const { traLoi, traLoiQuyen } = require('../helpers/loiSupabase');
const { MatKhauManh } = require('../helpers/matKhau');

const router = express.Router();

// T-447 NODE-2: giới hạn các cửa hỏi mật khẩu. /doi-mat-khau đếm theo người đăng nhập (sau canDangNhap);
// /dat-lai-mat-khau (token trong body, chưa có req.user) đếm theo IP.
const nguong = (ten, mac) => Number(process.env[ten]) || mac;
const gioiHanMatKhau = (ten, theoNguoi) => rateLimit({ windowMs: 15 * 60_000, limit: nguong(ten, 10), message: { loi: 'Thử quá nhiều lần, đợi 15 phút' },
  ...(theoNguoi && { keyGenerator: (req) => req.user.id }) });

function phien(session) {
  return { token: session.access_token, refresh_token: session.refresh_token, het_han: session.expires_at };
}

/** Đặt mật khẩu bằng token của chính người dùng (Supabase Auth PUT /user). */
async function datMatKhau(token, password) {
  const r = await fetch(`${config.supabaseUrl}/auth/v1/user`, {
    method: 'PUT',
    headers: { apikey: config.supabasePublishableKey, Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ password }),
  });
  if (!r.ok) console.error('[dat-mat-khau]', r.status, await r.text().catch(() => ''));
  return r.ok;
}

const DangNhap = z.object({ email: z.string().trim().email(), password: z.string().min(1) });

router.post('/dang-nhap', async (req, res) => {
  const p = DangNhap.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: 'Email hoặc mật khẩu không đúng' });
  const { data, error } = await supabaseMoi().auth.signInWithPassword(p.data);
  // một câu chung cho mọi lỗi — không cho biết sai email hay sai mật khẩu
  if (error || !data?.session) {
    // ghi đăng nhập sai bằng khoá service (hàm chỉ service_role gọi được — chặn bơm nhật ký giả); không chặn phản hồi
    supabaseQuanTri().rpc('ghi_dang_nhap_sai', {
      p_email: p.data.email, p_ip: req.ip || '', p_thiet_bi: req.get('user-agent') || '', p_ly_do: error?.code || 'khong_ro',
    }).then(({ error: e }) => e && console.error('[ghi_dang_nhap_sai]', e.message));
    const chuaXacNhan = error?.code === 'email_not_confirmed';
    return res.status(401).json({ loi: chuaXacNhan ? 'Email chưa được xác nhận — mở thư xác nhận rồi đăng nhập lại' : 'Email hoặc mật khẩu không đúng' });
  }
  // ghi lần đăng nhập vào nhật ký (không chặn đăng nhập nếu ghi lỗi)
  await supabaseCua(data.session.access_token).rpc('ghi_dang_nhap', {
    p_thong_tin: { ip: req.ip, thiet_bi: req.get('user-agent') || '' },
  }).then(({ error: e }) => e && console.error('[ghi_dang_nhap]', e.message));
  res.json(phien(data.session));
});

router.post('/lam-moi', async (req, res) => {
  const refresh_token = String(req.body?.refresh_token || '');
  if (!refresh_token) return res.status(401).json({ loi: 'Phiên đăng nhập đã hết hạn' });
  const { data, error } = await supabaseMoi().auth.refreshSession({ refresh_token });
  if (error && loiTam(error)) return res.status(503).json({ loi: 'Chưa làm mới được phiên (máy chủ xác thực không trả lời) — thử lại sau ít giây' });
  if (error || !data?.session) return res.status(401).json({ loi: 'Phiên đăng nhập đã hết hạn' });
  res.json(phien(data.session));
});

// Quên mật khẩu: luôn trả 200 để không lộ email nào có tài khoản.
router.post('/quen-mat-khau', async (req, res) => {
  const email = z.string().trim().email().safeParse(req.body?.email);
  if (email.success) {
    const { error } = await supabaseMoi().auth.resetPasswordForEmail(email.data, {
      redirectTo: `${config.corsOrigins[0]}/reset-password`,
    });
    if (error) console.error('[quen-mat-khau]', error.message);
  }
  res.json({ ok: true });
});

// Đặt mật khẩu mới bằng token trong link email khôi phục.
router.post('/dat-lai-mat-khau', gioiHanMatKhau('GIOI_HAN_DAT_LAI_MAT_KHAU'), async (req, res) => {
  const p = z.object({ token: z.string().min(10), password: MatKhauManh }).safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  // Token nằm trong body nên không qua canDangNhap: tự chặn token ứng dụng OAuth, kẻo ứng dụng được "Cho phép" đổi được mật khẩu.
  if (claims(p.data.token).client_id) return res.status(403).json({ loi: 'Token của ứng dụng kết nối chỉ dùng cho cổng MCP' });
  if (!(await datMatKhau(p.data.token, p.data.password))) return res.status(400).json({ loi: 'Link đã hết hạn hoặc không hợp lệ — yêu cầu lại email khôi phục' });
  await supabaseCua(p.data.token).rpc('da_doi_mat_khau'); // tự đặt mật khẩu → hết "phải đổi"
  res.json({ ok: true });
});

// ── Đăng ký workspace (hệ sinh thái) mới ──
const MaWs = z.string().trim().toLowerCase().regex(/^[a-z0-9][a-z0-9-]{2,29}$/, 'Mã workspace 3–30 ký tự: chữ thường, số, gạch ngang');
const DangKy = z.object({
  ten: z.string().trim().min(2, 'Nhập tên doanh nghiệp').max(200),
  ma: MaWs,
  ma_so_thue: z.string().trim().max(20).optional().or(z.literal('')),
  quy_mo: z.string().trim().max(50).optional(),
  nganh_nghe: z.string().trim().max(100).optional(),
  phan_he: z.array(z.enum(['hrm', 'rbac'])).default(['hrm', 'rbac']),
  ho_ten: z.string().trim().min(1, 'Nhập họ tên quản trị viên').max(200),
  email: z.string().trim().email('Email không hợp lệ'),
  so_dien_thoai: z.string().trim().max(20).optional(),
  password: MatKhauManh,
  dong_y: z.literal(true, { errorMap: () => ({ message: 'Cần đồng ý điều khoản' }) }),
});

router.get('/kiem-ma', async (req, res) => {
  const p = MaWs.safeParse(req.query.ma);
  if (!p.success) return res.json({ hop_le: false, loi: p.error.issues[0].message });
  const { data } = await supabaseQuanTri().from('he_sinh_thai').select('id').ilike('ma', p.data).maybeSingle();
  res.json({ hop_le: !data, loi: data ? 'Mã này đã có người dùng' : null });
});

router.post('/dang-ky', async (req, res) => {
  const p = DangKy.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  const d = p.data;
  const qt = supabaseQuanTri();
  const { data: trung } = await qt.from('he_sinh_thai').select('id').ilike('ma', d.ma).maybeSingle();
  if (trung) return res.status(409).json({ loi: 'Mã workspace đã có người dùng' });

  // Đăng ký theo cấu hình project (đang bật xác nhận email) — không dùng khoá admin để bỏ qua xác nhận
  const { data: su, error: e1 } = await supabaseMoi().auth.signUp({
    email: d.email, password: d.password, options: { emailRedirectTo: `${config.corsOrigins[0]}/login` },
  });
  if (e1) console.error('[dang-ky]', e1.code, e1.message);
  const LOI_EMAIL = {
    over_email_send_rate_limit: 'Gửi email quá nhiều, thử lại sau ít phút',
    email_address_invalid: 'Email không hợp lệ hoặc tên miền không nhận thư',
    email_address_not_authorized: 'Máy chủ gửi thư chưa được cấu hình cho địa chỉ này (cần cài SMTP riêng trong Supabase)',
  };
  if (e1) return res.status(400).json({ loi: LOI_EMAIL[e1.code] || 'Không tạo được tài khoản với email này' });
  // email đã có tài khoản: Supabase trả user giả, identities rỗng
  if (!su.user || su.user.identities?.length === 0) return res.status(409).json({ loi: 'Email này đã có tài khoản — hãy đăng nhập' });

  const { error: e2 } = await qt.rpc('tao_workspace', {
    p_auth_user: su.user.id, p_ma: d.ma, p_ten: d.ten, p_ma_so_thue: d.ma_so_thue || null, p_quy_mo: d.quy_mo || null,
    p_nganh_nghe: d.nganh_nghe || null, p_phan_he: d.phan_he, p_ho_ten: d.ho_ten, p_email: d.email, p_so_dien_thoai: d.so_dien_thoai || null,
  });
  if (e2) {
    await qt.auth.admin.deleteUser(su.user.id); // không để lại tài khoản mồ côi
    return traLoi(res, e2);
  }
  res.status(201).json(su.session ? { ...phien(su.session), can_xac_nhan: false } : { can_xac_nhan: true });
});

/** Ai đang đăng nhập + các công ty / hệ sinh thái thấy được + quyền theo công ty. */
router.get('/toi', canDangNhap, async (req, res) => {
  const db = req.db;
  // đợt 1 (song song): tình trạng tài khoản, ai đang đăng nhập, công ty thấy được, quyền, HST đang quản trị.
  // Tình trạng đọc CÙNG LÚC với phần còn lại (bớt một lượt đi về) nhưng vẫn XÉT TRƯỚC: tài khoản bị chặn thì bỏ các kết quả kia, không trả ra.
  const [tt, nv, ct, quyen, qtHst] = await Promise.all([
    db.rpc('tinh_trang_tai_khoan'), // đọc được cả khi toi() đang null (mật khẩu tạm / bị khoá) — để báo đúng lý do
    db.from('nhan_vien').select('id, ma_nv, ho_ten, email, trang_thai, he_sinh_thai_id')
      .eq('auth_user_id', req.user.id).neq('trang_thai', 'nghi_viec').eq('tai_khoan_bi_khoa', false).maybeSingle(),
    db.from('cong_ty').select('id, ma, ten, loai, he_sinh_thai_id, he_sinh_thai:he_sinh_thai_id(id, ma, ten, phan_he)')
      .eq('dang_hoat_dong', true).order('ten'),
    db.rpc('quyen_cua_toi'),
    db.rpc('hst_toi_quan_tri'),
  ]);
  if (tt.error) return traLoi(res, tt.error);
  if (!tt.data.co_ho_so) return res.status(403).json({ loi: 'Tài khoản chưa được gắn hồ sơ nhân viên, liên hệ quản trị' });
  if (tt.data.bi_khoa) return res.status(403).json({ loi: 'Tài khoản đã bị khoá, liên hệ quản trị' });
  if (tt.data.nghi_viec) return res.status(403).json({ loi: 'Tài khoản đã ngừng (nhân viên đã nghỉ việc)' });
  if (tt.data.phai_doi_mat_khau) {
    return res.json({ phai_doi_mat_khau: true, nhan_vien: { ho_ten: tt.data.ho_ten, email: tt.data.email }, cong_ty: [], quyen: {}, vai_tro: {}, quan_tri_he_sinh_thai: [] });
  }
  // lỗi đọc quyền (quyen_cua_toi / hst_toi_quan_tri) → 503, không 500, không cho qua (K3, soát K3-1)
  const loiQuyen = quyen.error || qtHst.error;
  if (loiQuyen) return traLoiQuyen(res, loiQuyen);
  const loi = nv.error || ct.error;
  if (loi) return traLoi(res, loi);
  if (!nv.data) return res.status(403).json({ loi: 'Tài khoản chưa được cấp quyền hoặc đã bị khoá, liên hệ quản trị' });
  // đợt 2 (nhẹ): vai trò hiện tại theo công ty — chỉ để hiển thị
  const tv = await db.from('v_nhan_vien').select('cong_ty_id, vai_tro').eq('id', nv.data.id).eq('con_lam', true);
  if (tv.error) return traLoi(res, tv.error);

  const quyenTheoCongTy = {};
  for (const { cong_ty_id, quyen: q } of quyen.data) (quyenTheoCongTy[cong_ty_id] ||= []).push(q);
  res.json({
    nhan_vien: nv.data,
    cong_ty: ct.data,
    quyen: quyenTheoCongTy,
    vai_tro: Object.fromEntries(tv.data.map((r) => [r.cong_ty_id, r.vai_tro])),
    quan_tri_he_sinh_thai: qtHst.data.map((r) => (typeof r === 'string' ? r : r.hst_toi_quan_tri)),
  });
});

// Tự đổi mật khẩu: kiểm mật khẩu hiện tại, đặt mới bằng token của chính người dùng, gỡ cờ "phải đổi".
const DoiMatKhau = z.object({ mat_khau_cu: z.string().min(1, 'Nhập mật khẩu hiện tại'), mat_khau_moi: MatKhauManh });
router.post('/doi-mat-khau', canDangNhap, gioiHanMatKhau('GIOI_HAN_DOI_MAT_KHAU', true), async (req, res) => {
  const p = DoiMatKhau.safeParse(req.body);
  if (!p.success) return res.status(400).json({ loi: p.error.issues[0].message });
  if (p.data.mat_khau_cu === p.data.mat_khau_moi) return res.status(400).json({ loi: 'Mật khẩu mới phải khác mật khẩu hiện tại' });
  const kiem = await supabaseMoi().auth.signInWithPassword({ email: req.user.email, password: p.data.mat_khau_cu });
  if (kiem.error) {
    supabaseQuanTri().rpc('ghi_dang_nhap_sai', { p_email: req.user.email, p_ip: req.ip || '', p_thiet_bi: req.get('user-agent') || '', p_ly_do: 'doi_mat_khau_sai_mat_khau_cu' })
      .then(({ error: e }) => e && console.error('[ghi_dang_nhap_sai]', e.message));
    return res.status(400).json({ loi: 'Mật khẩu hiện tại không đúng' });
  }
  // bước kiểm vừa mở một phiên phụ — thu hồi ngay, không để phiên thừa
  fetch(`${config.supabaseUrl}/auth/v1/logout?scope=local`, {
    method: 'POST', headers: { apikey: config.supabasePublishableKey, Authorization: `Bearer ${kiem.data.session.access_token}` },
  }).catch(() => {});
  if (!(await datMatKhau(req.headers.authorization.slice(7), p.data.mat_khau_moi))) return res.status(500).json({ loi: 'Không đổi được mật khẩu, thử lại' });
  const { error } = await req.db.rpc('da_doi_mat_khau');
  if (error) return traLoi(res, error);
  res.json({ ok: true });
});

// Đăng xuất: ghi nhật ký rồi thu hồi refresh token ở Supabase Auth (token truy cập tự hết hạn ≤ 1 giờ).
router.post('/dang-xuat', canDangNhap, async (req, res) => {
  await req.db.rpc('ghi_dang_xuat');
  await fetch(`${config.supabaseUrl}/auth/v1/logout?scope=local`, {
    method: 'POST', headers: { apikey: config.supabasePublishableKey, Authorization: req.headers.authorization },
  }).catch((e) => console.error('[dang-xuat]', e.message));
  res.json({ ok: true });
});

module.exports = router;
