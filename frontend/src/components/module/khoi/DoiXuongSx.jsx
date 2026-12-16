/**
 * 295: Sale đổi xưởng / phân loại khi xưởng CHƯA tiếp nhận — trong hộp Kế hoạch SX & VC/LĐ, dưới thẻ Sản xuất của deal.
 * 567: người quản lý thẻ Sản xuất (phụ trách / Chịu trách nhiệm / quản lý) đổi trên thẻ Sản xuất, kể cả sau tiếp nhận (DoiXuongTheSx).
 * Thẻ đổi tại chỗ (giữ mã, ngày lắp, hạng mục); việc chưa xong bỏ, bộ việc sinh lại theo xưởng + loại mới; hai xưởng và Sale được báo.
 * Quyền do hàm SQL quyết.
 */
import { useEffect, useState } from 'react';
import { Loader2, Repeat } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi } from '../../HuyHieu';

export default function DoiXuongSx({ theId, sx, xg, xong, duongDan }) {
  const [mo, setMo] = useState(false);
  const [f, setF] = useState({ ct: '', pl: '', ly: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [tb, setTb] = useState('');
  if (!xg) return null;
  // Sale (hộp của deal): sau tiếp nhận chỉ xưởng đổi được — nói rõ nhờ ai
  if (!duongDan && sx.tiep_nhan_luc) {
    return <p className="mt-2 text-xs text-slate-500">Xưởng đã tiếp nhận — giao nhầm thì nhờ phụ trách xưởng bấm "Đổi xưởng / loại" trên thẻ Sản xuất.</p>;
  }
  const plChon = xg.truong?.find((t) => t.ten === 'Phân loại')?.lua_chon || [];
  const doi = (k, v) => setF((x) => ({ ...x, [k]: v }));
  async function gui() {
    setDang(true); setLoi('');
    try {
      await api.post(duongDan || `/hanh-trinh/${theId}/doi-san-xuat`, { cong_ty_id: f.ct || null, phan_loai: f.pl || null, ly_do: f.ly.trim() });
      setMo(false); setF({ ct: '', pl: '', ly: '' }); setTb('Đã đổi — xưởng và Sale được báo.'); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  const nhac = sx.tiep_nhan_luc ? 'Đổi xưởng thì xưởng mới phải tiếp nhận lại; việc đã xong giữ lại' : 'Xưởng chưa tiếp nhận — đổi được';
  if (!mo) {
    return (
      <div className="mt-2 flex flex-wrap items-center gap-2">
        <button type="button" onClick={() => { setTb(''); setMo(true); }} className="nut nut-phu !h-8 text-xs" title={nhac}>
          <Repeat className="size-3.5" aria-hidden />Đổi xưởng / loại</button>
        {tb && <span role="status" className="text-xs text-emerald-700">{tb}</span>}
      </div>);
  }
  return (
    <div className="mt-2 space-y-2 rounded-lg border border-amber-200 bg-amber-50 p-3 text-[13px]">
      <p className="text-xs text-amber-900" title="Thẻ giữ mã và ngày lắp; việc chưa xong bỏ, bộ việc sinh lại; hai xưởng và Sale được báo">{nhac}</p>
      <div className="grid gap-2 sm:grid-cols-3">
        <label className="block"><span className="nhan-truong">Xưởng</span>
          <select value={f.ct} onChange={(e) => doi('ct', e.target.value)} className="o-nhap !h-9 text-[13px]">
            <option value="">Giữ: {sx.cong_ty}</option>
            {xg.cong_ty.filter((c) => c.id !== sx.cong_ty_id).map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
        {plChon.length > 0 && <label className="block"><span className="nhan-truong">Phân loại</span>
          <select value={f.pl} onChange={(e) => doi('pl', e.target.value)} className="o-nhap !h-9 text-[13px]">
            <option value="">Giữ</option>{plChon.map((x) => <option key={x} value={x}>{x}</option>)}</select></label>}
        <label className="block"><span className="nhan-truong">Lý do *</span>
          <input value={f.ly} onChange={(e) => doi('ly', e.target.value)} maxLength={500} placeholder="Vd: Sale chọn nhầm xưởng" className="o-nhap !h-9 text-[13px]" /></label>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      <div className="flex justify-end gap-2">
        <button type="button" onClick={() => setMo(false)} className="nut nut-phu !h-9 text-[13px]">Thôi</button>
        <button type="button" onClick={gui} disabled={dang || (!f.ct && !f.pl) || f.ly.trim().length < 3} className="nut nut-chinh !h-9 text-[13px]">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Đổi</button>
      </div>
    </div>
  );
}

/** 567: nút trên thẻ Sản xuất nối deal. Không phải người quản lý thẻ (hàm trả 403) thì không hiện. */
export function DoiXuongTheSx({ the: d, xong }) {
  const [xg, setXg] = useState(null);
  useEffect(() => {
    let con = true;
    api.get(`/ban-ghi/${d.id}/doi-xuong`).then((r) => con && setXg(r.data)).catch(() => con && setXg(null));
    return () => { con = false; };
  }, [d.id, d.cong_ty_id]);
  if (!xg || d.ket_thuc_luc) return null;
  return <DoiXuongSx sx={{ cong_ty: xg.cong_ty_ten, cong_ty_id: xg.cong_ty_id, tiep_nhan_luc: d.tiep_nhan_luc }} xg={xg} xong={xong}
    duongDan={`/ban-ghi/${d.id}/doi-xuong`} />;
}
