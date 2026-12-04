/**
 * Hạng mục thẻ Sản xuất / Lắp đặt (260, KHÔNG giá) — tách từ KhoiSanXuat.
 * 491 (bai-hoc 5.1 #14, ca 4): ô "Màu / mã vật liệu" từng hạng mục; người sửa được thẻ (cùng công ty) ghi / xoá — PUT /ban-ghi/hang-muc/:id/mau.
 */
import { useEffect, useState } from 'react';
import { Loader2, Palette } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi } from '../../HuyHieu';

export default function HangMuc({ id, duocSua }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [sua, setSua] = useState(null);   // { id, mau }
  const [dang, setDang] = useState(false);
  const tai = () => api.get(`/ban-ghi/${id}/hang-muc`).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e)));
  useEffect(() => { tai(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps
  async function luu() {
    setDang(true); setLoi('');
    try { await api.put(`/ban-ghi/hang-muc/${sua.id}/mau`, { mau_vat_lieu: sua.mau.trim() || null }); setSua(null); await tai(); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  if (!ds) return loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-16 animate-pulse rounded-lg bg-slate-100" />;
  if (!ds.length) return <p className="text-[13px] text-slate-400">Chưa có hạng mục (bên bán chưa nhập dòng hàng / đơn hàng).</p>;
  return (
    <>
      <ul className="divide-y divide-slate-100 text-[13px]">
        {ds.map((h, i) => (
          <li key={h.id || i} className="py-1.5">
            <div className="flex items-start gap-3">
              <span className="min-w-0 flex-1">
                {h.nhom && (i === 0 || ds[i - 1].nhom !== h.nhom) && <span className="block text-[11px] font-semibold uppercase tracking-wide text-slate-400">{h.nhom}</span>}
                <span className="font-medium text-slate-800">{h.ten}</span>{h.tang && <span className="ml-1 text-xs text-emerald-700">(tặng)</span>}
                {h.quy_cach && <span className="block text-xs text-slate-500">{h.quy_cach}</span>}
                {h.mau_vat_lieu && <span className="mt-0.5 block text-xs font-semibold text-accent-700">Màu / mã: {h.mau_vat_lieu}</span>}
              </span>
              <span className="so shrink-0 text-slate-700">{Number(h.so_luong).toLocaleString('vi-VN')} {h.don_vi}</span>
              {duocSua && h.id && <button onClick={() => setSua({ id: h.id, mau: h.mau_vat_lieu || '' })} data-huong-dan="mau-hang-muc"
                className="rounded p-1 text-slate-400 hover:bg-slate-100 hover:text-navy-900" aria-label={`Ghi màu / mã vật liệu cho ${h.ten}`} title="Màu / mã vật liệu"><Palette className="size-3.5" /></button>}
            </div>
            {sua?.id === h.id && <div className="mt-1 flex gap-1.5">
              <input autoFocus value={sua.mau} onChange={(e) => setSua({ ...sua, mau: e.target.value })} maxLength={100} placeholder="vd. Acrylic trắng sứ W01"
                className="o-nhap !h-8 min-w-0 flex-1 text-[12.5px]" aria-label="Màu / mã vật liệu" />
              <button disabled={dang} onClick={luu} className="nut nut-chinh !h-8 text-[12px]">{dang && <Loader2 className="size-3.5 animate-spin" aria-hidden />}Lưu</button>
              <button onClick={() => setSua(null)} className="nut nut-phu !h-8 text-[12px]">Thôi</button></div>}
          </li>))}
      </ul>
      <BaoLoi>{loi}</BaoLoi>
    </>
  );
}
