/**
 * Gọi API Zalo Official Account (docs/11, bước 5). Một app Zalo cho cả nền tảng: ZALO_APP_ID + ZALO_APP_SECRET.
 *   Đăng nhập OA: OAuth v4 có PKCE (oauth.zaloapp.com/v4/oa) — code đổi token ở máy chủ, App Secret trong header secret_key.
 *   Refresh token CHỈ DÙNG MỘT LẦN — mỗi lần làm mới phải lưu cặp token mới (ket_noi_cap_token, so-rồi-đổi).
 *   Gửi tin tư vấn: openapi.zalo.me/v3.0/oa/message/cs, trong 7 ngày kể từ tương tác cuối của khách.
 *   Chữ ký webhook: mac = sha256(app_id + body gốc + timestamp + OA Secret Key) — khoá của OA, không phải App Secret.
 * Nguồn: tài liệu OA của Zalo + SDK / adapter công khai; kiểm lại trên developers.zalo.me khi bật thật (Zalo hay đổi).
 * Token lưu (đã mã hoá) dạng JSON: { a: access_token, r: refresh_token, h: hạn access (ISO), s: OA Secret Key }.
 */
const crypto = require('crypto');
const { maHoa, giaiMa } = require('./maHoa');

const OAUTH = 'https://oauth.zaloapp.com/v4/oa';
const OPEN = 'https://openapi.zalo.me';

function taoZalo({ env = process.env, goiMang = fetch } = {}) {
  const coDu = () => Boolean(env.ZALO_APP_ID && env.ZALO_APP_SECRET);

  async function goi(url, opts) {
    let r;
    try { r = await goiMang(url, { ...opts, signal: AbortSignal.timeout(15000) }); } catch { throw new Error('Không gọi được Zalo — thử lại sau'); }
    const d = await r.json().catch(() => ({}));
    // Zalo báo lỗi bằng error ≠ 0 (OpenAPI) hoặc error / error_description (OAuth), có khi kèm HTTP 200
    if (!r.ok || (d.error && d.error !== 0)) throw new Error(d.message || d.error_description || d.error_name || `Zalo trả lỗi ${d.error ?? r.status}`);
    return d;
  }
  const doiToken = (thamSo) => goi(`${OAUTH}/access_token`, {
    method: 'POST', headers: { secret_key: env.ZALO_APP_SECRET, 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ app_id: env.ZALO_APP_ID, ...thamSo }),
  });
  const thanhToken = (d, oaSecret) => ({ a: d.access_token, r: d.refresh_token, h: new Date(Date.now() + Number(d.expires_in || 3600) * 1000).toISOString(), s: oaSecret ?? null });

  return {
    coDu,
    pkce() {
      const verifier = crypto.randomBytes(32).toString('base64url');
      return { verifier, challenge: crypto.createHash('sha256').update(verifier).digest('base64url') };
    },
    urlDangNhap: (state, redirectUri, challenge) =>
      `${OAUTH}/permission?${new URLSearchParams({ app_id: env.ZALO_APP_ID, redirect_uri: redirectUri, code_challenge: challenge, state })}`,
    async doiCode(code, verifier) {
      if (!code) throw new Error('Thiếu mã đăng nhập Zalo');
      return thanhToken(await doiToken({ code, grant_type: 'authorization_code', code_verifier: verifier }));
    },
    async lamMoi(tk) { return thanhToken(await doiToken({ refresh_token: tk.r, grant_type: 'refresh_token' }), tk.s); },
    async layOA(access) {
      const d = await goi(`${OPEN}/v2.0/oa/getoa`, { headers: { access_token: access } });
      return { id: String(d.data?.oa_id || ''), ten: String(d.data?.name || 'Zalo OA').slice(0, 200) };
    },
    /** Tên hiển thị của người dùng Zalo (đã quan tâm / đã nhắn OA). */
    async layTenKhach(access, userId) {
      const d = await goi(`${OPEN}/v3.0/oa/user/detail?${new URLSearchParams({ data: JSON.stringify({ user_id: userId }) })}`, { headers: { access_token: access } });
      return String(d.data?.display_name || '').trim() || null;
    },
    async guiTin(access, userId, noiDung) {
      const d = await goi(`${OPEN}/v3.0/oa/message/cs`, {
        method: 'POST', headers: { access_token: access, 'Content-Type': 'application/json' },
        body: JSON.stringify({ recipient: { user_id: userId }, message: { text: noiDung } }),
      });
      return d.data?.message_id || null;
    },
  };
}

/** Kiểm chữ ký webhook Zalo. Header "X-ZEvent-Signature: mac=<hex>". */
function dungChuKyZalo(raw, body, chuKy, oaSecret) {
  if (!oaSecret || typeof chuKy !== 'string') return false;
  const nhan = Buffer.from(chuKy.replace(/^mac=/, ''));
  const mong = Buffer.from(crypto.createHash('sha256').update(`${body?.app_id ?? ''}${raw.toString('utf8')}${body?.timestamp ?? ''}${oaSecret}`).digest('hex'));
  return nhan.length === mong.length && crypto.timingSafeEqual(nhan, mong);
}

const docTokenZalo = (chuoi, env) => JSON.parse(giaiMa(chuoi, env));
const ghiTokenZalo = (tk, env) => maHoa(JSON.stringify(tk), env);

/**
 * Access token còn dùng được (làm mới nếu còn < 5 phút). Hai máy chủ cùng làm mới: chỉ bản khớp token cũ được ghi (refresh dùng một lần),
 * bản thua đọc lại token mới đã lưu. Trả { access, tk }.
 */
async function tokenZaloHopLe({ db, zalo, env, taiKhoan, chuoi }) {
  const tk = docTokenZalo(chuoi, env);
  if (tk.a && new Date(tk.h) - Date.now() > 5 * 60 * 1000) return { access: tk.a, tk };
  const docLai = async () => {
    const lai = await db.rpc('lay_token_kenh', { p_kenh: 'zalo', p_tai_khoan: taiKhoan });
    if (lai.error || !lai.data) throw new Error('Không đọc lại được token Zalo');
    return lai.data;
  };
  let moi;
  try { moi = await zalo.lamMoi(tk); } catch (e) {
    // máy chủ khác vừa làm mới trước (refresh token cũ đã bị dùng) → dùng token nó đã lưu; không phải thì là lỗi thật
    const hienTai = await docLai();
    if (hienTai !== chuoi) { const tk2 = docTokenZalo(hienTai, env); return { access: tk2.a, tk: tk2 }; }
    throw e;
  }
  const r = await db.rpc('ket_noi_cap_token', { p_kenh: 'zalo', p_tai_khoan: taiKhoan, p_token_cu: chuoi, p_token_moi: ghiTokenZalo(moi, env) });
  if (r.error) throw new Error(r.error.message);
  if (r.data) return { access: moi.a, tk: moi };
  const tk2 = docTokenZalo(await docLai(), env);
  return { access: tk2.a, tk: tk2 };
}

module.exports = { taoZalo, dungChuKyZalo, docTokenZalo, ghiTokenZalo, tokenZaloHopLe };
