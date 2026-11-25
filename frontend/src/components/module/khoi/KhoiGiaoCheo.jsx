/** Khối "Việc giao chéo" (170) trên chi tiết thẻ (deal CRM, thẻ Sản xuất…): giao việc sang module Không gian chung, gắn với thẻ này.
 *  Hiện khi công ty dùng Không gian chung và (đã có việc giao chéo hoặc mình được tạo). Quyền thật do tao_viec_giao_cheo kiểm. */
import { useState } from 'react';
import clsx from 'clsx';
import { Link } from 'react-router-dom';
import { ArrowLeftRight, Loader2, Plus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { ngayVN } from '../../../lib/dinhDang';
import { useModules } from '../../../lib/module';
import ONgay from '../../ONgay';
import { BaoLoi } from '../../HuyHieu';
import { OTruong, useTruong } from '../KhoiTruong';

const tieuDe = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';
const F0 = { tieu_de: '', phu_trach_id: '', han_chot: '', truong: {} };

function Form({ the, kgc, nguoiDs, xong, huy }) {
  const truong = useTruong(kgc.id).filter((f) => f.kieu === 'chon_mot' || f.bat_buoc);   // Loại lỗi + trường bắt buộc
  const [f, setF] = useState(F0);
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const gui = async (e) => {
    e.preventDefault();
    setDang(true); setLoi('');
    try {
      await api.post(`/hanh-trinh/${the.id}/giao-cheo`, { tieu_de: f.tieu_de, phu_trach_id: f.phu_trach_id || null, han_chot: f.han_chot || null,
        truong: Object.fromEntries(Object.entries(f.truong).filter(([, v]) => v != null)) });
      setF(F0); xong();
    } catch (er) { setLoi(loiCua(er)); } finally { setDang(false); }
  };
  return (
    <form onSubmit={gui} className="mt-3 space-y-2 rounded-lg bg-slate-50 p-3">
      <BaoLoi>{loi}</BaoLoi>
      <label className="block"><span className="nhan-truong">Việc cần làm *</span>
        <input value={f.tieu_de} onChange={(e) => setF({ ...f, tieu_de: e.target.value })} maxLength={300} required className="o-nhap !h-9 text-[13px]" /></label>
      <div className="grid gap-2 sm:grid-cols-2">
        <label className="block"><span className="nhan-truong">Giao cho</span>
          <select value={f.phu_trach_id} onChange={(e) => setF({ ...f, phu_trach_id: e.target.value })} className="o-nhap !h-9 text-[13px]">
            <option value="">— Tôi —</option>
            {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">Hạn / lịch hẹn</span>
          <ONgay value={f.han_chot} onChange={(e) => setF({ ...f, han_chot: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
        {truong.map((x) => (
          <label key={x.id} className="block"><span className="nhan-truong">{x.ten}{x.bat_buoc && ' *'}</span>
            <OTruong f={x} value={f.truong[x.id]} nho onDoi={(v) => setF((y) => ({ ...y, truong: { ...y.truong, [x.id]: v } }))} /></label>))}
      </div>
      <div className="flex justify-end gap-2">
        <button type="button" onClick={huy} className="nut nut-phu !h-9">Thôi</button>
        <button disabled={dang || !f.tieu_de.trim()} className="nut nut-chinh !h-9">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Plus className="size-4" aria-hidden />}Giao việc</button>
      </div>
    </form>
  );
}

export default function KhoiGiaoCheo({ the, module, nguoiDs, xong }) {
  const { coQuyen } = useAuth();
  const kgc = useModules(the.cong_ty_id)?.find((m) => m.ma === 'khong_gian_chung');
  const [mo, setMo] = useState(false);
  const ds = (the.lien_ket || []).filter((x) => x.chieu === 'di' && x.module_ma === 'khong_gian_chung');
  const taoDuoc = coQuyen('khong_gian_chung.tao', the.cong_ty_id);
  if (module.ma === 'khong_gian_chung' || !kgc || (!ds.length && !taoDuoc)) return null;
  return (
    <div className="the p-5">
      <div className="flex items-center gap-2">
        <h3 className={clsx(tieuDe, 'flex-1')}><ArrowLeftRight aria-hidden />Việc giao chéo</h3>
        {taoDuoc && !mo && <button onClick={() => setMo(true)} className="nut nut-phu !h-8 !px-3"><Plus className="size-4" aria-hidden />Giao việc</button>}
      </div>
      {ds.length > 0 ? (
        <ul className="mt-3 divide-y divide-slate-100">
          {ds.map((x) => {
            const noiDung = <>
              <span className="block truncate font-medium text-slate-900">#{x.so} {x.tieu_de}</span>
              <span className="text-slate-500"><b className={clsx(x.buoc_loai === 'thang' ? 'text-emerald-700' : x.buoc_loai === 'huy' ? 'text-rose-600' : 'text-slate-700')}>{x.buoc}</b>
                {x.phu_trach && ` · ${x.phu_trach}`}{x.han_chot && ` · hẹn ${ngayVN(x.han_chot)}`}</span>
            </>;
            return <li key={x.id} className="py-2 text-[13px]">
              {x.mo_duoc ? <Link to={`/modules/khong_gian_chung?record=${x.id}`} className="block hover:text-accent-700">{noiDung}</Link> : <div>{noiDung}</div>}</li>;
          })}
        </ul>
      ) : !mo && <p className="mt-2 text-[13px] text-slate-500">Chưa giao việc nào sang {kgc.ten}.</p>}
      {mo && <Form the={the} kgc={kgc} nguoiDs={nguoiDs} huy={() => setMo(false)} xong={() => { setMo(false); xong(); }} />}
    </div>
  );
}
