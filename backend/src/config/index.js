const path = require('path');
// .env nằm ở gốc repo (dùng chung cho backend + script)
require('dotenv').config({ path: path.join(__dirname, '../../../.env'), quiet: true });

function batBuoc(ten) {
  const v = process.env[ten];
  if (!v) throw new Error(`Thiếu biến môi trường ${ten} (xem .env.example)`);
  return v;
}

module.exports = {
  port: Number(process.env.PORT) || 4000,
  // dev chỉ nghe trên máy này (máy cùng Wi-Fi không gọi thẳng API được); production mở ra ngoài, hoặc đặt HOST
  host: process.env.HOST || (process.env.NODE_ENV === 'production' ? '0.0.0.0' : '127.0.0.1'),
  supabaseUrl: batBuoc('SUPABASE_URL'),
  supabasePublishableKey: batBuoc('SUPABASE_PUBLISHABLE_KEY'),
  // chỉ script seed/vận hành dùng; route API KHÔNG dùng khoá này
  supabaseSecretKey: process.env.SUPABASE_SECRET_KEY,
  corsOrigins: (process.env.CORS_ORIGINS || 'http://localhost:5173').split(',').map((s) => s.trim()),
};
