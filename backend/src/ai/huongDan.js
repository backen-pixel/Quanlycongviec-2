/**
 * Tra kho hướng dẫn (kien-thuc/huong-dan.json) bằng từ khoá — chưa cần embedding (docs/07 §5).
 * Không dấu hoá cả câu hỏi lẫn kho để "xin nghi phep" vẫn khớp "xin nghỉ phép".
 */
const KHO = require('./kien-thuc/huong-dan.json');

const bo = (s) => String(s).normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase();
// từ hỏi chung, không giúp phân biệt việc nào
const DUNG = new Set(['o', 'dau', 'lam', 'sao', 'the', 'nao', 'toi', 'cach', 'muon', 'can', 'minh', 'duoc', 'khong', 'cua', 'va', 'de',
  'thi', 'la', 'mot', 'nhung', 'cho', 'giup', 'hay', 'ra', 'vao', 'trong', 'voi', 'bang', 'gi', 'nhe', 'vay', 'nhu', 'em', 'anh', 'chi', 'ban']);
const tu = (s) => bo(s).split(/[^a-z0-9]+/).filter((w) => w.length > 1 && !DUNG.has(w));
const dien = (s, m) => s && s.replace(/\{ma\}/g, m.ma).replace(/\{ten\}/g, m.ten);

/** Việc trong kho, mở rộng việc kiểu module cho từng module công ty đang dùng. */
function dsViec(modules = []) {
  return KHO.viec.flatMap((v) => (!v.module ? [v] : modules.map((m) => ({
    ...v, viec: dien(v.viec, m), duong_dan: dien(v.duong_dan, m), menu: dien(v.menu, m), quyen: dien(v.quyen, m),
    // tên phần chỉ để phân biệt phần nào (+1), không là cụm từ khoá: "tạm dừng lệnh sản xuất" không được ra "Tạo mới trong Sản xuất"
    ten_phan: [m.ten, m.ma.replace(/_/g, ' ')],
  }))));
}

/** Xếp hạng việc khớp câu hỏi: cụm từ khoá nằm trọn trong câu +3, mỗi từ trùng +1. Dưới 2 điểm coi như không khớp. */
function timHuongDan(cauHoi, modules = []) {
  const q = bo(cauHoi);
  const tuHoi = new Set(tu(cauHoi));
  return dsViec(modules)
    .map((v) => {
      const cum = v.tu_khoa.filter((k) => q.includes(bo(k))).length;
      const phan = (v.ten_phan || []).some((k) => q.includes(bo(k))) ? 1 : 0;
      const trung = new Set(tu(`${v.tu_khoa.join(' ')} ${v.ten_phan ? '' : v.viec}`).filter((w) => tuHoi.has(w))).size;
      return { v, diem: cum * 3 + trung + phan };
    })
    .filter((x) => x.diem >= 2)
    .sort((a, b) => b.diem - a.diem)
    .map((x) => x.v);
}

/** Tên màn hình từ đường dẫn web gửi lên (bỏ ?query; /nhan-vien/<id> → mẫu /nhan-vien/:id). */
function manHinh(duongDan) {
  const p = String(duongDan || '').split('?')[0].replace(/\/+$/, '') || '/';
  if (KHO.man_hinh[p]) return KHO.man_hinh[p];
  const mau = Object.keys(KHO.man_hinh).find((k) => k.includes(':') && new RegExp(`^${k.replace(/:[a-z]+/g, '[^/]+')}$`).test(p));
  return mau ? KHO.man_hinh[mau] : null;
}

/**
 * Hướng dẫn theo trang (nút "?" → Hướng dẫn trang này): mô tả màn + các việc làm được ngay ở đúng đường dẫn đó, mỗi việc có các bước.
 * Việc kiểu module ({ma}) lấy mã phần từ đường dẫn. Giữ `nut` (data-huong-dan) để sau này dựng tour chỉ vào nút thật.
 */
function huongDanTrang(duongDan, tenPhan) {
  const p = String(duongDan || '').split('?')[0].replace(/\/+$/, '') || '/';
  const ma = (p.match(/^\/modules\/([a-z_]+)/) || [])[1];
  const m = { ma, ten: tenPhan || ma };   // tên phần do web gửi (vd. "Lắp đặt – Vận chuyển"), không có thì dùng mã
  const goc = (d) => d.split('?')[0].replace(/\/+$/, '');
  // trang có tên riêng trong kho (vd. /projects/deadlines) chỉ nhận việc ghi đúng đường dẫn đó — không để mẫu /projects/:deal khớp nhầm
  const khop = (d) => d && (KHO.man_hinh[p] ? goc(d) === p : new RegExp(`^${goc(d).replace(/:[a-z_]+/g, '[^/]+')}$`).test(p));
  const viec = KHO.viec
    .filter((v) => !v.module || ma)
    .map((v) => (v.module ? { ...v, viec: dien(v.viec, m), duong_dan: dien(v.duong_dan, m), menu: dien(v.menu, m), quyen: dien(v.quyen, m) } : v))
    .filter((v) => khop(v.duong_dan))
    .map(({ ma: m, viec: ten, menu, quyen, buoc, nut }) => ({ ma: m, viec: ten, menu, quyen: quyen || null, buoc, nut: nut || null }));
  const mh = manHinh(p);
  // trang mẫu /modules/:ma/... dùng chung mọi phần: điền tên phần để không hiện "CRM" trên trang Sản xuất
  const man = mh && (ma ? { ...mh, ten: dien(mh.ten, m), phan_he: dien(mh.phan_he, m), mo_ta: dien(mh.mo_ta, m), cach_dung: (mh.cach_dung || []).map((b) => dien(b, m)) } : mh);
  return { man, viec };
}

module.exports = { KHO, timHuongDan, manHinh, huongDanTrang, bo };
