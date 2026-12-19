// Lưới trục chính × 4 luồng của trang một dự án (614, docs/36 B1 · C1 · C4). Hàm thuần: xếp việc / vật tư vào ô (luồng × chặng).
import { quaHanViec } from './dieuKhienDuAn.js';

export const CHANG10 = [['coc', 'Cọc'], ['thiet_ke', 'Thiết kế'], ['dam_phan', 'Đàm phán'], ['hop_dong', 'Hợp đồng'], ['chot_ban_ve', 'Chốt bản vẽ'],
  ['san_xuat', 'Sản xuất'], ['cho_giao', 'Chờ giao'], ['dang_lap', 'Đang lắp'], ['cho_thu_tien', 'Chờ thu tiền'], ['hoan_thanh', 'Hoàn thành']];
// [mã, tên, phụ, màu chấm]
export const LUONG = [['hua', 'Hứa', 'CRM · Sale', 'bg-blue-600'], ['lam', 'Thực hiện hứa', 'ERP · xưởng, đội lắp', 'bg-teal-600'],
  ['tien', 'Công nợ (thu tiền)', 'Kế toán', 'bg-violet-700'], ['mua', 'Mua hàng', 'Thu mua · kho', 'bg-amber-700']];

// chặng 7 của trang chi tiết (chang7ChiTiet) → chặng 10; 'cho_ban_giao' lấy theo cột deal (610), chưa có cột gắn cờ → Cọc
const TU_CHANG7 = { cho_xuong_nhan: 'san_xuat', san_xuat: 'san_xuat', cho_giao: 'cho_giao', giao_lap: 'dang_lap', cho_thu_tien: 'cho_thu_tien', xong: 'hoan_thanh' };
export const changHienTai = (chang7, changDeal) => TU_CHANG7[chang7] || changDeal || 'coc';

const thu = (c) => CHANG10.findIndex(([m]) => m === c);
/** Chặng so với chặng đang làm → 'xong' | 'dang' | 'chua'. Hoàn thành là chặng cuối: tới đó thì cả chặng đó cũng xong. */
export const trangThaiChang = (c, hien) => (thu(c) < thu(hien) || hien === 'hoan_thanh' ? 'xong' : c === hien ? 'dang' : 'chua');

/**
 * d = chi_tiet_du_an (viec[]); truc = luoi_truc_du_an ({ chang_deal, viec{id: {chang, luong, cho}}, vat_tu[] }); chang7 = changLuoi(d).
 * → { hien, o: { 'luong:chang': [mục] }, dem: { luong: [xong, tong] } }.
 * Việc không suy được chặng (cột chưa gắn cờ, phát sinh) xếp vào chặng đang làm — shortcut: chưa có chặng lúc tạo việc; cần đúng thì lưu chặng vào việc.
 */
/** Vật tư trễ (621, docs/36 Q3.2) → 'qua_hen' (quá ngày hẹn về, chưa về) | 'muon' (hẹn về sau ngày cần) | 'chua_ve' (quá ngày cần, chưa có ngày về) | null. Đã về / tạm dừng → null. */
export function vatTuTre(y, hom) {
  if (y.trang_thai === 'da_ve' || y.trang_thai === 'tam_dung') return null;   // tam_dung: lệnh đang dừng (505)
  if (y.ve_ngay && y.ve_ngay < hom) return 'qua_hen';
  if (y.ve_ngay && y.can_ngay && y.ve_ngay > y.can_ngay) return 'muon';
  if (!y.ve_ngay && y.can_ngay && y.can_ngay < hom) return 'chua_ve';
  return null;
}

export function xepLuoi(d, truc, chang7, hom) {
  const hien = changHienTai(chang7, truc.chang_deal);
  const o = {}; const dem = Object.fromEntries(LUONG.map(([m]) => [m, [0, 0]]));
  // 649: việc mẫu còn chờ chặng (cho) có ô riêng nhưng không tính vào xong / tổng của luồng
  const them = (l, c, x) => { (o[`${l}:${c || hien}`] ||= []).push(x); if (x.cho) return; dem[l][1] += 1; if (x.xong) dem[l][0] += 1; };
  for (const v of d.viec) {
    const m = truc.viec?.[v.id] || {};
    them(m.luong || 'hua', m.chang, { id: v.id, the: v.ban_ghi_id, ten: v.tieu_de, xong: v.xong, tre: quaHanViec(v, hom), tu_sinh: v.phat_sinh, nguoi: v.nguoi_lam, han: v.han, cho: !!m.cho });
  }
  for (const y of truc.vat_tu || []) {
    them('mua', y.chang, { id: y.id, ten: `${y.ten} · ${Number(y.so_luong)}${y.don_vi ? ` ${y.don_vi}` : ''}`, xong: y.trang_thai === 'da_ve', vat_tu: y.trang_thai, the: y.the,   // the: 619
      ve: y.ve_ngay, can: y.can_ngay, can_theo: y.can_theo, tre: vatTuTre(y, hom) });   // 621
  }
  return { hien, o, dem };
}

/**
 * 650: thẻ của dự án đặt lên ô nào của lưới (pkmax-bit 19/12 "thêm ô ở các trục để thể thẻ dự án") → { 'luong:chang': [thẻ] }.
 * Deal: luồng Hứa, ở chặng đang làm nếu còn trong 5 chặng đầu, không thì ở Chốt bản vẽ. Thẻ Sản xuất: Thực hiện hứa × Sản xuất.
 * Thẻ Lắp đặt: Thực hiện hứa × Đang lắp khi đã nhận và có ngày giao, không thì × Chờ giao. Đơn đang chờ ở CRM xưởng (don_cho, 648): Thực hiện hứa × Sản xuất.
 */
export function viTriThe(d, hien) {
  const o = {}; const dat = (k, x) => (o[k] ||= []).push(x);
  dat(`hua:${thu(hien) >= 0 && thu(hien) <= 4 ? hien : 'chot_ban_ve'}`, { ...d.deal, la_deal: true });
  for (const x of d.the || []) {
    if (x.module_ma === 'san_xuat') dat('lam:san_xuat', x);
    else if (x.module_ma === 'ldvc') dat(`lam:${x.tiep_nhan_luc && x.ngay_giao ? 'dang_lap' : 'cho_giao'}`, x);
  }
  if (d.deal.don_cho) dat('lam:san_xuat', { don: true, cong_ty: d.deal.don_cho.cong_ty });
  return o;
}
