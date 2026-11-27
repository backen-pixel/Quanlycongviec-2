// Dựng lưới ô của một sheet SheetJS để vẽ bảng (XemExcel): cột A B C, ô gộp, cắt cột trống bên phải. Thuần JS — test được bằng node.
export const TOI_DA_DONG = 400;
const TOI_DA_COT = 30;
export const tenCot = (c) => { let s = ''; for (let n = c + 1; n > 0; n = Math.floor((n - 1) / 26)) s = String.fromCharCode(65 + ((n - 1) % 26)) + s; return s; };

/** Lưới ô của sheet: [{ r, o: [{ c, chu, so, rs, cs }] }] — bỏ ô bị gộp, cắt cột trống bên phải, tối đa 400 dòng × 30 cột. */
export function luoiSheet(ws) {
  if (!ws?.['!ref']) return { dong: [], cot: [], bot: false };
  const rg = { s: { r: 0, c: 0 }, e: { r: 0, c: 0 }, ...parseRef(ws['!ref']) };
  const gop = new Map(); const che = new Set();
  for (const m of ws['!merges'] || []) {
    gop.set(`${m.s.r},${m.s.c}`, { rs: m.e.r - m.s.r + 1, cs: m.e.c - m.s.c + 1 });
    for (let r = m.s.r; r <= m.e.r; r++) for (let c = m.s.c; c <= m.e.c; c++) if (r !== m.s.r || c !== m.s.c) che.add(`${r},${c}`);
  }
  const rCuoi = Math.min(rg.e.r, rg.s.r + TOI_DA_DONG - 1);
  let cCuoi = rg.s.c;
  const chuO = (r, c) => { const o = ws[tenCot(c) + (r + 1)]; return o ? String(o.w ?? o.v ?? '') : ''; };
  for (let r = rg.s.r; r <= rCuoi; r++) for (let c = rg.s.c; c <= Math.min(rg.e.c, rg.s.c + TOI_DA_COT - 1); c++) if (chuO(r, c).trim()) cCuoi = Math.max(cCuoi, c);
  const cot = []; for (let c = rg.s.c; c <= cCuoi; c++) cot.push(c);
  const dong = [];
  for (let r = rg.s.r; r <= rCuoi; r++) {
    const o = [];
    for (const c of cot) {
      if (che.has(`${r},${c}`)) continue;
      const x = ws[tenCot(c) + (r + 1)];
      const g = gop.get(`${r},${c}`);
      o.push({ c, chu: chuO(r, c), so: x?.t === 'n', rs: g?.rs || 1, cs: g ? Math.min(g.cs, cCuoi - c + 1) : 1 });
    }
    dong.push({ r, o });
  }
  return { dong, cot, bot: rg.e.r > rCuoi, rong: ws['!cols'] || [] };
}
// "A1:K60" → { s, e } (không phụ thuộc thư viện để test được)
export function parseRef(ref) {
  const [a, b = a] = String(ref).split(':');
  const o = (x) => { const m = /^([A-Z]+)(\d+)$/.exec(x.replace(/\$/g, '')); if (!m) return { r: 0, c: 0 };
    let c = 0; for (const ch of m[1]) c = c * 26 + ch.charCodeAt(0) - 64; return { r: Number(m[2]) - 1, c: c - 1 }; };
  return { s: o(a), e: o(b) };
}

