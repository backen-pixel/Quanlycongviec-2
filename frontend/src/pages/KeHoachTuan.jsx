/**
 * Kế hoạch phòng ban — Bảng tuần (như QLCV1 /crm/dept-plan "Sheet tuần" + "Báo cáo tiến độ"), dựng trên module ke_hoach (170):
 * mỗi thẻ = một đầu việc; trường Tuần / Ngày bắt đầu / Nhóm đầu việc / KPI / Nơi thực hiện / Tiến độ (%); hạn chót = ngày kết thúc.
 * Bảng theo tuần (T2–CN), nhóm theo Nhóm đầu việc, thanh Gantt theo ngày; đổi trạng thái (giai đoạn) và tiến độ ngay trên dòng
 * (100% → chuyển giai đoạn Hoàn thành); dòng thêm nhanh cuối bảng; lọc phòng ban / người (HopLoc). Tab Báo cáo: theo người trong tuần.
 * Không có API riêng: dùng ds_ban_ghi, PUT /ban-ghi/:id/truong, POST /ban-ghi/:id/chuyen-buoc, POST /ban-ghi — quyền như thẻ thường.
 * Chưa có: tổng kết tuần (kết quả / đánh giá / tồn đọng / đề xuất), nhập Excel kế hoạch.
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, Navigate } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClock, BarChart3, CheckCircle2, ChevronLeft, ChevronRight, Clock, ListChecks, Loader2, Plus, Sheet } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { ymd } from '../lib/lich';
import { useModules } from '../lib/module';
import { BaoLoi, DauTrang, TheSo } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import { useTruong } from '../components/module/KhoiTruong';
import ONgay from '../components/ONgay';

const THU = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
const TIEN_DO = [0, 25, 50, 75, 100];
const UU_TIEN = { cao: ['Cao', 'bg-rose-50 text-rose-700'], thuong: ['Thường', 'bg-slate-100 text-slate-600'], thap: ['Thấp', 'bg-slate-50 text-slate-500'] };
const thu2 = (d) => { const x = new Date(d); x.setHours(0, 0, 0, 0); x.setDate(x.getDate() - ((x.getDay() + 6) % 7)); return x; };
const cong = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
const KHOA_TAB = 'ke-hoach-tuan.tab';

export default function KeHoachTuan() {
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === 'ke_hoach');
  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen('ke_hoach.xem')) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem {module.ten}.</BaoLoi></div>;
  return <Trang key={congTy.id} module={module} congTy={congTy} />;
}

function Trang({ module, congTy }) {
  const truong = useTruong(module.id);
  // trường của module ke_hoach (170) tìm theo tên — quản trị đổi tên thì cột tương ứng để trống
  const T = useMemo(() => {
    const tim = (re) => truong.find((t) => re.test(t.ten))?.id;
    return { tuan: tim(/^tuần/i), bat_dau: tim(/bắt đầu/i), nhom: tim(/nhóm/i), kpi: tim(/^kpi/i), noi: tim(/nơi/i), tien_do: tim(/tiến độ/i) };
  }, [truong]);
  const buoc = useMemo(() => (module.buoc || []).filter((b) => b.dang_hoat_dong !== false).sort((a, b) => a.thu_tu - b.thu_tu), [module.buoc]);
  const buocXong = buoc.find((b) => b.loai === 'thang');
  const [tuan, setTuan] = useState(() => thu2(new Date()));
  const [ds, setDs] = useState(null);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState('');
  const [loc, setLoc] = useState({ pb: '', nguoi: '' });
  const [tab, setTab] = useState(() => { try { return localStorage.getItem(KHOA_TAB) || 'bang'; } catch { return 'bang'; } });
  const datTab = (k) => { setTab(k); try { localStorage.setItem(KHOA_TAB, k); } catch { /* riêng tư */ } };

  const tai = useCallback(() => api.get('/ban-ghi', { params: { cong_ty_id: congTy.id, module_id: module.id } })
    .then((r) => { setDs(Array.isArray(r.data) ? r.data : r.data.ds); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); }), [congTy.id, module.id]);
  useEffect(() => { tai(); }, [tai]);
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy.id]);

  const t2 = ymd(tuan); const cn = ymd(cong(tuan, 6)); const ngay = THU.map((_, i) => ymd(cong(tuan, i)));
  const gt = (b, k) => (T[k] ? b.truong?.[T[k]] : null);
  const khoang = (b) => { const s = gt(b, 'bat_dau') || gt(b, 'tuan') || b.han_chot; return [s, b.han_chot || s]; };
  const dsPb = useMemo(() => [...new Map(nguoiDs.filter((n) => n.phong_ban_id).map((n) => [n.phong_ban_id, n.phong_ban])).entries()], [nguoiDs]);
  const tenBuoc = Object.fromEntries(buoc.map((b) => [b.id, b]));
  const trongTuan = (ds || []).filter((b) => { const [s, e] = khoang(b); return (s && s <= cn && (e || s) >= t2) || gt(b, 'tuan') === t2; })
    .filter((b) => (!loc.pb || b.phong_ban_id === loc.pb) && (!loc.nguoi || b.phu_trach_id === loc.nguoi))
    .sort((a, b) => String(gt(a, 'nhom') || '~').localeCompare(String(gt(b, 'nhom') || '~'), 'vi') || String(khoang(a)[0]).localeCompare(String(khoang(b)[0])));
  const xong = (b) => tenBuoc[b.buoc_id]?.loai === 'thang';
  const huy = (b) => tenBuoc[b.buoc_id]?.loai === 'huy';
  const quaHan = (b) => !xong(b) && !huy(b) && b.han_chot && b.han_chot < homNay();
  const tienDo = (b) => (xong(b) ? 100 : Number(gt(b, 'tien_do')) || 0);
  const conTinh = trongTuan.filter((b) => !huy(b));
  const tb = conTinh.length ? Math.round(conTinh.reduce((a, b) => a + tienDo(b), 0) / conTinh.length) : 0;

  const lam = async (b, fn) => { setDang(b.id); setLoi(''); try { await fn(); await tai(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(''); } };
  const doiBuoc = (b, id) => lam(b, () => api.post(`/ban-ghi/${b.id}/chuyen-buoc`, { buoc_id: id }));
  const doiTienDo = (b, n) => lam(b, async () => {
    if (T.tien_do) await api.put(`/ban-ghi/${b.id}/truong`, { truong: { [T.tien_do]: n } });
    if (n === 100 && buocXong && !xong(b)) await api.post(`/ban-ghi/${b.id}/chuyen-buoc`, { buoc_id: buocXong.id });
  });

  const chip = [
    loc.pb && { khoa: 'pb', nhan: `Phòng ban: ${dsPb.find(([k]) => k === loc.pb)?.[1] || '…'}`, bo: () => setLoc((l) => ({ ...l, pb: '' })) },
    loc.nguoi && { khoa: 'nguoi', nhan: `Người TH: ${nguoiDs.find((n) => n.id === loc.nguoi)?.ho_ten || '…'}`, bo: () => setLoc((l) => ({ ...l, nguoi: '' })) },
  ].filter(Boolean);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Bảng tuần']} tieuDe="Kế hoạch tuần"
        phu={<span className="so text-[13px] text-slate-500">{ngayVN(t2)} – {ngayVN(cn)} · {trongTuan.length} đầu việc</span>}>
        <div className="flex items-center gap-1">
          <button onClick={() => setTuan((x) => cong(x, -7))} className="nut nut-phu !px-2.5" aria-label="Tuần trước"><ChevronLeft className="size-4" /></button>
          <button onClick={() => setTuan(thu2(new Date()))} disabled={t2 === ymd(thu2(new Date()))} className="nut nut-phu">Tuần này</button>
          <button onClick={() => setTuan((x) => cong(x, 7))} className="nut nut-phu !px-2.5" aria-label="Tuần sau"><ChevronRight className="size-4" /></button>
        </div>
      </DauTrang>

      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <TheSo nhan="Đầu việc trong tuần" so={trongTuan.length} icon={ListChecks} tong="lam" />
        <TheSo nhan="Hoàn thành" so={trongTuan.filter(xong).length} icon={CheckCircle2} tong="xanh" />
        <TheSo nhan="Quá hạn" so={trongTuan.filter(quaHan).length} icon={AlarmClock} tong="do" />
        <TheSo nhan="Tiến độ trung bình" so={`${tb}%`} icon={Clock} tong="vang" />
      </div>

      <div className="mb-4 flex flex-wrap items-center gap-2">
        <HopLoc khoa="ke-hoach-tuan" chip={chip} onXoa={() => setLoc({ pb: '', nguoi: '' })}>
          <div className="space-y-2.5">
            <label className="block"><span className="nhan-truong">Phòng ban</span>
              <select value={loc.pb} onChange={(e) => setLoc((l) => ({ ...l, pb: e.target.value }))} className="o-nhap !h-9 text-[13px]">
                <option value="">Tất cả</option>{dsPb.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
            <label className="block"><span className="nhan-truong">Người thực hiện</span>
              <select value={loc.nguoi} onChange={(e) => setLoc((l) => ({ ...l, nguoi: e.target.value }))} className="o-nhap !h-9 text-[13px]">
                <option value="">Tất cả</option>{nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
          </div>
        </HopLoc>
        <div className="ml-auto inline-flex rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Kiểu xem">
          {[['bang', 'Bảng tuần', Sheet], ['bao_cao', 'Báo cáo', BarChart3]].map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={tab === k} onClick={() => datTab(k)}
              className={clsx('flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-[13px] font-semibold transition', tab === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
              <Icon className="size-4" aria-hidden />{t}</button>))}
        </div>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />
        : tab === 'bao_cao' ? <BaoCao ds={trongTuan} xong={xong} huy={huy} quaHan={quaHan} tienDo={tienDo} />
          : (
            <div className="the overflow-x-auto">
              <table className="w-full min-w-[1180px] border-collapse text-[12.5px]">
                <thead>
                  <tr className="bg-slate-100 text-[11px] font-semibold uppercase tracking-wide text-slate-600">
                    <th className="border border-slate-200 px-1 py-2 text-center">STT</th><th className="min-w-[260px] border border-slate-200 px-2 text-left">Đầu công việc</th>
                    <th className="w-28 border border-slate-200 px-2 text-left">KPI</th><th className="w-16 border border-slate-200 px-1">Ưu tiên</th>
                    <th className="w-24 border border-slate-200 px-2 text-left">Nơi TH</th><th className="w-28 border border-slate-200 px-2 text-left">Người TH</th>
                    <th className="w-32 border border-slate-200 px-1">Bắt đầu</th><th className="w-32 border border-slate-200 px-1">Kết thúc</th>
                    <th className="w-32 border border-slate-200 px-1">Trạng thái</th><th className="w-20 border border-slate-200 px-1">Tiến độ</th>
                    {THU.map((t, i) => <th key={t} className={clsx('w-9 border border-slate-200 px-0.5 text-center', ngay[i] === homNay() && 'bg-amber-100 text-amber-800')}>{t}<span className="block text-[10px] font-normal">{ngay[i].slice(8)}</span></th>)}
                  </tr>
                </thead>
                {[...trongTuan.reduce((m, b) => { const k = gt(b, 'nhom') || ''; return m.set(k, [...(m.get(k) || []), b]); }, new Map()).entries()].map(([nhom, o], gi) => (
                  <tbody key={nhom || '_'}>
                    <tr className="bg-slate-50"><td colSpan={17} className="border border-slate-200 px-2 py-1.5 font-bold uppercase text-navy-900">
                      {nhom || 'Chưa có nhóm đầu việc'} <span className="so ml-1 font-normal normal-case text-slate-500">{o.length} việc</span></td></tr>
                    {o.map((b, j) => {
                      const [s, e] = khoang(b);
                      return (
                        <tr key={b.id} className={clsx('align-top', huy(b) && 'opacity-50')}>
                          <td className="so border border-slate-200 px-1 py-1.5 text-center text-slate-500">{gi + 1}.{j + 1}</td>
                          <td className="border border-slate-200 px-2 py-1.5"><Link to={`/modules/ke_hoach?record=${b.id}`} className={clsx('font-medium text-slate-900 hover:text-accent-700 hover:underline', xong(b) && 'line-through decoration-slate-400')}>{b.tieu_de}</Link></td>
                          <td className="border border-slate-200 px-2 py-1.5 text-slate-600">{gt(b, 'kpi') || ''}</td>
                          <td className="border border-slate-200 px-1 py-1.5 text-center"><span className={clsx('rounded px-1.5 py-0.5 text-[11px] font-semibold', UU_TIEN[b.uu_tien || 'thuong'][1])}>{UU_TIEN[b.uu_tien || 'thuong'][0]}</span></td>
                          <td className="border border-slate-200 px-2 py-1.5 text-slate-600">{gt(b, 'noi') || ''}</td>
                          <td className="border border-slate-200 px-2 py-1.5">{b.phu_trach || <span className="text-slate-400">Chưa giao</span>}</td>
                          <td className="so border border-slate-200 px-1 py-1.5 text-center">{s ? ngayVN(s).slice(0, 5) : ''}</td>
                          <td className={clsx('so border border-slate-200 px-1 py-1.5 text-center', quaHan(b) && 'font-semibold text-rose-700')}>{e ? ngayVN(e).slice(0, 5) : ''}</td>
                          <td className="border border-slate-200 p-0.5">
                            <select value={b.buoc_id} disabled={dang === b.id} onChange={(ev) => doiBuoc(b, ev.target.value)} aria-label={`Trạng thái: ${b.tieu_de}`}
                              className="w-full rounded bg-transparent px-1 py-1 text-[12px] outline-none hover:bg-slate-50 focus:ring-2 focus:ring-accent-500/40">
                              {buoc.map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}</select></td>
                          <td className="border border-slate-200 p-0.5">
                            {dang === b.id ? <Loader2 className="mx-auto my-1.5 size-4 animate-spin text-accent-600" aria-hidden />
                              : <select value={tienDo(b)} disabled={!T.tien_do} onChange={(ev) => doiTienDo(b, Number(ev.target.value))} aria-label={`Tiến độ: ${b.tieu_de}`}
                                  className={clsx('w-full rounded bg-transparent px-1 py-1 text-right text-[12px] font-semibold outline-none hover:bg-slate-50 focus:ring-2 focus:ring-accent-500/40',
                                    tienDo(b) === 100 ? 'text-emerald-700' : tienDo(b) ? 'text-accent-700' : 'text-slate-500')}>
                                  {TIEN_DO.map((n) => <option key={n} value={n}>{n}%</option>)}</select>}</td>
                          {ngay.map((d) => {
                            const trong = s && d >= s && d <= (e || s);
                            return <td key={d} className={clsx('border border-slate-200 p-0', d === homNay() && 'bg-amber-50/60')}>
                              {trong && <div className={clsx('mx-0.5 my-2 h-3 rounded-sm', huy(b) ? 'bg-slate-300' : xong(b) ? 'bg-emerald-500' : quaHan(b) ? 'bg-rose-400' : 'bg-accent-500')}
                                title={`${b.tieu_de}: ${ngayVN(s)} – ${ngayVN(e || s)}`} />}</td>;
                          })}
                        </tr>);
                    })}
                  </tbody>))}
                <DongThem module={module} congTy={congTy} T={T} t2={t2} cn={cn} nguoiDs={nguoiDs} nhomDs={[...new Set((ds || []).map((b) => gt(b, 'nhom')).filter(Boolean))]} xong={tai} loi={setLoi} />
              </table>
              {!trongTuan.length && <p className="px-4 py-6 text-center text-[13px] text-slate-500">Tuần này chưa có đầu việc nào. Thêm ở dòng cuối bảng.</p>}
            </div>)}
    </div>
  );
}

/** Dòng thêm nhanh cuối bảng: tên, nhóm, người, bắt đầu, kết thúc → thẻ mới của module (tuần = thứ Hai đang xem). */
function DongThem({ module, congTy, T, t2, cn, nguoiDs, nhomDs, xong, loi }) {
  const trong = { tieu_de: '', nhom: '', nguoi: '', bat_dau: t2, ket_thuc: cn };
  const [f, setF] = useState(trong);
  const [dang, setDang] = useState(false);
  useEffect(() => { setF((x) => ({ ...x, bat_dau: t2, ket_thuc: cn })); }, [t2, cn]);
  const dat = (k) => (e) => setF((x) => ({ ...x, [k]: e.target.value }));
  async function them(e) {
    e.preventDefault();
    if (!f.tieu_de.trim()) return;
    setDang(true); loi('');
    try {
      const truong = Object.fromEntries([[T.tuan, t2], [T.bat_dau, f.bat_dau || null], [T.nhom, f.nhom.trim() || null]].filter(([k, v]) => k && v));
      await api.post('/ban-ghi', { cong_ty_id: congTy.id, module_id: module.id, tieu_de: f.tieu_de.trim(), phu_trach_id: f.nguoi || null,
        han_chot: f.ket_thuc || null, ...(Object.keys(truong).length && { truong }) });
      setF({ ...trong, nhom: f.nhom }); await xong();
    } catch (er) { loi(loiCua(er)); } finally { setDang(false); }
  }
  const o = 'w-full rounded border border-slate-200 bg-white px-1.5 py-1 text-[12.5px] outline-none focus:ring-2 focus:ring-accent-500/40';
  return (
    <tbody>
      <tr className="bg-accent-50/40">
        <td className="border border-slate-200 px-1 py-1.5 text-center text-accent-700"><Plus className="mx-auto size-4" aria-hidden /></td>
        <td className="border border-slate-200 p-1" colSpan={3}>
          <form id="ke-hoach-them" onSubmit={them}><input value={f.tieu_de} onChange={dat('tieu_de')} maxLength={300} placeholder="Thêm đầu việc… (Enter để lưu)" aria-label="Tên đầu việc mới" className={o} /></form></td>
        <td className="border border-slate-200 p-1"><input value={f.nhom} onChange={dat('nhom')} list="ke-hoach-nhom" maxLength={200} placeholder="Nhóm" aria-label="Nhóm đầu việc" className={o} form="ke-hoach-them" />
          <datalist id="ke-hoach-nhom">{nhomDs.map((n) => <option key={n} value={n} />)}</datalist></td>
        <td className="border border-slate-200 p-1"><select value={f.nguoi} onChange={dat('nguoi')} aria-label="Người thực hiện" className={o}>
          <option value="">— Tôi / chưa giao —</option>{nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></td>
        <td className="border border-slate-200 p-1"><ONgay value={f.bat_dau} onChange={dat('bat_dau')} aria-label="Ngày bắt đầu" className={o} /></td>
        <td className="border border-slate-200 p-1"><ONgay value={f.ket_thuc} min={f.bat_dau || undefined} onChange={dat('ket_thuc')} aria-label="Ngày kết thúc" className={o} /></td>
        <td className="border border-slate-200 p-1" colSpan={9}>
          <button form="ke-hoach-them" disabled={dang || !f.tieu_de.trim()} className="nut nut-chinh !h-8 text-[12.5px]">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Plus className="size-4" aria-hidden />}Thêm</button></td>
      </tr>
    </tbody>
  );
}

/** Báo cáo tiến độ trong tuần theo người thực hiện (như QLCV1 "Báo cáo tiến độ"). */
function BaoCao({ ds, xong, huy, quaHan, tienDo }) {
  const nhom = [...ds.filter((b) => !huy(b)).reduce((m, b) => { const k = b.phu_trach || 'Chưa giao'; return m.set(k, [...(m.get(k) || []), b]); }, new Map()).entries()]
    .sort((a, b) => b[1].length - a[1].length);
  if (!nhom.length) return <p className="the p-10 text-center text-[13px] text-slate-500">Tuần này chưa có đầu việc nào.</p>;
  return (
    <div className="the overflow-x-auto">
      <table className="w-full min-w-[640px] text-[13px]">
        <thead><tr className="bg-slate-50 text-left text-[11px] font-semibold uppercase tracking-wide text-slate-500">
          <th className="px-4 py-2.5">Người thực hiện</th><th className="px-3 text-right">Tổng</th><th className="px-3 text-right">Hoàn thành</th>
          <th className="px-3 text-right">Đang làm</th><th className="px-3 text-right">Quá hạn</th><th className="px-3 text-right">TB tiến độ</th><th className="w-48 px-4">% hoàn thành</th></tr></thead>
        <tbody>
          {nhom.map(([ten, o]) => {
            const x = o.filter(xong).length; const pt = Math.round((x / o.length) * 100);
            return (
              <tr key={ten} className="border-t border-slate-100">
                <td className="px-4 py-2.5 font-medium">{ten}</td><td className="so px-3 text-right">{o.length}</td>
                <td className="so px-3 text-right text-emerald-700">{x}</td><td className="so px-3 text-right">{o.filter((b) => !xong(b) && tienDo(b) > 0).length}</td>
                <td className={clsx('so px-3 text-right', o.some(quaHan) && 'font-semibold text-rose-700')}>{o.filter(quaHan).length}</td>
                <td className="so px-3 text-right">{Math.round(o.reduce((a, b) => a + tienDo(b), 0) / o.length)}%</td>
                <td className="px-4"><div className="flex items-center gap-2"><div className="h-2 flex-1 rounded-full bg-slate-100"><div className="h-2 rounded-full bg-emerald-500" style={{ width: `${pt}%` }} /></div>
                  <span className="so w-9 text-right text-[12px]">{pt}%</span></div></td>
              </tr>);
          })}
        </tbody>
      </table>
    </div>
  );
}
