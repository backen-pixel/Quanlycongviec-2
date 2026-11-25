import { useEffect, useState } from 'react';
import { ArrowDown, ArrowUp, Loader2, Pencil, Plus, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, Nhan } from '../../HuyHieu';
import SuaModule from '../../luong/SuaModule';
import SuaPipeline from './SuaPipeline';
import { PIPELINE, TEN_PIPELINE } from '../../../lib/module';
import { LOAI_BUOC } from '../../luong/mau';

const MAU_LOAI = { bat_dau: 'lam', thuong: 'xam', thang: 'xanh', huy: 'do' };
export const DaLuu = ({ tb }) => (tb ? <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p> : null);
export const Cho = () => <div className="h-40 animate-pulse rounded-lg bg-slate-100" />;

/** Tải danh sách theo đường dẫn; trả [ds, setDs, loi, taiLai]. */
export function useDs(duong, moduleId) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [lan, setLan] = useState(0);
  useEffect(() => {
    let bo = false;
    api.get(duong, { params: { module_id: moduleId } }).then((r) => { if (!bo) setDs(r.data); }).catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [duong, moduleId, lan]);
  return [ds, setDs, loi, () => setLan((x) => x + 1)];
}

/** Tab Giai đoạn: liệt kê giai đoạn đang hoạt động. Module chia pipeline (CRM, 056) hiện theo Lead / Deal / Khách kèm cờ chuyển đổi và
 *  sửa bằng SuaPipeline; module khác mở hộp SuaModule có sẵn của trang Quy trình. Chỉ quản trị HST sửa. */
export function TabGiaiDoan({ module, hst, sua }) {
  const [ds, , loi, taiLai] = useDs('/cai-dat-module/han', module.id);
  const [hop, setHop] = useState(false);
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  const coPipeline = ds.some((b) => b.nhom);
  const nhom = coPipeline ? PIPELINE.map(([k, t]) => [t, ds.filter((b) => b.nhom === k)]) : [[null, ds]];
  const xong = () => { setHop(false); taiLai(); };
  let stt = 0;
  return (
    <div className="the">
      <div className="flex items-center justify-between gap-3 border-b border-slate-200 px-5 py-4">
        <div><h2 className="text-lg font-semibold">{coPipeline ? 'Pipeline & giai đoạn' : 'Giai đoạn'}</h2>
          <p className="text-[13px] text-slate-500">{coPipeline
            ? 'Mỗi pipeline là một bộ cột Kanban. Cột có cờ: thẻ tới đó tự sang cột đầu của pipeline kế.'
            : 'Cột Kanban của module, theo thứ tự.'} Số ngày tới hạn đặt ở tab Hạn xử lý.</p></div>
        {sua && <button onClick={() => setHop(true)} className="nut nut-chinh"><Pencil className="size-4" aria-hidden /><span className="max-sm:sr-only">Sửa giai đoạn</span></button>}
      </div>
      {nhom.map(([ten, dsN]) => (
        <div key={ten || 'tat_ca'}>
          {ten && <h3 className="border-b border-slate-100 bg-slate-50 px-5 py-2 nhan-nho">Pipeline {ten}</h3>}
          <ol className="divide-y divide-slate-100">
            {dsN.map((b) => (
              <li key={b.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 px-5 py-3 text-[13px]">
                <span className="so w-5 text-right text-slate-400">{++stt}.</span>
                <span className="min-w-0 flex-1 font-semibold">{b.ten}</span>
                {b.chuyen_sang && <Nhan mau="lam">Tới đây → {TEN_PIPELINE[b.chuyen_sang]}</Nhan>}
                <Nhan mau={MAU_LOAI[b.loai]}>{LOAI_BUOC[b.loai]}</Nhan>
                <span className="so w-24 text-right text-slate-500">{b.han_ngay == null ? 'Không hạn' : `${b.han_ngay} ngày`}</span>
              </li>))}
            {!dsN.length && <li className="px-5 py-3 text-[13px] text-slate-500">Chưa có giai đoạn.</li>}
          </ol>
        </div>
      ))}
      {hop && (coPipeline
        ? <SuaPipeline hst={hst} module={module} buoc={ds} dong={() => setHop(false)} xong={xong} />
        : <SuaModule hst={hst} module={{ ...module, buoc: ds }} dong={() => setHop(false)} xong={xong} />)}
    </div>
  );
}

/** Tab Nguồn lead: danh mục mã → tên hiển thị, bật/tắt, sắp xếp. Mã chỉ sửa được khi dòng chưa lưu (khách đang giữ mã cũ). */
export function TabNguon({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/nguon', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, k, v) => setDs(ds.map((n, j) => (j === i ? { ...n, [k]: v } : n)));
  const doiCho = (i, j) => { if (j < 0 || j >= ds.length) return; const s = [...ds]; [s[i], s[j]] = [s[j], s[i]]; setDs(s); };
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/nguon', { module_id: module.id, ds: ds.map(({ ma, ten, dang_dung }) => ({ ma, ten, dang_dung })) });
      setTb('Đã lưu danh sách nguồn.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Nguồn lead</h2>
        <p className="text-[13px] text-slate-500">Mã là giá trị lưu trên khách (facebook, zalo…); tên là chữ hiện ra. Tắt một nguồn thì không chọn được nữa, khách cũ vẫn giữ.</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có nguồn nào.{sua && ' Bấm "Thêm nguồn" để tạo.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((n, i) => (
          <li key={n.id || `moi-${i}`} className="flex flex-wrap items-center gap-2 px-5 py-2.5 text-[13px] sm:flex-nowrap">
            {sua ? (<>
              <input value={n.ma} onChange={(e) => doi(i, 'ma', e.target.value)} disabled={!!n.id} aria-label={`Mã nguồn ${i + 1}`}
                className="o-nhap !h-9 w-36 font-mono text-[13px] disabled:bg-slate-50" placeholder="tiktok" />
              <input value={n.ten} onChange={(e) => doi(i, 'ten', e.target.value)} aria-label={`Tên nguồn ${i + 1}`} className="o-nhap !h-9 flex-1 text-[13px]" placeholder="TikTok" />
              <label className="flex items-center gap-1.5 whitespace-nowrap"><input type="checkbox" checked={n.dang_dung !== false} onChange={(e) => doi(i, 'dang_dung', e.target.checked)} />Đang dùng</label>
              <button onClick={() => doiCho(i, i - 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Lên" title="Lên"><ArrowUp className="size-4" /></button>
              <button onClick={() => doiCho(i, i + 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Xuống" title="Xuống"><ArrowDown className="size-4" /></button>
              <button onClick={() => setDs(ds.filter((_, j) => j !== i))} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label="Bỏ nguồn" title="Bỏ nguồn"><X className="size-4" /></button>
            </>) : (<>
              <code className="w-36 text-slate-500">{n.ma}</code><span className="flex-1 font-semibold">{n.ten}</span>
              <Nhan mau={n.dang_dung ? 'xanh' : 'xam'}>{n.dang_dung ? 'Đang dùng' : 'Đã tắt'}</Nhan>
            </>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ma: '', ten: '', dang_dung: true }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm nguồn</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((n) => !n.ma || !n.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu nguồn</button>
          </div>
        </div>)}
    </div>
  );
}

/** Tab Hạn xử lý: mỗi giai đoạn một số ngày; thẻ vào giai đoạn mà chưa có hạn thì tự lấy hôm nay + số ngày. */
export function TabHan({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/han', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, v) => setDs(ds.map((b, j) => (j === i ? { ...b, han_ngay: v === '' ? null : Number(v) } : b)));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/han', { module_id: module.id, ds: ds.map(({ id, han_ngay }) => ({ buoc_id: id, han_ngay })) });
      setTb('Đã lưu hạn xử lý.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Hạn xử lý</h2>
        <p className="text-[13px] text-slate-500">Thẻ vào giai đoạn mà chưa có hạn sẽ được đặt hạn = hôm nay + số ngày. Để trống = không đặt. Thẻ đã có hạn giữ nguyên.</p></div>
      <ul className="divide-y divide-slate-100">
        {ds.map((b, i) => (
          <li key={b.id} className="flex items-center gap-3 px-5 py-2.5 text-[13px]">
            <span className="flex-1 font-semibold">{b.ten}</span>
            <Nhan mau={MAU_LOAI[b.loai]}>{LOAI_BUOC[b.loai]}</Nhan>
            {sua ? (
              <label className="flex items-center gap-2"><span className="sr-only">Số ngày tới hạn của {b.ten}</span>
                <input type="number" min={0} max={365} value={b.han_ngay ?? ''} onChange={(e) => doi(i, e.target.value)} placeholder="—" className="o-nhap so !h-9 !w-20 text-right text-[13px]" />
                <span className="text-slate-500">ngày</span></label>
            ) : <span className="so w-24 text-right text-slate-500">{b.han_ngay == null ? 'Không hạn' : `${b.han_ngay} ngày`}</span>}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex justify-end">
            <button onClick={luu} disabled={dangGui || ds.some((b) => b.han_ngay != null && (b.han_ngay < 0 || b.han_ngay > 365 || !Number.isInteger(b.han_ngay)))} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu hạn</button>
          </div>
        </div>)}
    </div>
  );
}
