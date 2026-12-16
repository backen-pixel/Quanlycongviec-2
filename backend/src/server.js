const fs = require('fs');
const path = require('path');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const compression = require('compression');
const rateLimit = require('express-rate-limit');
const config = require('./config');
const { canDangNhap } = require('./middleware/auth');

const app = express();
app.set('trust proxy', Number(process.env.TRUST_PROXY_HOPS) || 1);
// CSP cho trang web do chính máy chủ này phục vụ (production): font Google, ảnh khách gửi (https), Supabase Realtime của chat
const supa = new URL(config.supabaseUrl);
app.use(helmet({ contentSecurityPolicy: { directives: {
  'style-src': ["'self'", "'unsafe-inline'", 'https://fonts.googleapis.com'],
  'font-src': ["'self'", 'data:', 'https://fonts.gstatic.com'],
  'img-src': ["'self'", 'data:', 'blob:', 'https:'],
  'media-src': ["'self'", 'blob:', 'https:'],   // video / ghi âm khách gửi qua hộp thư
  'connect-src': ["'self'", supa.origin, `wss://${supa.host}`],
} } }));
app.use(cors({ origin: config.corsOrigins, exposedHeaders: ['X-Da-Cat', 'X-Tran-Dong'] }));
app.use(compression());
// Webhook mạng xã hội: trước express.json vì kiểm chữ ký cần body gốc; không qua đăng nhập (xác thực bằng chữ ký)
app.use('/api/webhooks', require('./routes/webhook').taoRouter());
// Meta: Data Deletion Callback (công khai, xác thực bằng signed_request ký App Secret)
app.use('/api/data-deletion', require('./routes/xoaDuLieu').taoRouter());
app.use(express.json({ limit: '2mb' })); // nhập CSV tối đa 500 dòng
app.use(morgan('dev'));

app.get('/api/suc-khoe', (req, res) => res.json({ ok: true, luc: Date.now() }));
// theoEmail: đếm theo IP + email — sau proxy (Render Static Site chuyển /api) nhiều người có thể chung một IP, không để cả công ty bị khoá vì một người
// chiThatBai: chỉ đếm lần THẤT BẠI (mã >= 400) — cả văn phòng dùng chung IP đăng nhập đầu giờ không tự khoá nhau (T-447 582-2)
const gioiHan = (phut, lan, theoEmail, chiThatBai) => rateLimit({ windowMs: phut * 60_000, limit: lan, message: { loi: `Thử quá nhiều lần, đợi ${phut} phút` },
  ...(chiThatBai && { skipSuccessfulRequests: true }),
  ...(theoEmail && { keyGenerator: (req) => `${req.ip}|${String(req.body?.email || '').trim().toLowerCase()}` }) });
// T-447 NODE-2: limiter chỉ theo IP xếp chồng limiter IP+email (một IP không dò được nhiều tài khoản); /kiem-ma theo IP.
// Ngưỡng đọc từ biến môi trường chỉ để test chạy nhanh — mặc định giữ nguyên.
const nguong = (ten, mac) => Number(process.env[ten]) || mac;
app.use('/api/auth/dang-nhap', gioiHan(15, nguong('GIOI_HAN_DANG_NHAP_IP', 100), false, true));
app.use('/api/auth/kiem-ma', gioiHan(15, nguong('GIOI_HAN_KIEM_MA', 30)));
app.use('/api/auth/dang-nhap', gioiHan(15, 20, true));   // chặn dò mật khẩu từng tài khoản
app.use('/api/auth/dang-ky', gioiHan(60, 5));            // chặn tạo workspace hàng loạt
app.use('/api/auth/quen-mat-khau', gioiHan(15, 5, true));
app.use('/api/auth', require('./routes/auth'));
app.use('/api/to-chuc', canDangNhap, require('./routes/toChuc'));
app.use('/api/nhan-vien', canDangNhap, require('./routes/nhanVien'));
app.use('/api/de-nghi-khoa', canDangNhap, require('./routes/deNghiKhoa'));
app.use('/api/phan-quyen', canDangNhap, require('./routes/phanQuyen'));
app.use('/api/luong', canDangNhap, require('./routes/luong'));
app.use('/api/thue', canDangNhap, require('./routes/thue'));
app.use('/api/lich', canDangNhap, require('./routes/lich'));
app.use('/api/nghi-phep', canDangNhap, require('./routes/nghiPhep'));
app.use('/api/bang-luong', canDangNhap, require('./routes/bangLuong'));
app.use('/api/ban-ghi', canDangNhap, require('./routes/banGhi'));
app.use('/api/ban-ghi', canDangNhap, require('./routes/banGhiKhoi'));
// Facebook chuyển về sau đăng nhập: không có phiên → gắn TRƯỚC canDangNhap; tự kiểm state ký + cookie
const { DUONG_NGOAI } = require('./routes/ketNoi');
app.get(DUONG_NGOAI.fbCallback, require('./routes/ketNoi').taoGoiLai());
app.get(DUONG_NGOAI.zaloCallback, require('./routes/ketNoi').taoGoiLaiZalo());
app.use('/api/ket-noi', canDangNhap, require('./routes/ketNoi').taoRouter());
app.use('/api/hop-thu', canDangNhap, require('./routes/hopThu'));
app.use('/api/chat', canDangNhap, require('./routes/chat'));
// AI: mỗi người tối đa 20 lượt hỏi / phút (chặn chạy vòng tốn token); hạn mức tháng kiểm trong DB
app.use('/api/huong-dan', canDangNhap, require('./routes/huongDan'));   // hướng dẫn theo trang (chữ tĩnh, không AI)
app.use('/api/ai', canDangNhap, rateLimit({ windowMs: 60_000, limit: 20, keyGenerator: (req) => req.user.id, message: { loi: 'Hỏi quá nhanh, đợi một phút' } }), require('./routes/ai'));
app.use('/api/oauth', canDangNhap, require('./routes/oauth'));
app.use('/api/bao-cao-ngay', canDangNhap, require('./routes/baoCaoNgay'));
app.use('/api/bao-cao-module', canDangNhap, require('./routes/baoCaoModule'));
app.use('/api/cai-dat-module', canDangNhap, require('./routes/caiDatModule'));
app.use('/api/kpi', canDangNhap, require('./routes/kpiModule'));
app.use('/api/hang-hoa', canDangNhap, require('./routes/hangHoa'));
app.use('/api/chung-tu', canDangNhap, require('./routes/chungTu'));
app.use('/api/hanh-trinh', canDangNhap, require('./routes/hanhTrinh'));
app.use('/api/han', canDangNhap, require('./routes/hanThe'));   // 415 đề nghị đổi hạn, 417 hạn chốt của khách
app.use('/api/du-an', canDangNhap, require('./routes/duAn'));   // 285: chi tiết dự án
app.use('/api/du-an-erp', canDangNhap, require('./routes/duAnErp'));        // docs/23 T2: số từng phần ERP
app.use('/api/du-an-gop', canDangNhap, require('./routes/duAnTienGop'));    // docs/23 T3: vật tư + tiền gộp
app.use('/api/thu-mua', canDangNhap, require('./routes/thuMua'));   // 264: thu mua + kho
app.use('/api/khach-hang', canDangNhap, require('./routes/khachHang'));
app.use('/api/theo-doi-module', canDangNhap, require('./routes/theoDoiModule'));
app.use('/api', canDangNhap, require('./routes/nhatKy'));
// Cổng MCP (/mcp + /.well-known/…) — tự xác thực bằng token OAuth, ngoài /api
app.use(require('./mcp/congMcp'));

app.use('/api', (req, res) => res.status(404).json({ loi: 'Không có API này' }));
// Có bản build web (frontend/dist) thì phục vụ luôn: web + API + MCP cùng một địa chỉ (Render: một Web Service)
const WEB = path.join(__dirname, '../../frontend/dist');
if (fs.existsSync(path.join(WEB, 'index.html'))) {
  app.use(express.static(WEB, { index: false, maxAge: '1h', setHeaders: (res, f) => { if (f.includes(`${path.sep}assets${path.sep}`)) res.setHeader('Cache-Control', 'public, max-age=31536000, immutable'); } }));
  app.get('/{*duong}', (req, res) => res.sendFile(path.join(WEB, 'index.html'), { headers: { 'Cache-Control': 'no-cache' } }));   // đường dẫn của React Router
}
// Express 5 tự chuyển lỗi async vào đây
app.use((err, req, res, _next) => {
  // lỗi của người gửi do body-parser gắn sẵn mã 4xx (JSON hỏng 400, quá lớn 413) → không phải lỗi máy chủ
  if (err.expose && err.status >= 400 && err.status < 500) return res.status(err.status).json({ loi: 'Dữ liệu gửi lên không hợp lệ hoặc quá lớn' });
  console.error('[loi]', err);
  res.status(500).json({ loi: require('./helpers/loiSupabase').LOI_CHUNG });
});

if (require.main === module) {
  app.listen(config.port, config.host, () => console.log(`API chạy ở http://${config.host}:${config.port}`));
  // Thợ chạy nền quy trình (nút Chờ, email). Mặc định chỉ bật ở production: máy dev trỏ DB thật mà thiếu SMTP sẽ đánh lỗi email thật.
  // LUONG_THO=bat ép bật, LUONG_THO=tat ép tắt. Thiếu khoá service thì các việc đó nằm chờ trong hàng đợi.
  const thoBat = process.env.LUONG_THO ? process.env.LUONG_THO === 'bat' : process.env.NODE_ENV === 'production';
  if (config.supabaseSecretKey && thoBat) {
    const tho = require('./luong/thoChayNen');
    tho.batDau({ db: require('./config/supabase').supabaseQuanTri(), guiEmail: tho.taoGuiEmail(), appUrl: process.env.APP_URL || config.corsOrigins[0] });
    console.log(`Thợ chạy nền quy trình: bật${process.env.SMTP_URL ? '' : ' (chưa cấu hình SMTP_URL — email sẽ báo lỗi)'}`);
  }
  // Render Free: tự gọi địa chỉ công khai mỗi 10 phút để không ngủ (GIU_THUC_PHUT=0 để tắt)
  require('./giuThuc').batGiuThuc();
}

module.exports = app;
