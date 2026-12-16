/**
 * Kết nối kênh mạng xã hội vào module Marketing của công ty (030, docs/11).
 * Quyền: ket_noi_kenh.quan_ly (mặc định Quản lý công ty) hoặc quản trị HST — DB kiểm ở mọi hàm.
 * Token chỉ đi một chiều vào DB và luôn MÃ HOÁ (helpers/maHoa); không route nào trả token về trình duyệt.
 *
 * "Kết nối bằng Facebook" (mỗi công ty tự làm, không cần rành Meta):
 *   POST /facebook/bat-dau   → state ký + cookie chống giả (gắn trình duyệt người bấm) → URL hộp đăng nhập Facebook
 *   GET  /api/connect/facebook/callback (công khai — Facebook chuyển về) → kiểm state + cookie → đổi code → /me/accounts → ket_noi_tam → về trang Marketing
 *   GET  /facebook/tam/:id   → danh sách Trang (không token) để chọn
 *   POST /facebook/chon      → lưu kết nối (DB chặn Trang của công ty khác) → tự đăng ký webhook cho Trang → ghi quyền / hạn token
 *   POST /:id/go             → huỷ đăng ký webhook + xoá token
 */
const crypto = require('crypto');
const express = require('express');
const { z } = require('zod');
const config = require('../config');
const { traLoi, traLoiQuyen } = require('../helpers/loiSupabase');
const TRAN_HOI_THOAI = 50;
const { maHoa, giaiMa } = require('../helpers/maHoa');
const { taoGraph } = require('../helpers/facebookGraph');
const { taoZalo, docTokenZalo, ghiTokenZalo } = require('../helpers/zaloApi');
const { taoAppKenh } = require('../helpers/appKenh');
const { supabaseQuanTri } = require('../config/supabase');

const Uuid = z.string().uuid();
const loiDau = (p) => p.error?.issues[0]?.message || 'Dữ liệu không hợp lệ';
// Đường dẫn bên ngoài gọi vào (khai trong Meta / Zalo) — tiếng Anh theo chuẩn chung; server.js và trang Cài đặt dùng chung
const DUONG_NGOAI = {
  fbCallback: '/api/connect/facebook/callback', zaloCallback: '/api/connect/zalo/callback',
  fbWebhook: '/api/webhooks/facebook', zaloWebhook: '/api/webhooks/zalo',
};
const COOKIE = 'qlcv_fb_ket_noi';
const COOKIE_ZL = 'qlcv_zl_ket_noi';   // nonce.verifier (PKCE) — verifier không bao giờ lên URL
const SONG_MS = 10 * 60 * 1000;

/** Token phải là của đúng Trang (Graph /me trả id Trang với page access token) — chặn nhận vơ ID Trang của người khác. Trả null nếu đúng. */
async function kiemTokenTrang(token, idTrang, goiMang = fetch) {
  let r;
  try {
    r = await goiMang(`https://graph.facebook.com/me?${new URLSearchParams({ fields: 'id', access_token: token })}`, { signal: AbortSignal.timeout(10000) });
  } catch { return 'Không gọi được Facebook để kiểm token — thử lại sau'; }
  const d = await r.json().catch(() => ({}));
  if (!r.ok) return 'Facebook không nhận token này (sai hoặc hết hạn)';
  return String(d.id) === idTrang ? null : 'Token không phải của Trang có ID này';
}

// ── state OAuth: base64url(JSON) + "." + HMAC; khoá suy từ KHOA_TOKEN_KENH ──
const khoaKy = (env) => crypto.createHash('sha256').update(`state-oauth:${env.KHOA_TOKEN_KENH || ''}`).digest();
function kyState(du, env) {
  const p = Buffer.from(JSON.stringify(du)).toString('base64url');
  return `${p}.${crypto.createHmac('sha256', khoaKy(env)).update(p).digest('base64url')}`;
}
function docState(s, env) {
  const [p, k] = String(s || '').split('.');
  if (!p || !k) return null;
  const dung = Buffer.from(crypto.createHmac('sha256', khoaKy(env)).update(p).digest('base64url'));
  const nhan = Buffer.from(k);
  if (dung.length !== nhan.length || !crypto.timingSafeEqual(dung, nhan)) return null;
  try { const d = JSON.parse(Buffer.from(p, 'base64url').toString()); return d.h > Date.now() ? d : null; } catch { return null; }
}
const docCookie = (req, ten) => (req.headers.cookie || '').split(';').map((x) => x.trim().split('='))
  .find(([k]) => k === ten)?.[1];

function taoRouter({ env = process.env, goiMang = fetch, quanTri = supabaseQuanTri } = {}) {
  const router = express.Router();
  const graph = taoGraph({ env, goiMang });            // việc chỉ cần token của Trang (đăng ký / huỷ webhook, kiểm App)
  const app = taoAppKenh({ env, quanTri });
  const graphHst = async (hst) => taoGraph({ env: await app.envHst(hst), goiMang });   // việc cần khoá app: theo HST (036)
  // HST của công ty, đọc bằng quyền người dùng (RLS): công ty mình không thấy → null, không dò được HST khác
  const hstThay = async (req, id) => {
    if (!Uuid.safeParse(id).success) return null;
    const { data } = await req.db.from('cong_ty').select('he_sinh_thai_id').eq('id', id).maybeSingle();
    return data?.he_sinh_thai_id || null;
  };
  const goc = () => (env.APP_URL || config.corsOrigins[0] || '').replace(/\/$/, '');
  const redirectUri = () => `${goc()}${DUONG_NGOAI.fbCallback}`;
  const chuaCauHinh = (g) => (!g.coDu() || !env.KHOA_TOKEN_KENH) && 'Chưa khai App ID / App Secret của Facebook (Cài đặt › Cấu hình app) hoặc máy chủ thiếu KHOA_TOKEN_KENH';

  // Thông tin để khai trong Meta / Zalo: URL webhook, URL quay về, tên miền; biến môi trường nào đã đặt (chỉ có / không, không lộ giá trị)
  // Cần quyền "quản lý kết nối kênh" của công ty (T-454 K3, KENH-4): trả URL khai Meta/Zalo + biến nào đã đặt.
  router.get('/cau-hinh', async (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const q = await req.db.rpc('quan_ly_ket_noi', { p_cong_ty: ct.data });
    if (q.error) return traLoiQuyen(res, q.error);
    if (!q.data) return res.status(403).json({ loi: 'Cần quyền "Quản lý kết nối kênh"' });
    const hst = await hstThay(req, ct.data);
    const envH = hst ? await app.envHst(hst) : env;   // khoá HST đã khai thì tính là có
    const web = goc();
    // địa chỉ công khai của API: tên miền riêng (API_URL_GOC, vd https://be.beppro.io.vn) > địa chỉ Render tự đặt > địa chỉ web
    const api = (env.API_URL_GOC || env.RENDER_EXTERNAL_URL || web).replace(/\/$/, '');
    const co = (...ten) => Object.fromEntries(ten.map((t) => [t, Boolean(envH[t])]));
    let mien = '';
    try { mien = new URL(web).hostname; } catch { /* APP_URL chưa đặt */ }
    res.json({
      facebook: { webhook: `${api}${DUONG_NGOAI.fbWebhook}`, callback: `${web}${DUONG_NGOAI.fbCallback}`, ten_mien: mien,
        chinh_sach: `${web}/privacy`, xoa_du_lieu: `${web}/data-deletion`,   // trang tĩnh của web (frontend/privacy.html…)
        xoa_callback: `${api}/api/data-deletion`,   // Data deletion callback URL (routes/xoaDuLieu.js)
        bien: co('FB_APP_ID', 'FB_APP_SECRET', 'FB_VERIFY_TOKEN', 'FB_LOGIN_CONFIG_ID', 'KHOA_TOKEN_KENH') },
      // Zalo bắt webhook nằm trên tên miền đã xác thực → dùng tên miền web (Static Site chuyển /api/* sang API), chỉ phải xác thực một tên miền
      zalo: { webhook: `${web}${DUONG_NGOAI.zaloWebhook}`, callback: `${web}${DUONG_NGOAI.zaloCallback}`, ten_mien: mien,
        bien: co('ZALO_APP_ID', 'ZALO_APP_SECRET', 'KHOA_TOKEN_KENH') },
    });
  });

  router.get('/', async (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { data, error } = await req.db.from('ket_noi_kenh')
      .select('id, kenh, tai_khoan, ten, module_id, dang_bat, trang_thai, loi_token, quyen, het_han, kiem_luc, tu_dong, cong_ty_so_huu_id, phu_trach_id, khu_vuc_id, tao_luc, cap_nhat_luc')
      .eq('cong_ty_id', ct.data).order('tao_luc');
    if (error) return traLoi(res, error);
    res.json(data);
  });

  // ── Đường dự phòng: dán tay ID Trang + token (vd System User token của Business Manager) ──
  const KetNoi = z.object({
    cong_ty_id: Uuid,
    id: Uuid.nullable().default(null),
    kenh: z.enum(['facebook']),                                   // Zalo: thêm khi có webhook Zalo
    tai_khoan: z.string().trim().regex(/^[0-9]{5,30}$/, 'ID Trang Facebook là dãy số'),
    ten: z.string().trim().min(1, 'Nhập tên trang').max(200),
    module_id: Uuid,
    dang_bat: z.boolean().default(true),
    token: z.string().trim().min(20, 'Token quá ngắn').max(2000).nullable().default(null),
  }).strict();

  router.post('/', async (req, res) => {
    const p = KetNoi.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const k = p.data;
    let idTrang = k.tai_khoan;
    if (k.id) { // sửa: ID Trang không đổi được — kiểm token mới theo ID đã lưu
      const cu = await req.db.from('ket_noi_kenh').select('tai_khoan').eq('id', k.id).maybeSingle();
      if (cu.error) return traLoi(res, cu.error);
      if (!cu.data) return res.status(404).json({ loi: 'Không có kết nối này' });
      idTrang = cu.data.tai_khoan;
    }
    const q = await req.db.rpc('quan_ly_ket_noi', { p_cong_ty: k.cong_ty_id });   // hỏi trước khi gọi Facebook
    if (q.error) return traLoiQuyen(res, q.error);
    if (!q.data) return res.status(403).json({ loi: 'Cần quyền "Quản lý kết nối kênh"' });
    let maToken = null;
    if (k.token) {
      const sai = await kiemTokenTrang(k.token, idTrang, goiMang);
      if (sai) return res.status(400).json({ loi: sai });
      try { maToken = maHoa(k.token, env); } catch (e) { return res.status(503).json({ loi: e.message }); }
    }
    // ghi token chỉ qua service_role (DB vẫn kiểm quyền theo p_nguoi = người đã đăng nhập)
    const { data, error } = await quanTri().rpc('luu_ket_noi_kenh', {
      p_nguoi: req.user.id, p_cong_ty: k.cong_ty_id, p_id: k.id, p_kenh: k.kenh, p_tai_khoan: idTrang, p_ten: k.ten,
      p_module: k.module_id, p_dang_bat: k.dang_bat, p_token: maToken,
    });
    if (error) return traLoi(res, error);
    let canhBao = null;
    if (k.token) { // token mới: tự đăng ký webhook cho Trang (QLCV1 phải bấm tay, hay quên)
      try { await graph.dangKyWebhook(idTrang, k.token); } catch (e) {
        canhBao = `Đã lưu nhưng chưa đăng ký nhận tin cho Trang: ${e.message}`;
        await quanTri().rpc('ket_noi_ghi_kiem', { p_id: data, p_hop_le: false, p_loi: canhBao, p_quyen: null, p_het_han: null });
      }
    }
    res.status(k.id ? 200 : 201).json({ id: data, canh_bao: canhBao });
  });

  // ── Kết nối bằng Facebook ──
  router.post('/facebook/bat-dau', async (req, res) => {
    const ct = Uuid.safeParse(req.body?.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const g = await graphHst(await app.hstCongTy(ct.data));
    const thieu = chuaCauHinh(g);
    if (thieu) return res.status(503).json({ loi: thieu });
    const q = await req.db.rpc('quan_ly_ket_noi', { p_cong_ty: ct.data });
    if (q.error) return traLoiQuyen(res, q.error);
    if (!q.data) return res.status(403).json({ loi: 'Cần quyền "Quản lý kết nối kênh"' });
    const n = crypto.randomBytes(16).toString('base64url');
    const state = kyState({ u: req.user.id, c: ct.data, n, h: Date.now() + SONG_MS }, env);
    // cookie gắn với trình duyệt người bấm: ai nhận được link đăng nhập này cũng không nối Trang của mình vào công ty kẻ gửi
    res.cookie(COOKIE, n, { httpOnly: true, sameSite: 'lax', secure: goc().startsWith('https://'), maxAge: SONG_MS, path: '/api/connect/facebook' });
    res.json({ url: g.urlDangNhap(state, redirectUri()) });
  });

  router.get('/facebook/tam/:id', async (req, res) => {
    if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const { data, error } = await req.db.rpc('ket_noi_tam_doc', { p_id: req.params.id });
    if (error) return traLoi(res, error);
    res.json(data);
  });

  const Chon = z.object({ tam: Uuid, module_id: Uuid, trang: z.array(z.string().regex(/^[0-9]{5,30}$/)).min(1, 'Chọn ít nhất một Trang').max(50) }).strict();
  router.post('/facebook/chon', async (req, res) => {
    const p = Chon.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const db = quanTri();
    const t = await db.rpc('ket_noi_tam_lay', { p_id: p.data.tam });
    if (t.error) return traLoi(res, t.error);
    if (!t.data || t.data.nguoi !== req.user.id) return res.status(410).json({ loi: 'Phiên kết nối đã hết hạn — bấm "Kết nối bằng Facebook" lại' });
    const g = await graphHst(await app.hstCongTy(t.data.cong_ty_id));
    const ketQua = [];
    for (const id of p.data.trang) {
      const trang = t.data.trang.find((x) => x.id === id);
      if (!trang) { ketQua.push({ id, ok: false, loi: 'Trang không có trong danh sách vừa lấy' }); continue; }
      let token;
      try { token = giaiMa(trang.token, env); } catch (e) { ketQua.push({ id, ten: trang.ten, ok: false, loi: e.message }); continue; }
      const kiem = await g.kiemToken(token).catch(() => null);
      const luu = await db.rpc('luu_ket_noi_kenh', {      // service_role; DB kiểm quyền theo p_nguoi
        p_nguoi: req.user.id, p_cong_ty: t.data.cong_ty_id, p_id: null, p_kenh: 'facebook', p_tai_khoan: id, p_ten: trang.ten, p_module: p.data.module_id,
        p_dang_bat: true, p_token: trang.token, p_quyen: kiem?.quyen || [], p_het_han: kiem?.hetHan || null,
      });
      if (luu.error) { ketQua.push({ id, ten: trang.ten, ok: false, loi: luu.error.message }); continue; }
      try {
        await graph.dangKyWebhook(id, token);
        ketQua.push({ id, ten: trang.ten, ok: true });
      } catch (e) {
        const loi = `Chưa đăng ký nhận tin cho Trang: ${e.message}`;
        await db.rpc('ket_noi_ghi_kiem', { p_id: luu.data, p_hop_le: false, p_loi: loi, p_quyen: null, p_het_han: null });
        ketQua.push({ id, ten: trang.ten, ok: false, loi });
      }
    }
    await db.rpc('ket_noi_tam_xoa', { p_id: p.data.tam });
    res.json(ketQua);
  });

  // Tự động của một kết nối (033): trả lời tin đầu, giao người, báo lead mới, tìm SĐT — DB kiểm quyền + giá trị
  const TuDong = z.object({
    tra_loi_tin_dau: z.object({ bat: z.boolean(), noi_dung: z.string().trim().max(1000).default('') }).strict().optional(),
    giao_nguoi: z.object({ bat: z.boolean(), vai_tro: z.string().max(40).default('') }).strict().optional(),
    bao_lead_moi: z.boolean().optional(),
    tim_sdt: z.boolean().optional(),
    sdt_trang: z.array(z.string().trim().min(1).max(20)).max(20).optional(),   // 039: số của Trang / shop, DB chuẩn hoá + kiểm
    tao_the: z.enum(['luon', 'du_ten_sdt']).optional(),                        // 043: chỉ tạo lead khi đủ tên + SĐT
  }).strict();
  router.put('/:id/tu-dong', async (req, res) => {
    if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const p = TuDong.safeParse(req.body?.tu_dong);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const { error } = await req.db.rpc('dat_tu_dong_ket_noi', { p_id: req.params.id, p_tu_dong: p.data });
    if (error) return traLoi(res, error);
    res.json({ ok: true });
  });
  // Công tắc "Chạy tự động" (040): bật / tắt một hoặc nhiều Trang; DB kiểm quyền từng Trang, thiếu một là không đổi Trang nào
  const ChayTuDong = z.object({ ids: z.array(Uuid).min(1).max(200), chay: z.boolean() }).strict();
  router.put('/chay-tu-dong', async (req, res) => {
    const p = ChayTuDong.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const { data, error } = await req.db.rpc('dat_chay_tu_dong', { p_ids: [...new Set(p.data.ids)], p_chay: p.data.chay });
    if (error) return traLoi(res, error);
    res.json({ so: data });
  });

  // Nhật ký chạy tự động (041): việc tự động đã làm với khách — chỉ người quản lý kết nối của đơn vị (DB kiểm)
  router.get('/nhat-ky-tu-dong', async (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const kn = Uuid.safeParse(req.query.ket_noi_id);
    const kenh = ['facebook', 'zalo'].includes(req.query.kenh) ? req.query.kenh : null;   // 042: lọc kênh trong DB
    const { data, error } = await req.db.rpc('nhat_ky_tu_dong', { p_cong_ty: ct.data, p_ket_noi: kn.success ? kn.data : null, p_kenh: kenh, p_toi_da: 100 });
    if (error) return traLoi(res, error);
    res.json(data);
  });

  // Cài đặt từng Trang / OA (034): công ty sở hữu + người phụ trách. Quyền và ràng buộc do DB kiểm.
  router.get('/:id/lua-chon', async (req, res) => {
    if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const ct = Uuid.safeParse(req.query.cong_ty_id);   // người + khu vực theo công ty đang chọn (037)
    const { data, error } = await req.db.rpc('ket_noi_lua_chon', { p_id: req.params.id, p_cong_ty: ct.success ? ct.data : null });
    if (error) return traLoi(res, error);
    res.json(data);
  });
  const SoHuu = z.object({ cong_ty_so_huu_id: Uuid.nullable(), phu_trach_id: Uuid.nullable(), khu_vuc_id: Uuid.nullable().optional() }).strict();
  router.put('/:id/so-huu', async (req, res) => {
    if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const p = SoHuu.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const { error } = await req.db.rpc('dat_so_huu_ket_noi', { p_id: req.params.id, p_cong_ty: p.data.cong_ty_so_huu_id, p_phu_trach: p.data.phu_trach_id,
      p_khu_vuc: p.data.khu_vuc_id ?? null });
    if (error) return traLoi(res, error);
    res.json({ ok: true });
  });

  // Kiểm một Trang Facebook: máy chủ giải mã token, hỏi Facebook, chỉ trả kết quả (không bao giờ trả token)
  router.get('/:id/kiem', async (req, res) => {
    if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const k = await req.db.from('ket_noi_kenh').select('kenh, tai_khoan, he_sinh_thai_id').eq('id', req.params.id).maybeSingle(); // RLS: chỉ người quản lý thấy
    if (k.error) return traLoi(res, k.error);
    if (!k.data) return res.status(404).json({ loi: 'Không có kết nối này' });
    if (k.data.kenh !== 'facebook') return res.status(400).json({ loi: 'Chỉ kiểm được Trang Facebook' });
    if (!env.KHOA_TOKEN_KENH) return res.status(503).json({ loi: 'Máy chủ chưa đặt KHOA_TOKEN_KENH' });
    const tk = await quanTri().rpc('lay_token_kenh', { p_kenh: k.data.kenh, p_tai_khoan: k.data.tai_khoan });
    if (tk.error) return traLoi(res, tk.error);
    if (!tk.data) return res.json({ tokenOk: false, loi: 'Chưa có token — cần nối lại' });
    let token;
    try { token = giaiMa(tk.data, env); } catch { return res.json({ tokenOk: false, loi: 'Không giải mã được token (KHOA_TOKEN_KENH đã đổi?) — cần nối lại' }); }
    res.json(await (await graphHst(k.data.he_sinh_thai_id)).kiemTrang(k.data.tai_khoan, token));
  });

  router.post('/:id/go', async (req, res) => {
    if (!Uuid.safeParse(req.params.id).success) return res.status(404).json({ loi: 'Không tìm thấy' });
    const k = await req.db.from('ket_noi_kenh').select('kenh, tai_khoan').eq('id', req.params.id).maybeSingle(); // RLS: chỉ người quản lý thấy
    if (k.error) return traLoi(res, k.error);
    if (!k.data) return res.status(404).json({ loi: 'Không có kết nối này' });
    let canhBao = null;
    const tk = await quanTri().rpc('lay_token_kenh', { p_kenh: k.data.kenh, p_tai_khoan: k.data.tai_khoan });
    if (tk.data && k.data.kenh === 'facebook') {
      try { await graph.huyWebhook(k.data.tai_khoan, giaiMa(tk.data, env)); } catch (e) { canhBao = `Đã gỡ ở QLCV2; Facebook chưa huỷ đăng ký: ${e.message}`; }
    }
    const { error } = await req.db.rpc('go_ket_noi_kenh', { p_id: req.params.id });
    if (error) return traLoi(res, error);
    res.json({ ok: true, canh_bao: canhBao });
  });

  // Hội thoại gần đây của đơn vị (trang Mạng xã hội): RLS kh_hoi_thoai — chỉ hội thoại có thẻ mình xem được
  router.get('/hoi-thoai', async (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const h = await req.db.from('kh_hoi_thoai')
      .select('id, tin_cuoi_luc, tin_cuoi_khach, ban_ghi_id, doi_tac(ten, sdt, trung_voi_doi_tac_id, an_danh_luc), the:ban_ghi(so, tieu_de, ket_thuc_luc)')
      .eq('cong_ty_id', ct.data).order('tin_cuoi_luc', { ascending: false, nullsFirst: false }).limit(TRAN_HOI_THOAI + 1);
    if (h.error) return traLoi(res, h.error);
    const daCatHt = h.data.length > TRAN_HOI_THOAI;  // vượt trần: báo header, không cắt im (K11)
    if (daCatHt) h.data = h.data.slice(0, TRAN_HOI_THOAI);
    const ids = h.data.map((x) => x.id);
    const t = ids.length ? await req.db.from('kh_tin_nhan').select('hoi_thoai_id, chieu, noi_dung, tep, luc').in('hoi_thoai_id', ids).order('luc', { ascending: false }).limit(500) : { data: [] };
    if (t.error) return traLoi(res, t.error);
    const cuoi = {};
    for (const x of t.data) cuoi[x.hoi_thoai_id] ||= x;   // đã sắp mới → cũ: dòng đầu là tin cuối
    res.set('X-Tran-Dong', String(TRAN_HOI_THOAI));
    if (daCatHt) res.set('X-Da-Cat', '1');
    res.json(h.data.map((x) => ({ ...x, tin_cuoi: cuoi[x.id] || null })));
  });

  // ── Khoá app Facebook của hệ sinh thái (036): chỉ quản trị HST; App Secret mã hoá rồi mới lưu, không bao giờ trả về ──
  const hstCua = (req) => hstThay(req, req.query.cong_ty_id || req.body?.cong_ty_id);
  router.get('/app', async (req, res) => {
    const hst = await hstCua(req);
    if (!hst) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { data, error } = await req.db.rpc('app_kenh_xem', { p_hst: hst, p_kenh: 'facebook' });   // DB kiểm quản trị HST
    if (error) return traLoi(res, error);
    res.json(data);
  });
  const AppFb = z.object({
    cong_ty_id: Uuid,
    app_id: z.string().trim().regex(/^[0-9]{5,30}$/, 'App ID là dãy số'),
    app_secret: z.string().trim().regex(/^[0-9a-f]{32}$/i, 'App Secret là 32 ký tự (0-9, a-f)').nullable().default(null),   // null = giữ khoá cũ
    login_config_id: z.string().trim().regex(/^([0-9]{5,30})?$/, 'Configuration ID là dãy số').nullable().default(null),
  }).strict();
  router.put('/app', async (req, res) => {
    const p = AppFb.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const hst = await hstThay(req, p.data.cong_ty_id);
    if (!hst) return res.status(400).json({ loi: 'Không có công ty này' });
    const quyen = await req.db.rpc('app_kenh_xem', { p_hst: hst, p_kenh: 'facebook' });   // kiểm quản trị HST TRƯỚC khi gọi Meta
    if (quyen.error) return traLoi(res, quyen.error);
    // không nhập App Secret mới mà đổi App ID → kiểm App ID mới với App Secret đã lưu
    const cu = p.data.app_secret ? null : (await app.ds()).find((a) => a.hst === hst);
    if (!p.data.app_secret && !quyen.data) return res.status(400).json({ loi: 'Nhập App Secret' });
    const biMatKiem = p.data.app_secret || (cu && cu.FB_APP_ID !== p.data.app_id ? cu.FB_APP_SECRET : null);
    if (biMatKiem) {
      try { await graph.kiemApp(p.data.app_id, biMatKiem); } catch (e) { return res.status(400).json({ loi: `Meta không nhận App ID / App Secret này: ${e.message}` }); }
    }
    let biMat = null;
    if (p.data.app_secret) {
      try { biMat = maHoa(p.data.app_secret, env); } catch (e) { return res.status(503).json({ loi: e.message }); }
    }
    const { error } = await quanTri().rpc('app_kenh_luu', {   // service_role; DB kiểm quản trị HST theo p_nguoi
      p_nguoi: req.user.id, p_hst: hst, p_kenh: 'facebook', p_app_id: p.data.app_id, p_bi_mat: biMat, p_login_config_id: p.data.login_config_id,
    });
    if (error) return traLoi(res, error);
    app.xoaNho();
    res.json({ ok: true });
  });
  router.delete('/app', async (req, res) => {
    const hst = await hstCua(req);
    if (!hst) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { error } = await req.db.rpc('app_kenh_xoa', { p_hst: hst, p_kenh: 'facebook' });
    if (error) return traLoi(res, error);
    app.xoaNho();
    res.json({ ok: true });
  });

  // ── Kết nối Zalo OA: đăng nhập OA (PKCE) → chọn + nhập OA Secret Key (dùng kiểm chữ ký webhook) ──
  const zalo = taoZalo({ env, goiMang });
  router.post('/zalo/bat-dau', async (req, res) => {
    const ct = Uuid.safeParse(req.body?.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    if (!zalo.coDu() || !env.KHOA_TOKEN_KENH) return res.status(503).json({ loi: 'Máy chủ chưa cấu hình kết nối Zalo (ZALO_APP_ID, ZALO_APP_SECRET, KHOA_TOKEN_KENH)' });
    const q = await req.db.rpc('quan_ly_ket_noi', { p_cong_ty: ct.data });
    if (q.error) return traLoiQuyen(res, q.error);
    if (!q.data) return res.status(403).json({ loi: 'Cần quyền "Quản lý kết nối kênh"' });
    const n = crypto.randomBytes(16).toString('base64url');
    const { verifier, challenge } = zalo.pkce();
    const state = kyState({ u: req.user.id, c: ct.data, n, k: 'zalo', h: Date.now() + SONG_MS }, env);
    res.cookie(COOKIE_ZL, `${n}.${verifier}`, { httpOnly: true, sameSite: 'lax', secure: goc().startsWith('https://'), maxAge: SONG_MS, path: '/api/connect/zalo' });
    res.json({ url: zalo.urlDangNhap(state, `${goc()}${DUONG_NGOAI.zaloCallback}`, challenge) });
  });

  const ChonZalo = z.object({ tam: Uuid, module_id: Uuid, oa_secret: z.string().trim().min(8, 'OA Secret Key quá ngắn').max(200) }).strict();
  router.post('/zalo/chon', async (req, res) => {
    const p = ChonZalo.safeParse(req.body);
    if (!p.success) return res.status(400).json({ loi: loiDau(p) });
    const db = quanTri();
    const t = await db.rpc('ket_noi_tam_lay', { p_id: p.data.tam });
    if (t.error) return traLoi(res, t.error);
    if (!t.data || t.data.nguoi !== req.user.id || t.data.kenh !== 'zalo') return res.status(410).json({ loi: 'Phiên kết nối đã hết hạn — bấm "Kết nối Zalo OA" lại' });
    const oa = t.data.trang[0];
    let token;
    try { token = ghiTokenZalo({ ...docTokenZalo(oa.token, env), s: p.data.oa_secret }, env); } catch (e) { return res.status(503).json({ loi: e.message }); }
    const luu = await db.rpc('luu_ket_noi_kenh', {      // service_role; DB kiểm quyền theo p_nguoi
      p_nguoi: req.user.id, p_cong_ty: t.data.cong_ty_id, p_id: null, p_kenh: 'zalo', p_tai_khoan: oa.id, p_ten: oa.ten,
      p_module: p.data.module_id, p_dang_bat: true, p_token: token, p_quyen: [], p_het_han: null,
    });
    await db.rpc('ket_noi_tam_xoa', { p_id: p.data.tam });
    if (luu.error) return res.json([{ id: oa.id, ten: oa.ten, ok: false, loi: luu.error.message }]);
    res.json([{ id: oa.id, ten: oa.ten, ok: true }]);
  });

  // Tin lỗi hẳn (quá 3 lần) của các kết nối công ty + cho chạy lại
  router.get('/loi', async (req, res) => {
    const ct = Uuid.safeParse(req.query.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { data, error } = await req.db.rpc('tin_vao_loi', { p_cong_ty: ct.data });
    if (error) return traLoi(res, error);
    res.json(data);
  });
  router.post('/chay-lai', async (req, res) => {
    const ct = Uuid.safeParse(req.body?.cong_ty_id);
    if (!ct.success) return res.status(400).json({ loi: 'Thiếu công ty' });
    const { data, error } = await req.db.rpc('tin_vao_chay_lai', { p_cong_ty: ct.data });
    if (error) return traLoi(res, error);
    res.json({ so: data });
  });

  return router;
}

/** Facebook chuyển về đây sau đăng nhập — công khai (không có phiên), tin state ký + cookie của đúng trình duyệt đã bấm. */
function taoGoiLai({ env = process.env, goiMang = fetch, quanTri = supabaseQuanTri } = {}) {
  const app = taoAppKenh({ env, quanTri });
  const goc = () => (env.APP_URL || config.corsOrigins[0] || '').replace(/\/$/, '');
  // error chỉ là MÃ (web tự dịch) — không đưa chữ tự do lên URL, kẻo ai cũng gửi được link chèn câu lừa vào ô lỗi chính thức
  const ve = (res, q) => res.redirect(302, `${goc()}/modules/marketing/social?${new URLSearchParams({ channel: 'facebook', ...q })}`);
  return async (req, res) => {
    res.clearCookie(COOKIE, { path: '/api/connect/facebook' });
    const s = docState(req.query.state, env);
    if (!s || s.k) return ve(res, { error: 'phien' });    // state của Zalo (có k) không dùng được ở đây
    const c = docCookie(req, COOKIE);
    if (!c || c.length !== s.n.length || !crypto.timingSafeEqual(Buffer.from(c), Buffer.from(s.n))) return ve(res, { error: 'trinh_duyet' });
    if (req.query.error || !req.query.code) return ve(res, { error: 'huy' });
    try {
      const graph = taoGraph({ env: await app.envHst(await app.hstCongTy(s.c)), goiMang });   // cùng app đã tạo link đăng nhập
      const tokenNguoi = await graph.doiCode(String(req.query.code), `${goc()}${DUONG_NGOAI.fbCallback}`);
      const trang = (await graph.dsTrang(tokenNguoi)).map((p) => ({ ...p, token: maHoa(p.token, env) }));
      if (!trang.length) return ve(res, { error: 'khong_trang' });
      const { data, error } = await quanTri().rpc('ket_noi_tam_ghi', { p_cong_ty: s.c, p_nguoi: s.u, p_kenh: 'facebook', p_trang: trang });
      if (error) throw new Error(error.message);
      ve(res, { session: data });
    } catch (e) {
      console.error('Kết nối Facebook:', e.message);
      ve(res, { error: 'facebook' });
    }
  };
}

/**
 * Zalo chuyển về sau khi chủ OA cho phép — công khai; tin state ký (k = 'zalo') + cookie (nonce.verifier PKCE) của đúng trình duyệt.
 * Đổi code (PKCE) → hỏi thông tin OA → lưu tạm (token mã hoá) → về trang Mạng xã hội (?kenh=zalo&zl=…) để nhập OA Secret Key và chọn.
 */
function taoGoiLaiZalo({ env = process.env, goiMang = fetch, quanTri = supabaseQuanTri } = {}) {
  const zalo = taoZalo({ env, goiMang });
  const goc = () => (env.APP_URL || config.corsOrigins[0] || '').replace(/\/$/, '');
  const ve = (res, q) => res.redirect(302, `${goc()}/modules/marketing/social?${new URLSearchParams({ channel: 'zalo', ...q })}`);
  return async (req, res) => {
    res.clearCookie(COOKIE_ZL, { path: '/api/connect/zalo' });
    const s = docState(req.query.state, env);
    if (!s || s.k !== 'zalo') return ve(res, { error: 'phien' });
    const [n, verifier] = String(docCookie(req, COOKIE_ZL) || '').split('.');
    if (!n || !verifier || n.length !== s.n.length || !crypto.timingSafeEqual(Buffer.from(n), Buffer.from(s.n))) return ve(res, { error: 'trinh_duyet' });
    if (req.query.error || !req.query.code) return ve(res, { error: 'huy' });
    try {
      const tk = await zalo.doiCode(String(req.query.code), verifier);
      const oa = await zalo.layOA(tk.a);
      if (!oa.id) throw new Error('Zalo không trả id OA');
      const trang = [{ id: oa.id, ten: oa.ten, tasks: [], token: ghiTokenZalo(tk, env) }];
      const { data, error } = await quanTri().rpc('ket_noi_tam_ghi', { p_cong_ty: s.c, p_nguoi: s.u, p_kenh: 'zalo', p_trang: trang });
      if (error) throw new Error(error.message);
      ve(res, { session: data });
    } catch (e) {
      console.error('Kết nối Zalo:', e.message);
      ve(res, { error: 'zalo' });
    }
  };
}

module.exports = { DUONG_NGOAI, taoRouter, taoGoiLai, taoGoiLaiZalo, kiemTokenTrang, kyState, docState };
