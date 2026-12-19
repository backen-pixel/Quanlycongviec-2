// Chi tiết dự án (285): chặng, hạn đang chạy và dự báo của MỘT dự án — cùng luật với ds_du_an (284, docs/22 L4–L5) để đầu trang
// chi tiết và danh sách không lệch nhau. Trả đúng các khoá của ds_du_an nên dùng lại được nhanDuBao / changCua của lib/duAn.js.
// Không dùng cờ qua_han của thẻ: đó là hạn CỘT của thẻ, không phải hạn của dự án.
import { congNgay } from './lichLap.js';

const NGUY_CO = 3;   // cùng ngưỡng v_nguy_co của ds_du_an (284) — đổi thì đổi cả hai nơi
const soNgay = (iso) => Date.parse(`${iso}T00:00:00Z`) / 864e5;
const somNhat = (ds) => ds.filter(Boolean).sort()[0] || null;

/** d = kết quả chi_tiet_du_an ({ deal, the[] }); homNay = 'yyyy-mm-dd'. → { chang, han_dang_chay, du_bao, so_ngay } */
export function duBaoDuAn(d, homNay) {
  const mo = (ma) => d.the.filter((x) => x.module_ma === ma && !x.ket_thuc_luc);
  const co = (ma) => d.the.some((x) => x.module_ma === ma);
  const lap = (x) => x.ngay_lap || d.deal.ngay_lap;
  const sx = mo('san_xuat'); const ld = mo('ldvc');
  const conMo = !d.deal.ket_thuc_luc || d.the.some((x) => !x.ket_thuc_luc);
  const chang = ld.length ? 'ldvc' : sx.length ? 'san_xuat' : co('ldvc') || !conMo ? 'xong' : co('san_xuat') ? 'ldvc' : 'crm';
  // shortcut: chi_tiet_du_an chưa trả ngay_xong_kh nên hạn sản xuất luôn là lắp − 2; xưởng tự xếp ngày khác trên trang Kế hoạch sản xuất
  //   thì lệch với danh sách — thêm ngay_xong_kh vào chi_tiet_du_an (migration mới) là khớp, dòng dưới đã đọc sẵn trường đó.
  const han = chang === 'san_xuat' ? somNhat(sx.map((x) => x.ngay_xong_kh || (lap(x) && congNgay(lap(x), -2))))
    : chang === 'ldvc' ? somNhat(ld.map(lap)) || d.deal.ngay_lap || null : null;
  const con = han ? soNgay(han) - soNgay(homNay) : null;
  return {
    chang, han_dang_chay: han,
    du_bao: chang === 'xong' ? null : !han ? 'chua_han' : con < 0 ? 'tre' : con <= NGUY_CO ? 'nguy_co' : 'dung',
    so_ngay: chang !== 'xong' && han ? Math.abs(con) : null,
  };
}

/**
 * 5.6: chặng (7 chặng của ds_du_an 287) của MỘT dự án ở trang chi tiết — cùng luật với danh sách để % hoàn thành hai nơi khớp nhau.
 * Lắp xong: 'cho_thu_tien' khi deal.con_phai_thu (618 — cùng luật ds_du_an 287, chỉ người xem được tiền), không thì 'xong'.
 */
export function chang7ChiTiet(d) {
  const sx = d.the.filter((x) => x.module_ma === 'san_xuat'); const ld = d.the.filter((x) => x.module_ma === 'ldvc');
  const sxMo = sx.filter((x) => !x.ket_thuc_luc); const ldMo = ld.filter((x) => !x.ket_thuc_luc);
  if (sxMo.length) return sx.some((x) => x.tiep_nhan_luc) ? 'san_xuat' : 'cho_xuong_nhan';
  if (ldMo.length) return ldMo.some((x) => x.tiep_nhan_luc && x.ngay_giao) ? 'giao_lap' : 'cho_giao';
  if (ld.length) return d.deal.con_phai_thu ? 'cho_thu_tien' : 'xong';
  if (sx.length) return 'cho_giao';
  if (d.deal.don_cho) return 'cho_xuong_nhan';   // 648: đơn đang chờ ở CRM công ty sản xuất, chưa có lệnh
  return !d.deal.ket_thuc_luc || d.deal.buoc_loai === 'thang' ? 'cho_ban_giao' : 'xong';
}
/** Chặng cho lưới trục chính, Gantt và điều kiện qua chặng: đơn đang chờ ở CRM xưởng thì lưới vẫn đứng ở cột của deal
 *  (pkmax-bit 19/12) — chỉ nhãn và ô "Đang ở đâu" ghi "Chờ xưởng nhận". */
export const changLuoi = (d) => (d.deal.don_cho ? 'cho_ban_giao' : chang7ChiTiet(d));

// ── Tab Tiền (286, docs/22a): chỉ đặt chữ cho số tien_du_an trả về. Không có số thì nói thẳng, KHÔNG hiện 0 (TT5 luật 4). ──
export const TEN_NGUON = { dat_xuong: 'Đặt xưởng', mua_hang: 'Mua hàng', phi_vc_ld: 'Phí vận chuyển – lắp đặt', phat_sinh: 'Phát sinh có phí', hoa_don: 'Hoá đơn' };

/** Một dòng chi phí theo nguồn → { so_tien (null = không hiện số), ghi_chu }. */
export function dongChiPhi(c) {
  if (c.so_tien == null) return { so_tien: null, ghi_chu: c.bi_an ? 'Không có quyền xem ở công ty khác' : 'Chưa có số' };
  return { so_tien: c.so_tien, ghi_chu: [`${c.so_dong} dòng`, c.bi_an && 'còn dòng ở công ty khác bạn không xem được'].filter(Boolean).join(' · ') };
}

/** Lãi gộp → { nhan, so_tien (null = chưa đủ số), ghi_chu }. Còn nguồn thiếu thì chỉ là tạm tính và nói rõ thiếu gì.
 *  Thiếu giá đặt xưởng (chi phí lớn nhất) thì không hiện số tạm tính (C-16: chữ "Chưa có giá vốn / giá đặt xưởng") — số gần bằng doanh thu dễ đọc nhầm là lãi thật (#29). */
export function laiGop(t) {
  const thieu = (t.thieu_nguon || []).map((n) => (TEN_NGUON[n] || n).toLowerCase()).join(', ');
  if (t.lai_gop == null) return { nhan: 'Lãi gộp', so_tien: null, ghi_chu: `Chưa đủ số để tính${thieu && ` — chưa có: ${thieu}`}` };
  if (t.thieu_nguon?.includes('dat_xuong')) {
    const khac = t.thieu_nguon.filter((n) => n !== 'dat_xuong').map((n) => (TEN_NGUON[n] || n).toLowerCase()).join(', ');
    return { nhan: 'Lãi gộp', so_tien: null, ghi_chu: `Chưa có giá vốn / giá đặt xưởng${khac && ` — còn thiếu: ${khac}`}` };
  }
  return thieu ? { nhan: 'Lãi gộp tạm tính', so_tien: t.lai_gop, ghi_chu: `Chưa có: ${thieu}` }
    : { nhan: 'Lãi gộp', so_tien: t.lai_gop, ghi_chu: 'Doanh thu trước thuế − chi phí các nguồn' };
}
