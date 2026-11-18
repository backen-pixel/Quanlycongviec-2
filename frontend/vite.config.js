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

export default defineConfig({
  plugins: [react(), tailwindcss(), theMetaZalo()],
  // dev: chuyển /api sang backend Express để khỏi lo CORS
  // API_URL: khi backend phải chạy cổng khác (vd. 4000 đang bận)
  // /mcp + /.well-known: cổng MCP cho Claude — địa chỉ MCP = địa chỉ web + /mcp (production: reverse proxy làm tương tự)
  // (giữ Host gốc cho /mcp để địa chỉ trong metadata OAuth là địa chỉ web, không phải cổng nội bộ của API)
  server: { proxy: Object.fromEntries(['/api', '/mcp', '/.well-known'].map((p) => [p, { target: process.env.API_URL || 'http://127.0.0.1:4000', changeOrigin: p === '/api' }])) },
})
