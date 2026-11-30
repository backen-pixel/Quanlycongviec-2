import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'

// Xác thực tên miền với Zalo for Developers: dán thẻ <meta> Zalo cấp vào biến ZALO_META (Render › Static Site › Environment)
// → build chèn vào <head> (Zalo đọc HTML gốc, không chạy JS). Chỉ nhận đúng một thẻ meta; sai dạng thì dừng build, bản cũ vẫn chạy.
const theMetaZalo = () => ({
  name: 'the-meta-zalo',
  transformIndexHtml(html) {
    const m = (process.env.ZALO_META || '').trim();
    if (!m) return html;
    if (!/^<meta\s[^<>]*\/?>$/i.test(m)) throw new Error('ZALO_META phải là đúng một thẻ <meta ...> do Zalo cấp');
    return html.replace('</head>', `  ${m}\n  </head>`);
  },
})

// Trang công khai cho Meta / Zalo kiểm tra (HTML tĩnh, không cần JS, không cần đăng nhập): /privacy, /data-deletion.
// Tên đơn vị vận hành + email liên hệ lấy từ biến DON_VI_VAN_HANH, EMAIL_LIEN_HE (Render › Static Site) — thông tin pháp lý, không ghi cứng.
const TRANG_CONG_KHAI = { '/privacy': '/privacy.html', '/data-deletion': '/data-deletion.html' }   // Render: rewrite trong render.yaml
const escHtml = (s) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c])
const trangCongKhai = () => ({
  name: 'trang-cong-khai',
  transformIndexHtml(html) {
    const email = (process.env.EMAIL_LIEN_HE || '').trim()
    if (email && !/^[^\s@<>"']+@[^\s@<>"']+\.[a-z]{2,}$/i.test(email)) throw new Error('EMAIL_LIEN_HE không phải email hợp lệ')
    return html.replaceAll('__DON_VI__', escHtml((process.env.DON_VI_VAN_HANH || '').trim() || '[chưa khai báo đơn vị vận hành]'))
      .replaceAll('__EMAIL__', escHtml(email || '[chưa khai báo email liên hệ]'))
  },
  configureServer(server) {   // máy dev: /privacy → privacy.html như trên Render
    server.middlewares.use((req, _res, next) => { const p = req.url.split('?')[0]; if (TRANG_CONG_KHAI[p]) req.url = TRANG_CONG_KHAI[p]; next() })
  },
})
const tep = (f) => fileURLToPath(new URL(f, import.meta.url))

// Mã phiên bản mỗi lần build: commit Render đang build (RENDER_GIT_COMMIT) + giờ build. Gắn vào mã (__PHIEN_BAN__) và ghi
// dist/phien-ban.json — trình duyệt đang mở so hai giá trị, khác nhau là đã có bản mới (lib/capNhat.jsx) → tự tải lại, khỏi xoá cache.
const PHIEN_BAN = `${(process.env.RENDER_GIT_COMMIT || 'local').slice(0, 7)}-${Date.now().toString(36)}`
const phienBan = () => ({
  name: 'phien-ban',
  config: () => ({ define: { __PHIEN_BAN__: JSON.stringify(PHIEN_BAN) } }),
  generateBundle() { this.emitFile({ type: 'asset', fileName: 'phien-ban.json', source: JSON.stringify({ phien_ban: PHIEN_BAN }) }) },
})

export default defineConfig({
  plugins: [react(), tailwindcss(), theMetaZalo(), trangCongKhai(), phienBan()],
  build: { rollupOptions: { input: { main: tep('./index.html'), privacy: tep('./privacy.html'), xoa: tep('./data-deletion.html') } } },
  // dev: chuyển /api sang backend Express để khỏi lo CORS
  // API_URL: khi backend phải chạy cổng khác (vd. 4000 đang bận)
  // /mcp + /.well-known: cổng MCP cho Claude — địa chỉ MCP = địa chỉ web + /mcp (production: reverse proxy làm tương tự)
  // (giữ Host gốc cho /mcp để địa chỉ trong metadata OAuth là địa chỉ web, không phải cổng nội bộ của API)
  server: { proxy: Object.fromEntries(['/api', '/mcp', '/.well-known'].map((p) => [p, { target: process.env.API_URL || 'http://127.0.0.1:4000', changeOrigin: p === '/api' }])) },
})
