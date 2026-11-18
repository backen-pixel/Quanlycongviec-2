/**
 * Khác dự án cũ (ADR-002 cũ: backend chạy service-role nên RLS không áp):
 * route API chỉ dùng client mang TOKEN CỦA NGƯỜI DÙNG → RLS + co_quyen() trong DB luôn chặn,
 * kể cả khi backend có lỗi. Khoá secret chỉ dùng trong scripts/.
 */
const { createClient } = require('@supabase/supabase-js');
const config = require('./index');

const tuyChon = { auth: { persistSession: false, autoRefreshToken: false } };

/** Client ẩn danh dùng chung — chỉ để kiểm token (getUser nhận token tường minh, không giữ phiên). */
const supabaseAnDanh = createClient(config.supabaseUrl, config.supabasePublishableKey, tuyChon);

/** Client ẩn danh mới cho mỗi lần đăng nhập / làm mới — để phiên của người này không dính sang người khác. */
function supabaseMoi() {
  return createClient(config.supabaseUrl, config.supabasePublishableKey, tuyChon);
}

/** Client chạy bằng quyền của người dùng đang gọi API. */
function supabaseCua(token, themHeader = {}) {
  return createClient(config.supabaseUrl, config.supabasePublishableKey, {
    ...tuyChon,
    global: { headers: { ...themHeader, Authorization: `Bearer ${token}` } },
  });
}

/** Client quản trị — CHỈ cho scripts/. */
function supabaseQuanTri() {
  if (!config.supabaseSecretKey) throw new Error('Thiếu SUPABASE_SECRET_KEY');
  return createClient(config.supabaseUrl, config.supabaseSecretKey, tuyChon);
}

module.exports = { supabaseAnDanh, supabaseMoi, supabaseCua, supabaseQuanTri };
