import { useState } from 'react';
import { Loader2, Plus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { MAU_NHAN } from '../KhoiTruong';
import { Cho, DaLuu, useDs } from './TabCaiDat';
import { NutDong } from './TabTruong';

/** Tab Nhãn: bộ nhãn của module (tên + màu). Bỏ một nhãn thì gỡ khỏi mọi thẻ đang gắn. */
export function TabNhan({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/nhan', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, x) => setDs(ds.map((n, j) => (j === i ? { ...n, ...x } : n)));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/nhan', { module_id: module.id, ds: ds.map(({ id, ten, mau }) => ({ ...(id && { id }), ten, mau })) });
      setTb('Đã lưu bộ nhãn.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Nhãn</h2>
        <p className="text-[13px] text-slate-500">Gắn lên thẻ để phân loại nhanh (VIP, Gọi lại…), hiện trên thẻ Kanban và lọc được. Bỏ một nhãn thì nhãn đó được gỡ khỏi mọi thẻ.</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có nhãn nào.{sua && ' Bấm "Thêm nhãn" để tạo.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((n, i) => (
          <li key={n.id || `moi-${i}`} className="flex flex-wrap items-center gap-2 px-5 py-2.5 text-[13px] sm:flex-nowrap">
            {sua ? (<>
              <input value={n.ten} onChange={(e) => doi(i, { ten: e.target.value })} maxLength={40} aria-label={`Tên nhãn ${i + 1}`} className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" placeholder="VIP" />
              <select value={n.mau} onChange={(e) => doi(i, { mau: e.target.value })} aria-label={`Màu nhãn ${i + 1}`} className="o-nhap !h-9 !w-32 text-[13px]">
                {Object.entries(MAU_NHAN).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>
              <span className="w-28 truncate"><Nhan mau={n.mau}>{n.ten || 'Xem trước'}</Nhan></span>
              <NutDong i={i} ds={ds} setDs={setDs} ten={n.ten || 'nhãn'} />
            </>) : <Nhan mau={n.mau}>{n.ten}</Nhan>}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ten: '', mau: 'xam' }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm nhãn</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((n) => !n.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu nhãn</button>
          </div>
        </div>)}
    </div>
  );
}
