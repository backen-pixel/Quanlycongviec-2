import { useEffect, useState } from 'react';
import { Loader2, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi } from '../../HuyHieu';
import { quyTacMacDinh, suKienCua, suKienThem } from '../kpi/kpi';

/** Tab Cài đặt KPI (100): điểm cho mỗi sự kiện của thẻ hoặc khi thẻ vào một giai đoạn. Điểm ghi cho người phụ trách thẻ lúc đó.
 *  Đổi điểm chỉ áp cho sự kiện mới; tháng đã qua bấm "Tính lại" ở trang KPI. Chỉ quản trị HST sửa. */
export function TabKpi({ module, sua }) {
  const SU_KIEN = suKienCua(module.ma);
  const [ds, setDs] = useState(null);
  const [buoc, setBuoc] = useState([]);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => {
    Promise.all([api.get('/kpi/quy-tac', { params: { module_id: module.id } }), api.get('/cai-dat-module/han', { params: { module_id: module.id } })])
      .then(([q, b]) => {
        const thuTu = (x) => SU_KIEN.findIndex(([k]) => k === x.su_kien) * 100 + b.data.findIndex((s) => s.id === x.buoc_id);
        setDs(q.data.sort((x, y) => thuTu(x) - thuTu(y))); setBuoc(b.data);
      }).catch((e) => setLoi(loiCua(e)));
  }, [module.id]);
  if (loi && !ds) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <div className="h-40 animate-pulse rounded-lg bg-slate-100" />;

  const doi = (i, k, v) => setDs(ds.map((q, j) => (j === i ? { ...q, [k]: v } : q)));
  const chuaCo = suKienThem(module.ma).filter(([k]) => k !== 'vao_buoc' && !ds.some((q) => q.su_kien === k));
  async function luu() {
    setDangGui(true); setLoi(''); setTb('');
    try {
      await api.put('/kpi/quy-tac', { module_id: module.id,
        ds: ds.map((q) => ({ su_kien: q.su_kien, buoc_id: q.buoc_id || null, diem: Number(q.diem) || 0, dang_dung: q.dang_dung !== false })) });
      setTb('Đã lưu quy tắc. Điểm mới áp cho sự kiện từ bây giờ; tháng đã qua bấm "Tính lại" ở trang KPI.');
    } catch (e) { setLoi(loiCua(e)); } finally { setDangGui(false); }
  }

  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4">
        <h2 className="text-lg font-semibold">Quy tắc tính điểm KPI</h2>
        <p className="text-[13px] text-slate-500">Mỗi khi thẻ có sự kiện dưới đây, người phụ trách thẻ lúc đó được cộng (hoặc trừ) điểm. Thẻ chưa giao không tính.</p>
      </div>
      {!ds.length && (
        <div className="px-5 py-6 text-center text-[13px] text-slate-500">
          Chưa có quy tắc nào — chưa ai được tính điểm.
          {sua && <button className="nut nut-phu ml-2 !h-8" onClick={() => setDs(quyTacMacDinh(module.ma))}>Dùng bộ mặc định</button>}
        </div>
      )}
      <ul className="divide-y divide-slate-100">
        {ds.map((q, i) => (
          <li key={`${q.su_kien}-${q.buoc_id || i}`} className="flex flex-wrap items-center gap-x-3 gap-y-2 px-5 py-3 text-[13px]">
            <div className="min-w-0 flex-1 basis-48">
              <div className="font-semibold">{SU_KIEN.find(([k]) => k === q.su_kien)?.[1]}</div>
              {q.su_kien === 'vao_buoc' ? (
                <select className="o-nhap mt-1 !h-9 w-full max-w-xs" value={q.buoc_id || ''} disabled={!sua} aria-label="Giai đoạn"
                  onChange={(e) => doi(i, 'buoc_id', e.target.value)}>
                  <option value="">— Chọn giai đoạn —</option>
                  {buoc.map((b) => <option key={b.id} value={b.id}>{b.ten}</option>)}
                </select>
              ) : <div className="text-slate-500">{SU_KIEN.find(([k]) => k === q.su_kien)?.[2]}</div>}
            </div>
            <label className="flex items-center gap-2"><span className="text-slate-500">Điểm</span>
              <input type="number" step="0.5" min={-1000} max={1000} className="o-nhap so !h-9 w-24 text-right" value={q.diem} disabled={!sua}
                onChange={(e) => doi(i, 'diem', e.target.value)} /></label>
            <label className="flex items-center gap-1.5"><input type="checkbox" checked={q.dang_dung !== false} disabled={!sua}
              onChange={(e) => doi(i, 'dang_dung', e.target.checked)} />Đang dùng</label>
            {sua && <button className="rounded p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600" aria-label="Bỏ quy tắc"
              onClick={() => setDs(ds.filter((_, j) => j !== i))}><Trash2 className="size-4" /></button>}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <div className="flex flex-wrap gap-2">
            {chuaCo.map(([k, t]) => <button key={k} className="nut nut-phu !h-8" onClick={() => setDs([...ds, { su_kien: k, diem: 1, dang_dung: true }])}>
              <Plus className="size-4" aria-hidden />{t}</button>)}
            <button className="nut nut-phu !h-8" onClick={() => setDs([...ds, { su_kien: 'vao_buoc', buoc_id: '', diem: 1, dang_dung: true }])}>
              <Plus className="size-4" aria-hidden />Vào giai đoạn</button>
          </div>
          {loi && <BaoLoi>{loi}</BaoLoi>}
          {tb && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
          <div className="flex justify-end"><button className="nut nut-chinh" disabled={dangGui} onClick={luu}>
            {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu quy tắc</button></div>
        </div>
      )}
    </div>
  );
}
