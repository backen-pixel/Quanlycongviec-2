/**
 * Danh sách Báo giá / Đơn hàng / Hoá đơn / Công nợ của CRM (086) cho công ty đang chọn — chỉ thẻ mình được xem tiền (lọc ở SQL).
 * Công nợ = hoá đơn còn nợ. Lọc trạng thái, khoảng ngày qua HopLoc; tìm theo số, tên thẻ, khách (gửi lên server).
 */
import { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { Search } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { ngayVN, tienVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import ONgay from '../components/ONgay';
import PhanTrang from '../components/PhanTrang';
import { TEN_LOAI, TT, TT_THEO_LOAI, TrangThai } from '../components/module/khoi/KhoiChungTu';

const TIEU_DE = { bao_gia: 'Báo giá', don_hang: 'Đơn hàng', hoa_don: 'Hoá đơn', cong_no: 'Công nợ' };

export default function ChungTuDs({ loai: kieu }) {
  const congNo = kieu === 'cong_no';
  const loai = congNo ? 'hoa_don' : kieu;
  const { congTy } = useAuth();
  const dieuHuong = useNavigate();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tim, setTim] = useState('');
  const [loc, setLoc] = useState({ trang_thai: '', tu: '', den: '' });
  const [trang, setTrang] = useState(1);
  const [soDong, setSoDong] = useState(20);

  useEffect(() => { setLoc({ trang_thai: '', tu: '', den: '' }); setTim(''); }, [kieu]);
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
  ].filter(Boolean);
  const hien = (ds || []).slice((trang - 1) * soDong, trang * soDong);
  const tong = (ds || []).reduce((a, x) => [a[0] + Number(x.tong_tien), a[1] + Number(x.con_no || 0)], [0, 0]);
  const coNo = loai === 'hoa_don';

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Bán hàng', TIEU_DE[kieu]]} tieuDe={TIEU_DE[kieu]} />
      <div className="the mb-4 flex flex-wrap items-start gap-3 p-4">
        <label className="relative min-w-[220px] flex-1">
          <span className="sr-only">Tìm chứng từ</span>
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm theo số, tên thẻ, khách…" className="o-nhap !h-9 !bg-slate-50 pl-9" />
        </label>
        <HopLoc khoa={`chung-tu-${kieu}`} onXoa={() => setLoc({ trang_thai: '', tu: '', den: '' })} chip={chip}>
          {!congNo && <label className="block"><span className="nhan-truong">Trạng thái</span>
            <select value={loc.trang_thai} onChange={(e) => datLoc('trang_thai', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option>{TT_THEO_LOAI[loai].map((k) => <option key={k} value={k}>{TT[k][0]}</option>)}</select></label>}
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
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[760px] text-left text-[13px]">
                <thead className="border-b border-slate-200 bg-slate-50/80 text-[11px] font-semibold uppercase text-slate-500">
                  <tr><th className="px-4 py-3">Số</th><th className="px-4 py-3">Ngày</th><th className="px-4 py-3">Thẻ / khách</th><th className="px-4 py-3">Phụ trách</th>
                    <th className="px-4 py-3">Trạng thái</th>{coNo && <th className="px-4 py-3">Hạn TT</th>}<th className="px-4 py-3 text-right">Tổng tiền</th>
                    {coNo && <th className="px-4 py-3 text-right">Còn nợ</th>}</tr>
                </thead>
                <tbody className="divide-y divide-slate-200">
                  {!ds && [...Array(5)].map((_, i) => <tr key={i}><td colSpan={8} className="px-4 py-3"><div className="h-6 animate-pulse rounded bg-slate-100" /></td></tr>)}
                  {hien.map((x) => (
                    <tr key={x.id} onClick={() => dieuHuong(`/modules/crm/docs/${x.id}`)} className="cursor-pointer hover:bg-slate-50">
                      <td className="px-4 py-3"><Link to={`/modules/crm/docs/${x.id}`} onClick={(e) => e.stopPropagation()} className="font-mono font-semibold text-accent-700 hover:underline">{x.ma}</Link></td>
                      <td className="px-4 py-3">{ngayVN(x.ngay)}</td>
                      <td className="px-4 py-3"><span className="block max-w-[18rem] truncate font-semibold">#{x.the_so} {x.tieu_de}</span>
                        {x.khach && <span className="block text-xs text-slate-500">{x.khach}</span>}</td>
                      <td className="px-4 py-3">{x.phu_trach || '—'}</td>
                      <td className="px-4 py-3"><TrangThai ma={x.trang_thai} /></td>
                      {coNo && <td className={`px-4 py-3 ${x.han && x.con_no > 0 && x.han < new Date().toISOString().slice(0, 10) ? 'font-semibold text-rose-600' : ''}`}>{x.han ? ngayVN(x.han) : '—'}</td>}
                      <td className="so px-4 py-3 text-right">{tienVN(x.tong_tien)}</td>
                      {coNo && <td className="so px-4 py-3 text-right font-semibold">{x.con_no == null ? '—' : tienVN(x.con_no)}</td>}
                    </tr>))}
                </tbody>
                {ds?.length > 0 && (
                  <tfoot className="border-t border-slate-200 bg-slate-50/60 text-[12.5px] font-semibold">
                    <tr><td colSpan={coNo ? 6 : 5} className="px-4 py-2.5 text-right text-slate-500">Cộng {ds.length} chứng từ</td>
                      <td className="so px-4 py-2.5 text-right">{tienVN(tong[0])}</td>{coNo && <td className="so px-4 py-2.5 text-right text-rose-600">{tienVN(tong[1])}</td>}</tr>
                  </tfoot>)}
              </table>
            </div>
          )}
          {ds?.length > 0 && <div className="border-t border-slate-200 px-4 py-3">
            <PhanTrang trang={trang} tong={ds.length} soDong={soDong} doiTrang={setTrang} doiSoDong={(n) => { setSoDong(n); setTrang(1); }} nhan="chứng từ" /></div>}
        </div>
      )}
    </div>
  );
}
