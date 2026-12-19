/**
 * Hạn (445, docs/28-trang-han.md, Stitch "QLCV2 · Dự án") — /projects/deadlines, ba tab cho công ty đang chọn:
 *   Sắp tới (ds_han_sap_toi: hạn thẻ, lấy hàng, ngày lắp, hạn chốt của khách — Quá hạn · Hôm nay · N ngày tới)
 *   Đề nghị đổi hạn (chờ tôi duyệt 415 + tôi đã gửi) · Lịch sử gia hạn (nhật ký có lý do, đếm theo bên gây trễ).
 * Chỉ thẻ mình xem được (hàm SQL lọc), không có tiền. Bộ lọc trong HopLoc (docs/05 mục 9). Tab lưu trên ?tab=.
 */
import { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { CalendarClock, History, ListChecks, RefreshCw, Search } from 'lucide-react';
import { useAuth } from '../lib/auth';
import { BEN, LOAI_MOC, PHAN } from '../lib/hanDuAn';
import { DauTrang, Nhan } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import HanSapToi from '../components/duAn/han/HanSapToi';
import DeNghiDoiHan from '../components/duAn/han/DeNghiDoiHan';
import LichSuGiaHan from '../components/duAn/han/LichSuGiaHan';

const TAB = [['sap_toi', 'Sắp tới', ListChecks], ['de_nghi', 'Đề nghị đổi hạn', CalendarClock], ['lich_su', 'Lịch sử gia hạn', History]];
const KY = { sap_toi: [[7, '7 ngày'], [30, '30 ngày']], lich_su: [[30, '30 ngày'], [90, '90 ngày'], [365, '1 năm']] };
const LOC_TRONG = { phan: '', cua_toi: false, ben: '', loai: '', phu_trach: '', tim: '' };

export default function DuAnHan() {
  const { congTy } = useAuth();
  const [tham, setTham] = useSearchParams();
  const tab = TAB.some(([k]) => k === tham.get('tab')) ? tham.get('tab') : 'sap_toi';
  const [loc, setLoc] = useState(LOC_TRONG);
  const [ky, setKy] = useState({ sap_toi: 7, lich_su: 30 });
  const [lan, setLan] = useState(0);
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const [nguoiDs, setNguoiDs] = useState([]);   // người phụ trách có mốc trong kỳ (tab Sắp tới báo lên)

  const chip = [
    loc.phan && { khoa: 'phan', nhan: `Phần: ${PHAN.find(([k]) => k === loc.phan)[1]}`, bo: () => datLoc({ phan: '' }) },
    tab === 'sap_toi' && loc.cua_toi && { khoa: 'cua_toi', nhan: 'Của tôi', bo: () => datLoc({ cua_toi: false }) },
    tab === 'sap_toi' && loc.loai && { khoa: 'loai', nhan: `Mốc: ${LOAI_MOC[loc.loai]}`, bo: () => datLoc({ loai: '' }) },
    tab === 'sap_toi' && loc.phu_trach && { khoa: 'phu_trach', nhan: `Phụ trách: ${loc.phu_trach}`, bo: () => datLoc({ phu_trach: '' }) },
    tab === 'lich_su' && loc.ben && { khoa: 'ben', nhan: `Bên gây trễ: ${BEN.find(([k]) => k === loc.ben)[1]}`, bo: () => datLoc({ ben: '' }) },
  ].filter(Boolean);
  const dsKy = KY[tab];

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Hạn']} tieuDe="Hạn" phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <button onClick={() => setLan((x) => x + 1)} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
      </DauTrang>
      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1 max-md:flex-wrap" role="tablist" aria-label="Hạn">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTham(k === 'sap_toi' ? {} : { tab: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3.5 py-2 text-[13px] font-semibold transition',
              tab === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      {dsKy && (
        <div className="mb-4 flex flex-wrap items-center gap-2">
          <div className="inline-flex rounded-lg border border-slate-200 bg-white p-0.5" role="group" aria-label="Khoảng ngày">
            {dsKy.map(([n, t]) => (
              <button key={n} onClick={() => setKy((x) => ({ ...x, [tab]: n }))} aria-pressed={ky[tab] === n}
                className={clsx('rounded-md px-2.5 py-1 text-[12.5px] font-semibold', ky[tab] === n ? 'bg-navy-900 text-white' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
          </div>
          {tab === 'sap_toi' && (
            <label className="relative">
              <Search className="pointer-events-none absolute left-2.5 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
              <input type="search" value={loc.tim} onChange={(e) => datLoc({ tim: e.target.value })} placeholder="Tìm dự án, khách, #số…"
                aria-label="Tìm dự án" className="o-nhap !h-9 w-64 !pl-8 text-[13px]" />
            </label>)}
          <HopLoc khoa="du-an.han" chip={chip} onXoa={() => setLoc(LOC_TRONG)}>
            <div className="space-y-2.5">
              <label className="block"><span className="nhan-truong">Phần</span>
                <select value={loc.phan} onChange={(e) => datLoc({ phan: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>{PHAN.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
              {tab === 'sap_toi' && <>
                <label className="block"><span className="nhan-truong">Loại mốc</span>
                  <select value={loc.loai} onChange={(e) => datLoc({ loai: e.target.value })} className="o-nhap !h-9 text-[13px]">
                    <option value="">Tất cả</option>{Object.entries(LOAI_MOC).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
                <label className="block"><span className="nhan-truong">Người phụ trách</span>
                  <select value={loc.phu_trach} onChange={(e) => datLoc({ phu_trach: e.target.value })} className="o-nhap !h-9 text-[13px]">
                    <option value="">Tất cả</option>{nguoiDs.map((n) => <option key={n} value={n}>{n}</option>)}</select></label>
                <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.cua_toi}
                  onChange={(e) => datLoc({ cua_toi: e.target.checked })} />Chỉ thẻ tôi phụ trách / cùng làm</label>
              </>}
              {tab === 'lich_su' && <label className="block"><span className="nhan-truong">Bên gây trễ</span>
                <select value={loc.ben} onChange={(e) => datLoc({ ben: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>{BEN.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>}
            </div>
          </HopLoc>
        </div>)}
      {tab === 'sap_toi' && <HanSapToi congTy={congTy.id} sap={ky.sap_toi} loc={loc} lan={lan} datNguoi={setNguoiDs} />}
      {tab === 'de_nghi' && <DeNghiDoiHan lan={lan} />}
      {tab === 'lich_su' && <LichSuGiaHan congTy={congTy.id} ngay={ky.lich_su} loc={loc} chonBen={(ben) => datLoc({ ben: loc.ben === ben ? '' : ben })} lan={lan} />}
    </div>
  );
}
