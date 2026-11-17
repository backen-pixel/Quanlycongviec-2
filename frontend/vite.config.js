import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'

export default defineConfig({
  plugins: [react(), tailwindcss()],
  // dev: chuyển /api sang backend Express để khỏi lo CORS
  // API_URL: khi backend phải chạy cổng khác (vd. 4000 đang bận)
  server: { proxy: { '/api': process.env.API_URL || 'http://127.0.0.1:4000' } },
})
