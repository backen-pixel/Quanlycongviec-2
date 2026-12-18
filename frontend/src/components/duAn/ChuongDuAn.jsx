import { useCallback, useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import { Bell, ChevronDown } from 'lucide-react';
import api from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { useTaiDinhKy } from '../../lib/taiDinhKy';
import { DeNghiHanCho, taiDeNghiCho } from '../module/DeNghiHan';

const lamMoi = () => window.dispatchEvent(new Event('thong-bao-moi'));   // chuông chung + chuông dự án cùng tải lại

/**
 * Chuông dự án (440, docs/27): không có `deal` → thông báo của tôi gom theo dự án (nhóm chưa đọc, nhãn Gấp; bấm nhóm mở các tin, nút Đã đọc);
 * có `deal` → chỉ tin của dự án đó, danh sách phẳng, nút Đã đọc tất cả. Dữ liệu do thong_bao_du_an trả (chỉ tin của mình).
 * `the` (kèm `deal`): id các thẻ của dự án (deal + Sản xuất + Lắp đặt) → chuông dự án hiện đúng đề nghị đổi hạn của dự án đó để duyệt tại chỗ.
 * 641: chuông đóng chỉ hỏi CON SỐ (/dem: vài chục byte); danh sách đầy đủ (trên 100 kB) chỉ tải khi mở chuông.
 */
export default function ChuongDuAn({ deal, the }) {
  const [mo, setMo] = useState(false);
  const [ds, setDs] = useState(null);   // danh sách: chỉ có sau lần mở chuông đầu tiên
  const [dem, setDem] = useState({ chua_doc: 0, gap: 0 });
  const moRef = useRef(false);
  moRef.current = mo;
  const [nhomMo, setNhomMo] = useState(undefined);
  const [deNghi, setDeNghi] = useState([]);   // N14: đề nghị đổi hạn chờ tôi duyệt — duyệt ngay ở chuông dự án (trang tổng quan)
  const ref = useRef(null);
  const di = useNavigate();
  const khoaThe = (the || []).join(',');

  const tai = useCallback((danhSach = moRef.current) => {
    const params = deal ? { deal } : {};
    const taiDs = () => api.get('/luong/thong-bao/du-an', { params }).then((r) => {
      setDs(r.data);
      setDem({ chua_doc: r.data.reduce((s, n) => s + n.chua_doc, 0), gap: r.data.reduce((s, n) => s + n.gap, 0) });
    }).catch(() => {});
    return Promise.all([
      // shortcut: máy chủ chưa có /dem (CSDL chưa áp 641) thì lùi về danh sách; bỏ nhánh lùi khi 641 đã áp ở mọi nơi
      danhSach ? taiDs() : api.get('/luong/thong-bao/du-an/dem', { params }).then((r) => setDem(r.data)).catch(taiDs),
      // có deal: chỉ giữ đề nghị trên thẻ của dự án này (đề nghị không mang mã deal → lọc theo id thẻ trang chi tiết đưa xuống)
      (!deal || khoaThe) && taiDeNghiCho().then((r) => setDeNghi(deal ? r.filter((x) => khoaThe.split(',').includes(x.ban_ghi_id)) : r)).catch(() => {}),
    ]);
  }, [deal, khoaThe]);
  useTaiDinhKy(tai, 120000, 'thong-bao-moi');   // nhịp gọi tai() không tham số → theo chuông đang mở hay đóng
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => { if (!ref.current?.contains(e.target)) setMo(false); };
    const g = (e) => e.key === 'Escape' && setMo(false);
    document.addEventListener('mousedown', f); window.addEventListener('keydown', g);
    return () => { document.removeEventListener('mousedown', f); window.removeEventListener('keydown', g); };
  }, [mo]);

  const nhom = (ds || []).filter((n) => deal || n.chua_doc > 0);
  const so = dem.chua_doc + deNghi.length;
  const gap = dem.gap > 0;
  const daDoc = (d) => api.post('/luong/thong-bao/du-an/da-doc', { deal: d }).then(lamMoi).catch(() => {});
  function moTin(x, d) {
    if (!x.da_doc_luc) api.post('/luong/thong-bao/da-doc', { id: x.id }).then(lamMoi).catch(() => {});
    setMo(false);
    if (d && d !== deal) di(`/projects/${d}`);
    else if (x.ban_ghi_id && x.module_ma) di(`/modules/${x.module_ma}?record=${x.ban_ghi_id}`);
  }
  const Tin = ({ x, d }) => (
    <li><button onClick={() => moTin(x, d)} className={clsx('flex w-full gap-2.5 px-4 py-2.5 text-left text-[13px] hover:bg-slate-50', x.gap && !x.da_doc_luc && 'bg-rose-50/70')}>
      <span className={clsx('mt-1.5 size-2 shrink-0 rounded-full', x.da_doc_luc ? 'bg-transparent' : x.gap ? 'bg-rose-600' : 'bg-accent-600')} aria-hidden />
      <span className="min-w-0 flex-1"><span className={clsx('block', x.da_doc_luc ? 'text-slate-400' : 'font-semibold')}>{x.noi_dung}</span>
        <span className="text-xs text-slate-500">{gioNgayVN(x.tao_luc)}</span></span>
      {x.gap && !x.da_doc_luc && <NhanGap />}
    </button></li>);

  return (
    <div ref={ref} className="relative">
      <button data-huong-dan="chuong-du-an" onClick={() => { setMo(!mo); if (!mo) tai(true); }} aria-expanded={mo}
        aria-label={so ? `Thông báo dự án — ${so} chưa đọc${gap ? ', có tin gấp' : ''}` : 'Thông báo dự án'} className="nut nut-phu relative !px-2.5">
        <Bell className="size-4" aria-hidden />
        {so > 0 && <span className="so text-[12px] font-bold">{so > 99 ? '99+' : so}</span>}
        {gap && <span className="absolute -right-0.5 -top-0.5 size-2.5 rounded-full bg-rose-600 ring-2 ring-white" aria-hidden />}
      </button>
      {/* < 640 px: tấm ngang màn dưới thanh đầu (neo phải nút thì tràn trái ở 375 px) */}
      {mo && (
        <div className="absolute right-0 top-full z-30 mt-1 w-[23rem] max-w-[calc(100vw-1rem)] overflow-hidden rounded-xl max-sm:fixed max-sm:inset-x-2 max-sm:top-16 max-sm:w-auto max-sm:max-h-[calc(100dvh-5rem)] max-sm:overflow-y-auto border border-slate-200 bg-white shadow-[0_12px_32px_-8px_rgba(15,23,42,.25)]">
          <h3 className="px-4 py-2.5 font-semibold">{deal ? 'Thông báo của dự án này' : 'Thông báo theo dự án'}</h3>
          <DeNghiHanCho ds={deNghi} tai={lamMoi} dong={() => setMo(false)} />
          {!ds && <p className="px-4 pb-4 text-center text-[13px] text-slate-500">Đang tải…</p>}
          {ds && !deNghi.length && !(deal ? nhom[0]?.tin.length : nhom.length) && <p className="px-4 pb-5 text-center text-[13px] text-slate-500">Không có thông báo mới</p>}
          {deal ? (<>
            <ul className="max-h-96 divide-y divide-slate-100 overflow-y-auto border-t border-slate-100">
              {nhom[0]?.tin.slice(0, 30).map((x) => <Tin key={x.id} x={x} d={deal} />)}</ul>
            {so > 0 && <button onClick={() => daDoc(deal)} className="block w-full border-t border-slate-200 px-4 py-2.5 text-center text-[13px] font-semibold text-accent-600 hover:bg-slate-50">Đã đọc tất cả</button>}
          </>) : (
            <ul className="max-h-[28rem] divide-y divide-slate-100 overflow-y-auto border-t border-slate-100">
              {nhom.map((n) => {
                const k = n.deal_id || 'khac';
                return (
                  <li key={k}>
                    <button onClick={() => setNhomMo(nhomMo === k ? undefined : k)} aria-expanded={nhomMo === k} className="flex w-full items-center gap-2 px-4 py-3 text-left hover:bg-slate-50">
                      <span className="min-w-0 flex-1"><span className="block truncate text-[13px] font-semibold">{n.ten}</span>
                        <span className="text-xs text-slate-500">{n.chua_doc} thông báo</span></span>
                      {n.gap > 0 && <NhanGap so={n.gap} />}
                      <ChevronDown className={clsx('size-4 shrink-0 text-slate-400 transition-transform', nhomMo === k && 'rotate-180')} aria-hidden />
                    </button>
                    {nhomMo === k && (<div className="bg-slate-50/60">
                      <ul className="divide-y divide-slate-100">{n.tin.filter((x) => !x.da_doc_luc).map((x) => <Tin key={x.id} x={x} d={n.deal_id} />)}</ul>
                      <button onClick={() => daDoc(n.deal_id)} className="w-full px-4 py-2 text-right text-[12px] font-semibold text-accent-600 hover:underline">Đã đọc</button>
                    </div>)}
                  </li>);
              })}
            </ul>)}
        </div>)}
    </div>);
}

function NhanGap({ so }) {
  return <span className="shrink-0 rounded-full bg-rose-100 px-2 py-0.5 text-[11px] font-semibold text-rose-700">Gấp{so ? ` ${so}` : ''}</span>;
}
