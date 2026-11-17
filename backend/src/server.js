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
app.use(helmet());
app.use(cors({ origin: config.corsOrigins }));
app.use(compression());
app.use(express.json({ limit: '2mb' })); // nhập CSV tối đa 500 dòng
app.use(morgan('dev'));

app.get('/api/suc-khoe', (req, res) => res.json({ ok: true, luc: Date.now() }));
const gioiHan = (phut, lan) => rateLimit({ windowMs: phut * 60_000, limit: lan, message: { loi: `Thử quá nhiều lần, đợi ${phut} phút` } });
app.use('/api/auth/dang-nhap', gioiHan(15, 20));   // chặn dò mật khẩu
app.use('/api/auth/dang-ky', gioiHan(60, 5));      // chặn tạo workspace hàng loạt
app.use('/api/auth/quen-mat-khau', gioiHan(15, 5));
app.use('/api/auth', require('./routes/auth'));
app.use('/api/to-chuc', canDangNhap, require('./routes/toChuc'));
app.use('/api/nhan-vien', canDangNhap, require('./routes/nhanVien'));
app.use('/api/phan-quyen', canDangNhap, require('./routes/phanQuyen'));
app.use('/api/luong', canDangNhap, require('./routes/luong'));
app.use('/api/thue', canDangNhap, require('./routes/thue'));
app.use('/api/lich', canDangNhap, require('./routes/lich'));
app.use('/api/nghi-phep', canDangNhap, require('./routes/nghiPhep'));
app.use('/api/bang-luong', canDangNhap, require('./routes/bangLuong'));
app.use('/api/ban-ghi', canDangNhap, require('./routes/banGhi'));
app.use('/api/chat', canDangNhap, require('./routes/chat'));
// AI: mỗi người tối đa 20 lượt hỏi / phút (chặn chạy vòng tốn token); hạn mức tháng kiểm trong DB
app.use('/api/ai', canDangNhap, rateLimit({ windowMs: 60_000, limit: 20, keyGenerator: (req) => req.user.id, message: { loi: 'Hỏi quá nhanh, đợi một phút' } }), require('./routes/ai'));
app.use('/api', canDangNhap, require('./routes/nhatKy'));

app.use('/api', (req, res) => res.status(404).json({ loi: 'Không có API này' }));
// Express 5 tự chuyển lỗi async vào đây
app.use((err, req, res, _next) => {
  console.error('[loi]', err);
  res.status(500).json({ loi: 'Lỗi máy chủ' });
});

if (require.main === module) {
  app.listen(config.port, config.host, () => console.log(`API chạy ở http://${config.host}:${config.port}`));
}

module.exports = app;
