import { useEffect, useState } from 'react';
import { Loader2, Plus, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';
import { NutDong } from './TabTruong';

/** Tab Phát sinh: loại phát sinh của module (130). "Có phí" là lựa chọn mặc định khi ghi; bỏ một loại thì phát sinh đã ghi vẫn giữ tên loại. */
export function TabPhatSinh({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/phat-sinh-loai', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  // 247: người chịu trách nhiệm theo loại — chọn trong nhân viên công ty đang làm việc; người công ty khác vẫn giữ, hiện tên chung
  const { congTy } = useAuth();
  const [nguoi, setNguoi] = useState([]);
  useEffect(() => { if (congTy?.id) api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoi(r.data)).catch(() => setNguoi([])); }, [congTy?.id]);
  const tenNguoi = (id) => nguoi.find((p) => p.id === id)?.ho_ten || 'Người công ty khác';
  const doi = (i, x) => setDs(ds.map((n, j) => (j === i ? { ...n, ...x } : n)));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/phat-sinh-loai', { module_id: module.id,
        ds: ds.map(({ id, ten, co_phi, dang_dung, han_ngay, nguoi_phu_trach }) => ({ ...(id && { id }), ten, co_phi, dang_dung, han_ngay: han_ngay ?? null,
          nguoi_phu_trach: nguoi_phu_trach || [] })) });
      setTb('Đã lưu loại phát sinh.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Phát sinh</h2>
        <p className="text-[13px] text-slate-500">Loại việc phát sinh ghi trên thẻ (thêm kính, sửa lỗi lắp…). Phát sinh có phí tự lập hoá đơn và cộng vào công nợ của deal.
          Hạn mặc định: chọn loại khi phân công phát sinh thì hạn tự điền hôm nay + số ngày.
          Người chịu trách nhiệm: gõ <b className="font-mono">/task Tên loại: nội dung</b> trong bình luận thẻ là giao ngay cho những người này (người đầu là chính).</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có loại phát sinh nào.{sua && ' Bấm "Thêm loại" để tạo.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((n, i) => (
          <li key={n.id || `moi-${i}`} className="space-y-1.5 px-5 py-2.5 text-[13px]">
          <div className="flex flex-wrap items-center gap-2 sm:flex-nowrap">
            {sua ? (<>
              <input value={n.ten} onChange={(e) => doi(i, { ten: e.target.value })} maxLength={60} aria-label={`Tên loại ${i + 1}`} className="o-nhap !h-9 min-w-[160px] flex-1 text-[13px]" placeholder="Thêm kính" />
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
          </div>
          {(sua || n.nguoi_phu_trach?.length > 0) && (
            <div className="flex flex-wrap items-center gap-1.5 text-xs">
              <span className="text-slate-500">Chịu trách nhiệm:</span>
              {(n.nguoi_phu_trach || []).map((id, j) => (
                <span key={id} className="flex items-center gap-1 rounded-full bg-slate-100 py-0.5 pl-2 pr-0.5 font-medium text-slate-700">
                  {j === 0 && <b className="text-accent-700">Chính ·</b>}{tenNguoi(id)}
                  {sua && <button type="button" onClick={() => doi(i, { nguoi_phu_trach: n.nguoi_phu_trach.filter((x) => x !== id) })}
                    className="rounded-full p-1 hover:bg-slate-200" aria-label={`Bỏ ${tenNguoi(id)} khỏi loại ${n.ten}`}><X className="size-3" /></button>}
                </span>))}
              {sua && (n.nguoi_phu_trach?.length || 0) < 10 && (
                <select value="" onChange={(e) => e.target.value && doi(i, { nguoi_phu_trach: [...(n.nguoi_phu_trach || []), e.target.value] })}
                  aria-label={`Thêm người chịu trách nhiệm cho loại ${n.ten || i + 1}`} className="o-nhap !h-8 !w-auto py-0 text-xs">
                  <option value="">+ Thêm người…</option>
                  {nguoi.filter((p) => !(n.nguoi_phu_trach || []).includes(p.id)).map((p) => <option key={p.id} value={p.id}>{p.ho_ten}</option>)}
                </select>)}
              {sua && !n.nguoi_phu_trach?.length && <span className="text-slate-400">chưa có — /task loại này phải gõ @tên để giao</span>}
            </div>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ten: '', co_phi: true, dang_dung: true, nguoi_phu_trach: [] }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm loại</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((n) => !n.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu loại phát sinh</button>
          </div>
        </div>)}
    </div>
  );
}
