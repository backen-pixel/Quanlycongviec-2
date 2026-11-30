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
