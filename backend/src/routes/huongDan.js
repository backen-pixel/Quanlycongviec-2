/**
 * Hướng dẫn theo trang (chỉ chữ, không gọi AI, không đọc CSDL): GET /api/huong-dan/trang?duong_dan=/modules/crm/debts
 * → { man: {ten, phan_he, mo_ta} | null, viec: [{ma, viec, menu, quyen, buoc[], nut}] }. Nội dung lấy từ kien-thuc/huong-dan.json
 * (cùng kho trợ lý AI dùng). `nut` = mốc data-huong-dan trên giao diện — để sau này làm tour.
 * Bài học video (mục Kiến thức): GET /bai-hoc → danh sách kèm đường tệp trong kho Supabase 'kien_thuc'.
 */
const express = require('express');
const { z } = require('zod');
const { huongDanTrang } = require('../ai/huongDan');
const { bai: BAI } = require('../ai/kien-thuc/bai-hoc.json');


const router = express.Router();
router.get('/trang', (req, res) => {
  const p = z.string().trim().startsWith('/', 'Đường dẫn phải bắt đầu bằng /').max(300).safeParse(req.query.duong_dan);
  if (!p.success) return res.status(400).json({ loi: 'Thiếu đường dẫn trang' });
  const ten = z.string().trim().max(100).optional().safeParse(req.query.ten);
  res.json(huongDanTrang(p.data, ten.success ? ten.data : undefined));
});

// Kiến thức (/kien-thuc): bài học video. Danh sách từ kien-thuc/bai-hoc.json; tệp nằm ở kho Supabase 'kien_thuc' (612),
// trình duyệt tự ký link xem bằng phiên của người dùng. Phụ đề trong kho là .vtt (script tai-video-kien-thuc.js đổi từ .srt).
router.get('/bai-hoc', (_req, res) => res.json(BAI.map((b) => ({ ...b, phu_de: b.phu_de ? b.phu_de.replace(/\.srt$/, '.vtt') : null }))));

module.exports = router;
