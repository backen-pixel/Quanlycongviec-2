/**
 * Gọi Graph API của Facebook cho "Kết nối bằng Facebook" (030, docs/11). Một Meta app cho cả nền tảng: FB_APP_ID + FB_APP_SECRET.
 * Không ghi số phiên bản Graph trong URL: dùng phiên bản mặc định của app, không hết hạn theo lịch của Meta.
 * goiMang tiêm vào để test (mặc định fetch). Lỗi Graph → ném Error với câu của Facebook.
 */
const GRAPH = 'https://graph.facebook.com';
// Quyền xin khi đăng nhập (khi app dùng Facebook Login for Business thì FB_LOGIN_CONFIG_ID quyết định quyền, bỏ scope)
const QUYEN = ['pages_show_list', 'pages_messaging', 'pages_manage_metadata', 'pages_read_engagement'];
// Trường webhook Trang đăng ký: tin khách, nút bấm, tin Trang tự gửi (để hội thoại đủ hai chiều)
const TRUONG_WEBHOOK = ['messages', 'messaging_postbacks', 'message_echoes'];

function taoGraph({ env = process.env, goiMang = fetch } = {}) {
  const coDu = () => Boolean(env.FB_APP_ID && env.FB_APP_SECRET);

  async function goi(duong, { method = 'GET', thamSo = {} } = {}) {
    const url = duong.startsWith('http') ? duong : `${GRAPH}${duong}`;
    const q = new URLSearchParams(thamSo);
    let r;
    try {
      r = method === 'GET' || method === 'DELETE'
        ? await goiMang(`${url}${url.includes('?') ? '&' : '?'}${q}`, { method, signal: AbortSignal.timeout(15000) })
        : await goiMang(url, { method, body: q, signal: AbortSignal.timeout(15000) });
    } catch { throw new Error('Không gọi được Facebook — thử lại sau'); }
    const d = await r.json().catch(() => ({}));
    if (!r.ok || d.error) throw new Error(d.error?.message || `Facebook trả lỗi ${r.status}`);
    return d;
  }

  return {
    coDu,
    /** URL hộp đăng nhập Facebook. */
    urlDangNhap(state, redirectUri) {
      const q = new URLSearchParams({ client_id: env.FB_APP_ID, redirect_uri: redirectUri, state, response_type: 'code' });
      if (env.FB_LOGIN_CONFIG_ID) q.set('config_id', env.FB_LOGIN_CONFIG_ID); else q.set('scope', QUYEN.join(','));
      return `https://www.facebook.com/dialog/oauth?${q}`;
    },
    /** code → token người dùng (chỉ ở máy chủ, dùng App Secret). */
    async doiCode(code, redirectUri) {
      const d = await goi('/oauth/access_token', { thamSo: { client_id: env.FB_APP_ID, client_secret: env.FB_APP_SECRET, redirect_uri: redirectUri, code } });
      // đổi sang token dài hạn: token Trang lấy từ token người dùng dài hạn thì không hết hạn (từ token ngắn hạn chỉ ~1 giờ)
      const dai = await goi('/oauth/access_token', { thamSo: { grant_type: 'fb_exchange_token', client_id: env.FB_APP_ID, client_secret: env.FB_APP_SECRET, fb_exchange_token: d.access_token } });
      return dai.access_token;
    },
    /** Các Trang người dùng quản lý, kèm page token: [{ id, ten, tasks, token }] (tối đa 500). */
    async dsTrang(tokenNguoiDung) {
      const ra = [];
      let tiep = `${GRAPH}/me/accounts?${new URLSearchParams({ fields: 'id,name,access_token,tasks', limit: '100', access_token: tokenNguoiDung })}`;
      while (tiep && ra.length < 500) {
        const d = await goi(tiep);
        for (const p of d.data || []) if (p.id && p.access_token) ra.push({ id: String(p.id), ten: String(p.name || p.id).slice(0, 200), tasks: p.tasks || [], token: p.access_token });
        tiep = d.paging?.next || null;
      }
      return ra;
    },
    /** Đăng ký Trang vào webhook của app (bước hay bị quên nhất ở QLCV1). */
    async dangKyWebhook(idTrang, tokenTrang) {
      await goi(`/${encodeURIComponent(idTrang)}/subscribed_apps`, { method: 'POST', thamSo: { subscribed_fields: TRUONG_WEBHOOK.join(','), access_token: tokenTrang } });
    },
    /**
     * Tên khách theo PSID. 1) User Profile API — cần Meta duyệt "Business Asset User Profile Access";
     * 2) không được thì đọc người tham gia hội thoại của Trang (/{page}/conversations?user_id=) — chỉ cần pages_messaging.
     * Cả hai không ra tên → ném lỗi của cách 1.
     */
    async layTenKhach(psid, tokenTrang, idTrang) {
      try {
        const d = await goi(`/${encodeURIComponent(psid)}`, { thamSo: { fields: 'name,first_name,last_name', access_token: tokenTrang } });
        const ten = (d.name || [d.first_name, d.last_name].filter(Boolean).join(' ')).trim();
        if (ten) return ten;
        throw new Error('Facebook không trả tên');
      } catch (loi1) {
        if (!idTrang) throw loi1;
        const d = await goi(`/${encodeURIComponent(idTrang)}/conversations`,
          { thamSo: { platform: 'messenger', user_id: psid, fields: 'participants', access_token: tokenTrang } }).catch(() => null);
        const nguoi = d?.data?.flatMap((h) => h.participants?.data || []).find((p) => String(p.id) === String(psid));
        if (nguoi?.name) return String(nguoi.name);
        throw loi1;
      }
    },
    /** Trả lời khách (Send API, trong khung 24 giờ). Trả message_id của Facebook. */
    async guiTin(psid, noiDung, tokenTrang) {
      const d = await goi('/me/messages', { method: 'POST', thamSo: {
        recipient: JSON.stringify({ id: psid }), messaging_type: 'RESPONSE', message: JSON.stringify({ text: noiDung }), access_token: tokenTrang } });
      return d.message_id || null;
    },
    async huyWebhook(idTrang, tokenTrang) {
      await goi(`/${encodeURIComponent(idTrang)}/subscribed_apps`, { method: 'DELETE', thamSo: { access_token: tokenTrang } });
    },
    /** Token còn dùng được không + quyền thật + hạn. { hopLe, loi, quyen, hetHan, idTrang } */
    async kiemToken(token) {
      const d = await goi('/debug_token', { thamSo: { input_token: token, access_token: `${env.FB_APP_ID}|${env.FB_APP_SECRET}` } });
      const x = d.data || {};
      return {
        hopLe: Boolean(x.is_valid) && String(x.app_id) === String(env.FB_APP_ID),
        loi: x.is_valid ? (String(x.app_id) === String(env.FB_APP_ID) ? null : 'Token do app khác phát hành') : (x.error?.message || 'Token không còn dùng được'),
        quyen: Array.isArray(x.scopes) ? x.scopes : [],
        hetHan: x.expires_at ? new Date(x.expires_at * 1000).toISOString() : null,  // 0 = không hết hạn
        idTrang: x.profile_id ? String(x.profile_id) : null,
      };
    },
    /** App ID + App Secret có khớp nhau không (Graph trả lỗi nếu sai). Trả tên app. */
    async kiemApp(appId, appSecret) {
      const d = await goi(`/${encodeURIComponent(appId)}`, { thamSo: { fields: 'id,name', access_token: `${appId}|${appSecret}` } });
      if (String(d.id) !== String(appId)) throw new Error('App ID không khớp');
      return d.name || null;
    },
    /**
     * Kiểm một Trang chỉ bằng token của Trang (không cần App Secret): token thuộc Trang nào, Trang đang gửi tin cho app nào.
     * Tin chỉ về QLCV2 khi Trang đăng ký với đúng app QLCV2 (FB_APP_ID) và có trường messages.
     */
    async kiemTrang(idTrang, tokenTrang) {
      let me;
      try { me = await goi('/me', { thamSo: { fields: 'id,name', access_token: tokenTrang } }); } catch (e) { return { tokenOk: false, loi: e.message }; }
      const kq = { tokenOk: true, ten: me.name || null, dungTrang: String(me.id) === String(idTrang), ungDung: [], loiApp: null };
      try {
        const d = await goi(`/${encodeURIComponent(idTrang)}/subscribed_apps`, { thamSo: { access_token: tokenTrang } });
        kq.ungDung = (d.data || []).map((a) => ({ id: String(a.id), ten: a.name || null, truong: Array.isArray(a.subscribed_fields) ? a.subscribed_fields : [] }));
      } catch (e) { kq.loiApp = e.message; }
      const qlcv2 = env.FB_APP_ID ? kq.ungDung.find((a) => a.id === String(env.FB_APP_ID)) : null;
      kq.appQlcv2 = env.FB_APP_ID || null;
      kq.daDangKyQlcv2 = env.FB_APP_ID ? Boolean(qlcv2) : null;   // null = máy chủ chưa đặt FB_APP_ID nên chưa so được
      kq.coTruongTin = qlcv2 ? qlcv2.truong.includes('messages') : null;
      return kq;
    },
  };
}

module.exports = { taoGraph, QUYEN, TRUONG_WEBHOOK };
