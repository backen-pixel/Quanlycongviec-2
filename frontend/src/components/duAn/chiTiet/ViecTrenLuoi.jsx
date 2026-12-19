/**
 * 650 (docs/modules/bo-mau-luoi-truc.md BM10, BM11): phần điều khiển trên lưới trục chính.
 *   TheTrenO   — thẻ của dự án (deal, Sản xuất, Lắp đặt, đơn chờ ở CRM xưởng) hiện ngay ở ô của chặng nó đang đứng; bấm để mở thẻ.
 *   ThemViecO  — thêm việc vào ô đang chọn (POST /ban-ghi/:thẻ/viec-o). Chặng chưa tới → việc chờ, tới chặng mới vào "Việc của tôi".
 *   SuaViecO   — sửa tên / hạn, xoá một việc (route sẵn có). Quyền do CSDL chặn (luu_viec_ban_ghi, xoa_viec_ban_ghi).
 */
import { useState } from 'react';
import clsx from 'clsx';
import { Loader2, Pencil, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import ONgay from '../../ONgay';

const TEN_LOAI = { crm: 'Deal', san_xuat: 'SX', ldvc: 'LĐ' };

export function TheTrenO({ x, moThe }) {
  if (x.don) {
    return <span className="block truncate rounded border border-dashed border-teal-400 bg-white px-1 py-0.5 text-[10.5px] text-teal-800" title={`Đơn đang chờ ở CRM ${x.cong_ty}, chưa có lệnh sản xuất`}>Đơn · {x.cong_ty}</span>;
  }
  const ten = `${x.la_deal ? 'Deal' : TEN_LOAI[x.module_ma] || x.module} #${x.so}`;
  const phu = [x.phu_trach, x.buoc].filter(Boolean).join(' · ');
  const mo = moThe && x.mo_duoc !== false;
  const lop = clsx('block w-full truncate rounded border bg-white px-1 py-0.5 text-left text-[10.5px] font-semibold',
    x.ket_thuc_luc ? 'border-slate-200 text-slate-400' : 'border-navy-900/30 text-navy-900', mo && 'hover:bg-slate-50');
  return mo
    ? <button type="button" onClick={() => moThe(x)} className={lop} title={`${ten}${phu ? ` · ${phu}` : ''} — bấm để mở thẻ`}>{ten}</button>
    : <span className={lop} title={`${ten}${phu ? ` · ${phu}` : ''}`}>{ten}</span>;
}

export function ThemViecO({ the, chang, luong, chuaToi, xong }) {
  const [mo, setMo] = useState(false);
  const [ten, setTen] = useState('');
  const [han, setHan] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  if (!mo) {
    return <button type="button" onClick={() => setMo(true)} className="nut nut-phu !h-8 !px-3 text-xs"><Plus className="size-3.5" aria-hidden />Thêm việc</button>;
  }
  async function luu() {
    setDang(true); setLoi('');
    try {
      await api.post(`/ban-ghi/${the.id}/viec-o`, { chang_truc: chang, luong, tieu_de: ten, ...(han && { han }) });
      setTen(''); setHan(''); setMo(false); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="mb-2 w-full rounded-lg border border-slate-200 bg-slate-50 p-2">
      <div className="flex flex-wrap items-end gap-2">
        <label className="block min-w-48 flex-1"><span className="nhan-truong">Việc mới · trên {the.la_deal ? 'deal' : `thẻ #${the.so}`}</span>
          <input value={ten} onChange={(e) => setTen(e.target.value)} maxLength={300} className="o-nhap" autoFocus
            onKeyDown={(e) => { if (e.key === 'Enter' && ten.trim()) luu(); if (e.key === 'Escape') setMo(false); }} /></label>
        <label className="block w-40"><span className="nhan-truong">Hạn</span>
          <ONgay value={han} onChange={(e) => setHan(e.target.value || '')} className="o-nhap" aria-label="Hạn việc mới" /></label>
        <button type="button" onClick={luu} disabled={dang || !ten.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Thêm</button>
        <button type="button" onClick={() => setMo(false)} className="nut nut-phu">Thôi</button>
      </div>
      {chuaToi && <p className="mt-1 text-[11.5px] text-slate-500">Chặng chưa tới: việc ở dạng chờ, chưa vào "Việc của tôi"; dự án tới chặng này thì tự mở.</p>}
      {loi && <p role="alert" className="mt-1 text-[12px] text-rose-700">{loi}</p>}
    </div>
  );
}

/** Nút sửa / xoá cạnh một việc; bấm sửa → dòng nhập tên + hạn ngay tại chỗ. */
export function SuaViecO({ x, xong, onLoi }) {
  const [sua, setSua] = useState(false);
  const [xoa, setXoa] = useState(false);
  const [ten, setTen] = useState(x.ten);
  const [han, setHan] = useState(x.han || '');
  const [dang, setDang] = useState(false);
  const goi = async (fn) => { setDang(true); try { await fn(); setSua(false); setXoa(false); xong(); } catch (e) { onLoi(`${x.ten}: ${loiCua(e)}`); } finally { setDang(false); } };
  if (sua) {
    return (
      <span className="mt-1 flex w-full flex-wrap items-center gap-1.5">
        <input value={ten} onChange={(e) => setTen(e.target.value)} maxLength={300} aria-label="Tên việc" className="o-nhap !h-8 min-w-40 flex-1 text-[12.5px]" />
        <span className="w-36"><ONgay value={han} onChange={(e) => setHan(e.target.value || '')} className="o-nhap !h-8 text-[12.5px]" aria-label="Hạn việc" /></span>
        <button type="button" disabled={dang || !ten.trim()} onClick={() => goi(() => api.patch(`/ban-ghi/${x.the}/viec/${x.id}`, { tieu_de: ten, han: han || null }))} className="nut nut-chinh !h-8 !px-3 text-xs">Lưu</button>
        <button type="button" onClick={() => setSua(false)} className="nut nut-phu !h-8 !px-3 text-xs">Thôi</button>
      </span>);
  }
  if (xoa) {
    return (
      <span className="mt-1 flex w-full items-center gap-1.5 text-[12px] text-rose-700">Xoá việc này?
        <button type="button" disabled={dang} onClick={() => goi(() => api.delete(`/ban-ghi/${x.the}/viec/${x.id}`))} className="nut nut-huy !h-7 !px-2.5 text-xs">Xoá</button>
        <button type="button" onClick={() => setXoa(false)} className="nut nut-phu !h-7 !px-2.5 text-xs">Thôi</button>
      </span>);
  }
  return (
    <span className={clsx('flex shrink-0 gap-0.5')}>
      <button type="button" onClick={() => setSua(true)} aria-label={`Sửa việc ${x.ten}`} title="Sửa tên, hạn" className="-m-1 flex size-7 items-center justify-center rounded-md text-slate-400 hover:bg-slate-100 hover:text-slate-700"><Pencil className="size-3.5" aria-hidden /></button>
      <button type="button" onClick={() => setXoa(true)} aria-label={`Xoá việc ${x.ten}`} title="Xoá việc" className="-m-1 flex size-7 items-center justify-center rounded-md text-slate-400 hover:bg-slate-100 hover:text-rose-600"><Trash2 className="size-3.5" aria-hidden /></button>
    </span>);
}
