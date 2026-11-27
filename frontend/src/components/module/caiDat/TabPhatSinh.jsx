import { useState } from 'react';
import { Loader2, Plus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';
import { NutDong } from './TabTruong';

/** Tab Phát sinh: loại phát sinh của module (130). "Có phí" là lựa chọn mặc định khi ghi; bỏ một loại thì phát sinh đã ghi vẫn giữ tên loại. */
export function TabPhatSinh({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/phat-sinh-loai', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, x) => setDs(ds.map((n, j) => (j === i ? { ...n, ...x } : n)));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/phat-sinh-loai', { module_id: module.id,
        ds: ds.map(({ id, ten, co_phi, dang_dung, han_ngay }) => ({ ...(id && { id }), ten, co_phi, dang_dung, han_ngay: han_ngay ?? null })) });
      setTb('Đã lưu loại phát sinh.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Phát sinh</h2>
        <p className="text-[13px] text-slate-500">Loại việc phát sinh ghi trên thẻ (thêm kính, sửa lỗi lắp…). Phát sinh có phí tự lập hoá đơn và cộng vào công nợ của deal.
          Hạn mặc định: chọn loại khi phân công phát sinh thì hạn tự điền hôm nay + số ngày.</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có loại phát sinh nào.{sua && ' Bấm "Thêm loại" để tạo.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((n, i) => (
          <li key={n.id || `moi-${i}`} className="flex flex-wrap items-center gap-2 px-5 py-2.5 text-[13px] sm:flex-nowrap">
            {sua ? (<>
              <input value={n.ten} onChange={(e) => doi(i, { ten: e.target.value })} maxLength={60} aria-label={`Tên loại ${i + 1}`} className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" placeholder="Thêm kính" />
              {/* 245: hạn mặc định khi chọn loại cho phân công phát sinh (hôm nay + số ngày) */}
              <label className="flex items-center gap-1.5">Hạn mặc định (ngày)
                <input type="number" min="0" max="365" step="1" value={n.han_ngay ?? ''} aria-label={`Hạn mặc định (ngày) của loại ${n.ten || i + 1}`}
                  onChange={(e) => doi(i, { han_ngay: e.target.value === '' ? null : Math.min(365, Math.max(0, Math.trunc(Number(e.target.value)))) })}
                  className="o-nhap so !h-9 !w-20 text-[13px]" /></label>
              <label className="flex items-center gap-1.5"><input type="checkbox" checked={n.co_phi} onChange={(e) => doi(i, { co_phi: e.target.checked })} />Có phí</label>
              <label className="flex items-center gap-1.5"><input type="checkbox" checked={n.dang_dung} onChange={(e) => doi(i, { dang_dung: e.target.checked })} />Đang dùng</label>
              <NutDong i={i} ds={ds} setDs={setDs} ten={n.ten || 'loại'} />
            </>) : (<>
              <span className="flex-1 font-semibold">{n.ten}</span>
              {n.han_ngay != null && <span className="text-xs text-slate-500">Hạn {n.han_ngay} ngày</span>}
              <Nhan mau={n.co_phi ? 'vang' : 'xam'}>{n.co_phi ? 'Có phí' : 'Không phí'}</Nhan>
              {!n.dang_dung && <Nhan>Ngừng dùng</Nhan>}
            </>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ten: '', co_phi: true, dang_dung: true }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm loại</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((n) => !n.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu loại phát sinh</button>
          </div>
        </div>)}
    </div>
  );
}
