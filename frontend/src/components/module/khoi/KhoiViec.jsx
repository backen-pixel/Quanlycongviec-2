/** Khối Việc của thẻ (061) — hiện khi module bật "viec". Việc: tên, ghi chú, người làm, hạn, xong/chưa, checklist con, cờ chặn chuyển giai đoạn (180). */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { ChevronDown, CopyPlus, ListChecks, Loader2, Plus, StickyNote, Trash2, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import ONgay from '../../ONgay';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';

// giống TIEU_DE_KHOI trong ../Khoi (bản vẽ 02)
const tieuDe = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';

function Viec({ v, duocSua, nguoiDs, luu, xoa }) {
  const [mo, setMo] = useState(false);
  const [muc, setMuc] = useState('');
  const quaHan = !v.xong && v.han && v.han < homNay();
  const xongMuc = v.checklist.filter((m) => m.xong).length;
  const datCl = (cl) => luu(v, { checklist: cl });
  return (
    <li className="py-2">
      <div className="flex items-center gap-2">
        <input type="checkbox" checked={v.xong} disabled={!duocSua} onChange={(e) => luu(v, { xong: e.target.checked })}
          className="size-4 shrink-0 accent-accent-600" aria-label={`Đánh dấu xong: ${v.tieu_de}`} />
        <button onClick={() => setMo(!mo)} className="flex min-w-0 flex-1 items-center gap-2 text-left text-[13px]" aria-expanded={mo}>
          <span className={clsx('min-w-0 flex-1 truncate font-medium', v.xong && 'text-slate-400 line-through')}>{v.tieu_de}</span>
          {v.chan_chuyen && !v.xong && <span title="Phải xong việc này mới chuyển tiếp / chốt được thẻ"><Nhan mau="vang">Chặn</Nhan></span>}
          {v.mo_ta && <StickyNote className="size-3.5 shrink-0 text-slate-500" aria-label="Có ghi chú" />}
          {v.checklist.length > 0 && <span className="shrink-0 text-[11.5px] text-slate-500">{xongMuc}/{v.checklist.length}</span>}
          {v.han && <span className={clsx('shrink-0 text-[11.5px]', quaHan ? 'font-semibold text-rose-600' : 'text-slate-500')}>{ngayVN(v.han)}</span>}
          {v.nguoi_lam && <span className="max-w-[96px] shrink-0 truncate text-[11.5px] text-slate-500">{v.nguoi_lam}</span>}
          <ChevronDown className={clsx('size-4 shrink-0 text-slate-400 transition', mo && 'rotate-180')} aria-hidden />
        </button>
      </div>
      {mo && (
        <div className="ml-6 mt-2 space-y-2 rounded-lg bg-slate-50 p-3">
          <fieldset disabled={!duocSua} className="grid gap-2 sm:grid-cols-2">
            <label className="block sm:col-span-2"><span className="nhan-truong">Tên việc *</span>
              <input defaultValue={v.tieu_de} key={v.tieu_de} maxLength={300} className="o-nhap !h-9 text-[13px]"
                onBlur={(e) => e.target.value.trim() && e.target.value.trim() !== v.tieu_de && luu(v, { tieu_de: e.target.value })} /></label>
            <label className="block sm:col-span-2"><span className="nhan-truong">Ghi chú</span>
              <textarea defaultValue={v.mo_ta || ''} key={v.mo_ta || ''} maxLength={2000} rows={2} className="o-nhap !h-auto py-2 text-[13px]"
                onBlur={(e) => e.target.value.trim() !== (v.mo_ta || '') && luu(v, { mo_ta: e.target.value.trim() || null })} /></label>
            <label className="block"><span className="nhan-truong">Người làm</span>
              <select value={v.nguoi_lam_id || ''} onChange={(e) => luu(v, { nguoi_lam_id: e.target.value || null })} className="o-nhap !h-9 text-[13px]">
                <option value="">— Chưa giao —</option>
                {v.nguoi_lam_id && !nguoiDs.some((n) => n.id === v.nguoi_lam_id) && <option value={v.nguoi_lam_id}>{v.nguoi_lam}</option>}
                {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
            <label className="block"><span className="nhan-truong">Hạn</span>
              <ONgay value={v.han || ''} onChange={(e) => (e.target.value || null) !== v.han && luu(v, { han: e.target.value || null })} className="o-nhap !h-9 text-[13px]" /></label>
            <label className="flex items-center gap-2 text-[13px] sm:col-span-2">
              <input type="checkbox" checked={!!v.chan_chuyen} onChange={(e) => luu(v, { chan_chuyen: e.target.checked })} className="size-4 accent-accent-600" />
              Chặn chuyển giai đoạn <span className="text-slate-500">— chưa xong thì thẻ không chuyển tiếp / chốt được</span></label>
          </fieldset>
          <div>
            <span className="nhan-truong">Checklist</span>
            <ul className="space-y-1">
              {v.checklist.map((m, i) => (
                <li key={i} className="flex items-center gap-2 text-[13px]">
                  <input type="checkbox" checked={m.xong} disabled={!duocSua} className="size-4 accent-accent-600" aria-label={m.ten}
                    onChange={(e) => datCl(v.checklist.map((x, j) => (j === i ? { ...x, xong: e.target.checked } : x)))} />
                  <span className={clsx('flex-1', m.xong && 'text-slate-400 line-through')}>{m.ten}</span>
                  {duocSua && <button onClick={() => datCl(v.checklist.filter((_, j) => j !== i))} className="rounded p-1 text-slate-400 hover:text-rose-600" aria-label={`Bỏ mục ${m.ten}`} title="Bỏ mục"><X className="size-3.5" /></button>}
                </li>
              ))}
            </ul>
            {duocSua && v.checklist.length < 50 && (
              <form onSubmit={(e) => { e.preventDefault(); if (muc.trim()) { datCl([...v.checklist, { ten: muc.trim(), xong: false }]); setMuc(''); } }} className="mt-1 flex gap-2">
                <input value={muc} onChange={(e) => setMuc(e.target.value)} maxLength={300} placeholder="Thêm mục…" aria-label="Thêm mục checklist" className="o-nhap !h-8 flex-1 text-[13px]" />
                <button disabled={!muc.trim()} className="nut nut-phu !h-8 !px-2.5" aria-label="Thêm mục" title="Thêm mục"><Plus className="size-4" /></button>
              </form>
            )}
          </div>
          {duocSua && <button onClick={() => xoa(v)} className="flex items-center gap-1 text-[12px] font-semibold text-rose-600 hover:underline"><Trash2 className="size-3.5" aria-hidden />Xoá việc</button>}
        </div>
      )}
    </li>
  );
}

export default function KhoiViec({ id, duocSua, nguoiDs, doiNguoi }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [moi, setMoi] = useState('');
  const [dang, setDang] = useState(false);
  const [xoa, setXoa] = useState(null);
  const [thieu, setThieu] = useState(0);   // việc mẫu (140) của giai đoạn hiện tại còn thiếu

  const tai = () => Promise.all([api.get(`/ban-ghi/${id}/viec`).then((r) => setDs(r.data)).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); }),
    api.get(`/ban-ghi/${id}/viec-mau-thieu`).then((r) => setThieu(r.data.thieu)).catch(() => setThieu(0))]);
  useEffect(() => { setDs(null); setLoi(''); setThieu(0); tai(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps

  async function goi(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  // giao người làm → người đó vào "người tham gia" của thẻ: báo thẻ tải lại
  const luu = async (v, body) => { if (await goi(() => api.patch(`/ban-ghi/${id}/viec/${v.id}`, body)) && body.nguoi_lam_id) doiNguoi?.(); };
  const xong = ds?.filter((v) => v.xong).length || 0;

  return (
    <div className="the space-y-4 p-5">
      <h3 className={tieuDe}><ListChecks className="size-3.5" aria-hidden />Việc{ds?.length ? ` (${xong}/${ds.length})` : ''}
        {dang && <Loader2 className="size-3.5 animate-spin text-accent-600" aria-hidden />}</h3>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="py-4 text-center text-[13px] text-slate-500">Chưa có việc nào.{duocSua && ' Thêm việc cần làm cho thẻ này ở dưới.'}</p>
      ) : (
        <ul className="divide-y divide-slate-100">
          {ds.map((v) => <Viec key={v.id} v={v} duocSua={duocSua && !dang} nguoiDs={nguoiDs} luu={luu} xoa={setXoa} />)}
        </ul>
      )}
      {duocSua && thieu > 0 && (
        <button onClick={() => goi(() => api.post(`/ban-ghi/${id}/viec-mau-thieu`)).then((ok) => ok && doiNguoi?.())} disabled={dang} className="nut nut-phu !h-9 w-full text-[13px]">
          <CopyPlus className="size-4" aria-hidden />Bù việc còn thiếu ({thieu}) theo mẫu giai đoạn</button>
      )}
      {duocSua && (
        <form onSubmit={async (e) => { e.preventDefault(); if (moi.trim() && await goi(() => api.post(`/ban-ghi/${id}/viec`, { tieu_de: moi }))) setMoi(''); }} className="flex gap-2">
          <input value={moi} onChange={(e) => setMoi(e.target.value)} maxLength={300} placeholder="Thêm việc, vd: Đo đạc tại nhà" aria-label="Tên việc mới" className="o-nhap !h-9 flex-1 text-[13px]" />
          <button disabled={dang || !moi.trim()} className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Thêm</button>
        </form>
      )}
      {xoa && (
        <HopThoai tieuDe="Xoá việc?" moTa={xoa.tieu_de} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { if (await goi(() => api.delete(`/ban-ghi/${id}/viec/${xoa.id}`))) setXoa(null); }} disabled={dang} className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Việc và checklist của nó bị xoá, không khôi phục được.</p>
        </HopThoai>
      )}
    </div>
  );
}
