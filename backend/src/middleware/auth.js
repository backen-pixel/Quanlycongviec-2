const { supabaseAnDanh, supabaseCua } = require('../config/supabase');

// Đệm kết quả getUser 60 giây theo token: mỗi lần gọi Supabase Auth mất ~0,3s.
// Không giảm an toàn: mọi truy vấn DB vẫn mang token, PostgREST tự kiểm chữ ký + hạn JWT.
const DEM_MS = 60_000;
const dem = new Map(); // token -> { user, het }

// Lỗi tạm (mạng, Supabase Auth 5xx / quá tải): không phải "phiên hết hạn" — trả 503 để web không đăng xuất người dùng.
const loiTam = (error) => !error.status || error.status >= 500 || error.name === 'AuthRetryableFetchError';

async function hoiAuth(token) {
  const { data, error } = await supabaseAnDanh.auth.getUser(token);
  if (error && loiTam(error)) return { tamThoi: true };
  if (error || !data?.user) return { user: null };
  if (dem.size > 5000) dem.clear(); // chặn phình bộ nhớ
  dem.set(token, { user: data.user, het: Date.now() + DEM_MS });
  return { user: data.user };
}

// Một trang gọi hơn 20 API cùng lúc: khi bộ đệm trống, các request cùng token dùng chung MỘT lần hỏi Supabase Auth.
const dangHoi = new Map(); // token -> Promise của lần hỏi đang chạy (xong thì gỡ; kết quả lỗi không được giữ lại)

/** Xác thực token → { user } | { user: null } (token hỏng / hết hạn) | { tamThoi: true } (Auth không trả lời được). */
async function xacThuc(token) {
  const o = dem.get(token);
  if (o && o.het > Date.now()) return { user: o.user };
  let p = dangHoi.get(token);
  if (!p) { p = hoiAuth(token).finally(() => dangHoi.delete(token)); dangHoi.set(token, p); }
  return p;
}
const layUser = async (token) => (await xacThuc(token)).user || null;

/** Phần claims của JWT (chỉ đọc sau khi Supabase đã xác thực token — không tự kiểm chữ ký ở đây). */
function claims(token) {
  try { return JSON.parse(Buffer.from(token.split('.')[1], 'base64url').toString('utf8')); } catch { return {}; }
}

/** Xác thực token Supabase Auth. Gắn req.user (auth user) và req.db (client mang quyền người dùng). */
async function canDangNhap(req, res, next) {
  const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!m) return res.status(401).json({ loi: 'Chưa đăng nhập' });
  // Token cấp qua OAuth cho ứng dụng ngoài (Claude qua MCP) có client_id: chỉ dùng ở cổng /mcp (chỉ đọc), không gọi API web (có ghi).
  // Kiểm trước khi xác thực: chỉ để từ chối nên không cần tin token; DB còn chặn lần nữa (026).
  if (claims(m[1]).client_id) return res.status(403).json({ loi: 'Token của ứng dụng kết nối chỉ dùng cho cổng MCP' });
  const { user, tamThoi } = await xacThuc(m[1]);
  if (tamThoi) return res.status(503).json({ loi: 'Chưa kiểm được phiên đăng nhập (máy chủ xác thực không trả lời) — thử lại sau ít giây' });
  if (!user) return res.status(401).json({ loi: 'Phiên đăng nhập đã hết hạn' });
  req.user = user;
  req.db = supabaseCua(m[1]);
  next();
}

module.exports = { canDangNhap, layUser, claims, loiTam };
