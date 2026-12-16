/**
 * Thẻ đề xuất của trợ lý AI (de_xuat_giao_viec / de_xuat_nhac): AI không tự làm — người dùng đọc rồi bấm nút,
 * web gọi đúng API thường bằng token của họ (máy chủ + RLS kiểm quyền lại). Bấm "Bỏ qua" thì không gửi gì.
 */
import { useState } from 'react';
import { Bell, Check, ClipboardPlus, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { ngayVN } from '../../lib/dinhDang';

export default function TheDeXuat({ dx }) {
  const [tt, setTt] = useState('cho');   // cho | dang | xong | bo
  const [loi, setLoi] = useState('');
  const gv = dx.loai === 'giao_viec';
  async function lam() {
    setTt('dang'); setLoi('');
    try {
      if (gv) await api.post(`/ban-ghi/${dx.the.id}/viec`, dx.du_lieu);
      else await api.post('/theo-doi-module/nhac', { ids: dx.the.map((t) => t.id) });
      setTt('xong');
    } catch (e) { setLoi(loiCua(e)); setTt('cho'); }
  }
  const Icon = gv ? ClipboardPlus : Bell;
  return (
    <div className="mt-1.5 rounded-xl border border-accent-100 bg-white p-2.5 text-[12.5px] text-slate-700" role="group" aria-label={gv ? 'Đề xuất giao việc' : 'Đề xuất nhắc'}>
      <p className="flex items-center gap-1.5 font-semibold text-navy-900"><Icon className="size-4 text-accent-600" aria-hidden />{gv ? 'Đề xuất giao việc' : 'Đề xuất nhắc người phụ trách'}</p>
      {gv ? (
        <ul className="mt-1 space-y-0.5">
          <li><span className="text-slate-500">Thẻ:</span> #{dx.the.so} {dx.the.tieu_de}</li>
          <li><span className="text-slate-500">Việc:</span> <b>{dx.du_lieu.tieu_de}</b></li>
          <li><span className="text-slate-500">Người làm:</span> {dx.nguoi_lam || 'chưa giao'}{dx.du_lieu.han && <> · <span className="text-slate-500">hạn</span> {ngayVN(dx.du_lieu.han)}</>}</li>
          {dx.du_lieu.mo_ta && <li className="whitespace-pre-wrap text-slate-600">{dx.du_lieu.mo_ta}</li>}
        </ul>
      ) : (
        <ul className="mt-1 space-y-0.5">{dx.the.map((t) => <li key={t.id}>#{t.so} {t.tieu_de}{t.phu_trach && <span className="text-slate-500"> · {t.phu_trach}</span>}</li>)}</ul>
      )}
      {loi && <p role="alert" className="mt-1 text-rose-700">{loi}</p>}
      {tt === 'xong' ? <p role="status" className="mt-1.5 flex items-center gap-1 font-semibold text-emerald-700"><Check className="size-4" aria-hidden />{gv ? 'Đã giao việc.' : 'Đã nhắc.'}</p>
        : tt === 'bo' ? <p className="mt-1.5 text-slate-500">Đã bỏ qua — không có gì được gửi.</p>
          : (
            <div className="mt-2 flex gap-2">
              <button type="button" onClick={lam} disabled={tt === 'dang'} className="nut nut-chinh !h-8 text-[12.5px]">
                {tt === 'dang' && <Loader2 className="size-3.5 animate-spin" aria-hidden />}{gv ? 'Giao việc' : `Nhắc ${dx.the.length} thẻ`}</button>
              <button type="button" onClick={() => setTt('bo')} disabled={tt === 'dang'} className="nut nut-phu !h-8 text-[12.5px]">Bỏ qua</button>
            </div>)}
    </div>
  );
}
