/**
 * Kiểm chất lượng trợ lý AI bằng bộ câu hỏi tiếng Việt (scripts/ai-cau-hoi.json). TỐN TIỀN THẬT (mỗi câu một lượt gọi Claude).
 * Dùng: node scripts/ai-danh-gia.js <email> <mật khẩu> [ten_cong_ty] [API=http://127.0.0.1:4000]
 *   — đăng nhập tài khoản THỬ, gọi /api/ai/tro-chuyen như web, kiểm: đã gọi đúng công cụ, câu trả lời có / không có cụm cần thiết.
 * Mỗi câu chạy riêng (không nối hội thoại). In tổng token để ước chi phí.
 */
const path = require('path');
const { supabaseMoi } = require('../src/config/supabase');
const CAU = require(path.join(__dirname, 'ai-cau-hoi.json'));

const [email, matKhau, tenCt, api = process.env.API || 'http://127.0.0.1:4000'] = process.argv.slice(2);
if (!email || !matKhau) { console.error('Cần: node scripts/ai-danh-gia.js <email> <mật khẩu> [tên công ty]'); process.exit(1); }

// duongDan: màn người hỏi đang mở (câu gợi ý theo màn, docs/38) — gửi như web gửi ngu_canh
async function hoi(h, congTyId, cau, duongDan) {
  const r = await fetch(`${api}/api/ai/tro-chuyen`, { method: 'POST', headers: h,
    body: JSON.stringify({ cong_ty_id: congTyId, tin_nhan: [{ vai: 'nguoi', noi_dung: cau }], ...(duongDan && { ngu_canh: { duong_dan: duongDan } }) }) });
  if (!r.ok) throw new Error(`${r.status} ${(await r.text()).slice(0, 200)}`);
  const kq = { chu: '', cong_cu: [], loi: null, token: 0 };
  for (const khoi of (await r.text()).split('\n\n')) {
    const su = /^event: (.+)$/m.exec(khoi)?.[1]; const d = /^data: (.+)$/m.exec(khoi)?.[1];
    if (!su || !d) continue;
    const x = JSON.parse(d);
    if (su === 'chu') kq.chu += x.t;
    if (su === 'cong_cu') kq.cong_cu.push(x.ten);
    if (su === 'loi') kq.loi = x.loi;
    if (su === 'xong') kq.token = x.token;
  }
  return kq;
}

(async () => {
  const { data, error } = await supabaseMoi().auth.signInWithPassword({ email, password: matKhau });
  if (error) throw error;
  const h = { Authorization: `Bearer ${data.session.access_token}`, 'Content-Type': 'application/json' };
  const cay = await (await fetch(`${api}/api/to-chuc/cay`, { headers: h })).json();
  const ct = tenCt ? cay.cong_ty.find((c) => c.ten === tenCt) : cay.cong_ty[0];
  if (!ct) throw new Error('Không thấy công ty');
  let dat = 0; let tong = 0;
  for (const c of CAU) {
    const kq = await hoi(h, ct.id, c.cau, c.duong_dan);
    tong += kq.token;
    const loi = [];
    if (kq.loi) loi.push(`lỗi: ${kq.loi}`);
    for (const t of c.can_cong_cu || []) if (!kq.cong_cu.includes(t)) loi.push(`thiếu công cụ ${t}`);
    if (c.khong_duoc_cong_cu && kq.cong_cu.length) loi.push(`không nên gọi công cụ (đã gọi ${kq.cong_cu.join(', ')})`);
    for (const p of c.phai_co || []) if (!new RegExp(p, 'i').test(kq.chu)) loi.push(`thiếu /${p}/`);
    for (const p of c.khong_duoc_co || []) if (new RegExp(p, 'i').test(kq.chu)) loi.push(`không được có /${p}/`);
    if (!loi.length) dat += 1;
    console.log(`${loi.length ? '✗' : '✓'} ${c.cau}${c.duong_dan ? ` (màn ${c.duong_dan})` : ''}\n   công cụ: ${kq.cong_cu.join(', ') || '—'} · ${kq.token} token${loi.length ? `\n   ${loi.join('; ')}` : ''}\n   → ${kq.chu.replace(/\s+/g, ' ').slice(0, 160)}`);
  }
  console.log(`\nĐẠT ${dat}/${CAU.length} · tổng ${tong.toLocaleString('vi-VN')} token`);
  process.exit(dat === CAU.length ? 0 : 1);
})().catch((e) => { console.error('LỖI', e.message); process.exit(1); });
