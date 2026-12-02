/**
 * Tab "Quyết định – Rủi ro" của trang dự án (báo cáo PM 5.11, 422): sổ ghi quyết định, rủi ro, biên bản họp gắn trên deal — ai ghi, khi nào.
 * Chỉ người xem được deal mới thấy tab và ghi được (hàm SQL kiểm). Sổ chỉ thêm, không sửa / xoá: ghi nhầm thì ghi dòng đính chính.
 */
import { useCallback, useEffect, useState } from 'react';
import { AlertTriangle, BookOpenCheck, Gavel, Loader2, NotebookPen, Users } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN } from '../../../lib/dinhDang';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { TieuDeThe } from '../../hoSo/TheHoSo';
import { TRONG } from './chung';

const LOAI = { quyet_dinh: ['Quyết định', 'lam', Gavel], rui_ro: ['Rủi ro', 'vang', AlertTriangle], hop: ['Biên bản họp', 'xam', Users] };

export default function TabSo({ d }) {
  const deal = d.deal.id;
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [f, setF] = useState({ loai: 'quyet_dinh', noi_dung: '' });
  const [dang, setDang] = useState(false);
  const tai = useCallback(() => api.get(`/du-an/${deal}/so`).then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); }), [deal]);
  useEffect(() => { tai(); }, [tai]);
  async function ghi(e) {
    e.preventDefault(); setDang(true); setLoi(''); setTb('');
    try { await api.post(`/du-an/${deal}/so`, { loai: f.loai, noi_dung: f.noi_dung.trim() }); setF((x) => ({ ...x, noi_dung: '' })); setTb(`Đã ghi ${LOAI[f.loai][0].toLowerCase()}.`); await tai(); }
    catch (er) { setLoi(loiCua(er)); } finally { setDang(false); }
  }
  return (
    <div className="space-y-4">
      <form onSubmit={ghi} className="the space-y-3 p-5 sm:p-6">
        <TieuDeThe icon={NotebookPen} phu="Ai xem được deal thì thấy sổ này. Ghi xong không sửa, không xoá.">Ghi vào sổ dự án</TieuDeThe>
        <fieldset className="flex flex-wrap gap-2"><legend className="nhan-truong">Loại *</legend>
          {Object.entries(LOAI).map(([k, [ten, , Icon]]) => (
            <label key={k} className={`flex h-10 cursor-pointer items-center gap-1.5 rounded-lg border px-3 has-[:focus-visible]:ring-2 has-[:focus-visible]:ring-accent-600 text-[13px] font-medium ${f.loai === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 text-slate-600 hover:bg-slate-50'}`}>
              <input type="radio" name="loai-so" value={k} checked={f.loai === k} onChange={() => setF((x) => ({ ...x, loai: k }))} className="sr-only" />
              <Icon className="size-4" aria-hidden />{ten}</label>))}
        </fieldset>
        <label className="block"><span className="nhan-truong">Nội dung *</span>
          <textarea value={f.noi_dung} onChange={(e) => setF((x) => ({ ...x, noi_dung: e.target.value }))} maxLength={2000} rows={3} className="o-nhap !h-auto py-2"
            placeholder="VD: Khách chốt đổi màu cánh sang trắng sứ, lùi ngày lắp 3 ngày" /></label>
        <BaoLoi>{loi}</BaoLoi>
        {tb && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
        <div className="flex justify-end">
          <button disabled={dang || !f.noi_dung.trim()} className="nut nut-chinh" data-huong-dan="ghi-so-du-an">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Ghi vào sổ</button>
        </div>
      </form>

      {ds === null ? <div className="h-40 animate-pulse rounded-2xl bg-slate-100" />
        : !ds.length ? <p className={TRONG}>Sổ còn trống. Ghi quyết định quan trọng, rủi ro thấy trước hay kết quả buổi họp để cả nhóm cùng nắm.</p>
          : (
            <section className="the p-5 sm:p-6">
              <TieuDeThe icon={BookOpenCheck} phu={`${ds.length} dòng, mới nhất trước`}>Sổ dự án</TieuDeThe>
              <ol className="divide-y divide-slate-100">
                {ds.map((x) => {
                  const [ten, mau] = LOAI[x.loai] || [x.loai, 'xam'];
                  return (
                    <li key={x.id} className="py-3">
                      <div className="mb-1 flex flex-wrap items-center gap-2 text-xs text-slate-500">
                        <Nhan mau={mau}>{ten}</Nhan><span className="font-semibold text-slate-700">{x.nguoi || 'Người đã nghỉ'}</span>
                        <span className="so">{gioNgayVN(x.tao_luc)}</span>
                      </div>
                      <p className="whitespace-pre-line text-[13px] text-slate-800">{x.noi_dung}</p>
                    </li>);
                })}
              </ol>
            </section>)}
    </div>
  );
}
