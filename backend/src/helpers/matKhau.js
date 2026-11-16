const crypto = require('crypto');
const { z } = require('zod');

/** Mật khẩu tạm 15 ký tự, luôn đủ chữ hoa / thường / số / ký hiệu. Chỉ trả về MỘT lần cho người cấp. */
function matKhauTam() {
  return `${crypto.randomBytes(9).toString('base64url')}Aa9!`;
}

/** Luật mật khẩu dùng chung: đăng ký workspace, tự đổi, khôi phục qua email. */
const MatKhauManh = z.string()
  .min(10, 'Mật khẩu tối thiểu 10 ký tự')
  .max(72, 'Mật khẩu tối đa 72 ký tự')
  .regex(/[A-Z]/, 'Mật khẩu cần chữ hoa')
  .regex(/[a-z]/, 'Mật khẩu cần chữ thường')
  .regex(/[0-9]/, 'Mật khẩu cần chữ số')
  .regex(/[^A-Za-z0-9]/, 'Mật khẩu cần ký hiệu đặc biệt');

module.exports = { matKhauTam, MatKhauManh };
