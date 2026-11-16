const { supabaseAnDanh, supabaseCua } = require('../config/supabase');

// Đệm kết quả getUser 60 giây theo token: mỗi lần gọi Supabase Auth mất ~0,3s.
// Không giảm an toàn: mọi truy vấn DB vẫn mang token, PostgREST tự kiểm chữ ký + hạn JWT.
const DEM_MS = 60_000;
const dem = new Map(); // token -> { user, het }

async function layUser(token) {
  const now = Date.now();
  const o = dem.get(token);
  if (o && o.het > now) return o.user;
  const { data, error } = await supabaseAnDanh.auth.getUser(token);
  if (error || !data?.user) return null;
  if (dem.size > 5000) dem.clear(); // chặn phình bộ nhớ
  dem.set(token, { user: data.user, het: now + DEM_MS });
  return data.user;
}

/** Xác thực token Supabase Auth. Gắn req.user (auth user) và req.db (client mang quyền người dùng). */
async function canDangNhap(req, res, next) {
  const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!m) return res.status(401).json({ loi: 'Chưa đăng nhập' });
  const user = await layUser(m[1]);
  if (!user) return res.status(401).json({ loi: 'Phiên đăng nhập đã hết hạn' });
  req.user = user;
  req.db = supabaseCua(m[1]);
  next();
}

module.exports = { canDangNhap };
