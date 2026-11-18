import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'

export default defineConfig({
  plugins: [react(), tailwindcss()],
  // dev: chuyển /api sang backend Express để khỏi lo CORS
  // API_URL: khi backend phải chạy cổng khác (vd. 4000 đang bận)
  // /mcp + /.well-known: cổng MCP cho Claude — địa chỉ MCP = địa chỉ web + /mcp (production: reverse proxy làm tương tự)
  // (giữ Host gốc cho /mcp để địa chỉ trong metadata OAuth là địa chỉ web, không phải cổng nội bộ của API)
  server: { proxy: Object.fromEntries(['/api', '/mcp', '/.well-known'].map((p) => [p, { target: process.env.API_URL || 'http://127.0.0.1:4000', changeOrigin: p === '/api' }])) },
})
