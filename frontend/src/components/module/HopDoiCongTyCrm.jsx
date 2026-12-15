/**
 * 572: lead / deal tạo nhầm công ty — người quản lý thẻ tự đổi sang công ty khác cùng hệ sinh thái (không cần quyền ở công ty nhận).
 * Chứng từ còn mở của công ty cũ bị huỷ và ở lại đó; đã thu tiền thì không đổi được. DaiDoiCongTy: dải "Đã đổi công ty · Khôi phục" trên thẻ.
 * Quyền do hàm SQL quyết.
 */
import { useEffect, useState } from 'react';
import { Building2, Loader2, Undo2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { gioNgayVN } from '../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../HuyHieu';

export default function HopDoiCongTyCrm({ id, dong, xong }) {
  const [lc, setLc] = useState(null);   // { cong_ty, chung_tu_mo, da_thu }
  const [f, setF] = useState({ cong_ty_id: '', khu_vuc_id: '', ly_do: '' });
  const [kvDs, setKvDs] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get(`/ban-ghi/${id}/doi-cong-ty`).then((r) => setLc(r.data)).catch((e) => { setLc({ cong_ty: [] }); setLoi(loiCua(e)); }); }, [id]);
  useEffect(() => {
    setKvDs([]);
    if (f.cong_ty_id) api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: f.cong_ty_id } }).then((r) => setKvDs(r.data)).catch(() => {});
  }, [f.cong_ty_id]);
  const dat = (k, v) => setF((x) => ({ ...x, [k]: v }));
  async function gui(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    try {
      await api.post(`/ban-ghi/${id}/doi-cong-ty`, { cong_ty_id: f.cong_ty_id, khu_vuc_id: f.khu_vuc_id || null, ly_do: f.ly_do.trim() });
      xong();
    } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Đổi công ty của thẻ" dong={dong}
      moTa="Thẻ sang công ty nhận, ở giai đoạn tương ứng. Việc chưa xong của bộ việc công ty cũ bị xoá (công ty nhận có bộ việc thì sinh việc mới); việc đã xong, tệp, bình luận giữ nguyên. Đổi nhầm thì bấm Khôi phục trên thẻ."
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="submit" form="hop-doi-ct-crm" disabled={dang || !f.cong_ty_id || f.ly_do.trim().length < 3 || lc?.da_thu} className="nut nut-chinh">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Building2 className="size-4" aria-hidden />}Đổi công ty</button></>}>
      {lc === null ? <div className="h-32 animate-pulse rounded-lg bg-slate-100" /> : (
        <form id="hop-doi-ct-crm" onSubmit={gui} className="space-y-3">
          <BaoLoi>{loi}</BaoLoi>
          {lc.da_thu && <BaoLoi>Deal đã thu tiền của khách — đảo khoản thu (hoàn / chuyển tiền) trước khi đổi công ty.</BaoLoi>}
          {!lc.cong_ty.length ? <p className="py-6 text-center text-[13px] text-slate-500">Không có công ty nào khác dùng CRM.</p> : <>
            <div className="grid gap-3 sm:grid-cols-2">
              <label className="block"><span className="nhan-truong">Công ty nhận *</span>
                <select value={f.cong_ty_id} onChange={(e) => setF((x) => ({ ...x, cong_ty_id: e.target.value, khu_vuc_id: '' }))} autoFocus className="o-nhap">
                  <option value="">— Chọn công ty —</option>{lc.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Khu vực</span>
                <select value={f.khu_vuc_id} onChange={(e) => dat('khu_vuc_id', e.target.value)} disabled={!f.cong_ty_id} className="o-nhap">
                  <option value="">Chưa chọn</option>{kvDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
            </div>
            <label className="block"><span className="nhan-truong">Lý do *</span>
              <textarea value={f.ly_do} onChange={(e) => dat('ly_do', e.target.value)} rows={2} maxLength={500} placeholder="Vd: tạo nhầm công ty" className="o-nhap !h-auto py-2" /></label>
            {lc.chung_tu_mo > 0 && <p className="rounded-lg bg-amber-50 px-3 py-2 text-xs text-amber-900">
              {lc.chung_tu_mo} báo giá / đơn / hoá đơn còn mở của công ty hiện tại sẽ bị huỷ và ở lại công ty này. Công ty nhận lập lại. Khôi phục thì trả về như cũ.</p>}
            <p className="text-xs text-slate-500">Người phụ trách: bạn (nếu bạn làm ở công ty nhận), không thì để trống và báo quản lý công ty nhận; bạn chỉ còn xem được thẻ (để khôi phục).
              Khách: công ty nhận đã có khách cùng SĐT thì gắn, chưa có thì chép liên hệ; khách cũ ở lại.</p>
          </>}
        </form>)}
    </HopThoai>
  );
}

export function DaiDoiCongTy({ id, xong }) {
  const [h, setH] = useState(null);
  const [mo, setMo] = useState(false);
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get(`/ban-ghi/${id}/doi-cong-ty/gan-nhat`).then((r) => setH(r.data)).catch(() => setH(null)); }, [id]);
  if (!h) return null;
  async function khoiPhuc() {
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${id}/doi-cong-ty/khoi-phuc`, { ly_do: ly.trim() }); setH(null); xong(); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="mt-3 space-y-2 rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-900">
      <div className="flex flex-wrap items-center gap-2">
        <Building2 className="size-4 shrink-0" aria-hidden />
        <span className="min-w-0 flex-1">Đã đổi công ty <b>{h.tu}</b> → <b>{h.den}</b> · {h.nguoi || '—'} · <span className="so">{gioNgayVN(h.luc)}</span> · lý do: {h.ly_do}</span>
        {h.khoi_phuc_duoc && !mo && <button type="button" onClick={() => setMo(true)} className="nut nut-phu !h-8 text-xs"><Undo2 className="size-3.5" aria-hidden />Khôi phục</button>}
      </div>
      {mo && <div className="flex flex-wrap items-center gap-2">
        <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} placeholder="Lý do khôi phục *" aria-label="Lý do khôi phục" className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" />
        <button type="button" onClick={() => setMo(false)} className="nut nut-phu !h-9 text-[13px]">Thôi</button>
        <button type="button" onClick={khoiPhuc} disabled={dang || ly.trim().length < 3} className="nut nut-chinh !h-9 text-[13px]">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Về {h.tu}</button>
      </div>}
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
