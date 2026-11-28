// Số tiền bằng chữ tiếng Việt cho tờ in chứng từ: 1.005.000 → "Một triệu không trăm linh năm nghìn đồng".
//   Nhóm sau nhóm đầu đọc đủ "không trăm", "linh" như cách viết trên hoá đơn. Kiểm ở backend/tests/tienChu.test.js.
const SO = ['không', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín'];

function baSo(n, du) {
  const tram = Math.floor(n / 100), chuc = Math.floor(n / 10) % 10, dv = n % 10;
  const r = [];
  if (du || tram) r.push(SO[tram], 'trăm');
  if (chuc === 0) { if (dv && (du || tram)) r.push('linh'); } else if (chuc === 1) r.push('mười'); else r.push(SO[chuc], 'mươi');
  if (dv === 1 && chuc > 1) r.push('mốt');
  else if (dv === 5 && chuc > 0) r.push('lăm');
  else if (dv) r.push(SO[dv]);
  return r;
}

function duoiTy(n, du) {
  const r = [];
  for (const [g, ten] of [[Math.floor(n / 1e6), 'triệu'], [Math.floor(n / 1e3) % 1000, 'nghìn'], [n % 1000, '']]) {
    if (!g) continue;
    r.push(...baSo(g, du), ...(ten ? [ten] : []));
    du = true;
  }
  return r;
}

function doc(n) {
  if (n < 1e9) return duoiTy(n, false);
  const du = n % 1e9;
  return [...doc(Math.floor(n / 1e9)), 'tỷ', ...(du ? duoiTy(du, true) : [])];
}

export function tienBangChu(v) {
  const n = Math.round(Math.abs(Number(v) || 0));
  const chu = (n === 0 ? 'không' : doc(n).join(' ')) + ' đồng';
  return (Number(v) < 0 ? 'Âm ' + chu : chu[0].toUpperCase() + chu.slice(1));
}
