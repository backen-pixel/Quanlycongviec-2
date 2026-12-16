/**
 * Chặn / bỏ chặn làm mới phiên ở Supabase Auth sau khi DB đã đổi cờ tai_khoan_bi_khoa.
 * Cờ trong DB mới là cổng chính (mọi dữ liệu bị chặn); ban ở Auth chỉ để cắt việc làm mới phiên → lỗi chỉ ghi log.
 */
const { supabaseQuanTri } = require('../config/supabase');

async function banTaiKhoan(authUserId, khoa) {
  if (!authUserId) return;
  const { error } = await supabaseQuanTri().auth.admin.updateUserById(authUserId, { ban_duration: khoa ? '876000h' : 'none' });
  if (error) console.error('[khoa]', error.message);
}

module.exports = { banTaiKhoan };
