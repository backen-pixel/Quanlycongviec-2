// Kế hoạch sản xuất (272): xếp thẻ Sản xuất vào ngày xưởng dự kiến xong, so với sức làm mỗi ngày.
import { congNgay } from './lichLap.js';

/** 274: nhãn ngày lấy hàng trên thẻ Sản xuất — đã qua mà thẻ Lắp đặt chưa xong = Trễ, trong 3 ngày tới = Sắp tới. */
export function nhanLayHang(ngay, xong, hom) {
  if (!ngay || xong) return null;
  if (ngay < hom) return ['do', 'Trễ'];
  if (ngay <= congNgay(hom, 3)) return ['vang', 'Sắp tới'];
  return null;
}

/** Hạn cuối của xưởng: ngày lấy hàng (thẻ Lắp đặt) hoặc ngày lắp. */
export const hanXuong = (b) => b.ngay_giao || b.ngay_lap || null;

/** the: kết quả ke_hoach_xuong; dau: ngày đầu (YYYY-MM-DD); soNgay: số ngày hiện; sucLam: số đơn tối đa / ngày (null = không giới hạn).
 *  chuaXep = chưa xếp + xếp trước khoảng mà chưa xong (treKh); mỗi ngày: thẻ, quaTai khi số thẻ > sức làm. sauHan: ngày xong sau hạn xưởng. */
export function lichXuong(the, dau, soNgay, sucLam) {
  const dsNgay = Array.from({ length: soNgay }, (_, i) => congNgay(dau, i));
  const cuoi = dsNgay.at(-1);
  const gan = (b) => ({ ...b, sauHan: !!(b.ngay_xong_kh && hanXuong(b) && b.ngay_xong_kh > hanXuong(b)), treKh: !!(b.ngay_xong_kh && b.ngay_xong_kh < dau) });
  const ds = (the || []).map(gan);
  const chuaXep = ds.filter((b) => !b.ket_thuc && (!b.ngay_xong_kh || b.ngay_xong_kh < dau))
    .sort((x, y) => (hanXuong(x) || '9999').localeCompare(hanXuong(y) || '9999') || x.so - y.so);
  const ngay = dsNgay.map((n) => {
    const t = ds.filter((b) => b.ngay_xong_kh === n);
    return { ngay: n, the: t, quaTai: sucLam != null && t.length > sucLam };
  });
  return { chuaXep, ngay, cuoi };
}
