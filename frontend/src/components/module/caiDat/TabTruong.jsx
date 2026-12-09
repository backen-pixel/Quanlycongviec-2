import { useState } from 'react';
import { ArrowDown, ArrowUp, Loader2, Plus, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { KIEU_TRUONG } from '../KhoiTruong';
import { Cho, DaLuu, useDs } from './TabCaiDat';

const coLuaChon = (k) => k === 'chon_mot' || k === 'chon_nhieu';
// shortcut: lựa chọn gõ cách nhau bằng dấu phẩy nên một lựa chọn không chứa được dấu phẩy — đổi sang ô từng dòng nếu cần
const tach = (s) => [...new Set(s.split(',').map((x) => x.trim()).filter(Boolean))];

/** Nút lên / xuống / bỏ của một dòng danh sách cài đặt. */
export function NutDong({ i, ds, setDs, ten }) {
  const doiCho = (j) => { if (j < 0 || j >= ds.length) return; const s = [...ds]; [s[i], s[j]] = [s[j], s[i]]; setDs(s); };
  return (<>
    <button type="button" onClick={() => doiCho(i - 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Lên" title="Lên"><ArrowUp className="size-4" /></button>
    <button type="button" onClick={() => doiCho(i + 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Xuống" title="Xuống"><ArrowDown className="size-4" /></button>
    <button type="button" onClick={() => setDs(ds.filter((_, j) => j !== i))} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Bỏ ${ten}`} title={`Bỏ ${ten}`}><X className="size-4" /></button>
  </>);
}

/** Tab Trường: trường tự thêm của thẻ (thay loại lead, người giới thiệu của QLCV1). Kiểu chỉ chọn khi tạo; trường đã lưu giữ kiểu. */
export function TabTruong({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/truong', module.id);
  const laBH = module.ma === 'crm' || module.ma === 'marketing';
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, x) => setDs(ds.map((t, j) => (j === i ? { ...t, ...x } : t)));
  const chuLc = (t) => t.lc_chu ?? t.lua_chon.join(', ');
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/truong', { module_id: module.id, ds: ds.map((t) => ({
        ...(t.id ? { id: t.id } : { kieu: t.kieu }), ten: t.ten, bat_buoc: !!t.bat_buoc,
        ...(coLuaChon(t.kieu) && { lua_chon: tach(chuLc(t)) }) })) });
      setTb('Đã lưu danh sách trường.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Trường thông tin</h2>
        <p className="text-[13px] text-slate-500">Ô thông tin thêm của mỗi thẻ ({laBH ? 'loại lead, người giới thiệu' : 'loại việc, nơi thực hiện'}…). Trường bắt buộc phải điền khi tạo thẻ.
          Bỏ một trường thì thẻ không hiện trường đó nữa.</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có trường nào.{sua && ' Bấm "Thêm trường" để tạo.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((t, i) => (
          <li key={t.id || `moi-${i}`} className="space-y-2 px-5 py-2.5 text-[13px]">
            {sua ? (<>
              <div className="flex flex-wrap items-center gap-2 sm:flex-nowrap">
                <input value={t.ten} onChange={(e) => doi(i, { ten: e.target.value })} maxLength={60} aria-label={`Tên trường ${i + 1}`} className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" placeholder={laBH ? 'Loại lead' : 'Loại việc'} />
                <select value={t.kieu} onChange={(e) => doi(i, { kieu: e.target.value })} disabled={!!t.id} aria-label={`Kiểu trường ${i + 1}`}
                  title={t.id ? 'Trường đã lưu không đổi kiểu' : undefined} className="o-nhap !h-9 !w-32 text-[13px] disabled:cursor-not-allowed disabled:bg-slate-100 disabled:text-slate-500">
                  {Object.entries(KIEU_TRUONG).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>
                <label className="flex items-center gap-1.5 whitespace-nowrap"><input type="checkbox" checked={!!t.bat_buoc} onChange={(e) => doi(i, { bat_buoc: e.target.checked })} />Bắt buộc</label>
                <NutDong i={i} ds={ds} setDs={setDs} ten={t.ten || 'trường'} />
              </div>
              {coLuaChon(t.kieu) && <input value={chuLc(t)} onChange={(e) => doi(i, { lc_chu: e.target.value })} aria-label={`Lựa chọn của ${t.ten || 'trường'}`}
                className="o-nhap !h-9 text-[13px]" placeholder="Các lựa chọn, cách nhau bằng dấu phẩy: Khách lẻ, Đại lý, Công trình" />}
            </>) : (
              <div className="flex flex-wrap items-center gap-2">
                <span className="flex-1 font-semibold">{t.ten}</span>
                {t.lua_chon.length > 0 && <span className="text-slate-500">{t.lua_chon.join(', ')}</span>}
                {t.bat_buoc && <Nhan mau="vang">Bắt buộc</Nhan>}
                <Nhan>{KIEU_TRUONG[t.kieu]}</Nhan>
              </div>
            )}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ten: '', kieu: 'chu', lua_chon: [], bat_buoc: false }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm trường</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((t) => !t.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu trường</button>
          </div>
        </div>)}
    </div>
  );
}
