/**
 * Danh sách Báo giá / Đơn hàng / Hoá đơn / Công nợ của CRM (086) cho công ty đang chọn — chỉ thẻ mình được xem tiền (lọc ở SQL).
 * Công nợ = hoá đơn còn nợ + hoá đơn điều chỉnh giảm (số âm, 461) để tổng khớp "Còn phải thu" của tab Tiền; hiện gộp theo deal (CongNoTheoDeal). Lọc trạng thái, khoảng ngày, báo giá hết hạn (191, tính lúc đọc) qua HopLoc; tìm theo số, tên thẻ, khách (gửi lên server).
 */
import { useEffect, useState } from 'react';
import { Link, NavLink, useNavigate } from 'react-router-dom';
import { AlarmClockOff, FileText, Receipt, Search, Wallet } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { ngayVN, tienVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import ONgay from '../components/ONgay';
import PhanTrang from '../components/PhanTrang';
import { HanBaoGia, TEN_LOAI, TT, TT_THEO_LOAI, TrangThai } from '../components/module/khoi/KhoiChungTu';
import CongNoTheoDeal, { NhanDao } from '../components/module/khoi/CongNoTheoDeal';
import DealChuaHoaDon from '../components/module/khoi/DealChuaHoaDon';
import { gopCongNo } from '../lib/tienDeal';

const TIEU_DE = { bao_gia: 'Báo giá', don_hang: 'Đơn hàng', hoa_don: 'Hoá đơn', cong_no: 'Công nợ' };
const DUONG = { bao_gia: 'quotes', don_hang: 'orders', hoa_don: 'invoices', cong_no: 'debts' }; // khớp route trong App.jsx

export default function ChungTuDs({ loai: kieu }) {
  const congNo = kieu === 'cong_no';
  const loai = congNo ? 'hoa_don' : kieu;
  const { congTy } = useAuth();
  const dieuHuong = useNavigate();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState({ trang_thai: '', tu: '', den: '', het_han: '' });
  const [trang, setTrang] = useState(1);
  const [soDong, setSoDong] = useState(20);

  useEffect(() => { setLoc({ trang_thai: '', tu: '', den: '', het_han: '' }); setTim(''); }, [kieu]);
  useEffect(() => {
    if (!congTy) return;
    const h = setTimeout(() => {
      setLoi(''); setTrang(1);
      const params = { cong_ty_id: congTy.id, loai, ...Object.fromEntries(Object.entries(loc).filter(([, v]) => v)),
        ...(tim.trim() && { tim: tim.trim() }), ...(congNo && { con_no: 1 }) };
      api.get('/chung-tu', { params }).then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); });
    }, 250);
    return () => clearTimeout(h);
  }, [congTy?.id, kieu, loc, tim]); // eslint-disable-line react-hooks/exhaustive-deps

  const datLoc = (k, v) => setLoc((l) => ({ ...l, [k]: v }));
  const chip = [
    loc.trang_thai && { khoa: 'tt', nhan: TT[loc.trang_thai]?.[0], bo: () => datLoc('trang_thai', '') },
    loc.tu && { khoa: 'tu', nhan: `Từ ${ngayVN(loc.tu)}`, bo: () => datLoc('tu', '') },
    loc.den && { khoa: 'den', nhan: `Đến ${ngayVN(loc.den)}`, bo: () => datLoc('den', '') },
    loc.het_han && { khoa: 'het_han', nhan: 'Hết hạn', bo: () => datLoc('het_han', '') },
  ].filter(Boolean);
  const hien = (ds || []).slice((trang - 1) * soDong, trang * soDong);
  const tong = (ds || []).reduce((a, x) => [a[0] + Number(x.tong_tien), a[1] + Number(x.con_no || 0)], [0, 0]);
  const coNo = loai === 'hoa_don';
  const homNayIso = new Date().toISOString().slice(0, 10); // cùng cách so hạn với cột "Hạn TT" bên dưới
  // 533: Công nợ tính quá hạn theo deal (hạn hoá đơn + đợt thanh toán), cùng số với trang Hạn và khối Tiền
  const quaHan = congNo ? gopCongNo(ds || [], homNayIso).reduce((a, g) => a + g.so_qua, 0)
    : (ds || []).reduce((a, x) => a + (x.han && x.con_no > 0 && x.han < homNayIso ? Number(x.con_no) : 0), 0);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Chứng từ', TIEU_DE[kieu]]} tieuDe="Chứng từ bán hàng" />
      {/* bản vẽ 10: bốn loại chứng từ là tab gạch chân (mỗi tab một đường dẫn sẵn có) */}
      <nav aria-label="Loại chứng từ" className="mb-6 flex max-w-full gap-1 overflow-x-auto border-b border-slate-200">
        {Object.entries(TIEU_DE).map(([k, t]) => (
          <NavLink key={k} to={`/modules/crm/${DUONG[k]}`} end
            className={({ isActive }) => `-mb-px shrink-0 border-b-2 px-3 py-3 text-sm font-semibold transition ${isActive ? 'border-accent-600 text-accent-600' : 'border-transparent text-slate-500 hover:text-navy-900'}`}>{t}</NavLink>))}
      </nav>
      {congNo && ds?.length > 0 && (
        <div className="mb-6 grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
          <TheSo nhan="Tổng tiền hoá đơn" so={tienVN(tong[0])} icon={Receipt} tong="lam" />
          <TheSo nhan="Còn nợ" so={tienVN(tong[1])} icon={Wallet} tong="vang" />
          <TheSo nhan="Quá hạn" so={tienVN(quaHan)} icon={AlarmClockOff} tong="do" />
          <TheSo nhan="Hoá đơn còn nợ" so={ds.filter((x) => x.con_no > 0).length} icon={FileText} tong="tim" />
        </div>)}
      <div className="mb-6 flex flex-wrap items-start gap-3">
        <label className="relative min-w-[220px] flex-1 sm:max-w-md">
          <span className="sr-only">Tìm chứng từ</span>
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm theo số, tên thẻ, khách…" className="o-nhap pl-9" />
        </label>
        <HopLoc khoa={`chung-tu-${kieu}`} onXoa={() => setLoc({ trang_thai: '', tu: '', den: '', het_han: '' })} chip={chip}>
          {!congNo && <label className="block"><span className="nhan-truong">Trạng thái</span>
            <select value={loc.trang_thai} onChange={(e) => datLoc('trang_thai', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option>{TT_THEO_LOAI[loai].map((k) => <option key={k} value={k}>{TT[k][0]}</option>)}</select></label>}
          {loai === 'bao_gia' && <label className="flex items-center gap-2 text-[13px]">
            <input type="checkbox" checked={!!loc.het_han} onChange={(e) => datLoc('het_han', e.target.checked ? '1' : '')} />
            Chỉ báo giá hết hạn (quá hạn hiệu lực, còn nháp / đã gửi)</label>}
          <label className="block"><span className="nhan-truong">Từ ngày</span>
            <ONgay value={loc.tu} onChange={(e) => datLoc('tu', e.target.value || '')} className="o-nhap !h-9" /></label>
          <label className="block"><span className="nhan-truong">Đến ngày</span>
            <ONgay value={loc.den} onChange={(e) => datLoc('den', e.target.value || '')} className="o-nhap !h-9" /></label>
        </HopLoc>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {!loi && (
        <div className="the min-w-0 overflow-hidden">
          {ds && !ds.length ? (
            <p className="py-10 text-center text-[13px] text-slate-500">
              {congNo ? 'Không có hoá đơn nào còn nợ.' : `Chưa có ${TEN_LOAI[loai].toLowerCase()} nào${chip.length || tim ? ' khớp bộ lọc' : ''}. Lập từ thẻ CRM: khối "Báo giá · Đơn · Hoá đơn".`}
              <span className="mt-1 block text-[12px]">Chỉ hiện chứng từ của thẻ bạn được xem giá trị tiền.</span>
            </p>
          ) : congNo && ds ? <CongNoTheoDeal ds={ds} /> : (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[760px] text-left text-[13px]">
                <thead className="border-b border-slate-200 bg-slate-50 [&_th]:nhan-nho">
                  <tr><th className="px-4 py-3">Số</th><th className="px-4 py-3">Ngày</th><th className="px-4 py-3">Thẻ / khách</th><th className="px-4 py-3">Phụ trách</th>
                    <th className="px-4 py-3">Trạng thái</th>{loai === 'bao_gia' && <th className="px-4 py-3">Hiệu lực</th>}{coNo &&<th className="px-4 py-3">Hạn TT</th>}<th className="px-4 py-3 text-right">Tổng tiền</th>
                    {coNo && <th className="px-4 py-3 text-right">Còn nợ</th>}</tr>
                </thead>
                <tbody className="divide-y divide-slate-100 [&_td]:py-4">
                  {!ds && [...Array(5)].map((_, i) => <tr key={i}><td colSpan={8} className="px-4 py-3"><div className="h-6 animate-pulse rounded bg-slate-100" /></td></tr>)}
                  {hien.map((x) => (
                    <tr key={x.id} onClick={() => dieuHuong(`/modules/crm/docs/${x.id}`)} className="cursor-pointer hover:bg-slate-50">
                      <td className="px-4 py-3"><Link to={`/modules/crm/docs/${x.id}`} onClick={(e) => e.stopPropagation()} className="so whitespace-nowrap font-semibold text-accent-700 hover:underline">{x.ma}</Link></td>
                      <td className="so whitespace-nowrap px-4 py-3">{ngayVN(x.ngay)}</td>
                      <td className="px-4 py-3">{x.khach && <span className="block font-semibold">{x.khach}</span>}
                        <span className={`block max-w-[18rem] truncate ${x.khach ? 'text-xs text-accent-700' : 'font-semibold'}`}>#{x.the_so} {x.cong_ty_khac ? '(thẻ đã chuyển sang công ty khác)' : x.tieu_de}</span></td>
                      <td className="px-4 py-3">{x.phu_trach || '—'}</td>
                      <td className="whitespace-nowrap px-4 py-3"><TrangThai ma={x.trang_thai} hetHan={x.het_han} /><NhanDao dao={x.dao} /></td>
                      {loai === 'bao_gia' && <td className="px-4 py-3">{x.han ? <HanBaoGia x={x} /> : '—'}</td>}
                      {coNo &&<td className={`px-4 py-3 ${x.han && x.con_no > 0 && x.han < new Date().toISOString().slice(0, 10) ? 'font-semibold text-rose-600' : ''}`}>{x.han ? ngayVN(x.han) : '—'}</td>}
                      <td className="so whitespace-nowrap px-4 py-3 text-right text-sm font-semibold">{tienVN(x.tong_tien)}</td>
                      {coNo && <td className="so px-4 py-3 text-right font-semibold">{x.con_no == null ? '—' : tienVN(x.con_no)}</td>}
                    </tr>))}
                </tbody>
                {ds?.length > 0 && (
                  <tfoot className="border-t border-slate-200 bg-slate-50 text-[13px] font-semibold">
                    <tr><td colSpan={coNo || loai === 'bao_gia' ? 6 : 5} className="px-4 py-2.5 text-right text-slate-500">Cộng {ds.length} chứng từ</td>
                      <td className="so px-4 py-2.5 text-right">{tienVN(tong[0])}</td>{coNo && <td className="so px-4 py-2.5 text-right text-rose-600">{tienVN(tong[1])}</td>}</tr>
                  </tfoot>)}
              </table>
            </div>
          )}
          {!congNo && ds?.length > 0 && <div className="border-t border-slate-200 px-4 py-3">
            <PhanTrang trang={trang} tong={ds.length} soDong={soDong} doiTrang={setTrang} doiSoDong={(n) => { setSoDong(n); setTrang(1); }} nhan="chứng từ" /></div>}
        </div>
      )}
      {congNo && congTy && <DealChuaHoaDon congTyId={congTy.id} />}
    </div>
  );
}
