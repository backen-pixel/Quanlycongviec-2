import { useState } from 'react';
import { Loader2, Plus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';
import { NutDong } from './TabTruong';

/** Tab Lý do thua (181): danh mục gợi ý khi đưa thẻ vào cột thua / huỷ. Người dùng vẫn gõ được lý do khác; bỏ một lý do thì thẻ đã thua giữ chữ. */
export function TabLyDo({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/ly-do', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, x) => setDs(ds.map((n, j) => (j === i ? { ...n, ...x } : n)));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/ly-do', { module_id: module.id, ds: ds.map(({ id, ten, dang_dung }) => ({ ...(id && { id }), ten, dang_dung })) });
      setTb('Đã lưu lý do thua.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Lý do thua</h2>
        <p className="text-[13px] text-slate-500">Khi đưa thẻ vào cột thua / huỷ, người dùng chọn một lý do dưới đây hoặc gõ lý do khác. Lý do lưu trên thẻ để lọc và báo cáo.</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có lý do nào — người dùng sẽ phải gõ lý do.{sua && ' Bấm "Thêm lý do" để tạo danh mục.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((n, i) => (
          <li key={n.id || `moi-${i}`} className="flex flex-wrap items-center gap-2 px-5 py-2.5 text-[13px] sm:flex-nowrap">
            {sua ? (<>
              <input value={n.ten} onChange={(e) => doi(i, { ten: e.target.value })} maxLength={100} aria-label={`Lý do ${i + 1}`} className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" placeholder="Giá cao" />
              <label className="flex items-center gap-1.5"><input type="checkbox" checked={n.dang_dung} onChange={(e) => doi(i, { dang_dung: e.target.checked })} />Đang dùng</label>
              <NutDong i={i} ds={ds} setDs={setDs} ten={n.ten || 'lý do'} />
            </>) : (<>
              <span className="flex-1 font-semibold">{n.ten}</span>
              {!n.dang_dung && <Nhan>Ngừng dùng</Nhan>}
            </>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ten: '', dang_dung: true }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm lý do</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((n) => !n.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu lý do thua</button>
          </div>
        </div>)}
    </div>
  );
}
