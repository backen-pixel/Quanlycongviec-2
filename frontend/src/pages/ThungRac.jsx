/**
 * Thùng rác (297, theo QLCV1 /admin/trash): thẻ đã xoá trong các HST mình quản trị — CRM, Sản xuất, Lắp đặt, module khác.
 * Mở thẻ (banner "Đã xoá") hoặc Khôi phục ngay. Chỉ quản trị hệ sinh thái; hàm SQL chặn người khác.
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Loader2, RotateCcw, Search, Trash2 } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { gioNgayVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang } from '../components/HuyHieu';

const TAB = [['', 'Tất cả'], ['crm', 'CRM'], ['san_xuat', 'Sản xuất'], ['ldvc', 'Lắp đặt – VC']];

export default function ThungRac() {
  const [tab, setTab] = useState('');
  const [tim, setTim] = useState('');
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(null);   // id đang khôi phục
  const [tb, setTb] = useState('');
  const tai = () => {
    setDs(null); setLoi('');
    api.get('/ban-ghi/thung-rac', { params: { module: tab || undefined, tim: tim.trim() || undefined } })
      .then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  };
  useEffect(() => { const t = setTimeout(tai, 250); return () => clearTimeout(t); }, [tab, tim]); // eslint-disable-line react-hooks/exhaustive-deps

  async function khoiPhuc(x) {
    setDang(x.id); setLoi(''); setTb('');
    try { await api.post(`/ban-ghi/${x.id}/khoi-phuc`); setTb(`Đã khôi phục #${x.so} ${x.tieu_de}`); setDs((d) => d.filter((y) => y.id !== x.id)); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(null); }
  }

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Hệ thống', 'Thùng rác']} tieuDe="Thùng rác" />
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <div className="flex flex-wrap gap-1 rounded bg-white p-1 ring-1 ring-slate-200" role="tablist">
          {TAB.map(([k, t]) => (
            <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTab(k)}
              className={clsx('rounded px-3 py-1.5 text-[13px] font-semibold', tab === k ? 'bg-accent-600 text-white' : 'text-slate-600')}>{t}</button>))}
        </div>
        <label className="relative ml-auto w-full sm:w-64">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tên, số thẻ, lý do xoá" aria-label="Tìm thẻ đã xoá" className="o-nhap !pl-9" />
        </label>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className="mb-3 text-sm text-emerald-700">{tb}</p>}
      <div className="the overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-[13px]">
            <thead className="border-b border-slate-200 bg-slate-50/80"><tr>
              {['Thẻ', 'Module · công ty', 'Xoá lúc', 'Người xoá', 'Lý do', ''].map((c, i) => <th key={i} className="nhan-nho px-4 py-3">{c}</th>)}</tr></thead>
            <tbody className="divide-y divide-slate-200">
              {!ds && <tr><td colSpan={6} className="p-4"><div className="h-40 animate-pulse rounded bg-slate-100" /></td></tr>}
              {ds?.map((x) => (
                <tr key={x.id} className="hover:bg-slate-50">
                  <td className="px-4 py-3"><Link to={`/modules/${x.module_ma}?record=${x.id}`} className="font-semibold text-accent-700 hover:underline">#{x.so} {x.tieu_de}</Link>
                    {x.giai_doan && <span className="block text-xs text-slate-500">{x.giai_doan}{x.phu_trach && ` · ${x.phu_trach}`}</span>}</td>
                  <td className="px-4 py-3">{x.module_ten}<span className="block text-xs text-slate-500">{x.cong_ty}</span></td>
                  <td className="so whitespace-nowrap px-4 py-3 text-slate-500">{gioNgayVN(x.da_xoa_luc)}</td>
                  <td className="px-4 py-3">{x.nguoi_xoa || '—'}</td>
                  <td className="max-w-xs px-4 py-3 text-slate-600">{x.ly_do_xoa || '—'}</td>
                  <td className="px-4 py-3 text-right">
                    <button type="button" onClick={() => khoiPhuc(x)} disabled={!!dang} className="nut nut-phu !h-8 text-xs">
                      {dang === x.id ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <RotateCcw className="size-3.5" aria-hidden />}Khôi phục</button></td>
                </tr>))}
              {ds && ds.length === 0 && !loi && <tr><td colSpan={6} className="px-4 py-12 text-center text-slate-500">
                <Trash2 className="mx-auto mb-2 size-6 text-slate-300" aria-hidden />Thùng rác trống</td></tr>}
            </tbody>
          </table>
        </div>
      </div>
      <p className="mt-3 text-xs text-slate-500">Thẻ khôi phục về đúng giai đoạn cũ. Hội thoại Facebook / Zalo đã gỡ lúc xoá không tự gắn lại.</p>
    </div>
  );
}
