/**
 * Hai tab ERP của Chi tiết dự án (docs/22 mục 1a — Dự án bao trùm phần sau CRM). Chỉ đọc.
 *   Vật tư – Mua hàng (264, 268): yêu cầu vật tư của từng thẻ Sản xuất mình mở được (GET /ban-ghi/:id/vat-tu); tạo / huỷ yêu cầu làm trong thẻ.
 *   Tiền (286, docs/22a): GET /du-an/:deal/tien — doanh thu, đã thu, còn phải thu, đợt thanh toán, khoản thu, chi phí theo nguồn, lãi gộp.
 *     Số chỉ tải khi mở tab. Không có quyền xem tiền của deal (403) → một câu trung tính, không báo lỗi đỏ. Không có số thì ghi rõ, không hiện 0.
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN, tienVN } from '../../../lib/dinhDang';
import { dotQuaHan } from '../../../lib/dotCoc';
import { dongChiPhi, laiGop, TEN_NGUON } from '../../../lib/duAnChiTiet';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { TH } from '../../module/Khoi';
import { LOAI_MUA } from '../../module/khoi/KhoiSanXuat';
import { TheoThe, TRONG } from './chung';

const TT_YC = { cho_mua: ['Chờ mua', 'vang'], da_dat: ['Đã đặt', 'lam'], da_ve: ['Đã về', 'xanh'], huy: ['Huỷ', 'xam'], tam_dung: ['Tạm dừng', 'do'] };   // 468: deal gốc huỷ / xoá

function VatTuThe({ x }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => { let con = true; api.get(`/ban-ghi/${x.id}/vat-tu`).then((r) => con && setDs(r.data)).catch((e) => con && setLoi(loiCua(e))); return () => { con = false; }; }, [x.id]);
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  return ds ? <DsVatTu ds={ds} /> : <div className="h-16 animate-pulse rounded-lg bg-slate-100" />;
}

export function DsVatTu({ ds }) {
  if (!ds.length) return <p className="py-3 text-[13px] text-slate-500">Thẻ này chưa yêu cầu vật tư. Mở thẻ, khối Sản xuất để tạo yêu cầu.</p>;
  return (
    <ul className="divide-y divide-slate-100">
      {ds.map((y) => (
        <li key={y.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 py-2 text-[13px]">
          <span className="min-w-0 flex-1 basis-56">
            <span className={clsx('block font-medium', y.trang_thai === 'huy' && 'text-slate-500 line-through')}>{y.ten}</span>
            <span className="block truncate text-xs text-slate-500">{[y.can_ngay && `cần ${ngayVN(y.can_ngay)}`, y.don_mua && `đơn mua ${y.don_mua}`, y.nguoi_tao, y.ghi_chu, y.ly_do_huy && `huỷ: ${y.ly_do_huy}`].filter(Boolean).join(' · ')}</span>
          </span>
          <span className="so">{Number(y.so_luong).toLocaleString('vi-VN')} {y.don_vi}</span>
          {y.loai_mua && <Nhan>{LOAI_MUA[y.loai_mua] || y.loai_mua}</Nhan>}
          <Nhan mau={TT_YC[y.trang_thai]?.[1]}>{TT_YC[y.trang_thai]?.[0] || y.trang_thai}</Nhan>
        </li>))}
    </ul>
  );
}

export function TabVatTu({ d }) {
  if (!d.the.some((x) => x.module_ma === 'san_xuat')) return <p className={TRONG}>Dự án chưa có thẻ Sản xuất. Vật tư được yêu cầu từ thẻ Sản xuất sau khi bàn giao.</p>;
  return (
    <TheoThe d={d} chi="san_xuat" tomTat={(x) => <p className="rounded-lg border border-dashed border-slate-200 px-3 py-3 text-[13px] text-slate-500">Bạn không có quyền xem vật tư của thẻ này — cần quyền ở {x.cong_ty}.</p>}>
      {(x) => <VatTuThe x={x} />}
    </TheoThe>
  );
}

const HINH_THUC = { tien_mat: 'Tiền mặt', chuyen_khoan: 'Chuyển khoản', khac: 'Khác' };
const O_SO = 'rounded-lg bg-slate-50 px-4 py-3';

function OSo({ nhan, so, trong, phu, mau }) {
  return (
    <div className={O_SO}>
      <div className="nhan-nho">{nhan}</div>
      {so == null ? <div className="mt-1 text-[14px] font-semibold text-slate-500">{trong}</div> : <div className={clsx('so mt-1 break-words text-[clamp(16px,1.5vw,22px)] font-bold leading-tight tracking-[-0.02em]', mau)}>{tienVN(so)}</div>}
      {phu && <div className="mt-0.5 text-xs text-slate-500">{phu}</div>}
    </div>
  );
}

export function TabTien({ d }) {
  const [t, setT] = useState(null);
  const [loi, setLoi] = useState(null);   // { cam: true } = không có quyền; { chu } = lỗi khác
  useEffect(() => {
    let con = true;
    api.get(`/du-an/${d.deal.id}/tien`).then((r) => con && setT(r.data)).catch((e) => con && setLoi(e.response?.status === 403 ? { cam: true } : { chu: loiCua(e) }));
    return () => { con = false; };
  }, [d.deal.id]);
  if (loi?.cam) return <p className={TRONG}>Bạn không có quyền xem tiền của dự án này. Cần quyền "Xem giá trị tiền" của CRM trên deal.</p>;
  if (loi) return <BaoLoi>{loi.chu}</BaoLoi>;
  return t ? <BangTien t={t} /> : <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />;
}

export function BangTien({ t }) {
  const chuaHd = t.doanh_thu == null;
  const lg = laiGop(t);
  const qua = dotQuaHan(t.dot, t.da_thu, homNay());   // K4: đợt quá hạn chưa thu đủ, cùng cách cổng giao hàng
  return (
    <div className="space-y-6">
      <section className="the p-4 sm:p-5" aria-label="Doanh thu và công nợ">
        <div className="grid gap-3 sm:grid-cols-3">
          <OSo nhan="Doanh thu" so={t.doanh_thu} trong="Chưa lập hoá đơn" phu={!chuaHd && `gồm thuế ${tienVN(t.tien_thue)}`} />
          <OSo nhan="Đã thu" so={chuaHd ? null : t.da_thu} trong="Chưa lập hoá đơn" mau="text-emerald-700" />
          <OSo nhan="Còn phải thu" so={t.con_phai_thu} trong="Chưa lập hoá đơn" mau={t.con_phai_thu > 0 ? 'text-amber-700' : undefined} />
        </div>
        <p className="mt-3 text-xs text-slate-500">Theo hoá đơn chưa huỷ của deal. Lập hoá đơn, ghi khoản thu ở khối Chứng từ của deal.</p>
      </section>

      <div className="grid gap-6 xl:grid-cols-2">
        <section className="the p-4 sm:p-5">
          <h2 className="mb-3 text-lg font-semibold">Đợt thanh toán</h2>
          {!t.dot.length ? <p className="py-3 text-[13px] text-slate-500">Deal chưa có lịch thanh toán. Đặt các đợt ở khối Chứng từ của deal.</p> : (
            <div className="overflow-x-auto"><table className="w-full text-[13px]">
              <thead><tr><th className={clsx(TH, 'text-left')}>Đợt</th><th className={clsx(TH, 'text-left')}>Hạn</th><th className={clsx(TH, 'text-right')}>Số tiền</th><th className={clsx(TH, 'text-right')}>Đã thu</th></tr></thead>
              <tbody className="divide-y divide-slate-100">{t.dot.map((x, i) => (
                <tr key={i}><td className="py-2 pr-3">{x.ten}</td><td className={clsx('so py-2 pr-3', qua.has(i) ? 'font-semibold text-rose-600' : 'text-slate-600')} title={qua.has(i) ? 'Quá hạn, chưa thu đủ' : undefined}>{ngayVN(x.han)}</td>
                  <td className="so py-2 text-right">{tienVN(x.so_tien)}</td><td className={clsx('so py-2 pl-3 text-right', Number(x.da_thu) >= Number(x.so_tien) ? 'text-emerald-700' : 'text-slate-600')}>{tienVN(x.da_thu)}</td></tr>))}</tbody>
            </table></div>)}
        </section>
        <section className="the p-4 sm:p-5">
          <h2 className="mb-3 text-lg font-semibold">Khoản thu</h2>
          {!t.thu.length ? <p className="py-3 text-[13px] text-slate-500">Chưa có khoản thu nào.</p> : (
            <div className="overflow-x-auto"><table className="w-full text-[13px]">
              <thead><tr><th className={clsx(TH, 'text-left')}>Ngày</th><th className={clsx(TH, 'text-left')}>Hình thức</th><th className={clsx(TH, 'text-left')}>Hoá đơn · đợt</th><th className={clsx(TH, 'text-right')}>Số tiền</th></tr></thead>
              <tbody className="divide-y divide-slate-100">{t.thu.map((x, i) => (
                <tr key={i}><td className="so py-2 pr-3">{ngayVN(x.ngay)}</td><td className="py-2 pr-3 text-slate-600">{HINH_THUC[x.hinh_thuc] || x.hinh_thuc}</td>
                  <td className="py-2 pr-3 text-slate-600">{[x.hoa_don, x.dot].filter(Boolean).join(' · ')}</td><td className="so py-2 text-right">{tienVN(x.so_tien)}</td></tr>))}</tbody>
            </table></div>)}
        </section>
      </div>

      <section className="the p-4 sm:p-5">
        <h2 className="mb-3 text-lg font-semibold">Chi phí theo nguồn</h2>
        <ul className="divide-y divide-slate-100">
          {t.chi_phi.map((c) => { const x = dongChiPhi(c); return (
            <li key={c.nguon} className="flex flex-wrap items-baseline gap-x-3 gap-y-0.5 py-2.5 text-[13px]">
              <span className="min-w-0 flex-1 basis-48 font-medium">{TEN_NGUON[c.nguon] || c.nguon}</span>
              <span className="text-xs text-slate-500">{x.so_tien != null && x.ghi_chu}</span>
              {x.so_tien == null ? <span className="text-slate-500">{x.ghi_chu}</span> : <span className="so font-semibold">{tienVN(x.so_tien)}</span>}
            </li>); })}
          <li className="flex flex-wrap items-baseline gap-x-3 py-2.5 text-[13px]">
            <span className="flex-1 font-semibold">Tổng chi phí đã có số</span>
            {t.tong_chi_phi == null ? <span className="text-slate-500">Chưa có số</span> : <span className="so font-bold">{tienVN(t.tong_chi_phi)}</span>}
          </li>
        </ul>
        <div className={clsx(O_SO, 'mt-4')}>
          <div className="nhan-nho">{lg.nhan}</div>
          {lg.so_tien != null && <div className={clsx('so mt-1 break-words text-[clamp(16px,1.5vw,22px)] font-bold leading-tight tracking-[-0.02em]', lg.so_tien < 0 && 'text-rose-600')}>{tienVN(lg.so_tien)}</div>}
          <div className={clsx('text-[13px] text-slate-600', lg.so_tien == null ? 'mt-1 font-semibold' : 'mt-0.5')}>{lg.ghi_chu}</div>
        </div>
      </section>
    </div>
  );
}
