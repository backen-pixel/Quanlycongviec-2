// In phiếu đơn giản (264): đơn mua, sổ kho — mở cửa sổ in với bảng HTML (chữ được thoát, không chèn mã).
const thoat = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

/** dau: [[nhãn, giá trị]] dòng thông tin trên đầu; cot: tên cột; dong: mảng mảng giá trị; cuoi: chữ dưới bảng (vd tổng) */
export function htmlPhieu({ tieuDe, congTy, dau = [], cot, dong, cuoi }) {
  return `<!doctype html><html lang="vi"><head><meta charset="utf-8"><title>${thoat(tieuDe)}</title><style>
body{font-family:system-ui,Arial,sans-serif;font-size:13px;color:#0f172a;margin:24px}h1{font-size:18px;margin:4px 0 12px}
.ct{color:#475569;font-size:12px}table{border-collapse:collapse;width:100%;margin-top:12px}th,td{border:1px solid #cbd5e1;padding:6px 8px;text-align:left}
th{background:#f1f5f9}td.so{text-align:right;white-space:nowrap}.dau td{border:0;padding:2px 12px 2px 0}.ky{display:flex;justify-content:space-around;margin-top:48px}
@media print{body{margin:0}}</style></head><body>
<div class="ct">${thoat(congTy)}</div><h1>${thoat(tieuDe)}</h1>
<table class="dau">${dau.map(([n, g]) => `<tr><td><b>${thoat(n)}</b></td><td>${thoat(g)}</td></tr>`).join('')}</table>
<table><thead><tr>${cot.map((c) => `<th>${thoat(c)}</th>`).join('')}</tr></thead>
<tbody>${dong.map((r) => `<tr>${r.map((v) => `<td${typeof v === 'number' ? ' class="so"' : ''}>${thoat(typeof v === 'number' ? v.toLocaleString('vi-VN') : v)}</td>`).join('')}</tr>`).join('')}</tbody></table>
${cuoi ? `<p style="text-align:right;margin-top:8px"><b>${thoat(cuoi)}</b></p>` : ''}
<div class="ky"><div>Người lập</div><div>Người nhận / giao</div><div>Duyệt</div></div></body></html>`;
}

export function inPhieu(p) {
  const w = window.open('', '_blank', 'width=900,height=700');
  if (!w) return false;
  w.document.write(htmlPhieu(p)); w.document.close(); w.focus(); w.print();
  return true;
}
