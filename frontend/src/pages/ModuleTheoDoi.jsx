/**
 * Theo dõi của một module (CRM dùng trước, docs/14 #6): tab Hạn — thẻ quá hạn / sắp hạn theo giai đoạn, nhóm theo người phụ trách (082);
 * tab Chăm sóc — thẻ ở pipeline Khách lâu chưa có hoạt động, đánh dấu "đã chăm sóc" (081). Như CrmSlaWatchlistPage / CrmFollowUpCarePage QLCV1.
 * Nhắc: chọn thẻ → báo người phụ trách (186); thợ chạy nền còn tự nhắc hạn / chăm sóc, mỗi mốc một lần (185). Mở thẻ: sang trang module (?record=).
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, Navigate, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClock, BellRing, CheckCircle2, HeartHandshake, Loader2 } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { chuCaiDau, gioNgayVN, ngayCuaLuc, ngayVN } from '../lib/dinhDang';
import { PIPELINE, TEN_PIPELINE, useModules } from '../lib/module';
import { BaoLoi, ChuCai, DauTrang, HopThoai, Nhan, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import { TH } from '../components/module/Khoi';
import NguongNhac from '../components/module/NguongNhac';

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
      <DauTrang duong={[module.ten, 'Theo dõi hạn']} tieuDe="Theo dõi hạn" phu={<Nhan mau="lam">{congTy.ten}</Nhan>} />
      <p className="-mt-3 mb-5 text-[14px] text-slate-500">Thẻ quá hạn, sắp hạn giai đoạn và khách cần chăm sóc sau bán.</p>
      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Theo dõi">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTham({ tab: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 rounded-lg px-3.5 py-1.5 text-[13.5px] font-semibold transition', tab === k ? 'bg-accent-600 text-white shadow-sm' : 'text-slate-600 hover:bg-white hover:text-slate-900')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      {tab === 'han' && <NguongNhac key={module.id} module={module} sua={laQuanTriHst()} />}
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
  const [chon, setChon] = useState(() => new Set());   // id thẻ đã chọn để nhắc (chỉ thẻ đã giao)
  const [nhac, setNhac] = useState({ dang: false, loi: '', xong: '' });
  const doiChon = (ids, co) => setChon((c) => { const x = new Set(c); ids.forEach((i) => (co ? x.add(i) : x.delete(i))); return x; });
  async function guiNhac() {
    setNhac({ dang: true, loi: '', xong: '' });
    try {
      const r = await api.post('/theo-doi-module/nhac', { ids: [...chon] });
      setNhac({ dang: false, loi: '', xong: r.data.so ? `Đã gửi ${r.data.so} lời nhắc tới người phụ trách.` : 'Không gửi lời nhắc nào — các thẻ đã chọn do chính bạn phụ trách.' });
      setChon(new Set());
    } catch (e) { setNhac({ dang: false, loi: loiCua(e), xong: '' }); }
  }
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
        <button onClick={guiNhac} disabled={!chon.size || nhac.dang} className="nut nut-chinh ml-auto" title="Gửi thông báo cho người phụ trách các thẻ đã chọn">
          {nhac.dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <BellRing className="size-4" aria-hidden />}
          Nhắc{chon.size > 0 && <span className="so">({chon.size})</span>}</button>
      </div>
      {nhac.xong && <p role="status" className="mb-4 rounded-lg bg-emerald-50 px-4 py-2.5 text-[13px] text-emerald-700">{nhac.xong}</p>}
      <BaoLoi>{nhac.loi}</BaoLoi>
      {d === false && <BaoLoi>{loi}</BaoLoi>}
      {d === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {d && (
        <div className="space-y-4">
          {/* bản vẽ 09: ba ô đếm Quá hạn / Hôm nay / Sắp hạn; "Đã ghim" của bản vẽ chưa có dữ liệu ở API này nên bỏ */}
          <div className="grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-3">
            <TheSo nhan="Quá hạn" so={ds.filter((b) => b.tre > 0).length} icon={AlarmClock} tong="do" />
            <TheSo nhan="Hôm nay" so={ds.filter((b) => b.tre === 0).length} icon={AlarmClock} tong="vang" />
            {sap > 0 && <TheSo nhan={`Trong ${sap} ngày tới`} so={ds.filter((b) => b.tre < 0).length} icon={AlarmClock} tong="xam" />}
          </div>
          {!ds.length && <p className="the p-10 text-center text-[13px] text-slate-500">Không có thẻ nào quá hạn hay sắp hạn.</p>}
          {/* nhóm theo người phụ trách (082) như cũ; viền trái đỏ khi nhóm có thẻ quá hạn, vàng khi chỉ sắp hạn (màu nhóm của bản vẽ 09) */}
          {nhomNguoi(ds).map((n) => {
            const tre = n.ds.filter((b) => b.tre > 0).length;
            const idNhom = n.k ? n.ds.map((b) => b.id) : [];
            return (
              <section key={n.k} className={clsx('the overflow-hidden border-l-4', tre ? '!border-l-rose-500' : '!border-l-amber-400')} aria-label={n.ten}>
                <h3 className="flex flex-wrap items-center gap-x-2 gap-y-1 border-b border-slate-100 bg-slate-50/60 px-5 py-3.5 text-[16px] font-semibold">
                  {n.k && <input type="checkbox" className="size-4 accent-accent-600" aria-label={`Chọn mọi thẻ của ${n.ten}`}
                    checked={idNhom.every((i) => chon.has(i))} onChange={(e) => doiChon(idNhom, e.target.checked)} />}
                  <span className={clsx(!n.k && 'text-amber-700')}>{n.ten}</span>
                  <span className="so text-[13px] font-normal text-slate-500">({n.ds.length} thẻ)</span>
                  {tre > 0 && <span className="so ml-auto text-[13px] font-medium text-rose-600">{tre} quá hạn</span>}</h3>
                <ul className="divide-y divide-slate-100">
                  {n.ds.map((b) => (
                    <li key={b.id} className="flex flex-wrap items-center gap-x-3 gap-y-2 px-5 py-3.5 hover:bg-accent-50/30">
                      {n.k && <input type="checkbox" className="size-4 accent-accent-600" aria-label={`Chọn thẻ #${b.so} để nhắc`}
                        checked={chon.has(b.id)} onChange={(e) => doiChon([b.id], e.target.checked)} />}
                      <div className="min-w-0 flex-1 basis-64">
                        <Link to={moThe(ma, b.id)} className="text-[14.5px] font-semibold text-slate-900 hover:text-accent-700 hover:underline">{b.tieu_de}</Link>
                        {b.uu_tien === 'cao' && <span className="ml-1.5 text-[11px] font-bold text-rose-600">Ưu tiên cao</span>}
                        <p className="so mt-0.5 text-[13px] text-slate-500">#{b.so}{b.vao_buoc_luc && ` · Vào giai đoạn ${ngayCuaLuc(b.vao_buoc_luc)}`}{b.nhom && ` · ${TEN_PIPELINE[b.nhom]}`}</p>
                      </div>
                      <Nhan mau="lam">{b.buoc}</Nhan>
                      <span title={b.han_buoc === b.han ? `Hạn giai đoạn: vào ${gioNgayVN(b.vao_buoc_luc)} + ${b.han_ngay} ngày — ${ngayVN(b.han)}` : `Hạn chót của thẻ — ${ngayVN(b.han)}`}>
                        <Nhan mau={b.tre > 0 ? 'do' : b.tre === 0 ? 'vang' : 'xam'}>{b.tre > 0 ? `Quá ${b.tre} ngày` : b.tre === 0 ? 'Hôm nay' : `Đến hạn ${ngayVN(b.han)}`}</Nhan></span>
                      <Link to={moThe(ma, b.id)} className="nut nut-phu !h-9 !px-3.5">Mở thẻ</Link>
                    </li>))}
                </ul>
              </section>
            );
          })}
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
            <thead className="text-left">
              <tr><th className={clsx(TH, 'pl-5 pr-3')}>Khách</th><th className={clsx(TH, 'px-3')}>Giai đoạn</th><th className={clsx(TH, 'px-3')}>Phụ trách</th>
                <th className={clsx(TH, 'px-3')}>Không hoạt động</th><th className={clsx(TH, 'px-3')}>Chăm sóc gần nhất</th><th className={clsx(TH, 'pl-3 pr-5 text-right')}>Thao tác</th></tr></thead>
            <tbody className="divide-y divide-slate-100">
              {ds.map((b) => (
                <tr key={b.id} className="align-top hover:bg-accent-50/40">
                  <td className="py-3.5 pl-5 pr-3"><Link to={moThe(ma, b.id)} className="font-semibold text-slate-900 hover:text-accent-700 hover:underline">{b.khach_ten || b.tieu_de}</Link>
                    <span className="so block text-[12.5px] text-slate-500">#{b.so}{b.khach_sdt && <> · <a href={`tel:${b.khach_sdt}`} className="hover:text-accent-700 hover:underline">{b.khach_sdt}</a></>}</span></td>
                  <td className="whitespace-nowrap px-3 py-3.5"><Nhan mau="xanh">{b.buoc}</Nhan></td>
                  <td className="whitespace-nowrap px-3 py-3.5">{b.phu_trach
                    ? <span className="flex items-center gap-2"><ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" />{b.phu_trach}</span>
                    : <span className="text-amber-700">Chưa giao</span>}</td>
                  <td className="whitespace-nowrap px-3 py-3.5" title={`Hoạt động cuối ${gioNgayVN(b.hoat_dong_cuoi)}`}>
                    <Nhan mau={b.so_ngay >= d.nguong ? 'do' : 'xam'}><span className="so">{b.so_ngay} ngày</span></Nhan></td>
                  <td className="max-w-[280px] px-3 py-3.5 text-slate-600">{b.cham_soc
                    ? <><span className="so text-[12.5px] text-slate-500">{gioNgayVN(b.cham_soc.luc)} · {b.cham_soc.nguoi}</span>{b.cham_soc.ghi_chu && <p className="line-clamp-2 text-[13px]">{b.cham_soc.ghi_chu}</p>}</>
                    : <span className="text-slate-400">Chưa có</span>}</td>
                  <td className="py-3.5 pl-3 pr-5 text-right">
                    <button onClick={() => { setDang(b.id); setGhiChu(''); setLoiGhi(''); }} className="nut nut-chinh !h-9 whitespace-nowrap"><CheckCircle2 className="size-4" aria-hidden />Ghi lần chăm sóc</button></td>
                </tr>))}
            </tbody>
          </table>
          {!ds.length && <p className="p-10 text-center text-[13px] text-slate-500">{tat.length ? 'Khách nào cũng mới được chăm sóc gần đây.' : 'Chưa có khách nào ở pipeline Khách hàng.'}</p>}
        </div>
      )}
      {/* bản vẽ 09b: ghi chăm sóc trong hộp thoại; API chỉ nhận ghi chú nên bỏ "Kết quả" và "Hẹn lần sau" của bản vẽ */}
      {dang && (() => {
        const b = tat.find((x) => x.id === dang);
        return (
          <HopThoai tieuDe={`Ghi lần chăm sóc — ${b?.khach_ten || b?.tieu_de || ''}`} dong={() => setDang(null)}
            chan={<><button type="button" onClick={() => setDang(null)} className="nut nut-phu">Huỷ</button>
              <button form="ghi-cham-soc" disabled={ban} className="nut nut-chinh">{ban && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu lần chăm sóc</button></>}>
            <form id="ghi-cham-soc" onSubmit={(e) => danhDau(e, dang)} className="space-y-3">
              <label className="block"><span className="nhan-truong">Ghi chú</span>
                <textarea autoFocus rows={4} maxLength={1000} value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} placeholder="Không bắt buộc — vd khách hài lòng, hẹn gọi lại sau 30 ngày"
                  onKeyDown={(e) => e.key === 'Escape' && setDang(null)} className="o-nhap !h-auto resize-none py-2" /></label>
              <BaoLoi>{loiGhi}</BaoLoi>
            </form>
          </HopThoai>
        );
      })()}
    </>
  );
}
