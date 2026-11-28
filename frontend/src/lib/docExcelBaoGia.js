/** Đọc Excel báo giá thành dòng hàng QLCV2 — chuyển từ QLCV1 (backend quotationExcelParser.js + bản nháp ExcelQuotationImport.jsx).
 *  Không import xlsx: bên gọi truyền SheetJS vào (frontend nạp lười).
 *  Nguyên tắc như QLCV1: "Excel ghi gì nghe nấy" — chiết khấu chỉ lấy từ chỗ Excel ghi rõ, phần lệch còn lại là hệ số quy cách,
 *  thành tiền khoá đúng số trong file; lệch giữa tổng các dòng và TỔNG CỘNG trả ra `lech` để bên gọi dồn vào chiết khấu tổng. */

const chu = (v) => (v == null ? '' : String(v)).normalize('NFC').replace(/\r\n?/g, '\n').trim();
const nhan = (v) => chu(v).replace(/\s+/g, ' ').toUpperCase();
const tron = (n, so) => Math.round(n * 10 ** so) / 10 ** so;

/** Tiền kiểu Việt: parseFloat("7.700.000") = 7.7 nên phải tự đọc dấu chấm nghìn / phẩy thập phân. */
function tien(v) {
  if (v == null || v === '') return 0;
  if (typeof v === 'number') return Number.isFinite(v) ? v : 0;
  const s = String(v).trim().replace(/\s/g, '');
  if (!s) return 0;
  if (/e/i.test(s)) return parseFloat(s) || 0;
  if (/^\d{1,3}(\.\d{3})*,\d{1,4}$/.test(s)) return parseFloat(s.replace(/\./g, '').replace(',', '.')) || 0;
  if (/^\d{1,3}(,\d{3})*\.\d+$/.test(s)) return parseFloat(s.replace(/,/g, '')) || 0;
  if (/^\d{1,3}(,\d{3})+$/.test(s)) return parseInt(s.replace(/,/g, ''), 10) || 0;
  const p = s.split('.');
  if (p.length > 2 || (p.length === 2 && /^\d{3}$/.test(p[1]))) return parseInt(p.join(''), 10) || 0;
  const n = parseFloat(s.replace(/\./g, '').replace(',', '.'));
  return Number.isFinite(n) ? n : 0;
}

/** Số đo / số lượng: không bỏ dấu chấm (3.65 là 3,65 m chứ không phải 365). null = ô trống / chữ. */
function soDo(v) {
  if (v == null || v === '') return null;
  if (typeof v === 'number') return Number.isFinite(v) ? v : null;
  const n = parseFloat(String(v).trim().replace(/\s/g, '').replace(',', '.'));
  return Number.isFinite(n) ? n : null;
}

/** % của một ô. Ô định dạng % lưu 0,35 nhưng hiện "35%" → nhờ chữ hiển thị mới biết nhân 100; ô ghi 1 là 1% chứ không phải 100%.
 *  null = ô trống. */
function phanTram(tho, hienThi) {
  if (tho == null || tho === '') return null;
  if (typeof tho === 'number') {
    if (!Number.isFinite(tho) || tho < 0) return null;
    if (/%/.test(chu(hienThi))) return tho * 100;
    return tho > 0 && tho < 1 ? tho * 100 : tho;   // gõ tay 0,35 trong cột % vẫn là 35%
  }
  const s = chu(tho);
  const n = parseFloat(s.replace('%', '').replace(/\s/g, '').replace(',', '.'));
  if (!Number.isFinite(n) || n < 0) return null;
  return !s.includes('%') && n > 0 && n < 1 ? n * 100 : n;
}

/** "CHIẾT KHẤU 35%", "CK: 7,5%", "35% CHIẾT KHẤU" trong tên nhóm → 35. */
function ckTrongTen(s) {
  const m = chu(s).match(/(?:CHIẾT\s*KHẤU|CHIET\s*KHAU|\bCK\b)\s*[:\-–]?\s*(\d+(?:[.,]\d+)?)\s*%/i)
    || chu(s).match(/(\d+(?:[.,]\d+)?)\s*%\s*(?:CHIẾT\s*KHẤU|CHIET\s*KHAU|\bCK\b)/i);
  return m ? parseFloat(m[1].replace(',', '.')) || 0 : 0;
}

/** Nhãn chỉ là "% chiết khấu" (dòng phụ đề) — không nuốt tiêu đề nhóm "PHỤ KIỆN - CHIẾT KHẤU 35%". */
const chiLaNhanCk = (l) => l.length <= 24 && l.includes('%') && !l.replace(/CHIẾT\s*KHẤU|CHIET\s*KHAU|\bCK\b|[%()\-–:.\s]/g, '');

const laMa = (s) => /^[IVX]+[.)\s]/.test(chu(s));
const khongPhaiNhomHang = (s) => /THANH\s*TOÁN|LÀM\s*TRÒN|TỔNG\s*GIÁ\s*TRỊ|GIÁ\s*TRỊ\s*(LÀM\s*TRÒN|HỢP\s*ĐỒNG)/.test(nhan(s));
const laTongCuoi = (L) => /\d\s*\+\s*\d|LÀM\s*TRÒN|TỔNG\s*GIÁ\s*TRỊ|GIÁ\s*TRỊ\s*HỢP\s*ĐỒNG/.test(L);
/** Cọc / còn lại / đợt thanh toán — không có TỔNG/CỘNG (kẻo trùng dòng tổng nhóm). */
function laCoc(...manh) {
  const u = nhan(manh.join(' '));
  if (!u || /\bTỔNG\b|\bCỘNG\b/.test(u)) return false;
  return /\bCỌC\b|\bCÒN\s*LẠI\b|THANH\s*TOÁN\s*ĐỢT/.test(u);
}

/** Chữ của người phụ trách (NVKD / KT) — SĐT trong ngữ cảnh này không phải của khách. */
function laNhanVien(u) {
  if (!u) return false;
  if (/KHÁCH\s*HÀNG|KHACH\s*HANG|SĐT\s*KH\b|SDT\s*KH\b|LIÊN\s*HỆ\s*KH|LIÊN\s*LẠC\s*KH/.test(u)) return false;
  if (/NVKD|NV KD|PHỤ TRÁCH KD|KT PHỤ TRÁCH|KỸ THUẬT PHỤ TRÁCH|KĨ THUẬT PHỤ TRÁCH|NGƯỜI PHỤ TRÁCH|NGUOI PHU TRACH|LIÊN HỆ NV|LIEN HE NV/.test(u)) return true;
  if (/^(SĐT|SDT)\s*(NVKD|NV|KD|KT)\b/.test(u)) return true;
  return /SỐ\s*ĐIỆN\s*THOẠI/.test(u) && /NVKD|PHỤ TRÁCH|KỸ THUẬT|KĨ THUẬT/.test(u);
}

/** Dòng tiêu đề bảng: có STT/TT và cột tên (HẠNG MỤC / TÊN HÀNG / TÊN SẢN PHẨM / NỘI DUNG / MÃ HÀNG). */
function laTieuDe(row) {
  const u = (row || []).map(nhan);
  return u.some((c) => c === 'STT' || c === 'TT')
    && u.some((c) => /HẠNG MỤC|TÊN HÀNG|TÊN SẢN PHẨM|NỘI DUNG|MÃ HÀNG/.test(c) && !c.includes('DIỄN GIẢI'));
}

const coChu = (l, ...ds) => ds.some((x) => l.includes(x));
const coCk = (l) => coChu(l, 'CHIẾT KHẤU', 'CHIET KHAU') || /\bCK\b/.test(l);
/** Vai của một nhãn cột (thứ tự quan trọng — như QLCV1): GIÁ VỐN trước ĐƠN GIÁ, "SAU CK" trước "SỐ TIỀN CK"… null = không nhận ra. */
const VAI = [
  ['gia_von', (l) => coChu(l, 'GIÁ VỐN', 'GIA VON', 'GIÁ GỐC', 'GIA GOC', 'GIÁ NHẬP', 'GIÁ GIA CÔNG', 'CHI PHÍ', 'CHI PHI') || l === 'VỐN' || l === 'VON'],
  ['ten', (l) => (coChu(l, 'HẠNG MỤC', 'TÊN HÀNG', 'TÊN SẢN PHẨM', 'NỘI DUNG') || l === 'TÊN SP') && !coChu(l, 'DIỄN GIẢI', 'MÔ TẢ', 'CHI TIẾT')],
  ['ma', (l) => coChu(l, 'MÃ HÀNG', 'MÃ SẢN PHẨM') || l === 'MÃ SP'],
  ['dvt', (l) => l === 'ĐVT' || l.includes('ĐƠN VỊ')],
  ['so_luong', (l) => coChu(l, 'KHỐI LƯỢNG', 'SỐ LƯỢNG') || l === 'SL' || l === 'KL'],
  ['dai', (l) => l.includes('NGANG') || (l.includes('DÀI') && !l.includes('BẢO'))],
  ['sau', (l) => coChu(l, 'SÂU', 'RỘNG')],
  ['cao', (l) => l.includes('CAO') && !l.includes('CHIẾT') && !/\bCK\b/.test(l)],
  ['ck_pt', (l) => coCk(l) && l.includes('%')],
  ['tt_sau_ck', (l) => coChu(l, 'SỐ TIỀN', 'TIỀN', 'THÀNH') && coCk(l) && l.includes('SAU')],
  ['ck_tien', (l) => coChu(l, 'SỐ TIỀN', 'TIỀN') && coCk(l) && !coChu(l, 'THÀNH', 'SAU')],
  ['gia_sau_ck', (l) => l.includes('ĐƠN GIÁ') && l.includes('SAU') && coCk(l)],
  ['ck_mo', (l) => coCk(l) && !coChu(l, 'SAU', 'ĐƠN GIÁ', 'THÀNH', 'GHI CHÚ', 'NOTE', 'VAT', 'THUẾ', 'ĐVT')],   // "CK" trơn: ≤100 là %, >100 là tiền
  ['don_gia', (l) => l.includes('ĐƠN GIÁ') && !coChu(l, 'SAU', 'SỐ TIỀN', 'CHIẾT KHẤU')],
  ['thanh_tien', (l) => coChu(l, 'THÀNH TIỀN', 'T.TIỀN', 'TT (VNĐ)')],
  ['ghi_chu', (l) => coChu(l, 'GHI CHÚ', 'NOTE')],
  ['thue', (l) => coChu(l, 'VAT', 'THUẾ')],
];
const KICH_THUOC = (l) => coChu(l, 'NGANG', 'SÂU', 'RỘNG') || (l.includes('CAO') && !l.includes('CHIẾT') && !/\bCK\b/.test(l));

/** Dựng bản đồ cột từ dòng tiêu đề (+ dòng phụ đề Cao/Ngang/Sâu dưới ô gộp "Quy cách"). { cm, coPhu, la: [nhãn không nhận ra] } */
function banDoCot(tieuDe, phu) {
  const cm = {}; const la = [];
  const u = tieuDe.map(nhan);
  // Phụ đề chỉ là phụ đề khi không có ô số — kẻo dòng hàng đầu tên "TỦ CAO" bị nuốt làm tiêu đề phụ.
  const laPhu = (phu || []).length && !phu.some((c) => typeof c === 'number') ? phu.map(nhan) : [];
  const chiaKichThuoc = laPhu.some(KICH_THUOC);
  u.forEach((l, ci) => {
    if (!l) return;
    const quyCachTron = (l === 'QUY CÁCH' || l === 'QUY CACH') && chiaKichThuoc;
    const moTa = !quyCachTron && coChu(l, 'DIỄN GIẢI', 'MÔ TẢ', 'CHI TIẾT', 'QUY CÁCH', 'QUY CACH');
    if (moTa && cm.mo_ta === undefined) cm.mo_ta = ci;
    const vai = l === 'STT' || l === 'TT' ? 'stt' : VAI.find(([, t]) => t(l))?.[0];
    if (!vai) { if (!moTa && !quyCachTron) la.push(chu(tieuDe[ci])); return; }
    if (vai === 'tt_sau_ck') {   // "Thành tiền sau CK" vẫn là thành tiền của dòng nếu bảng không có cột Thành tiền khác
      if (cm.tt_sau_ck === undefined) cm.tt_sau_ck = ci;
      if (cm.thanh_tien === undefined) cm.thanh_tien = ci;
    } else if (vai === 'thanh_tien') {
      if (cm.thanh_tien === undefined || cm.thanh_tien === cm.tt_sau_ck) cm.thanh_tien = ci;
    } else if (cm[vai] === undefined) cm[vai] = ci;
  });
  let coPhu = false;
  laPhu.forEach((l, ci) => {
    if (!l) return;
    const dat = (vai, ghiDe) => { if (cm[vai] === undefined || (ghiDe && cm[vai] === ci)) { cm[vai] = ci; return true; } return false; };
    if (l.includes('NGANG') || (l.includes('DÀI') && !l.includes('BẢO'))) { if (dat('dai', true)) coPhu = true; }
    else if (coChu(l, 'SÂU', 'RỘNG')) { dat('sau', true); coPhu = true; }
    else if (l.includes('CAO') && !l.includes('CHIẾT') && !/\bCK\b/.test(l)) { dat('cao', true); coPhu = true; }
    else if ((coChu(l, 'KHỐI LƯỢNG', 'SỐ LƯỢNG') || l === 'SL' || l === 'KL') && dat('so_luong')) coPhu = true;
    else if (chiLaNhanCk(l) && dat('ck_pt')) coPhu = true;
  });
  return { cm, coPhu, la };
}

const docHang = (XLSX, ws, raw) => (ws ? XLSX.utils.sheet_to_json(ws, { header: 1, defval: '', raw, blankrows: true }) : []);

/** Các sheet của file, kèm gợi ý sheet nào giống báo giá (có dòng tiêu đề trong 30 dòng đầu). */
export function dsSheetBaoGia(XLSX, wb) {
  return (wb?.SheetNames || []).map((ten) => ({ ten, giong_bao_gia: docHang(XLSX, wb.Sheets[ten], true).slice(0, 30).some(laTieuDe) }));
}

/** Mẫu NextGo (Bao Bì): tên SP gộp dọc, các dòng SL con kế thừa tên / quy cách của dòng đầu.
 *  Khác QLCV1: ô "Quy cách" trơn gộp trên Cao/Ngang/Sâu (Vạn Phú Thành) KHÔNG tính — kẻo dòng tổng mượn tên sản phẩm phía trên. */
function laMauNextGo(hang, dongTieuDe, cm) {
  if (cm.mo_ta !== undefined && /QUY CÁCH|QUY CACH/.test(nhan(hang[dongTieuDe][cm.mo_ta]))) return true;
  return hang.slice(0, dongTieuDe).some((r) => /NEXTGO/.test((r || []).map(nhan).join(' ')));
}

/** Khách / SĐT / địa chỉ / phụ trách / tiêu đề ở vùng trên dòng tiêu đề. */
function docDauTrang(hang, dau) {
  let ten = ''; let sdt = ''; let diaChi = ''; let phuTrach = ''; let tieuDe = '';
  const giaTri = (o) => o.match(/[:;\-]\s*(.+)/)?.[1].trim() || '';
  const themPT = (x) => { if (x && !phuTrach.includes(x)) phuTrach = phuTrach ? `${phuTrach} — ${x}` : x; };
  // Cột có nhãn "Phụ trách KD / NVKD…": SĐT nằm cùng cột đó là của nhân viên (mẫu Vạn Phú Thành đặt khối phụ trách bên phải).
  const cotNV = new Set();
  hang.slice(0, dau).forEach((r) => (r || []).forEach((o, ci) => { if (laNhanVien(nhan(o))) cotNV.add(ci); }));
  for (let i = 0; i < dau; i++) {
    const r = hang[i] || [];
    for (let ci = 0; ci < r.length; ci++) {
      const o = chu(r[ci]);
      if (!o) continue;
      const u = nhan(o);
      if (/CÔNG TY|HOTLINE|MST|WEBSITE|WWW\./.test(u)) continue;
      if (laNhanVien(u)) { themPT(giaTri(o).replace(/[-–]\s*(0\d{8,10})/, ' - $1').trim()); continue; }
      if (/KHÁCH HÀNG|KHACH HANG|KÍNH GỬI|KINH GUI/.test(u)) {
        let x = giaTri(o)
          .replace(/\s*(;|,|[-–])\s*(NVKD|NV\s*KD|PHỤ\s*TRÁCH\s*KD|PHỤ\s*TRÁCH\s*(NV|KINH\s*DOANH)|KT\s*(PHỤ\s*TRÁCH)?|KĨ?\s*THUẬT|NGƯỜI\s*PHỤ\s*TRÁCH|LIÊN\s*HỆ\s*NV)\s*[:;]?\s*.*$/i, '')
          .replace(/\s*[-–]?\s*(Kĩ|Kỹ|KT)\s*(Thuật|thuật)?\s*(Phụ|phụ)\s*(Trách|trách)\s*[:]\s*.*/i, '').trim();
        const dt = x.match(/(0\d{8,10})/);
        if (dt) { sdt = sdt || dt[1]; x = x.replace(dt[0], '').replace(/[-–\s]+$/, '').trim(); }
        if (x) ten = x;
        continue;
      }
      if (u.includes('ĐỊA CHỈ') || u.includes('ĐC:')) {
        const x = giaTri(o).replace(/\s*(SĐT|SDT|ĐT)\s*[:;]\s*0\d{8,10}/i, '').trim();
        if (x) diaChi = x;
        continue;
      }
      const dt = o.match(/(0\d{8,10})/);
      if (/SĐT|SDT|ĐT:/.test(u) || /^0\d{8,10}$/.test(o)) {
        if (!dt) continue;
        if (cotNV.has(ci) || (dt[0] === o && laNhanVien(nhan(r.join(' | '))))) themPT(dt[1]);
        else if (!sdt) sdt = dt[1];
        else if (dt[1] !== sdt) themPT(dt[1]);
        continue;
      }
      if (u.includes('BÁO GIÁ') && !tieuDe) tieuDe = o;
    }
  }
  return { khach: ten || sdt || diaChi ? { ten: ten || null, sdt: sdt || null, dia_chi: diaChi || null } : null, phu_trach: phuTrach || null, tieu_de: tieuDe || null };
}

/** Chốt SL / CK / hệ số của một dòng (bước 5b QLCV1): % chỉ lấy từ chỗ Excel ghi rõ theo thứ tự
 *  % dòng (đối chiếu chéo với tiền) → số tiền CK → ô CK ghi 0 → đơn giá sau CK → CK trong tên nhóm. */
function chotDong(d) {
  const { gia, tt } = d;
  const slKhai = d.sl;
  let sl = slKhai; let pt = 0; let nguon = 'khong';
  let ptTuTien = null;   // TIỀN là sự thật: % suy từ "ĐG sau CK" / "Số tiền CK" sửa ô % ghi mập mờ (0,35 / 35 / 35%)
  if (gia > 0 && d.gia_sau_ck > 0 && d.gia_sau_ck < gia) ptTuTien = (1 - d.gia_sau_ck / gia) * 100;
  else if (gia > 0 && d.ck_tien > 0 && d.ck_tien < slKhai * gia) ptTuTien = (d.ck_tien / (slKhai * gia)) * 100;
  if (d.ck_pt > 0) { pt = d.ck_pt; nguon = 'dong'; if (ptTuTien != null && Math.abs(ptTuTien - pt) > 0.5) pt = ptTuTien; }
  else if (d.ck_tien > 0 && gia > 0) { if (d.ck_tien < slKhai * gia) { pt = (d.ck_tien / (slKhai * gia)) * 100; nguon = 'dong'; } }
  else if (d.ck_ghi) nguon = 'dong';   // Excel ghi rõ 0 → không chiết khấu, cấm suy luận
  else if (gia > 0 && d.gia_sau_ck > 0 && d.gia_sau_ck < gia) { pt = (1 - d.gia_sau_ck / gia) * 100; nguon = 'dong'; }
  else if (d.ck_nhom > 0) { pt = d.ck_nhom; nguon = 'ten_nhom'; }
  // Thành tiền ≈ Dài × Đơn giá (× CK) → cột Dài chính là số lượng thật (md), không phải chiết khấu.
  if (gia > 0 && tt > 0 && d.dai > 0 && d.sl_mot) {
    const ky = d.dai * gia * (1 - pt / 100);
    if (ky > 0 && Math.abs(tt - ky) <= Math.max(tt, ky) * 0.015) sl = d.dai;
  }
  // Phần lệch còn lại là hệ số quy cách (m², SL lẻ…), tuyệt đối không phải chiết khấu.
  let heSo = 1;
  const goc = sl * gia * (1 - pt / 100);
  if (gia > 0 && tt > 0 && goc > 0) { const r = tt / goc; if (r > 1.005 || r < 0.995) heSo = r; }
  return { sl, pt, heSo, nguon };
}

/** Đọc một sheet báo giá. tenSheet bỏ trống → sheet đầu tiên giống báo giá. Ném Error (tiếng Việt) khi không đọc được. */
export function docBaoGiaExcel(XLSX, wb, tenSheet) {
  const dsTen = wb?.SheetNames || [];
  if (!dsTen.length) throw new Error('File Excel không có sheet nào.');
  if (tenSheet && !dsTen.includes(tenSheet)) throw new Error(`File không có sheet "${tenSheet}".`);
  const sheet = tenSheet || dsSheetBaoGia(XLSX, wb).find((s) => s.giong_bao_gia)?.ten || dsTen[0];
  const ws = wb.Sheets[sheet];
  const hang = docHang(XLSX, ws, true);
  const hienThi = docHang(XLSX, ws, false);   // chữ hiển thị — để biết ô định dạng % (0,35 hiện "35%")
  if (!hang.some((r) => (r || []).some((c) => chu(c)))) throw new Error(`Sheet "${sheet}" trống.`);
  const goc = ws['!ref'] ? XLSX.utils.decode_range(ws['!ref']).s : { r: 0, c: 0 };
  const soDong = (i) => goc.r + i + 1;
  const canhBao = new Set();

  // ── 1. Dòng tiêu đề trong 30 dòng đầu ──
  let dau = -1; let cm = {}; let dongTieuDe = -1;
  for (let i = 0; i < Math.min(hang.length, 30); i++) {
    if (!laTieuDe(hang[i])) continue;
    const b = banDoCot(hang[i], hang[i + 1]);
    cm = b.cm; dongTieuDe = i; dau = b.coPhu ? i + 1 : i;
    b.la.forEach((l) => canhBao.add(`Cột "${l}" (dòng ${soDong(i)}) không nhận ra — bỏ qua.`));
    break;
  }
  if (dau < 0) throw new Error(`Sheet "${sheet}" không có dòng tiêu đề bảng báo giá trong 30 dòng đầu (cần cột STT và cột HẠNG MỤC / TÊN HÀNG / TÊN SẢN PHẨM).`);
  const nextGo = laMauNextGo(hang, dongTieuDe, cm);
  const dauTrang = docDauTrang(hang, dau);

  // ── 2. Chép ô gộp dọc (Diễn giải, Ghi chú, Tên, STT) xuống các dòng con ──
  const cotChep = ['mo_ta', 'ghi_chu', 'ten', 'stt'].map((v) => cm[v]).filter((c) => c !== undefined);
  for (const m of ws['!merges'] || []) {
    const r0 = m.s.r - goc.r; const r1 = m.e.r - goc.r; const c = m.s.c - goc.c;
    if (r0 === r1 || r1 <= dau || !cotChep.includes(c)) continue;
    const v = hang[r0]?.[c];
    if (!chu(v)) continue;
    for (let r = Math.max(r0 + 1, dau + 1); r <= r1; r++) if (hang[r] && !chu(hang[r][c])) hang[r][c] = v;
  }

  // ── 3. Duyệt thân bảng ──
  let daGan = new Set(Object.values(cm));
  /** Tiền ở cột đã map; mẫu gộp ô có thể lệch 1–3 cột sang phải, nhưng không lấn sang cột đã có vai khác. */
  const tienCot = (row, vai) => {
    const c = cm[vai];
    if (c === undefined) return 0;
    for (let k = 0; k <= 3; k++) { if (k && daGan.has(c + k)) break; const v = tien(row[c + k]); if (v > 0) return v; }
    return 0;
  };
  const tienDongTong = (row) => {
    let v = cm.thanh_tien !== undefined ? tien(row[cm.thanh_tien]) : 0;
    if (!v) for (const o of row) { const x = tien(o); if (x >= 1000 && x > v) v = x; }
    return v;
  };
  const nhom = []; const dongTho = []; const tong = []; const coc = []; const ghiChu = [];
  let nhomHT = ''; let ckNhomHT = 0; let tenSP = ''; let moTaSP = ''; let toiGhiChu = false;
  const moNhom = (ten) => {
    let t = ten;
    if (nhom.some((g) => g.ten === t)) {   // trùng tên La Mã (vd "I. TỦ BẾP" lần 2 dưới "TỦ PHÁT SINH") → đổi tên để không gộp tổng
      if (nhomHT && !laMa(nhomHT) && !khongPhaiNhomHang(nhomHT)) t = `${nhomHT} — ${t}`;
      else t = `${t} (${nhom.filter((g) => g.ten === ten || g.ten.startsWith(`${ten} (`)).length + 1})`;
    }
    nhomHT = t; ckNhomHT = ckTrongTen(t);
    nhom.push({ ten: t, ck_dau: ckNhomHT });
  };
  const themCoc = (row, ten) => {
    const u = nhan(ten);
    const daNhan = /ĐÃ\s*(NHẬN|THU|ĐÓNG)/.test(nhan(row.join(' '))) ? true : /CHƯA\s*(NHẬN|THU|ĐÓNG)/.test(nhan(row.join(' '))) ? false : null;
    coc.push({ ten: ten.slice(0, 255), so_tien: Math.round(tienDongTong(row)), da_nhan: u.includes('CÒN LẠI') ? null : daNhan });
  };

  for (let i = dau + 1; i < hang.length; i++) {
    const row = hang[i] || [];
    if (row.every((c) => !chu(c))) continue;
    if (laTieuDe(row)) {   // tiêu đề lặp giữa bảng: phần II/III có bộ cột riêng — vai mới ghi đè, vai cũ trùng cột bị bỏ
      const b = banDoCot(row, hang[i + 1]);
      const moi = { ...cm, ...b.cm };
      const vaiTaiCot = Object.fromEntries(Object.entries(b.cm).map(([v, c]) => [c, v]));
      for (const v of Object.keys(moi)) if (vaiTaiCot[moi[v]] && vaiTaiCot[moi[v]] !== v && b.cm[v] !== moi[v]) delete moi[v];
      cm = moi; daGan = new Set(Object.values(cm));
      b.la.forEach((l) => canhBao.add(`Cột "${l}" (dòng ${soDong(i)}) không nhận ra — bỏ qua.`));
      if (b.coPhu) i += 1;
      continue;
    }
    const lay = (vai) => (cm[vai] !== undefined ? chu(row[cm[vai]]) : '');
    const stt = lay('stt'); const tenTho = lay('ten'); const ma = lay('ma'); const moTaSom = lay('mo_ta');
    if (tenTho) { if (tenTho !== tenSP) moTaSP = ''; tenSP = tenTho; }
    const ten = tenTho || (nextGo ? tenSP : '') || ma;
    const TEN = nhan(ten); const STT = nhan(stt);
    const toanDong = row.map(chu).filter(Boolean).join(' ');
    const TOAN = nhan(toanDong);
    const oCo = (re) => row.map(chu).find((c) => re.test(nhan(c)));   // nhãn dòng tổng / cọc là ô chứa đúng chữ khoá, không phải cột tên

    // Từ GHI CHÚ / LƯU Ý / ĐIỀU KHOẢN trở đi là ghi chú.
    if (TEN === 'GHI CHÚ' || TEN.startsWith('GHI CHÚ:') || STT.startsWith('GHI CHÚ') || /^(GHI CHÚ|LƯU Ý|ĐIỀU KHOẢN|QUY ĐỊNH)/.test(TOAN)) {
      toiGhiChu = true;
      const nd = toanDong.replace(/^GHI\s*CHÚ:?\s*/i, '').trim();
      if (nd) ghiChu.push(nd);
      continue;
    }
    if (toiGhiChu) { ghiChu.push(toanDong); continue; }

    // Nhóm La Mã không giá — xét TRƯỚC dòng tổng vì "II. PHỤ KIỆN - CHIẾT KHẤU 35%" có chữ CHIẾT KHẤU.
    const sttLaSo = /^\d/.test(stt);
    const tenSom = ten || (!sttLaSo && stt ? stt : '');
    if ((laMa(tenSom) || laMa(toanDong)) && !(tienCot(row, 'don_gia') > 0)) {
      if (!khongPhaiNhomHang(tenSom || toanDong)) moNhom(tenSom || toanDong);
      continue;
    }
    // Dòng tổng: TỔNG / CỘNG / CHIẾT KHẤU, không có STT số.
    const sttTong = /TỔNG|CHIẾT KHẤU|PHẦN TỦ|PHẦN TỪ/.test(STT);
    if ((/TỔNG|CỘNG|CHIẾT KHẤU|PHẦN TỪ/.test(TEN) || /TỔNG|CHIẾT KHẤU/.test(TOAN)) && (!stt || sttTong || !sttLaSo)) {
      tong.push({ nhan: oCo(/TỔNG|CỘNG|CHIẾT KHẤU|PHẦN T[ỪỦ]/) || ten || stt || toanDong, tien: tienDongTong(row), nhom: nhomHT });
      continue;
    }
    if (laCoc(ten, stt, toanDong)) { themCoc(row, oCo(/CỌC|CÒN\s*LẠI|THANH\s*TOÁN/) || ten || stt || toanDong); continue; }

    const ten2 = ten || (sttLaSo ? '' : stt);
    const gia = tienCot(row, 'don_gia'); const tt = tienCot(row, 'thanh_tien');
    if (!ten2 && !moTaSom && gia <= 0 && tt <= 0) continue;
    const coDvt = !!lay('dvt');
    if (((!stt || Number.isNaN(parseInt(stt, 10)) || sttTong) && !(gia > 0) && ten2.length > 5 && !coDvt) || laMa(ten2)) {
      if (khongPhaiNhomHang(ten2)) continue;
      if (laMa(ten2)) moNhom(ten2);
      else { nhomHT = ten2; ckNhomHT = 0; }   // tiêu đề thường ("TỦ PHÁT SINH"): chỉ làm ngữ cảnh
      continue;
    }
    if (khongPhaiNhomHang(ten2 || toanDong)) {   // LÀM TRÒN / GIÁ TRỊ HĐ là tổng; THANH TOÁN là đợt tiền (QLCV1 xếp cả hai vào cọc)
      if (/LÀM\s*TRÒN|GIÁ\s*TRỊ/.test(nhan(ten2 || toanDong))) tong.push({ nhan: ten2 || toanDong, tien: tienDongTong(row), nhom: nhomHT });
      else themCoc(row, ten2 || toanDong);
      continue;
    }
    if (!(gia > 0) && !(tt > 0)) { if (ten2) canhBao.add(`Dòng ${soDong(i)} "${ten2.slice(0, 60)}": bỏ qua vì không có đơn giá và thành tiền.`); continue; }

    const oTT = lay('thanh_tien');
    const tang = /HỖ\s*TRỢ|MIỄN\s*PHÍ|TẶNG|FREE|KM|KHUYẾN/i.test(oTT) && !(tt > 0);
    const moTa = lay('mo_ta'); const ghi = lay('ghi_chu');
    if (moTa) moTaSP = moTa;
    const moTaDung = moTa || (nextGo ? moTaSP : '');
    const tenDong = ten || (nextGo && moTaDung ? tenSP || moTaDung.split('\n')[0].slice(0, 120) : '') || ma || ten2;

    // Chiết khấu dòng — đọc thẳng; ô có nội dung (kể cả 0) là Excel đã nói rõ.
    const ht = hienThi[i] || [];
    let ckPt = 0; let ckTien = 0; let ckGhi = false;
    if (cm.ck_pt !== undefined) { const p = phanTram(row[cm.ck_pt], ht[cm.ck_pt]); if (p != null) { ckPt = p; ckGhi = true; } }
    if (cm.ck_tien !== undefined && chu(row[cm.ck_tien])) { ckTien = tien(row[cm.ck_tien]); ckGhi = true; }
    if (cm.ck_mo !== undefined && !ckGhi && chu(row[cm.ck_mo])) {
      ckGhi = true;
      const p = phanTram(row[cm.ck_mo], ht[cm.ck_mo]); const m = tien(row[cm.ck_mo]);
      if (/%/.test(chu(ht[cm.ck_mo])) || (p != null && p <= 100 && m <= 100)) ckPt = p || 0; else ckTien = m;
    }
    const slO = cm.so_luong !== undefined ? soDo(row[cm.so_luong]) : null;
    const sl = slO ?? 1;
    if (!(sl > 0)) { canhBao.add(`Dòng ${soDong(i)} "${tenDong.slice(0, 60)}": bỏ qua vì số lượng ${sl}.`); continue; }
    const dai = cm.dai !== undefined ? soDo(row[cm.dai]) : null;
    const sau = cm.sau !== undefined ? soDo(row[cm.sau]) : null;
    const cao = cm.cao !== undefined ? soDo(row[cm.cao]) : null;
    dongTho.push({
      dong: soDong(i), nhom: nhomHT || null, ma: ma || null, ten: tenDong,
      mo_ta: [moTaDung, ghi].filter(Boolean).join('\n') || null,
      don_vi: lay('dvt') || 'cái', sl, sl_mot: sl === 1,
      // Chỉ có thành tiền, không đơn giá → đơn giá = thành tiền / SL (thành tiền vẫn khoá đúng số Excel).
      gia: gia > 0 ? gia : (tang ? 0 : tt / sl), tt, tang, dai, sau, cao,
      thue: cm.thue !== undefined ? phanTram(row[cm.thue], ht[cm.thue]) || 0 : 0,
      ck_pt: ckPt, ck_tien: ckTien, ck_ghi: ckGhi, ck_nhom: ckNhomHT,
      gia_sau_ck: cm.gia_sau_ck !== undefined ? tien(row[cm.gia_sau_ck]) : 0,
    });
  }

  // ── 4. Dòng tổng: tổng cuối, tổng nhóm, CK ở dòng tổng nhóm ──
  const nhomTheoTen = new Map(nhom.map((g) => [g.ten, g]));
  const tongNhom = new Map(); const ckNhom = new Map(); const sauCkNhom = new Set();
  let tongCuoi = 0; let daCoTongCuoi = false; let ckSauTong = 0; let ckKhongGan = 0;
  for (const t of tong) {
    const L = nhan(t.nhan);
    if (L.includes('TỔNG') && L.includes('HẠNG MỤC')) { tongCuoi = t.tien; daCoTongCuoi = true; }
    else if (L.includes('SAU') && /CHIẾT KHẤU|\bCK\b/.test(L)) { if (!tongCuoi) tongCuoi = t.tien; sauCkNhom.delete(t.nhom); }
    else if (/CHIẾT KHẤU|PHẦN TỪ|PHẦN TỦ/.test(L)) {
      const g = nhomTheoTen.get(t.nhom);
      // QLCV1 gán CK cho "nhóm đầu tiên chưa có CK"; ở đây gán cho nhóm đang đứng — CK sau TỔNG CỘNG cuối là CK cả chứng từ.
      if (!daCoTongCuoi && g && !g.ck_dau && !ckNhom.has(t.nhom)) { ckNhom.set(t.nhom, { tien: t.tien, pt: ckTrongTen(L) }); sauCkNhom.add(t.nhom); }
      else if (daCoTongCuoi) ckSauTong += t.tien;
      else ckKhongGan += t.tien;
    } else if (L.includes('TỔNG') || laTongCuoi(L)) {
      if (laTongCuoi(L)) { if (/LÀM\s*TRÒN|GIÁ\s*TRỊ/.test(L) || !tongCuoi) tongCuoi = t.tien; daCoTongCuoi = true; }
      else if (daCoTongCuoi) { tongCuoi = t.tien; ckSauTong = 0; }   // "TỔNG THANH TOÁN" sau CK cả chứng từ
      else if (sauCkNhom.has(t.nhom)) sauCkNhom.delete(t.nhom);   // tổng sau CK của nhóm — không phải tổng trước CK
      else if (!tongNhom.has(t.nhom)) tongNhom.set(t.nhom, t.tien);
    }
  }
  let tongExcel = null;
  if (tongCuoi > 0) tongExcel = tongCuoi - ckSauTong;
  else if (tongNhom.size) tongExcel = [...tongNhom.values()].reduce((s, x) => s + x, 0) - [...ckNhom.values()].reduce((s, x) => s + x.tien, 0) - ckKhongGan;

  // ── 5. Chốt từng dòng; CK ở dòng tổng nhóm quy ra % cho các dòng chưa có CK riêng (thành tiền dòng là giá TRƯỚC CK) ──
  const daChot = dongTho.map((d) => ({ d, ...(d.tang ? { sl: d.sl, pt: 0, heSo: 1, nguon: 'tang' } : chotDong(d)), khoa: d.tang || !(d.tt > 0) ? null : d.tt }));
  for (const [tenNhom, ck] of ckNhom) {
    const ds = daChot.filter((x) => x.d.nhom === tenNhom && x.nguon === 'khong' && x.khoa != null);
    const tongTruoc = tongNhom.get(tenNhom) || ds.reduce((s, x) => s + x.d.tt, 0);
    const pt = ck.tien > 0 && tongTruoc > 0 ? (ck.tien / tongTruoc) * 100 : ck.pt;
    if (!(pt > 0 && pt < 100) || !ds.length) continue;
    nhomTheoTen.get(tenNhom).ck_tong = pt;
    ds.forEach((x) => { x.pt = pt; x.khoa = Math.round(x.d.tt * (1 - pt / 100)); });
    // Dồn phần làm tròn vào dòng cuối để cả nhóm khớp đúng (tổng − CK) trong file.
    const lechNhom = tongTruoc - ck.tien - ds.reduce((s, x) => s + x.khoa, 0);
    if (ck.tien > 0 && Math.abs(lechNhom) <= ds.length) ds[ds.length - 1].khoa += lechNhom;
  }

  // ── 6. Ra định dạng dòng QLCV2, chặn số không hợp lệ ──
  const mm = (v) => (v > 0 ? (v < 20 ? Math.round(v * 1000) : tron(v, 2)) : null);   // shortcut: số < 20 coi là mét → mm; mẫu ghi cm thì sai, gặp thì đọc đơn vị trong nhãn cột
  const dong = [];
  for (const { d, sl, pt, heSo, khoa } of daChot) {
    const so_luong = tron(sl, 3); const chiet_khau = tron(pt, 2); const he_so = tron(heSo, 6); const thue = tron(d.thue, 2);
    const loi = !(so_luong > 0) ? `số lượng ${so_luong}` : !(chiet_khau >= 0 && chiet_khau <= 100) ? `chiết khấu ${chiet_khau}%`
      : !(he_so > 0) ? `hệ số ${he_so}` : !(thue >= 0 && thue <= 100) ? `thuế ${thue}%` : !(d.gia >= 0) ? 'đơn giá âm' : !d.ten ? 'thiếu tên' : null;
    if (loi) { canhBao.add(`Dòng ${d.dong} "${d.ten.slice(0, 60)}": bỏ qua vì ${loi}.`); continue; }
    const qc = [['Ngang', d.dai], ['Cao', d.cao], ['Sâu', d.sau]].filter(([, v]) => v > 0).map(([n, v]) => `${n} ${mm(v)}`).join(' × ');
    dong.push({
      nhom: d.nhom ? d.nhom.slice(0, 200) : null, ma: d.ma ? d.ma.slice(0, 100) : null, ten: d.ten.slice(0, 255),
      mo_ta: d.mo_ta ? d.mo_ta.slice(0, 1000) : null, don_vi: d.don_vi.slice(0, 30), so_luong, don_gia: Math.round(d.gia),
      chiet_khau, thue, quy_cach: qc ? qc.slice(0, 200) : null, he_so, tang: d.tang, thanh_tien_khoa: khoa == null ? null : Math.max(0, Math.round(khoa)),
    });
  }
  const tongDong = dong.reduce((s, x) => s + (x.tang ? 0 : x.thanh_tien_khoa ?? Math.round((x.so_luong * x.he_so * x.don_gia * (100 - x.chiet_khau)) / 100)), 0);
  const lech = tongExcel == null ? 0 : Math.round(tongExcel - tongDong);
  if (tongExcel == null) canhBao.add('Không thấy dòng TỔNG CỘNG trong file — không đối chiếu được tổng.');
  else if (lech) canhBao.add(`Tổng các dòng ${tongDong.toLocaleString('vi-VN')} lệch ${lech.toLocaleString('vi-VN')} so với TỔNG CỘNG trong file ${Math.round(tongExcel).toLocaleString('vi-VN')}.`);
  if (!dong.length) canhBao.add('Không đọc được dòng hàng nào.');

  return {
    sheet, tieu_de: dauTrang.tieu_de, khach: dauTrang.khach, phu_trach: dauTrang.phu_trach,
    dong,
    nhom: nhom.map((g) => ({ ten: g.ten, chiet_khau: tron(g.ck_dau || g.ck_tong || 0, 2) })),
    ghi_chu: ghiChu.join('\n') || null,
    coc,
    tong_excel: tongExcel == null ? null : Math.round(tongExcel),
    tong_dong: tongDong,
    lech,
    canh_bao: [...canhBao],
  };
}
