/**
 * Tab "5 giai đoạn" (403) — Cài đặt module: đặt tên 5 giai đoạn tóm tắt của module, và xếp từng cột của mỗi pipeline
 * (công ty / khu vực / loại) vào một trong 5 giai đoạn. Cột để "Tự động" thì máy tự xếp (CRM theo Lead / Deal / Khách; module khác:
 * cột bắt đầu → 1, cột thắng → 5, cột giữa chia đều 2–4). Trang Dự án dùng 5 giai đoạn này để tóm tắt mỗi thẻ đang ở đâu.
 * Chỉ quản trị HST sửa (luu_giai_doan_tt kiểm).
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi } from '../../HuyHieu';
import { CHANG_TRUOC } from '../../../lib/duAn';
import { DaLuu, tenCho, useDs } from './TabCaiDat';

export function TabGiaiDoanTt({ module, sua }) {
  const [plDs, , loiPl] = useDs('/cai-dat-module/pipeline', module.id);
  const [plId, setPlId] = useState('');
  if (loiPl) return <BaoLoi>{loiPl}</BaoLoi>;
  if (!plDs) return <div className="h-48 animate-pulse rounded-xl bg-slate-100" />;
  const pl = plId || plDs[0]?.id;
  if (!pl) return <p className="the p-10 text-center text-[13px] text-slate-500">Module chưa có pipeline.</p>;
  return <Bang key={pl} module={module} sua={sua} pl={pl} plDs={plDs} chonPl={setPlId} />;
}

function Bang({ module, sua, pl, plDs, chonPl }) {
  const [cot, , loiCot] = useDs('/cai-dat-module/han', module.id, { pipeline_id: pl });
  const [tt, setTt] = useState(null);   // { ten[5], gd: [{buoc_id, gd, co}] } — gd: giai đoạn hiệu lực máy trả; co: cờ đã đặt
  const [co, setCo] = useState({});     // buoc_id → cờ đang chọn (null = Tự động)
  const [ten, setTen] = useState([]);
  const [lan, setLan] = useState(0);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => {
    let bo = false;
    api.get('/cai-dat-module/giai-doan-tt', { params: { module_id: module.id, pipeline_id: pl } })
      .then((r) => { if (!bo) { setTt(r.data); setTen(r.data.ten); setCo(Object.fromEntries(r.data.gd.map((g) => [g.buoc_id, g.co]))); } }).catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [module.id, pl, lan]);
  // 610: chặng trục chính của cột (chỉ CRM). null = CSDL chưa áp 610 hoặc lỗi tải → ẩn ô chọn, không chặn phần 5 giai đoạn
  const [truc, setTruc] = useState(null);   // buoc_id → mã chặng | null
  useEffect(() => {
    if (module.ma !== 'crm') return undefined;
    let bo = false;
    api.get('/cai-dat-module/chang-truc', { params: { module_id: module.id, pipeline_id: pl } })
      .then((r) => { if (!bo) setTruc(Object.fromEntries(r.data.map((b) => [b.id, b.chang_truc]))); }).catch(() => { if (!bo) setTruc(null); });
    return () => { bo = true; };
  }, [module.id, module.ma, pl, lan]);

  const gdMay = (id) => tt?.gd.find((g) => g.buoc_id === id)?.gd;
  const dsCot = (cot || []).filter((b) => b.loai !== 'huy');
  // giai đoạn hiện xem trước: cờ đang chọn, không thì giai đoạn máy trả (cột vừa bỏ cờ hiện như cũ tới khi lưu)
  const gdCua = (b) => co[b.id] ?? gdMay(b.id);
  async function luu() {
    setDangGui(true); setLoi(''); setTb('');
    try {
      await api.put('/cai-dat-module/giai-doan-tt', { module_id: module.id, ten: ten.map((x) => x.trim()),
        ds: dsCot.map((b) => ({ buoc_id: b.id, gd: co[b.id] ?? null })) });
      if (truc) await api.put('/cai-dat-module/chang-truc', { module_id: module.id, ds: dsCot.map((b) => ({ buoc_id: b.id, chang: truc[b.id] || null })) });
      setTb(truc ? 'Đã lưu 5 giai đoạn và chặng trục chính.' : 'Đã lưu 5 giai đoạn.'); setLan((x) => x + 1);
    } catch (e) { setLoi(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loiCot || (!tt && loi)) return <BaoLoi>{loiCot || loi}</BaoLoi>;
  if (!cot || !tt) return <div className="h-48 animate-pulse rounded-xl bg-slate-100" />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">5 giai đoạn tóm tắt</h2>
        <p className="text-[13px] text-slate-500">Trang Dự án tóm tắt mỗi thẻ {module.ten} thành 5 giai đoạn này. Xếp từng cột của pipeline vào một giai đoạn;
          để "Tự động" thì máy tự xếp theo loại cột.</p></div>
      <div className="space-y-5 px-5 py-4">
        <fieldset><legend className="nhan-truong">Tên 5 giai đoạn (dùng chung mọi pipeline của {module.ten})</legend>
          <div className="grid gap-2 sm:grid-cols-5">
            {ten.map((x, i) => (
              <label key={i} className="block"><span className="text-xs font-semibold text-slate-500">Giai đoạn {i + 1}</span>
                <input value={x} maxLength={60} disabled={!sua} onChange={(e) => setTen((t) => t.map((y, j) => (j === i ? e.target.value : y)))} className="o-nhap" /></label>))}
          </div></fieldset>
        <label className="block max-w-md"><span className="nhan-truong">Pipeline</span>
          <select value={pl} onChange={(e) => chonPl(e.target.value)} className="o-nhap">
            {plDs.map((p) => <option key={p.id} value={p.id}>{p.cong_ty_id && p.ten ? `${p.ten} — ` : ''}{tenCho(p)}</option>)}</select></label>
        <ol className="grid gap-2 sm:grid-cols-5" aria-label="Các cột theo giai đoạn">
          {ten.map((x, i) => (
            <li key={i} className="rounded-lg border border-slate-200 bg-slate-50 px-3 py-2">
              <div className="text-[13px] font-semibold">{i + 1}. {x || '—'}</div>
              <div className="mt-1 flex flex-wrap gap-1">{dsCot.filter((b) => gdCua(b) === i + 1).map((b) => (
                <span key={b.id} className={clsx('rounded bg-white px-1.5 py-0.5 text-xs ring-1', co[b.id] ? 'ring-accent-600 text-accent-700' : 'ring-slate-200 text-slate-600')}>{b.ten}</span>))}</div>
            </li>))}
        </ol>
      </div>
      <ul className="divide-y divide-slate-100 border-t border-slate-200">
        {dsCot.map((b) => (
          <li key={b.id} className="flex flex-wrap items-center gap-2 px-5 py-2.5 text-[13px]">
            <span className="min-w-[10rem] flex-1 font-semibold">{b.ten}{b.nhom && <span className="ml-1.5 text-xs font-normal text-slate-500">({b.nhom === 'lead' ? 'Lead' : b.nhom === 'deal' ? 'Deal' : 'Khách'})</span>}</span>
            <select value={co[b.id] ?? ''} disabled={!sua} aria-label={`Giai đoạn của cột ${b.ten}`} className="o-nhap !h-9 !w-auto text-xs"
              onChange={(e) => setCo((x) => ({ ...x, [b.id]: e.target.value ? Number(e.target.value) : null }))}>
              <option value="">Tự động{tt.gd.find((g) => g.buoc_id === b.id)?.co == null && gdMay(b.id) ? ` (${gdMay(b.id)}. ${tt.ten[gdMay(b.id) - 1]})` : ''}</option>
              {ten.map((x, i) => <option key={i} value={i + 1}>{i + 1}. {x}</option>)}</select>
            {truc && (
              <select value={truc[b.id] || ''} disabled={!sua} aria-label={`Chặng trục chính của cột ${b.ten}`} title="Chặng trục chính của dự án (dải hành trình ở Tổng quan dự án)" className="o-nhap !h-9 !w-auto text-xs"
                onChange={(e) => setTruc((x) => ({ ...x, [b.id]: e.target.value || null }))}>
                <option value="">Chưa vào trục chính</option>
                {CHANG_TRUOC.map(([ma, t], i) => <option key={ma} value={ma}>Trục chính: {i + 1}. {t}</option>)}</select>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loi}</BaoLoi><DaLuu tb={tb} />
          <div className="flex justify-end">
            <button onClick={luu} disabled={dangGui || ten.some((x) => !x.trim())} data-huong-dan="luu-giai-doan-tt" className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button>
          </div>
        </div>)}
    </div>
  );
}
