/**
 * Mã hoá token kênh (Facebook / Zalo) trước khi ghi DB: AES-256-GCM, khoá 32 byte ở env KHOA_TOKEN_KENH (base64).
 * Lộ bản sao DB cũng không lộ token. Định dạng: "v1:" + base64(iv 12 | tag 16 | bản mã).
 * Tạo khoá: node -e "console.log(require('crypto').randomBytes(32).toString('base64'))"
 */
const crypto = require('crypto');

function khoa(env = process.env) {
  const k = Buffer.from(env.KHOA_TOKEN_KENH || '', 'base64');
  if (k.length !== 32) throw new Error('Máy chủ chưa cấu hình KHOA_TOKEN_KENH (32 byte, base64) — chưa lưu được token kênh');
  return k;
}

function maHoa(chu, env) {
  const iv = crypto.randomBytes(12);
  const c = crypto.createCipheriv('aes-256-gcm', khoa(env), iv);
  const ban = Buffer.concat([c.update(String(chu), 'utf8'), c.final()]);
  return `v1:${Buffer.concat([iv, c.getAuthTag(), ban]).toString('base64')}`;
}

function giaiMa(chuoi, env) {
  if (typeof chuoi !== 'string' || !chuoi.startsWith('v1:')) throw new Error('Token kênh không đúng định dạng mã hoá');
  const b = Buffer.from(chuoi.slice(3), 'base64');
  if (b.length < 29) throw new Error('Token kênh không đúng định dạng mã hoá');
  const d = crypto.createDecipheriv('aes-256-gcm', khoa(env), b.subarray(0, 12), { authTagLength: 16 }); // không nhận tag cắt ngắn
  d.setAuthTag(b.subarray(12, 28));
  return Buffer.concat([d.update(b.subarray(28)), d.final()]).toString('utf8');
}

module.exports = { maHoa, giaiMa };
