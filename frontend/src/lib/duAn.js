// Trang Dự án (284 → 287, docs/22 P1, docs/23 T1): chặng, dự báo, % tiến độ, nhóm theo hạn, hàng đợi "Cần xử lý", bộ lọc chung.
// Mọi con số lấy từ ds_du_an / du_an_can_xu_ly; ở đây chỉ gom, lọc và đặt nhãn.

export const CHANG_DU_AN = [['crm', 'Chốt'], ['san_xuat', 'Sản xuất'], ['ldvc', 'Giao, lắp'], ['xong', 'Xong']];
// 287: hành trình ERP 7 chặng (docs/23 A1)
export const CHANG7 = [['cho_ban_giao', 'Chờ bàn giao'], ['cho_xuong_nhan', 'Chờ xưởng nhận'], ['san_xuat', 'Đang sản xuất'], ['cho_giao', 'Chờ giao'],
  ['giao_lap', 'Giao, lắp'], ['cho_thu_tien', 'Chờ thu tiền'], ['xong', 'Xong']];
export const DU_BAO = { dung: ['Đúng tiến độ', 'xanh'], nguy_co: ['Nguy cơ trễ', 'vang'], tre: ['Trễ hạn', 'do'], chua_han: ['Chưa có hạn', 'xam'] };
export const NHOM_HAN = [['qua', 'Quá hạn'], ['hom_nay', 'Hôm nay'], ['tuan_nay', 'Tuần này'], ['tuan_sau', 'Tuần sau'], ['sau', 'Sau đó'], ['chua', 'Chưa có hạn']];
export const PHAN = { crm: 'CRM', san_xuat: 'Sản xuất', ldvc: 'Giao, lắp' };

// CSDL chưa áp 284 thì chưa có `chang`: tạm coi dự án còn mở là đang ở chặng Chốt để trang vẫn dùng được
export const changCua = (p) => p.chang || (p.dang_chay ? 'crm' : 'xong');
// chưa có chang7 (CSDL chưa áp 287, hoặc đối tượng của trang chi tiết): suy từ 4 chặng cũ
const TU_CHANG_CU = { crm: 'cho_ban_giao', san_xuat: 'san_xuat', ldvc: 'giao_lap', xong: 'xong' };
export const chang7Cua = (p) => p.chang7 || TU_CHANG_CU[changCua(p)];
export const dangChay = (p) => chang7Cua(p) !== 'xong';

// Mỗi chặng thuộc một phần của ERP (docs/22 mục 1a) — để mỗi dự án ghi rõ đang ở PHẦN nào, GIAI ĐOẠN nào
export const PHAN_CHANG = { cho_ban_giao: 'crm', cho_xuong_nhan: 'san_xuat', san_xuat: 'san_xuat', cho_giao: 'san_xuat', giao_lap: 'ldvc', cho_thu_tien: 'ke_toan', xong: 'xong' };
export const TEN_PHAN = { crm: 'CRM', san_xuat: 'Sản xuất', ldvc: 'Lắp đặt', ke_toan: 'Kế toán', xong: 'Xong' };
/**
 * Dự án đang ở đâu: phần (crm / san_xuat / ldvc / ke_toan / xong) + giai đoạn = cột đang đứng của thẻ thuộc phần đó
 * (thẻ còn mở trước; phần Kế toán / Xong không có thẻ → tên chặng). `tenChang` để ghi thêm khi khác tên cột ("Chờ xưởng nhận").
 */
export function dangO(p) {
  const chang = chang7Cua(p); const phan = PHAN_CHANG[chang];
  const tenChang = CHANG7.find(([m]) => m === chang)[1];
  const the = phan === 'crm' ? p : (p.the || []).filter((x) => x.module_ma === phan).sort((a, b) => !!a.ket_thuc_luc - !!b.ket_thuc_luc)[0];
  return { chang, phan, tenPhan: TEN_PHAN[phan], tenChang, giaiDoan: the?.buoc || tenChang, viTri: CHANG7.findIndex(([m]) => m === chang) };
}

/**
 * Báo cáo PM 5.6 — % HOÀN THÀNH dự án = phần hành trình 7 chặng đã đi qua, theo trọng số công sức (cộng 100).
 * Đang ở chặng nào thì cộng trọng số các chặng TRƯỚC nó: chờ bàn giao 0% · chờ xưởng nhận 10% · đang sản xuất 15% · chờ giao 60%
 * · giao, lắp 65% · chờ thu tiền 95% · xong 100%. Chỉ dựa vào chặng (tóm tắt thẻ ai cũng thấy) nên không phụ thuộc việc mình xem được.
 */
export const TRONG_SO_CHANG = { cho_ban_giao: 10, cho_xuong_nhan: 5, san_xuat: 45, cho_giao: 5, giao_lap: 30, cho_thu_tien: 5, xong: 0 };
export const phanTramHoanThanh = (chang7) => {
  const i = CHANG7.findIndex(([m]) => m === chang7);
  return i < 0 ? null : CHANG7.slice(0, i).reduce((t, [m]) => t + TRONG_SO_CHANG[m], 0);
};
export const CACH_TINH_HOAN_THANH = `Hoàn thành theo chặng đã qua: ${CHANG7.filter(([m]) => TRONG_SO_CHANG[m]).map(([m, t]) => `${t} ${TRONG_SO_CHANG[m]}%`).join(' · ')}`;

/** % việc đã xong của cả chuỗi (chỉ việc người xem được xem); chưa có việc nào → null, không bịa 0%. */
export const phanTram = (p) => (p.tien_do?.tong ? Math.round((p.tien_do.xong / p.tien_do.tong) * 100) : null);

/** Nhãn trạng thái của một dự án: [chữ, màu của Nhan]. Chưa có dự báo (đang chờ bàn giao, chờ thu tiền) thì ghi tên chặng. */
export function nhanDuBao(p) {
  if (!dangChay(p)) return ['Đã xong', 'xanh'];
  if (p.du_bao === 'tre') return [`Trễ ${p.so_ngay} ngày`, 'do'];
  if (p.du_bao === 'nguy_co') return [p.so_ngay ? `Nguy cơ · còn ${p.so_ngay} ngày` : 'Nguy cơ · hạn hôm nay', 'vang'];
  return DU_BAO[p.du_bao] || [p.chang7 ? CHANG7.find(([m]) => m === p.chang7)[1] : 'Đang chạy', 'lam'];
}

/** Số cho bốn thẻ số + nhãn "Chưa có hạn" — chỉ đếm dự án đang chạy; "chưa có hạn" không tính vào đúng tiến độ. */
export function demDuBao(ds) {
  const d = { dang_chay: 0, dung: 0, nguy_co: 0, tre: 0, chua_han: 0 };
  for (const p of ds) if (dangChay(p)) { d.dang_chay += 1; if (p.du_bao in d) d[p.du_bao] += 1; }
  return d;
}

const soNgay = (iso) => Date.parse(`${iso}T00:00:00Z`) / 864e5;
const hai = (n) => String(n).padStart(2, '0');
/** Ngày (yyyy-mm-dd, giờ máy) của một thời điểm. */
export const ngayCua = (luc) => { const d = new Date(luc); return `${d.getFullYear()}-${hai(d.getMonth() + 1)}-${hai(d.getDate())}`; };
/** Dự án ở chặng hiện tại được mấy ngày (cho_tu_luc → hôm nay); không có mốc → null. */
export const soNgayCho = (p, homNay) => (p.cho_tu_luc ? Math.max(0, soNgay(homNay) - soNgay(ngayCua(p.cho_tu_luc))) : null);
const xongThangNay = (p, homNay) => chang7Cua(p) === 'xong' && !!p.cho_tu_luc && ngayCua(p.cho_tu_luc).slice(0, 7) === homNay.slice(0, 7);

/** Dải hành trình (A1): mỗi chặng { so, tre }. Chặng cuối chỉ đếm dự án xong trong tháng này. */
export function demChang(ds, homNay) {
  const d = Object.fromEntries(CHANG7.map(([m]) => [m, { so: 0, tre: 0 }]));
  for (const p of ds) {
    const c = chang7Cua(p);
    if (c === 'xong' && !xongThangNay(p, homNay)) continue;
    d[c].so += 1; if (p.du_bao === 'tre') d[c].tre += 1;
  }
  return d;
}

/** Nhóm của một hạn (yyyy-mm-dd) so với hôm nay; tuần tính từ thứ Hai tới Chủ nhật. */
export function nhomHan(han, homNay) {
  if (!han) return 'chua';
  const n = soNgay(han); const h = soNgay(homNay);
  const cuoiTuan = h + 6 - ((new Date(`${homNay}T00:00:00Z`).getUTCDay() + 6) % 7);
  return n < h ? 'qua' : n === h ? 'hom_nay' : n <= cuoiTuan ? 'tuan_nay' : n <= cuoiTuan + 7 ? 'tuan_sau' : 'sau';
}

/** Gom dự án thành các nhóm [mã, tên, ds] theo `khoa(p)`, giữ đủ mọi nhóm kể cả nhóm trống. */
export const gomNhom = (ds, nhom, khoa) => nhom.map(([ma, ten]) => [ma, ten, ds.filter((p) => khoa(p) === ma)]);

// ── Bộ lọc chung (C1) ──
export const LOC_TRONG = { chang: '', du_bao: '', xuong: '', doi_lap: '', phu_trach: '', lap_tu: '', lap_den: '', xong: false };
/** Phần lọc "nền" — xưởng, đội lắp, phụ trách, khoảng ngày lắp, ô tìm: áp cho mọi khối của trang (số trên dải, thẻ số, hàng đợi). */
export function khopNen(p, loc, tim) {
  const q = tim?.trim().toLowerCase();
  return (!loc.xuong || p.xuong === loc.xuong) && (!loc.doi_lap || p.doi_lap === loc.doi_lap) && (!loc.phu_trach || p.phu_trach === loc.phu_trach)
    && (!loc.lap_tu || (!!p.ngay_lap && p.ngay_lap >= loc.lap_tu)) && (!loc.lap_den || (!!p.ngay_lap && p.ngay_lap <= loc.lap_den))
    && (!q || [p.tieu_de, p.khach, `#${p.so}`, p.phu_trach, p.xuong, p.doi_lap, ...(p.the || []).map((x) => x.tieu_de)].some((s) => s?.toLowerCase().includes(q)));
}
/** Phần lọc của danh sách: chặng (bấm dải hành trình), dự báo (bấm thẻ số), gồm đã xong. `caXong`: kiểu xem có cột Xong (Kanban). */
export function khopDanhSach(p, loc, homNay, caXong) {
  if (loc.chang) return loc.chang === 'xong' ? xongThangNay(p, homNay) : chang7Cua(p) === loc.chang && (!loc.du_bao || p.du_bao === loc.du_bao);
  if (loc.du_bao) return dangChay(p) && p.du_bao === loc.du_bao;
  return loc.xong || caXong || dangChay(p);
}

// ── Hàng đợi "Cần xử lý hôm nay" (A3) ──
/** Nhãn một dòng của du_an_can_xu_ly: [chữ, màu của Nhan]. */
export function nhanCanXuLy(r) {
  const n = r.so_ngay;
  switch (r.loai) {
    case 'tre': return [`Trễ ${n} ngày`, 'do'];
    case 'phat_sinh_qua_han': return [`Phát sinh quá hạn ${n} ngày`, 'do'];
    case 'chot_chua_ban_giao': return [`Chốt ${n} ngày, chưa bàn giao`, 'vang'];
    case 'xuong_chua_nhan': return [`Xưởng chưa nhận ${n} ngày`, 'vang'];
    case 'sx_xong_chua_co_doi_lap': return [`Sản xuất xong ${n} ngày, chưa có đội lắp`, 'vang'];
    case 'nguy_co': return [n ? `Còn ${n} ngày tới hạn` : 'Hạn hôm nay', 'vang'];
    default: return ['Cần xem', 'xam'];
  }
}
/**
 * Việc tiếp theo của Sale cho một dự án (màn "Dự án của tôi", docs/26 M3): dòng "Cần xử lý" gấp nhất của dự án (r) nếu có,
 * không thì suy từ chặng. → { chu, mau } | null (không có việc gì Sale phải làm lúc này).
 */
export function viecTiepTheo(p, r) {
  if (r) { const [chu, mau] = nhanCanXuLy(r); return { chu, mau }; }
  switch (chang7Cua(p)) {
    case 'cho_ban_giao': return { chu: 'Bàn giao xưởng', mau: 'vang' };
    case 'cho_xuong_nhan': return { chu: 'Nhắc xưởng tiếp nhận', mau: 'xam' };
    case 'san_xuat': return p.doi_lap ? null : { chu: 'Lập kế hoạch giao, lắp', mau: 'xam' };
    case 'cho_giao': return p.doi_lap ? { chu: 'Xác nhận ngày lắp với khách', mau: 'xam' } : { chu: 'Chọn đơn vị lắp', mau: 'vang' };
    case 'cho_thu_tien': return { chu: 'Báo kế toán thu đợt còn lại', mau: 'vang' };
    default: return null;
  }
}
/**
 * Người đang giữ dự án (docs/30): phụ trách thẻ còn mở của phần đang đứng (Sản xuất / Lắp đặt); phần CRM, Kế toán, Xong
 * hoặc thẻ không cho xem tên thì là phụ trách deal — giống cột "người" của du_an_can_xu_ly (287).
 */
export function nguoiGiu(p) {
  const phan = PHAN_CHANG[chang7Cua(p)];
  const the = (p.the || []).find((x) => x.module_ma === phan && !x.ket_thuc_luc);
  return the?.phu_trach || p.phu_trach || null;
}
/** Nơi mở của một dòng: thẻ gây ra nó nếu mình mở được và nó không phải deal; còn lại mở trang dự án. */
export const duongMo = (r) => (r.mo_duoc && r.the_id !== r.deal_id ? `/modules/${r.phan}?record=${r.the_id}` : `/projects/${r.deal_id}`);
