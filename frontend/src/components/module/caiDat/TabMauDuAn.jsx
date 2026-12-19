/**
 * 649 (docs/modules/bo-mau-luoi-truc.md đợt 1): Bộ mẫu dự án theo ô luồng × chặng của trục chính.
 * Mỗi việc mẫu gắn một ô (luồng Hứa / Công nợ × một trong 10 chặng). Deal vào pipeline Deal → sinh mọi việc mẫu dạng chờ trên deal;
 * dự án tới chặng nào thì việc tới chặng đó mới có hạn, người làm. Mẫu theo công ty (+ Phân loại nếu module có trường này).
 * Chỉ quản trị hệ sinh thái sửa (SQL kiểm). Luồng Thực hiện hứa, Mua hàng: đợt sau.
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { Loader2, Pencil, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useCongTyCoModule } from '../../../lib/module';
import { CHANG10, LUONG } from '../../../lib/trucChinh';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';

const LUONG_MAU = LUONG.filter(([m]) => m === 'hua' || m === 'tien');
const VAI = [['phu_trach', 'Sale phụ trách deal'], ['ke_toan', 'Kế toán (người chốt tiền của công ty)']];
const TRONG = { tieu_de: '', mo_ta: '', han_ngay: 0, vai: 'phu_trach' };

export function TabMauDuAn({ module, sua }) {
  const ctDs = useCongTyCoModule(module.id);   // null = đang tải
  const [ct, setCt] = useState('');
  useEffect(() => { if (!ct && ctDs?.length) setCt(ctDs[0].id); }, [ct, ctDs]);
  const [phl, setPhl] = useState('');
  const [truongDs] = useDs('/cai-dat-module/truong', module.id);
  const plChon = truongDs?.find((f) => f.ten === 'Phân loại' && f.kieu === 'chon_mot')?.lua_chon || [];
  const [mau, setMau] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const [mo, setMo] = useState(null);     // { id?, luong, chang, ...mẫu }
  const [xoa, setXoa] = useState(null);
  const tai = () => { if (ct) api.get('/cai-dat-module/du-an-viec-mau', { params: { cong_ty_id: ct } }).then((r) => setMau(r.data)).catch((e) => setLoi(loiCua(e))); };
  useEffect(() => { setMau(null); tai(); }, [ct]); // eslint-disable-line react-hooks/exhaustive-deps

  async function goi(fn, xong) {
    setDang(true); setLoi(''); setTb('');
    try { await fn(); tai(); setTb(xong); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  const luu = () => {
    const body = { luong: mo.luong, chang: mo.chang, tieu_de: mo.tieu_de, mo_ta: mo.mo_ta || null, han_ngay: Number(mo.han_ngay) || 0, vai: mo.vai,
      phan_loai: (mo.id ? mo.phan_loai : phl) || null, ...(!mo.id && { cong_ty_id: ct }) };
    return goi(() => (mo.id ? api.put(`/cai-dat-module/du-an-viec-mau/${mo.id}`, body) : api.post('/cai-dat-module/du-an-viec-mau', body)), 'Đã lưu việc mẫu.')
      .then((ok) => ok && setMo(null));
  };
  const dat = (k, v) => setMo((m) => ({ ...m, [k]: v }));

  if (!ctDs) return <Cho />;
  if (!ctDs.length) return <BaoLoi>Chưa có công ty nào dùng mục này.</BaoLoi>;
  const hien = (mau || []).filter((m) => (m.phan_loai || '') === phl);
  return (
    <div className="space-y-4">
      <p className="text-[13px] text-slate-600">Việc mẫu gắn vào một ô của <b>trục chính</b> (luồng × chặng). Deal sang pipeline Deal thì mọi việc mẫu được tạo sẵn ở dạng chờ;
        dự án tới chặng nào thì việc của chặng đó mới có hạn và người làm. Có mẫu đúng Phân loại của deal thì chỉ dùng các mẫu đó, không thì dùng mẫu "Mọi loại".
        {!sua && ' Chỉ quản trị hệ sinh thái sửa được.'}</p>
      <div className="flex flex-wrap gap-3">
        <label className="block min-w-48"><span className="nhan-truong">Công ty</span>
          <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">{ctDs.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
        {plChon.length > 0 && <label className="block min-w-40"><span className="nhan-truong">Phân loại</span>
          <select value={phl} onChange={(e) => setPhl(e.target.value)} className="o-nhap">
            <option value="">Mọi loại</option>{plChon.map((x) => <option key={x} value={x}>{x}</option>)}</select></label>}
      </div>
      <BaoLoi>{loi}</BaoLoi><DaLuu tb={tb} />
      {!mau ? <Cho /> : (
        <div className="overflow-x-auto rounded-xl border border-slate-200">
          <div className="grid min-w-[60rem]" style={{ gridTemplateColumns: '8rem repeat(10, minmax(0,1fr))' }}>
            <div className="border-b border-r border-slate-200 bg-slate-50 px-2 py-2 text-[11px] font-semibold text-slate-500">Luồng \ Chặng</div>
            {CHANG10.map(([c, ten], i) => <div key={c} className="truncate border-b border-slate-200 bg-slate-50 px-1.5 py-2 text-[10.5px] font-semibold uppercase text-slate-600" title={ten}>{i + 1} · {ten}</div>)}
            {LUONG_MAU.map(([l, ten, , mauCham]) => [
              <div key={l} className="flex items-start gap-1.5 border-b border-r border-slate-200 bg-white p-2 text-[13px] font-semibold text-navy-900">
                <span className={clsx('mt-1.5 size-2 shrink-0 rounded-full', mauCham)} aria-hidden />{ten}</div>,
              ...CHANG10.map(([c, tenC]) => {
                const ds = hien.filter((m) => m.luong === l && m.chang === c);
                return (
                  <div key={`${l}:${c}`} className="space-y-1 border-b border-l border-slate-200/60 bg-white p-1">
                    {ds.map((m) => (
                      <div key={m.id} className="group rounded-md border border-slate-200 bg-slate-50 px-1.5 py-1 text-[11.5px] leading-snug">
                        <span className="line-clamp-3">{m.tieu_de}</span>
                        <span className="block text-[10.5px] text-slate-500">{m.vai === 'ke_toan' ? 'Kế toán' : 'Sale'} · {m.han_ngay} ngày</span>
                        {sua && <span className="mt-0.5 flex gap-1">
                          <button type="button" onClick={() => setMo({ ...m, mo_ta: m.mo_ta || '' })} aria-label={`Sửa việc mẫu ${m.tieu_de}`} className="cham-rong rounded p-0.5 text-slate-400 hover:bg-white hover:text-slate-700"><Pencil className="size-3" aria-hidden /></button>
                          <button type="button" onClick={() => setXoa(m)} aria-label={`Xoá việc mẫu ${m.tieu_de}`} className="rounded p-0.5 text-slate-400 hover:bg-white hover:text-rose-600"><Trash2 className="size-3" aria-hidden /></button></span>}
                      </div>))}
                    {sua && <button type="button" onClick={() => setMo({ ...TRONG, luong: l, chang: c })} aria-label={`Thêm việc mẫu ${ten} · ${tenC}`}
                      className="flex w-full items-center justify-center rounded-md border border-dashed border-slate-200 py-1 text-slate-400 hover:border-slate-400 hover:text-slate-700"><Plus className="size-3.5" aria-hidden /></button>}
                  </div>);
              }),
            ])}
          </div>
        </div>)}

      {mo && (
        <HopThoai tieuDe={mo.id ? 'Sửa việc mẫu' : 'Thêm việc mẫu'} dong={() => setMo(null)}
          moTa={`${LUONG_MAU.find(([m]) => m === mo.luong)?.[1]} · ${CHANG10.find(([m]) => m === mo.chang)?.[1]}${(mo.id ? mo.phan_loai : phl) ? ` · ${mo.id ? mo.phan_loai : phl}` : ''}`}
          chan={<><button onClick={() => setMo(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={luu} disabled={dang || !mo.tieu_de.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button></>}>
          <div className="space-y-3">
            <label className="block"><span className="nhan-truong">Tên việc <span className="text-rose-600">*</span></span>
              <input value={mo.tieu_de} onChange={(e) => dat('tieu_de', e.target.value)} maxLength={300} className="o-nhap" /></label>
            <label className="block"><span className="nhan-truong">Mô tả</span>
              <textarea value={mo.mo_ta} onChange={(e) => dat('mo_ta', e.target.value)} maxLength={2000} rows={3} className="o-nhap !h-auto py-2" /></label>
            <div className="grid grid-cols-2 gap-3">
              <label className="block"><span className="nhan-truong">Chặng</span>
                <select value={mo.chang} onChange={(e) => dat('chang', e.target.value)} className="o-nhap">{CHANG10.map(([c, t], i) => <option key={c} value={c}>{i + 1} · {t}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Luồng</span>
                <select value={mo.luong} onChange={(e) => dat('luong', e.target.value)} className="o-nhap">{LUONG_MAU.map(([m, t]) => <option key={m} value={m}>{t}</option>)}</select></label>
              <label className="block"><span className="nhan-truong">Hạn (ngày kể từ lúc tới chặng)</span>
                <input type="number" min={0} max={365} value={mo.han_ngay} onChange={(e) => dat('han_ngay', e.target.value)} className="o-nhap so" /></label>
              <label className="block"><span className="nhan-truong">Ai làm</span>
                <select value={mo.vai} onChange={(e) => dat('vai', e.target.value)} className="o-nhap">{VAI.map(([m, t]) => <option key={m} value={m}>{t}</option>)}</select></label>
            </div>
            <BaoLoi>{loi}</BaoLoi>
          </div>
        </HopThoai>)}
      {xoa && (
        <HopThoai tieuDe="Xoá việc mẫu" dong={() => setXoa(null)} moTa={xoa.tieu_de}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={() => goi(() => api.delete(`/cai-dat-module/du-an-viec-mau/${xoa.id}`), 'Đã xoá việc mẫu.').then((ok) => ok && setXoa(null))} disabled={dang} className="nut nut-huy">
              {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Việc đã tạo trên các deal giữ nguyên; việc còn chờ chặng sẽ không tự mở nữa.</p>
        </HopThoai>)}
    </div>
  );
}
