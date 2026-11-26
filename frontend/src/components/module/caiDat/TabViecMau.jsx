import { useEffect, useState } from 'react';
import { ListChecks, Loader2, Pencil, Plus, Trash2, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';

const TRONG = { tieu_de: '', mo_ta: '', han_ngay: '', nguoi_lam_id: '', checklist: [], chan_chuyen: false };

/** Tab Mẫu việc (140): mẫu gắn giai đoạn theo mã chuẩn (dùng chung mọi pipeline khu vực). Thẻ vào giai đoạn → tự sinh việc
 *  một lần; hạn = số ngày kể từ lúc vào giai đoạn; người làm mặc định là người phụ trách thẻ hoặc một người cụ thể. Chỉ quản trị HST sửa. */
export function TabViecMau({ module, sua }) {
  const { congTy } = useAuth();
  const [buoc, , loiBuoc] = useDs('/cai-dat-module/han', module.id);
  const [mau, , loiMau, taiLai] = useDs('/cai-dat-module/viec-mau', module.id);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [mo, setMo] = useState(null);       // { ma_chuan, ten_buoc, ...mẫu }
  const [xoa, setXoa] = useState(null);
  const [muc, setMuc] = useState('');
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy.id]);
  const ten = Object.fromEntries(nguoiDs.map((n) => [n.id, n.ho_ten]));

  async function goi(fn, xong) {
    setDang(true); setLoi(''); setTb('');
    try { await fn(); taiLai(); setTb(xong); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  const luu = () => {
    const body = { module_id: module.id, ma_chuan: mo.ma_chuan, tieu_de: mo.tieu_de, mo_ta: mo.mo_ta || null,
      han_ngay: mo.han_ngay === '' || mo.han_ngay === null ? null : Number(mo.han_ngay), nguoi_lam_id: mo.nguoi_lam_id || null, checklist: mo.checklist, chan_chuyen: !!mo.chan_chuyen };
    return goi(() => (mo.id ? api.put(`/cai-dat-module/viec-mau/${mo.id}`, body) : api.post('/cai-dat-module/viec-mau', body)), 'Đã lưu mẫu việc.')
      .then((ok) => ok && setMo(null));
  };
  const dat = (k, v) => setMo((m) => ({ ...m, [k]: v }));

  if (loiBuoc || loiMau) return <BaoLoi>{loiBuoc || loiMau}</BaoLoi>;
  if (!buoc || !mau) return <Cho />;
  const coBuoc = new Set(buoc.map((b) => b.ma_chuan));
  const nhom = [...buoc.map((b) => ({ ma: b.ma_chuan, ten: b.ten })),
    ...[...new Set(mau.map((m) => m.ma_chuan))].filter((m) => !coBuoc.has(m)).map((m) => ({ ma: m, ten: `Giai đoạn mã ${m} (pipeline khu vực)` }))];
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Mẫu việc theo giai đoạn</h2>
        <p className="text-[13px] text-slate-500">Thẻ vào giai đoạn sẽ tự có các việc dưới đây (mỗi mẫu một lần, quay lại giai đoạn không sinh trùng).
          Mẫu gắn theo mã giai đoạn nên dùng chung cho mọi pipeline công ty / khu vực. Thẻ có sẵn từ trước: bấm "Bù việc còn thiếu" trong khối Việc của thẻ.</p></div>
      <div className="space-y-3 px-5 pt-4"><BaoLoi>{loi}</BaoLoi><DaLuu tb={tb} /></div>
      <ul className="divide-y divide-slate-100">
        {nhom.map((b) => {
          const ds = mau.filter((m) => m.ma_chuan === b.ma);
          return (
            <li key={b.ma} className="px-5 py-3 text-[13px]">
              <div className="flex items-center gap-2">
                <span className="min-w-0 flex-1 font-semibold">{b.ten}</span>
                {sua && <button onClick={() => { setLoi(''); setMuc(''); setMo({ ...TRONG, ma_chuan: b.ma, ten_buoc: b.ten }); }} className="nut nut-phu !h-9 text-[13px]">
                  <Plus className="size-4" aria-hidden /><span className="max-sm:sr-only">Thêm mẫu</span></button>}
              </div>
              {!ds.length ? <p className="mt-1 text-slate-500">Chưa có mẫu việc.</p> : (
                <ul className="mt-2 space-y-1.5">
                  {ds.map((m) => (
                    <li key={m.id} className="flex flex-wrap items-center gap-2 rounded-lg bg-slate-50 px-3 py-2">
                      <ListChecks className="size-4 shrink-0 text-slate-400" aria-hidden />
                      <span className="min-w-0 flex-1 font-medium">{m.tieu_de}</span>
                      {m.checklist.length > 0 && <span className="text-[11.5px] text-slate-500">{m.checklist.length} mục</span>}
                      {m.chan_chuyen && <Nhan mau="vang">Chặn chuyển</Nhan>}
                      <Nhan mau="xam">{m.han_ngay === null ? 'Không hạn' : `Hạn +${m.han_ngay} ngày`}</Nhan>
                      <Nhan mau={m.nguoi_lam_id ? 'lam' : 'xam'}>{m.nguoi_lam_id ? (ten[m.nguoi_lam_id] || 'Người cụ thể') : 'Người phụ trách'}</Nhan>
                      {sua && <>
                        <button onClick={() => { setLoi(''); setMuc(''); setMo({ ...m, mo_ta: m.mo_ta || '', han_ngay: m.han_ngay ?? '', nguoi_lam_id: m.nguoi_lam_id || '', ten_buoc: b.ten }); }}
                          className="rounded p-1.5 text-slate-500 hover:bg-slate-100" aria-label={`Sửa mẫu ${m.tieu_de}`} title="Sửa"><Pencil className="size-4" /></button>
                        <button onClick={() => setXoa(m)} className="rounded p-1.5 text-slate-500 hover:bg-slate-100 hover:text-rose-600"
                          aria-label={`Xoá mẫu ${m.tieu_de}`} title="Xoá"><Trash2 className="size-4" /></button></>}
                    </li>))}
                </ul>)}
            </li>);
        })}
      </ul>
      {mo && (
        <HopThoai tieuDe={mo.id ? 'Sửa mẫu việc' : 'Thêm mẫu việc'} moTa={`Giai đoạn: ${mo.ten_buoc}`} dong={() => setMo(null)}
          chan={<><button onClick={() => setMo(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={luu} disabled={dang || !mo.tieu_de.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu mẫu</button></>}>
          <div className="space-y-3">
            <BaoLoi>{loi}</BaoLoi>
            <label className="block"><span className="nhan-truong">Tên việc *</span>
              <input value={mo.tieu_de} onChange={(e) => dat('tieu_de', e.target.value)} maxLength={300} className="o-nhap" autoFocus /></label>
            <label className="block"><span className="nhan-truong">Mô tả</span>
              <textarea value={mo.mo_ta} onChange={(e) => dat('mo_ta', e.target.value)} maxLength={2000} rows={2} className="o-nhap !h-auto py-2" /></label>
            <div className="grid gap-3 sm:grid-cols-2">
              <label className="block"><span className="nhan-truong">Hạn (số ngày từ lúc vào giai đoạn)</span>
                <input type="number" min={0} max={365} value={mo.han_ngay} onChange={(e) => dat('han_ngay', e.target.value)} placeholder="Không hạn" className="o-nhap so" /></label>
              <label className="block"><span className="nhan-truong">Người làm</span>
                <select value={mo.nguoi_lam_id} onChange={(e) => dat('nguoi_lam_id', e.target.value)} className="o-nhap">
                  <option value="">Người phụ trách thẻ</option>
                  {mo.nguoi_lam_id && !ten[mo.nguoi_lam_id] && <option value={mo.nguoi_lam_id}>Người cụ thể (ngoài {congTy.ten})</option>}
                  {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
            </div>
            <p className="text-[12px] text-slate-500">Người cụ thể không thuộc công ty của thẻ thì việc giao cho người phụ trách.</p>
            <label className="flex items-start gap-2 text-[13px]">
              <input type="checkbox" checked={!!mo.chan_chuyen} onChange={(e) => dat('chan_chuyen', e.target.checked)} className="mt-0.5" />
              <span><span className="font-semibold">Chặn chuyển giai đoạn</span>
                <span className="block text-slate-500">Thẻ chưa làm xong việc này thì không chuyển tiếp hoặc chốt được (vẫn chuyển sang cột thua / huỷ được).</span></span>
            </label>
            <div>
              <span className="nhan-truong">Checklist</span>
              <ul className="space-y-1">
                {mo.checklist.map((c, i) => (
                  <li key={i} className="flex items-center gap-2 text-[13px]">
                    <span className="flex-1">{c}</span>
                    <button onClick={() => dat('checklist', mo.checklist.filter((_, j) => j !== i))} className="rounded p-1 text-slate-400 hover:text-rose-600"
                      aria-label={`Bỏ mục ${c}`} title="Bỏ mục"><X className="size-3.5" /></button>
                  </li>))}
              </ul>
              {mo.checklist.length < 50 && (
                <form onSubmit={(e) => { e.preventDefault(); if (muc.trim()) { dat('checklist', [...mo.checklist, muc.trim()]); setMuc(''); } }} className="mt-1 flex gap-2">
                  <input value={muc} onChange={(e) => setMuc(e.target.value)} maxLength={300} placeholder="Thêm mục…" aria-label="Thêm mục checklist" className="o-nhap !h-9 flex-1 text-[13px]" />
                  <button disabled={!muc.trim()} className="nut nut-phu !h-9 !px-2.5" aria-label="Thêm mục" title="Thêm mục"><Plus className="size-4" /></button>
                </form>)}
            </div>
          </div>
        </HopThoai>)}
      {xoa && (
        <HopThoai tieuDe="Xoá mẫu việc?" moTa={xoa.tieu_de} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { if (await goi(() => api.delete(`/cai-dat-module/viec-mau/${xoa.id}`), 'Đã xoá mẫu việc.')) setXoa(null); }} disabled={dang}
              className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Thẻ vào giai đoạn sau này không còn tự có việc này. Việc đã sinh trên các thẻ vẫn giữ nguyên.</p>
        </HopThoai>)}
    </div>
  );
}
