/**
 * Tải video bài học (mục Kiến thức) từ docs/video lên kho Supabase 'kien_thuc' (612). Phụ đề .srt đổi sang .vtt rồi tải.
 * Chạy ở thư mục backend:  node scripts/tai-video-kien-thuc.js <ref dự án Supabase>
 * Phải gõ đúng ref của SUPABASE_URL trong .env — để không tải nhầm sang dự án khác (production: chỉ khi anh Hùng duyệt).
 * Dùng khoá secret (bỏ qua RLS) — CHỈ script này. Ghi đè tệp trùng tên; không xoá tệp nào. Không in khoá.
 */
const fs = require('fs');
const path = require('path');
const config = require('../src/config');
const { supabaseQuanTri } = require('../src/config/supabase');
const { bai } = require('../src/ai/kien-thuc/bai-hoc.json');

const GOC = path.join(__dirname, '../../docs/video');
const srtSangVtt = (srt) => `WEBVTT\n\n${srt.replace(/^\uFEFF/, '').replace(/\r/g, '').replace(/(\d\d:\d\d:\d\d),(\d{3})/g, '$1.$2')}`;

(async () => {
  const ref = (config.supabaseUrl.match(/https:\/\/([a-z0-9]+)\.supabase\.co/) || [])[1];
  if (!ref || process.argv[2] !== ref) { console.error(`Dừng: gõ ref dự án để xác nhận. .env đang trỏ tới "${ref}".`); process.exit(1); }
  const kho = supabaseQuanTri().storage.from('kien_thuc');
  let loi = 0;
  for (const b of bai) {
    const viec = [[b.video, () => fs.readFileSync(path.join(GOC, b.video)), 'video/mp4'],
      b.phu_de && [b.phu_de.replace(/\.srt$/, '.vtt'), () => Buffer.from(srtSangVtt(fs.readFileSync(path.join(GOC, b.phu_de), 'utf8'))), 'text/vtt']].filter(Boolean);
    for (const [duong, doc, loai] of viec) {
      try {
        const dl = doc();
        const { error } = await kho.upload(duong, dl, { contentType: loai, upsert: true });
        if (error) throw new Error(error.message);
        console.log(`đã tải  ${duong}  (${(dl.length / 1048576).toFixed(1)} MB)`);
      } catch (e) { loi += 1; console.error(`LỖI     ${duong}: ${e.message}`); }
    }
  }
  console.log(loi ? `Xong, ${loi} tệp lỗi.` : 'Xong, không lỗi.');
  process.exit(loi ? 1 : 0);
})();
