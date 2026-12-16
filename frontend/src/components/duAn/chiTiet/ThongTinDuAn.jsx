/**
 * Thông tin dự án đầu trang (docs/36 C2): một khối đọc nhanh mọi thông tin chính của đơn.
 *   Từ chi_tiet_du_an (285): khách, Sale, công ty bán, cột CRM, hạn deal, ngày lắp hẹn khách, xưởng, đơn vị lắp.
 *   Chỉ khi xem đủ deal — đọc lại API của ngăn thẻ, không quyền mới: GET /ban-ghi/:deal (giá trị chỉ khi quyen.xem_tien, ưu tiên, khu vực, mô tả),
 *   /ban-ghi/:deal/khach (SĐT, địa chỉ khách), /ban-ghi/:deal/thong-tin-lap (địa chỉ lắp, số đo, mã màu).
 * Trường trống ghi "—", không đoán. Sửa: nút Điều khiển của thẻ CRM (mở ngăn thẻ ngay trên trang).
 */
import { useEffect, useState } from 'react';
import api from '../../../lib/api';
import { ngayVN, tienVN } from '../../../lib/dinhDang';
import { tien, UU_TIEN } from '../../../lib/module';

export default function ThongTinDuAn({ d }) {
  const dl = d.deal;
  const [the, setThe] = useState(null);
  const [khach, setKhach] = useState(null);
  const [lap, setLap] = useState(null);
  const [khuVuc, setKhuVuc] = useState([]);
  useEffect(() => {
    let con = true;
    if (dl.xem) {
      api.get(`/ban-ghi/${dl.id}`).then((r) => con && setThe(r.data)).catch(() => {});
      api.get(`/ban-ghi/${dl.id}/khach`).then((r) => con && setKhach(r.data)).catch(() => {});
      api.get(`/ban-ghi/${dl.id}/thong-tin-lap`).then((r) => con && setLap(r.data)).catch(() => {});
      api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: dl.cong_ty_id } }).then((r) => con && setKhuVuc(r.data)).catch(() => {});
    }
    return () => { con = false; };
  }, [dl.id, dl.xem, dl.cong_ty_id, d]);
  const cty = (ma) => [...new Set(d.the.filter((x) => x.module_ma === ma).map((x) => x.cong_ty).filter(Boolean))].join(', ');
  const ngayLap = dl.ngay_lap ? [ngayVN(dl.ngay_lap), dl.gio_lap, dl.so_ngay_lap > 1 && `${dl.so_ngay_lap} ngày`].filter(Boolean).join(' · ') : '';
  // [nhãn, giá trị, rộng (2 ô)] — false = không hiện dòng (không có quyền / chưa tải)
  const o = [
    ['Khách', dl.khach], ['SĐT khách', khach?.sdt], ['Địa chỉ khách', khach?.dia_chi, true],
    ['Sale phụ trách', dl.phu_trach], ['Công ty bán', dl.cong_ty], ['Khu vực', the && khuVuc.find((k) => k.id === the.khu_vuc_id)?.ten],
    ['Cột CRM', dl.buoc], ['Ưu tiên', the && UU_TIEN[the.uu_tien]?.[0]],
    the?.quyen?.xem_tien && ['Giá trị dự kiến', the.gia_tri != null && tien(the.gia_tri)],
    ['Hạn deal', dl.han_chot && ngayVN(dl.han_chot)], ['Ngày lắp hẹn khách', ngayLap],
    ['Xưởng', cty('san_xuat')], ['Đơn vị lắp', cty('ldvc')],
    ['Địa chỉ lắp', lap?.dia_chi_lap, true], ['Số đo', lap?.so_do, true], ['Mã màu', lap?.ma_mau],
    ['Mô tả', the?.mo_ta, true],
  ].filter(Boolean);
  return (
    <section aria-label="Thông tin dự án" className="the p-4 sm:p-5">
      <div className="mb-3 flex items-baseline justify-between gap-2 border-b border-slate-100 pb-3">
        <h2 className="text-[15px] font-semibold text-navy-900">Thông tin dự án</h2><span className="so text-xs text-slate-500">#{dl.so}</span></div>
      <dl className="space-y-2 text-[13px]">
        {o.map(([nhan, gt, rong]) => (rong
          ? <div key={nhan}><dt className="text-slate-500">{nhan}</dt><dd className="mt-0.5 whitespace-pre-line font-medium text-navy-900">{gt || <span className="text-slate-400">—</span>}</dd></div>
          : <div key={nhan} className="flex items-baseline justify-between gap-3"><dt className="shrink-0 text-slate-500">{nhan}</dt>
            <dd className="min-w-0 truncate text-right font-medium text-navy-900" title={gt || undefined}>{gt || <span className="text-slate-400">—</span>}</dd></div>))}
      </dl>
    </section>
  );
}

/** Thẻ Công nợ (bản vẽ Stitch): đã thu / doanh thu theo hoá đơn, còn phải thu, thanh %. Chỉ người xem tiền của deal (/tien 403 → ẩn). */
export function CongNoDuAn({ d, mo }) {
  const [t, setT] = useState(null);
  useEffect(() => {
    let con = true; setT(null);
    if (d.deal.xem) api.get(`/du-an/${d.deal.id}/tien`).then((r) => con && setT(r.data)).catch(() => {});
    return () => { con = false; };
  }, [d]);
  if (!t) return null;
  const pt = t.doanh_thu ? Math.min(100, Math.round((t.da_thu / t.doanh_thu) * 100)) : null;
  return (
    <section aria-label="Công nợ" className="the p-4 sm:p-5">
      <div className="mb-2 flex items-baseline justify-between gap-2">
        <h2 className="text-[15px] font-semibold text-navy-900">Công nợ</h2>{pt != null && <span className="so text-xs font-semibold text-accent-700">{pt}%</span>}</div>
      {t.doanh_thu == null ? <p className="text-[13px] text-slate-500">Chưa lập hoá đơn</p> : (<>
        <p className="text-[13px]">Đã thu <b className="so">{tienVN(t.da_thu)}</b> / <span className="so">{tienVN(t.doanh_thu)}</span>
          {t.con_phai_thu > 0 && <> · còn <b className="so text-rose-700">{tienVN(t.con_phai_thu)}</b></>}</p>
        <div className="mt-2 h-1.5 rounded-full bg-slate-100" aria-hidden><div className="h-full rounded-full bg-accent-600" style={{ width: `${pt}%` }} /></div>
      </>)}
      <button type="button" onClick={() => mo('vat_tu')} className="mt-2 text-xs font-semibold text-accent-700 hover:underline">Đợt thanh toán, khoản thu</button>
    </section>
  );
}
