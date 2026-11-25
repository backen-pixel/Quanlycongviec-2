/**
 * Theo dõi của một module (CRM dùng trước, docs/14 #6): tab Hạn — thẻ quá hạn / sắp hạn theo giai đoạn, nhóm theo người phụ trách (082);
 * tab Chăm sóc — thẻ ở pipeline Khách lâu chưa có hoạt động, đánh dấu "đã chăm sóc" (081). Như CrmSlaWatchlistPage / CrmFollowUpCarePage QLCV1.
 * Chưa gửi nhắc tự động. Mở thẻ: sang trang module (?record=).
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, Navigate, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClock, CheckCircle2, HeartHandshake, Loader2 } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { gioNgayVN, ngayVN } from '../lib/dinhDang';
import { PIPELINE, TEN_PIPELINE, useModules } from '../lib/module';
import { BaoLoi, DauTrang, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';

const TAB = [['han', 'Hạn xử lý', AlarmClock], ['cham_soc', 'Chăm sóc sau bán', HeartHandshake]];
const SAP = [0, 1, 3, 7, 14, 30];
const LOAI = [['', 'Quá hạn + sắp hạn'], ['qua_han', 'Chỉ quá hạn'], ['sap_han', 'Chỉ sắp hạn']];

// nhóm theo người phụ trách; "Chưa giao" cuối cùng
function nhomNguoi(ds) {
  const m = new Map();
  for (const b of ds) { const k = b.phu_trach_id || ''; if (!m.has(k)) m.set(k, { ten: b.phu_trach || 'Chưa giao', ds: [] }); m.get(k).ds.push(b); }
  return [...m.entries()].sort(([a, x], [b, y]) => (!a) - (!b) || y.ds.length - x.ds.length).map(([k, v]) => ({ k, ...v }));
}

export default function ModuleTheoDoi() {
  const { ma } = useParams();
  const [tham, setTham] = useSearchParams();
  const { congTy, coQuyen, laQuanTriHst } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const tab = tham.get('tab') === 'cham_soc' ? 'cham_soc' : 'han';

  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem module {module.ten}.</BaoLoi></div>;

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Theo dõi']} tieuDe={`Theo dõi ${module.ten}`} phu={<Nhan mau="lam">{congTy.ten}</Nhan>} />
      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl border border-slate-200 bg-white p-1" role="tablist" aria-label="Theo dõi">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTham({ tab: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 rounded-lg px-3.5 py-1.5 text-[13px] font-semibold', tab === k ? 'bg-navy-900 text-white' : 'text-slate-600 hover:bg-slate-50')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      {tab === 'han'
        ? <TabHan key={congTy.id} ma={ma} congTyId={congTy.id} module={module} />
        : <TabChamSoc key={congTy.id} ma={ma} congTyId={congTy.id} module={module} sua={laQuanTriHst()} />}
    </div>
  );
}

function useTai(url, params) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const khoa = JSON.stringify(params);
  const tai = useCallback(() => {
    api.get(url, { params: JSON.parse(khoa) }).then((r) => { setD(r.data); setLoi(''); }).catch((e) => { setD(false); setLoi(loiCua(e)); });
  }, [url, khoa]);
  useEffect(() => { setD(null); tai(); }, [tai]);
  return [d, loi, tai];
}

const moThe = (ma, id) => `/modules/${ma}?view=list&record=${id}`;

function LocNguoi({ ds, nguoi, datNguoi }) {
  const nguoiDs = useMemo(() => [...new Map(ds.map((b) => [b.phu_trach_id || '-', b.phu_trach || 'Chưa giao'])).entries()], [ds]);
  return (
    <label className="block"><span className="nhan-truong">Người phụ trách</span>
      <select value={nguoi} onChange={(e) => datNguoi(e.target.value)} className="o-nhap !h-9 text-[13px]">
        <option value="">Tất cả</option>{nguoiDs.map(([id, ten]) => <option key={id} value={id}>{ten}</option>)}</select></label>
  );
}

function TabHan({ ma, congTyId, module }) {
  const [sap, setSap] = useState(7);
  const [loc, setLoc] = useState({ loai: '', nguoi: '', pipeline: '', buoc: '' });
  const [d, loi] = useTai('/theo-doi-module/han', { cong_ty_id: congTyId, module_id: module.id, sap });
  const coPipeline = module.buoc.some((g) => g.nhom);
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const ds = useMemo(() => (d || []).filter((b) => (!loc.loai || (loc.loai === 'qua_han' ? b.tre > 0 : b.tre <= 0))
    && (!loc.nguoi || (b.phu_trach_id || '-') === loc.nguoi) && (!loc.pipeline || b.nhom === loc.pipeline) && (!loc.buoc || b.buoc_id === loc.buoc)), [d, loc]);
  const chip = [
    sap !== 7 && { khoa: 'sap', nhan: `Sắp hạn trong ${sap} ngày`, bo: () => setSap(7) },
    loc.loai && { khoa: 'loai', nhan: LOAI.find(([k]) => k === loc.loai)[1], bo: () => datLoc({ loai: '' }) },
    loc.nguoi && { khoa: 'nguoi', nhan: (d || []).find((b) => (b.phu_trach_id || '-') === loc.nguoi)?.phu_trach || 'Chưa giao', bo: () => datLoc({ nguoi: '' }) },
    loc.pipeline && { khoa: 'pl', nhan: TEN_PIPELINE[loc.pipeline], bo: () => datLoc({ pipeline: '' }) },
    loc.buoc && { khoa: 'buoc', nhan: module.buoc.find((g) => g.id === loc.buoc)?.ten, bo: () => datLoc({ buoc: '' }) },
  ].filter(Boolean);

  return (
    <>
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <HopLoc khoa={`theo-doi.han.${ma}`} chip={chip} onXoa={() => { setSap(7); setLoc({ loai: '', nguoi: '', pipeline: '', buoc: '' }); }}>
          <div className="space-y-2.5">
            <div className="grid grid-cols-2 gap-2">
              <label className="block"><span className="nhan-truong">Sắp hạn trong</span>
                <select value={sap} onChange={(e) => setSap(Number(e.target.value))} className="o-nhap !h-9 text-[13px]">
                  {SAP.map((n) => <option key={n} value={n}>{n === 0 ? 'Hôm nay' : `${n} ngày`}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Loại</span>
                <select value={loc.loai} onChange={(e) => datLoc({ loai: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  {LOAI.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
            </div>
            <LocNguoi ds={d || []} nguoi={loc.nguoi} datNguoi={(v) => datLoc({ nguoi: v })} />
            <div className="grid grid-cols-2 gap-2">
              {coPipeline && <label className="block"><span className="nhan-truong">Pipeline</span>
                <select value={loc.pipeline} onChange={(e) => datLoc({ pipeline: e.target.value, buoc: '' })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>{PIPELINE.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>}
              <label className="block"><span className="nhan-truong">Giai đoạn</span>
                <select value={loc.buoc} onChange={(e) => datLoc({ buoc: e.target.value })} className="o-nhap !h-9 text-[13px]">
                  <option value="">Tất cả</option>
                  {module.buoc.filter((g) => !loc.pipeline || g.nhom === loc.pipeline).map((g) => <option key={g.id} value={g.id}>{g.ten}</option>)}</select></label>
            </div>
          </div>
        </HopLoc>
      </div>
      {d === false && <BaoLoi>{loi}</BaoLoi>}
      {d === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {d && (
        <div className="space-y-4">
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
            <TheSo nhan="Quá hạn" so={ds.filter((b) => b.tre > 0).length} icon={AlarmClock} tong="do" />
            <TheSo nhan={sap ? `Sắp hạn (${sap} ngày)` : 'Đến hạn hôm nay'} so={ds.filter((b) => b.tre <= 0).length} icon={AlarmClock} tong="vang" />
          </div>
          {!ds.length && <p className="the p-10 text-center text-[13px] text-slate-500">Không có thẻ nào quá hạn hay sắp hạn.</p>}
          {nhomNguoi(ds).map((n) => (
            <section key={n.k} className="the overflow-x-auto" aria-label={n.ten}>
              <h3 className={clsx('flex items-center gap-2 border-b border-slate-100 px-4 py-2.5 text-[13.5px] font-semibold', !n.k && 'text-amber-700')}>{n.ten}
                <span className="so rounded-full bg-slate-100 px-2 text-[11.5px] text-slate-600">{n.ds.length}</span></h3>
              <table className="w-full min-w-[640px] text-[13px]">
                <tbody className="divide-y divide-slate-100">
                  {n.ds.map((b) => (
                    <tr key={b.id} className="hover:bg-accent-50/40">
                      <td className="so w-14 px-4 py-2.5 text-slate-400">{b.so}</td>
                      <td className="px-4 py-2.5 font-medium"><Link to={moThe(ma, b.id)} className="hover:text-accent-700 hover:underline">{b.tieu_de}</Link>
                        {b.uu_tien === 'cao' && <span className="ml-1.5 text-[11px] font-bold text-rose-600">Ưu tiên cao</span>}</td>
                      <td className="px-4 py-2.5"><Nhan mau="lam">{b.buoc}</Nhan>{b.nhom && <span className="ml-1.5 text-[11.5px] text-slate-400">{TEN_PIPELINE[b.nhom]}</span>}</td>
                      <td className="so px-4 py-2.5 text-slate-600" title={b.han_buoc === b.han ? `Hạn giai đoạn: vào ${gioNgayVN(b.vao_buoc_luc)} + ${b.han_ngay} ngày` : 'Hạn chót của thẻ'}>
                        {ngayVN(b.han)}<span className="ml-1 text-[11.5px] text-slate-400">{b.han_buoc === b.han ? 'giai đoạn' : 'thẻ'}</span></td>
                      <td className={clsx('so whitespace-nowrap px-4 py-2.5 text-right font-semibold', b.tre > 0 ? 'text-rose-600' : 'text-amber-600')}>
                        {b.tre > 0 ? `Trễ ${b.tre} ngày` : b.tre === 0 ? 'Hôm nay' : `Còn ${-b.tre} ngày`}</td>
                    </tr>))}
                </tbody>
              </table>
            </section>
          ))}
        </div>
      )}
    </>
  );
}

function TabChamSoc({ ma, congTyId, module, sua }) {
  const [d, loi, tai] = useTai('/theo-doi-module/cham-soc', { cong_ty_id: congTyId, module_id: module.id });
  const [loc, setLoc] = useState({ nguoi: '', ca: false });
  const [dang, setDang] = useState(null);        // id thẻ đang mở ô ghi chú
  const [ghiChu, setGhiChu] = useState('');
  const [ban, setBan] = useState(false);
  const [loiGhi, setLoiGhi] = useState('');
  const [nguong, setNguong] = useState('');
  useEffect(() => { if (d) setNguong(String(d.nguong)); }, [d]);
  const datLoc = (x) => setLoc((l) => ({ ...l, ...x }));
  const tat = d?.ds || [];
  const ds = tat.filter((b) => (loc.ca || b.so_ngay >= d.nguong) && (!loc.nguoi || (b.phu_trach_id || '-') === loc.nguoi));
  const chip = [
    loc.ca && { khoa: 'ca', nhan: 'Cả thẻ chưa tới hạn chăm sóc', bo: () => datLoc({ ca: false }) },
    loc.nguoi && { khoa: 'nguoi', nhan: tat.find((b) => (b.phu_trach_id || '-') === loc.nguoi)?.phu_trach || 'Chưa giao', bo: () => datLoc({ nguoi: '' }) },
  ].filter(Boolean);

  async function ghi(e, fn) {
    e.preventDefault(); setBan(true); setLoiGhi('');
    try { await fn(); return true; } catch (x) { setLoiGhi(loiCua(x)); return false; } finally { setBan(false); }
  }
  const danhDau = (e, id) => ghi(e, () => api.post(`/theo-doi-module/cham-soc/${id}`, { ghi_chu: ghiChu.trim() || undefined }))
    .then((ok) => { if (ok) { setDang(null); setGhiChu(''); tai(); } });
  const luuNguong = (e) => ghi(e, () => api.put('/theo-doi-module/cham-soc-ngay', { module_id: module.id, ngay: Number(nguong) })).then((ok) => ok && tai());

  return (
    <>
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <HopLoc khoa={`theo-doi.cham-soc.${ma}`} chip={chip} onXoa={() => setLoc({ nguoi: '', ca: false })}>
          <div className="space-y-2.5">
            <LocNguoi ds={tat} nguoi={loc.nguoi} datNguoi={(v) => datLoc({ nguoi: v })} />
            <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" className="size-4 accent-accent-600" checked={loc.ca}
              onChange={(e) => datLoc({ ca: e.target.checked })} />Hiện cả thẻ chưa tới hạn chăm sóc</label>
          </div>
        </HopLoc>
        {d && (sua
          ? <form onSubmit={luuNguong} className="ml-auto flex items-center gap-2 text-[13px] text-slate-600">
              <label htmlFor="nguong">Cần chăm sóc khi quá</label>
              <input id="nguong" type="number" min={1} max={365} required value={nguong} onChange={(e) => setNguong(e.target.value)} className="o-nhap so !h-9 !w-20 text-[13px]" />
              <span>ngày</span>
              <button disabled={ban || Number(nguong) === d.nguong} className="nut nut-phu !h-9">Lưu</button>
            </form>
          : <span className="ml-auto text-[13px] text-slate-500">Cần chăm sóc khi quá <span className="so font-semibold">{d.nguong}</span> ngày không có hoạt động</span>)}
      </div>
      <BaoLoi>{d === false ? loi : loiGhi}</BaoLoi>
      {d === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {d && (
        <div className="the overflow-x-auto">
          <table className="w-full min-w-[820px] text-[13px]">
            <thead className="bg-slate-50 text-left text-[11px] uppercase tracking-wide text-slate-500">
              <tr><th className="px-4 py-2.5">#</th><th className="px-4 py-2.5">Khách</th><th className="px-4 py-2.5">Giai đoạn</th><th className="px-4 py-2.5">Phụ trách</th>
                <th className="px-4 py-2.5">Không hoạt động</th><th className="px-4 py-2.5">Chăm sóc gần nhất</th><th className="px-4 py-2.5" /></tr></thead>
            <tbody className="divide-y divide-slate-100">
              {ds.map((b) => (
                <tr key={b.id} className="align-top hover:bg-accent-50/40">
                  <td className="so px-4 py-2.5 text-slate-400">{b.so}</td>
                  <td className="px-4 py-2.5"><Link to={moThe(ma, b.id)} className="font-medium hover:text-accent-700 hover:underline">{b.khach_ten || b.tieu_de}</Link>
                    {b.khach_sdt && <a href={`tel:${b.khach_sdt}`} className="so block text-[12.5px] text-accent-700 hover:underline">{b.khach_sdt}</a>}</td>
                  <td className="px-4 py-2.5"><Nhan mau="xanh">{b.buoc}</Nhan></td>
                  <td className="px-4 py-2.5">{b.phu_trach || <span className="text-amber-700">Chưa giao</span>}</td>
                  <td className={clsx('so px-4 py-2.5 font-semibold', b.so_ngay >= d.nguong ? 'text-rose-600' : 'text-slate-500')} title={`Hoạt động cuối ${gioNgayVN(b.hoat_dong_cuoi)}`}>{b.so_ngay} ngày</td>
                  <td className="max-w-[260px] px-4 py-2.5 text-slate-600">{b.cham_soc
                    ? <><span className="text-[12.5px]">{b.cham_soc.nguoi} · {gioNgayVN(b.cham_soc.luc)}</span>{b.cham_soc.ghi_chu && <p className="line-clamp-2 text-[12.5px] text-slate-500">{b.cham_soc.ghi_chu}</p>}</>
                    : <span className="text-slate-400">Chưa có</span>}</td>
                  <td className="px-4 py-2.5 text-right">{dang === b.id
                    ? <form onSubmit={(e) => danhDau(e, b.id)} className="flex min-w-[240px] flex-col gap-1.5">
                        <textarea autoFocus rows={2} maxLength={1000} value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} placeholder="Ghi chú (không bắt buộc)"
                          onKeyDown={(e) => e.key === 'Escape' && setDang(null)} className="o-nhap !h-auto resize-none py-2 text-[13px]" aria-label="Ghi chú chăm sóc" />
                        <div className="flex justify-end gap-1.5"><button type="button" onClick={() => setDang(null)} className="nut nut-phu !h-8">Huỷ</button>
                          <button disabled={ban} className="nut nut-chinh !h-8">{ban && <Loader2 className="size-3.5 animate-spin" aria-hidden />}Lưu</button></div>
                      </form>
                    : <button onClick={() => { setDang(b.id); setGhiChu(''); }} className="nut nut-phu !h-8 whitespace-nowrap"><CheckCircle2 className="size-4" aria-hidden />Đã chăm sóc</button>}</td>
                </tr>))}
            </tbody>
          </table>
          {!ds.length && <p className="p-10 text-center text-[13px] text-slate-500">{tat.length ? 'Khách nào cũng mới được chăm sóc gần đây.' : 'Chưa có khách nào ở pipeline Khách hàng.'}</p>}
        </div>
      )}
    </>
  );
}
