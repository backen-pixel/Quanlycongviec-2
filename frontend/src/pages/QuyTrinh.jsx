import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowRight, Pencil, Plus, Workflow } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { BaoLoi, DauTrang, HopThoai } from '../components/HuyHieu';
import SuaModule from '../components/luong/SuaModule';
import QuanLyKhoi from '../components/luong/QuanLyKhoi';
import { CHAM_BUOC, MAU, iconModule } from '../components/luong/mau';
import { gioNgayVN } from '../lib/dinhDang';

function TaoQuyTrinh({ hst, dong }) {
  const nav = useNavigate();
  const [f, setF] = useState({ ten: '', mo_ta: '' });
  const [loi, setLoi] = useState('');
  async function tao() {
    try { const r = await api.post('/luong', { he_sinh_thai_id: hst, ten: f.ten, mo_ta: f.mo_ta || undefined }); nav(`/workflows/${r.data.id}`); } catch (e) { setLoi(loiCua(e)); }
  }
  return (
    <HopThoai tieuDe="Tạo quy trình mới" moTa="Sau khi tạo, kéo các module vào canvas và nối chúng thành luồng." dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button onClick={tao} disabled={!f.ten.trim()} className="nut nut-chinh">Tạo và mở canvas</button></>}>
      <div className="space-y-4">
        <label className="block"><span className="nhan-truong">Tên quy trình *</span>
          <input autoFocus value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value })} placeholder="Đơn tủ bếp: bán → sản xuất → lắp đặt" className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Mô tả</span>
          <input value={f.mo_ta} onChange={(e) => setF({ ...f, mo_ta: e.target.value })} className="o-nhap" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

export default function QuyTrinh() {
  const { toi, congTy, laQuanTriHst } = useAuth();
  const hst = congTy?.he_sinh_thai_id;
  const dsCongTy = toi.cong_ty.filter((c) => c.he_sinh_thai_id === hst);
  const tenCt = Object.fromEntries(dsCongTy.map((c) => [c.id, c.ten]));
  const sua = laQuanTriHst();
  const [ds, setDs] = useState(null);
  const [mods, setMods] = useState([]);
  const [loi, setLoi] = useState('');
  const [hop, setHop] = useState(null); // 'tao' | { module } | { module: null }
  const tai = useCallback(() => Promise.all([api.get('/luong', { params: { he_sinh_thai_id: hst } }), api.get('/luong/module', { params: { he_sinh_thai_id: hst } })])
    .then(([l, m]) => { setDs(l.data); setMods(m.data); }).catch((e) => setLoi(loiCua(e))), [hst]);
  useEffect(() => { if (hst) tai(); }, [tai, hst]);
  const theoId = Object.fromEntries(mods.map((m) => [m.id, m]));

  if (loi) return <div className="p-8"><BaoLoi>{loi}</BaoLoi></div>;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Hệ thống', 'Quy trình liên module']} tieuDe="Quy trình liên module"
        moTa="Nối các module (CRM, Sản xuất, Lắp đặt – Vận chuyển, module tự tạo) thành luồng bàn giao trên canvas kéo thả.">
        {sua && <button onClick={() => setHop('tao')} data-huong-dan="tao-quy-trinh" className="nut nut-chinh"><Plus className="size-4" aria-hidden />Tạo quy trình</button>}
      </DauTrang>

      {!ds ? <div className="h-40 animate-pulse rounded-2xl bg-slate-100" /> : !ds.length ? (
        <div className="the flex flex-col items-center gap-3 p-10 text-center">
          <span className="flex size-12 items-center justify-center rounded-2xl bg-accent-50 text-accent-700"><Workflow className="size-6" aria-hidden /></span>
          <div className="font-semibold">Chưa có quy trình nào</div>
          <p className="max-w-md text-[13px] text-slate-500">Ví dụ: khi deal CRM <b>Chốt hợp đồng</b> → tự tạo lệnh ở Sản xuất → xong thì giao sang Lắp đặt – Vận chuyển.</p>
          {sua && <button onClick={() => setHop('tao')} className="nut nut-chinh"><Plus className="size-4" aria-hidden />Tạo quy trình đầu tiên</button>}
        </div>
      ) : (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {ds.map((l) => (
            <Link key={l.id} to={`/workflows/${l.id}`} className="the the-noi group flex flex-col p-5">
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0"><div className="truncate font-semibold">{l.ten}</div><div className="truncate text-[13px] text-slate-500">{l.mo_ta || '—'}</div></div>
                {l.phien_ban_moi ? <span className="shrink-0 rounded bg-emerald-50 px-2 py-0.5 text-xs font-semibold text-emerald-700">v{l.phien_ban_moi.so}</span>
                  : <span className="shrink-0 rounded bg-slate-100 px-2 py-0.5 text-xs font-semibold text-slate-600">Nháp</span>}
              </div>
              <div className="mt-4 flex flex-wrap items-center gap-1.5">
                {[...new Set(l.module_ids)].map((id, i) => {
                  const m = theoId[id]; const Icon = iconModule(m);
                  return <span key={id} className="flex items-center gap-1">{i > 0 && <ArrowRight className="size-3 text-slate-300" aria-hidden />}
                    <span className={clsx('flex items-center gap-1 rounded-lg px-2 py-1 text-[12px] font-semibold', (MAU[m?.mau] || MAU.xam).nhat, (MAU[m?.mau] || MAU.xam).chu)}><Icon className="size-3.5" aria-hidden />{m?.ten || '?'}</span></span>;
                })}
                {!l.module_ids.length && <span className="text-[12px] text-slate-400">Canvas trống</span>}
              </div>
              <div className="mt-auto pt-4 text-[12px] text-slate-500">{l.so_nut} nút · sửa {gioNgayVN(l.sua_luc)}</div>
            </Link>
          ))}
        </div>
      )}

      <QuanLyKhoi hst={hst} mods={mods} sua={sua} daDoi={tai} />

      <section className="mt-10">
        <div className="mb-3 flex items-end justify-between gap-3">
          <div><h2 className="text-lg font-bold tracking-[-0.01em]">Danh mục module</h2>
            <p className="text-[13px] text-slate-500">Kéo vào canvas để nối luồng. Công ty dùng module nào là do khối của công ty (mục Khối ở trên).</p></div>
          {sua && <button onClick={() => setHop({ module: null })} className="nut nut-phu"><Plus className="size-4" aria-hidden />Tạo module tự tạo</button>}
        </div>
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {mods.map((m) => {
            const mau = MAU[m.mau] || MAU.xam; const Icon = iconModule(m);
            return (
              <div key={m.id} className={clsx('the p-5', !m.dang_hoat_dong && 'opacity-60')}>
                <div className="flex items-center gap-3">
                  <span className={clsx('flex size-10 items-center justify-center rounded-xl text-white', mau.dam)}><Icon className="size-5" aria-hidden /></span>
                  <div className="min-w-0 flex-1"><div className="truncate font-semibold">{m.ten}</div>
                    <div className="text-[11px] font-semibold uppercase tracking-wide text-slate-400">{m.co_san ? 'Có sẵn' : 'Tự tạo'}{!m.dang_hoat_dong && ' · Đã ngừng'}</div></div>
                  {sua && <button onClick={() => setHop({ module: m })} className="rounded-lg p-2 text-slate-400 hover:bg-slate-100 hover:text-navy-900" aria-label={`Sửa ${m.ten}`}><Pencil className="size-4" /></button>}
                </div>
                <ol className="mt-4 flex flex-wrap gap-1.5">{m.buoc.map((b) => (
                  <li key={b.id} className={clsx('flex items-center gap-1.5 rounded-md px-2 py-1 text-[12px] text-slate-700', mau.nhat)}>
                    <span className={clsx('size-1.5 rounded-full', CHAM_BUOC[b.loai])} aria-hidden />{b.ten}</li>))}</ol>
                <div className="mt-3 border-t border-slate-100 pt-3 text-[12px] text-slate-500">
                  <span className="font-semibold text-slate-600">Công ty dùng: </span>
                  {m.cong_ty_ids?.length ? m.cong_ty_ids.map((id) => tenCt[id]).filter(Boolean).join(', ') : <span className="text-amber-700">chưa công ty nào</span>}
                </div>
              </div>
            );
          })}
        </div>
      </section>

      {hop === 'tao' && <TaoQuyTrinh hst={hst} dong={() => setHop(null)} />}
      {hop && hop !== 'tao' && <SuaModule hst={hst} module={hop.module} dong={() => setHop(null)} xong={() => { setHop(null); tai(); }} />}
    </div>
  );
}
