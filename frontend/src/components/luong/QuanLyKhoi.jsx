/**
 * Khối của hệ sinh thái (031): công ty thuộc khối nào thì làm việc ở module của khối đó (một công ty có thể thuộc nhiều khối).
 * Marketing là khối CHUNG: dữ liệu đầu vào (Facebook, Zalo, web) về đơn vị "Marketing chung", rồi chia lead cho công ty.
 * Sửa: chỉ quản trị HST.
 */
import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { Layers, Loader2, Pencil, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai, Nhan } from '../HuyHieu';
import { iconModule, MAU } from './mau';

function SuaKhoi({ hst, khoi, mods, dsCongTy, dong, xong }) {
  const chung = khoi?.loai === 'chung';
  const [ten, setTen] = useState(khoi?.ten || '');
  const [chonM, setChonM] = useState(() => new Set(khoi?.module_ids || []));
  const [chonC, setChonC] = useState(() => new Set(khoi?.cong_ty_ids || []));
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [hoiXoa, setHoiXoa] = useState(false);
  const bat = (set, setSet, id) => { const s = new Set(set); if (s.has(id)) s.delete(id); else s.add(id); setSet(s); };
  const congTyChon = dsCongTy.filter((c) => (c.loai === 'chung') === chung);

  async function luu() {
    setDang(true); setLoi('');
    try {
      const id = khoi?.id || (await api.post('/luong/khoi', { he_sinh_thai_id: hst, ten })).data.id;
      await api.put(`/luong/khoi/${id}`, { he_sinh_thai_id: hst, ten, module_ids: [...chonM], cong_ty_ids: [...chonC] });
      xong();
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  async function xoa() {
    setDang(true); setLoi('');
    try { await api.delete(`/luong/khoi/${khoi.id}`); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  const chip = (on) => clsx('flex items-center gap-2 rounded-lg px-3 py-2 text-[13px] ring-1', on ? 'bg-accent-50 font-semibold text-accent-700 ring-accent-600/40' : 'text-slate-600 ring-slate-200');

  return (
    <HopThoai tieuDe={khoi ? `Sửa ${khoi.ten}` : 'Tạo khối'} rong="max-w-2xl" dong={dong}
      moTa={chung ? 'Khối chung: dữ liệu đầu vào của cả hệ sinh thái về đơn vị Marketing chung, rồi chia lead cho công ty.'
        : 'Công ty trong khối dùng mọi module của khối. Một công ty có thể thuộc nhiều khối.'}
      chan={<>
        {khoi && !chung && (hoiXoa
          ? <><span className="mr-auto self-center text-[13px] text-slate-600">Công ty sẽ mất module của khối này (bản ghi cũ vẫn giữ).</span>
            <button onClick={() => setHoiXoa(false)} className="nut nut-phu">Không xoá</button>
            <button onClick={xoa} disabled={dang} className="nut nut-huy">Xoá khối</button></>
          : <button onClick={() => setHoiXoa(true)} className="nut nut-phu mr-auto"><Trash2 className="size-4" aria-hidden />Xoá khối</button>)}
        {!hoiXoa && <><button onClick={dong} className="nut nut-phu">Huỷ</button>
          <button onClick={luu} disabled={dang || !ten.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu khối</button></>}
      </>}>
      <label className="block"><span className="nhan-truong">Tên khối *</span>
        <input autoFocus value={ten} onChange={(e) => setTen(e.target.value)} maxLength={100} placeholder="Khối Kinh doanh" className="o-nhap" /></label>
      <fieldset className="mt-5"><legend className="nhan-truong">Module của khối</legend>
        <div className="flex flex-wrap gap-2">{mods.filter((m) => m.dang_hoat_dong).map((m) => (
          <label key={m.id} className={chip(chonM.has(m.id))}>
            <input type="checkbox" checked={chonM.has(m.id)} onChange={() => bat(chonM, setChonM, m.id)} className="size-4 accent-accent-600" />{m.ten}</label>))}</div>
      </fieldset>
      <fieldset className="mt-5"><legend className="nhan-truong">{chung ? 'Đơn vị dùng khối chung' : 'Công ty trong khối'}</legend>
        {chung && <p className="-mt-1 mb-2 text-[12px] text-slate-500">Công ty kinh doanh không vào khối chung — họ nhận lead bằng "Chuyển cho công ty" trên thẻ Marketing.</p>}
        <div className="flex flex-wrap gap-2">{congTyChon.map((c) => (
          <label key={c.id} className={chip(chonC.has(c.id))}>
            <input type="checkbox" checked={chonC.has(c.id)} onChange={() => bat(chonC, setChonC, c.id)} className="size-4 accent-accent-600" />{c.ten}</label>))}
          {!congTyChon.length && <span className="text-[13px] text-slate-500">Chưa có công ty nào.</span>}</div>
      </fieldset>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}

export default function QuanLyKhoi({ hst, mods, sua, daDoi }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [hop, setHop] = useState(null);   // { khoi } | { khoi: null }
  const tai = useCallback(() => api.get('/luong/khoi', { params: { he_sinh_thai_id: hst } }).then((r) => setD(r.data)).catch((e) => { setD(false); setLoi(loiCua(e)); }), [hst]);
  useEffect(() => { if (hst) tai(); }, [tai, hst]);
  const theoId = Object.fromEntries(mods.map((m) => [m.id, m]));
  const tenCt = Object.fromEntries((d?.cong_ty || []).map((c) => [c.id, c.ten]));

  return (
    <section className="mt-10">
      <div className="mb-3 flex items-end justify-between gap-3">
        <div><h2 className="text-lg font-bold tracking-[-0.01em]">Khối</h2>
          <p className="text-[13px] text-slate-500">Công ty thuộc khối nào thì làm việc ở module của khối đó. Marketing là khối chung: nơi dữ liệu đầu vào về rồi chia cho công ty.</p></div>
        {sua && d && <button onClick={() => setHop({ khoi: null })} className="nut nut-phu"><Plus className="size-4" aria-hidden />Tạo khối</button>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {d === null ? <div className="h-32 animate-pulse rounded-2xl bg-slate-100" /> : d && (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {d.khoi.map((k) => (
            <div key={k.id} className="the p-5">
              <div className="flex items-center gap-3">
                <span className={clsx('flex size-10 items-center justify-center rounded-xl text-white', k.loai === 'chung' ? 'bg-pink-500' : 'bg-navy-800')}><Layers className="size-5" aria-hidden /></span>
                <div className="min-w-0 flex-1"><div className="truncate font-semibold">{k.ten}</div>
                  {k.loai === 'chung' ? <Nhan mau="lam">Khối chung · dữ liệu đầu vào</Nhan> : <span className="text-[11px] font-semibold uppercase tracking-wide text-slate-400">Khối chức năng</span>}</div>
                {sua && <button onClick={() => setHop({ khoi: k })} className="rounded-lg p-2 text-slate-400 hover:bg-slate-100 hover:text-navy-900" aria-label={`Sửa ${k.ten}`}><Pencil className="size-4" /></button>}
              </div>
              <div className="mt-4 flex flex-wrap gap-1.5">
                {k.module_ids.map((id) => {
                  const m = theoId[id]; const Icon = iconModule(m); const mau = MAU[m?.mau] || MAU.xam;
                  return <span key={id} className={clsx('flex items-center gap-1 rounded-lg px-2 py-1 text-[12px] font-semibold', mau.nhat, mau.chu)}><Icon className="size-3.5" aria-hidden />{m?.ten || '?'}</span>;
                })}
                {!k.module_ids.length && <span className="text-[12px] text-amber-700">Chưa có module</span>}
              </div>
              <div className="mt-3 border-t border-slate-100 pt-3 text-[12px] text-slate-500">
                <span className="font-semibold text-slate-600">{k.loai === 'chung' ? 'Đơn vị: ' : 'Công ty: '}</span>
                {k.cong_ty_ids.length ? k.cong_ty_ids.map((id) => tenCt[id]).filter(Boolean).join(', ') : <span className="text-amber-700">chưa có</span>}
              </div>
            </div>
          ))}
        </div>
      )}
      {hop && <SuaKhoi hst={hst} khoi={hop.khoi} mods={mods} dsCongTy={d?.cong_ty || []} dong={() => setHop(null)}
        xong={() => { setHop(null); tai(); daDoi(); }} />}
    </section>
  );
}
