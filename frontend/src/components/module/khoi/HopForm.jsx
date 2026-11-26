/** Form điền trên việc (242, như "Phiếu khảo sát" / show_fill_form QLCV1).
 *  HopForm: hộp điền câu trả lời, nhóm theo "nhom", lưu nháp hoặc lưu và đánh dấu xong (máy chủ chặn xong khi còn trường bắt buộc trống).
 *  TomTatForm: tóm tắt câu trả lời gọn trong phần mở rộng của việc. SoanForm: trình soạn trường trong hộp sửa mẫu việc.
 *  Giá trị: chu / doan / ngay → chuỗi · so → số · mot_lua_chon → { chon, khac } · nhieu_lua_chon → { chon: [], khac } · tep → [id tệp gắn việc]. */
import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { ArrowDown, ArrowUp, Check, ClipboardList, FileText, Loader2, Plus, Trash2, Upload, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import ONgay from '../../ONgay';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { kyLink, taiTepThe } from './KhoiTep';

export const KIEU_TRUONG = [['chu', 'Chữ ngắn'], ['doan', 'Đoạn văn'], ['so', 'Số'], ['ngay', 'Ngày'], ['mot_lua_chon', 'Chọn một'],
  ['nhieu_lua_chon', 'Chọn nhiều'], ['tep', 'Tệp / ảnh']];
const LUA_CHON = ['mot_lua_chon', 'nhieu_lua_chon'];
const maMoi = (dau) => `${dau}${Math.random().toString(36).slice(2, 8)}`;

/** Trống theo cùng luật với luu_viec_ban_ghi 242. */
export function trong(g) {
  if (g === null || g === undefined) return true;
  if (typeof g === 'string') return !g.trim();
  if (Array.isArray(g)) return !g.length;
  if (typeof g === 'object') return !(g.khac || '').trim() && (g.chon === null || g.chon === undefined || g.chon === '' || (Array.isArray(g.chon) && !g.chon.length));
  return false;
}
/** Trường bắt buộc còn trống. */
export const thieuBatBuoc = (form, dl) => (form?.truong || []).filter((f) => f.bat_buoc && trong(dl?.[f.id]));
export const daDien = (v) => !!v.form && (v.form.truong || []).some((f) => !trong(v.form_du_lieu?.[f.id]));
export const chuNut = (form) => (/^điền/i.test(form.nut) ? form.nut : `Điền ${form.nut.charAt(0).toLowerCase()}${form.nut.slice(1)}`);

/** Tải tệp lên việc rồi lấy id tệp mới (so danh sách trước / sau — taiTepThe không trả id).
 *  shortcut: ai khác tải tệp vào cùng việc đúng lúc đó cũng bị tính là tệp mới; đổi khi taiTepThe trả id. */
export async function taiTepLayId(id, viecId, files) {
  const truoc = new Set((await api.get(`/ban-ghi/${id}/tep`)).data.map((t) => t.id));
  let loi = '';
  for (const f of files) { const l = await taiTepThe(id, f, { viec_id: viecId }); if (l) loi = l; }
  const sau = (await api.get(`/ban-ghi/${id}/tep`)).data;
  return { ids: sau.filter((t) => t.viec_id === viecId && !truoc.has(t.id)).map((t) => t.id), loi, ds: sau };
}

/** Câu trả lời một trường thành chữ. */
function chuTraLoi(f, g, tenTep) {
  if (trong(g)) return '';
  if (f.kieu === 'ngay') return ngayVN(g);
  if (f.kieu === 'so') return String(g).replace('.', ',');
  if (f.kieu === 'tep') return tenTep ? g.map((x) => tenTep[x] || 'Tệp đã xoá').join(', ') : `${g.length} tệp`;
  if (LUA_CHON.includes(f.kieu)) {
    const ten = (id) => f.lua_chon?.find((o) => o.id === id)?.nhan || id;
    const chon = [].concat(g.chon ?? []).filter(Boolean).map((id) => (f.lua_chon?.find((o) => o.id === id)?.khac && g.khac ? `${ten(id)}: ${g.khac}` : ten(id)));
    return chon.join(', ') || g.khac || '';
  }
  return String(g);
}

const nhomTruong = (form) => {
  const m = new Map();
  form.truong.forEach((f) => { const k = f.nhom || ''; if (!m.has(k)) m.set(k, []); m.get(k).push(f); });
  return [...m.entries()];
};

/** Tóm tắt câu trả lời (chỉ trường đã điền). */
export function TomTatForm({ v }) {
  const dl = v.form_du_lieu || {};
  const co = v.form.truong.filter((f) => !trong(dl[f.id]));
  const thieu = thieuBatBuoc(v.form, dl);
  return (
    <div className="space-y-1.5">
      {co.length > 0 && (
        <dl className="grid gap-x-4 gap-y-1 text-[13px] sm:grid-cols-2">
          {co.map((f) => (
            <div key={f.id} className="min-w-0">
              <dt className="text-xs text-slate-500">{f.nhan}</dt>
              <dd className="break-words text-slate-900">{chuTraLoi(f, dl[f.id])}</dd>
            </div>))}
        </dl>)}
      {thieu.length > 0 && <p className="text-xs text-amber-700">Còn trống: {thieu.map((f) => f.nhan).join(', ')}</p>}
    </div>
  );
}

/** Hộp điền form. dong(); daLuu() sau khi lưu (khối cha tải lại). */
export function HopForm({ id, v, duocSua, dong, daLuu }) {
  const [gt, setGt] = useState(() => ({ ...(v.form_du_lieu || {}) }));
  const [dang, setDang] = useState('');   // 'nhap' | 'xong' | id trường đang tải tệp
  const [loi, setLoi] = useState('');
  const [tep, setTep] = useState({});     // id tệp → { ten, url }
  const oTep = useRef(null);
  const tepCho = useRef(null);
  const coTruongTep = v.form.truong.some((f) => f.kieu === 'tep');

  const napTep = async (ds) => {
    const cua = ds.filter((t) => t.viec_id === v.id);
    const l = await kyLink(cua);
    setTep(Object.fromEntries(cua.map((t) => [t.id, { ten: t.ten, url: l[t.duong] }])));
  };
  useEffect(() => {
    if (coTruongTep) api.get(`/ban-ghi/${id}/tep`).then((r) => napTep(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [id, v.id, coTruongTep]); // eslint-disable-line react-hooks/exhaustive-deps

  const dat = (k, x) => setGt((g) => ({ ...g, [k]: x }));
  async function taiLen(files) {
    const f = tepCho.current;
    if (!f || !files.length) return;
    setDang(f.id); setLoi('');
    try {
      const kq = await taiTepLayId(id, v.id, files);
      if (kq.loi) setLoi(kq.loi);
      await napTep(kq.ds);
      setGt((g) => ({ ...g, [f.id]: [...(g[f.id] || []), ...kq.ids] }));
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(''); }
  }
  async function luu(xong) {
    setDang(xong ? 'xong' : 'nhap'); setLoi('');
    let daLuuNhap = false;
    try {
      // lưu câu trả lời trước, rồi mới tích xong: bị chặn (thiếu trường bắt buộc / minh chứng) thì nháp vẫn còn
      await api.patch(`/ban-ghi/${id}/viec/${v.id}`, { form_du_lieu: gt });
      daLuuNhap = true;
      if (xong) await api.patch(`/ban-ghi/${id}/viec/${v.id}`, { xong: true });
      daLuu(); dong();
    } catch (e) {
      setLoi(daLuuNhap ? `Đã lưu nháp. ${loiCua(e)}` : loiCua(e));
      if (daLuuNhap) daLuu();
    } finally { setDang(''); }
  }

  const o = (f) => {
    const g = gt[f.id];
    const nhan = `${f.nhan}${f.bat_buoc ? ' *' : ''}`;
    if (f.kieu === 'doan') return <textarea value={g || ''} onChange={(e) => dat(f.id, e.target.value)} rows={3} maxLength={5000} aria-label={nhan} className="o-nhap !h-auto py-2" />;
    if (f.kieu === 'so') return <input type="number" step="any" value={g ?? ''} onChange={(e) => dat(f.id, e.target.value === '' ? null : Number(e.target.value))} aria-label={nhan} className="o-nhap so" />;
    if (f.kieu === 'ngay') return <ONgay value={g || ''} onChange={(e) => dat(f.id, e.target.value || null)} aria-label={nhan} className="o-nhap" />;
    if (LUA_CHON.includes(f.kieu)) {
      const nhieu = f.kieu === 'nhieu_lua_chon';
      const chon = [].concat(g?.chon ?? []);
      const coKhac = f.lua_chon.some((x) => x.khac && chon.includes(x.id));
      const doi = (oid, bat) => {
        const moi = nhieu ? (bat ? [...chon, oid] : chon.filter((x) => x !== oid)) : (bat ? oid : null);
        dat(f.id, { chon: moi, ...(g?.khac && { khac: g.khac }) });
      };
      return (
        <div className="space-y-2">
          <div className="flex flex-wrap gap-1.5" role={nhieu ? 'group' : 'radiogroup'} aria-label={nhan}>
            {f.lua_chon.map((x) => {
              const bat = chon.includes(x.id);
              return (
                <button key={x.id} type="button" role={nhieu ? 'checkbox' : 'radio'} aria-checked={bat} onClick={() => doi(x.id, !bat)}
                  className={clsx('flex h-9 items-center gap-1.5 rounded-lg border px-3 text-[13px] font-medium transition',
                    bat ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-700 hover:border-slate-300')}>
                  {bat && <Check className="size-4" aria-hidden />}{x.nhan}</button>);
            })}
          </div>
          {coKhac && <input value={g?.khac || ''} onChange={(e) => dat(f.id, { chon: nhieu ? chon : chon[0] ?? null, khac: e.target.value })} maxLength={500}
            placeholder="Ghi rõ" aria-label={`${f.nhan}: ghi rõ lựa chọn khác`} className="o-nhap" />}
        </div>);
    }
    if (f.kieu === 'tep') {
      const ds = g || [];
      return (
        <div className="space-y-1">
          {ds.length > 0 && (
            <ul className="space-y-1">
              {ds.map((tid) => (
                <li key={tid} className="flex items-center gap-2 text-[13px]">
                  <FileText className="size-4 shrink-0 text-accent-600" aria-hidden />
                  {tep[tid] ? <a href={tep[tid].url} target="_blank" rel="noreferrer" className="min-w-0 flex-1 truncate font-medium text-navy-900 hover:underline">{tep[tid].ten}</a>
                    : <span className="min-w-0 flex-1 truncate text-slate-500">Tệp đã xoá</span>}
                  {duocSua && <button type="button" onClick={() => dat(f.id, ds.filter((x) => x !== tid))} className="rounded p-1.5 text-slate-500 hover:text-rose-600"
                    aria-label={`Bỏ tệp khỏi ${f.nhan}`} title="Bỏ khỏi câu trả lời (tệp vẫn ở việc)"><X className="size-4" /></button>}
                </li>))}
            </ul>)}
          {duocSua && <button type="button" onClick={() => { tepCho.current = f; oTep.current.click(); }} disabled={!!dang} className="nut nut-phu !h-9 text-[13px]">
            {dang === f.id ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Upload className="size-4" aria-hidden />}Tải tệp</button>}
        </div>);
    }
    return <input value={g || ''} onChange={(e) => dat(f.id, e.target.value)} maxLength={1000} aria-label={nhan} className="o-nhap" />;
  };

  return (
    // Esc chỉ đóng hộp này, không đóng hộp / ngăn phía sau
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={v.form.tieu_de} moTa={v.tieu_de} rong="max-w-2xl" dong={dong}
        chan={duocSua ? <>
          <button onClick={dong} className="nut nut-phu">Huỷ</button>
          <button onClick={() => luu(false)} disabled={!!dang} className={clsx('nut', v.xong ? 'nut-chinh' : 'nut-phu')}>
            {dang === 'nhap' && <Loader2 className="size-4 animate-spin" aria-hidden />}{v.xong ? 'Lưu' : 'Lưu nháp'}</button>
          {!v.xong && <button onClick={() => luu(true)} disabled={!!dang} className="nut nut-chinh">
            {dang === 'xong' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Check className="size-4" aria-hidden />}Lưu và xong việc</button>}
        </> : <button onClick={dong} className="nut nut-phu">Đóng</button>}>
        <fieldset disabled={!duocSua} className="space-y-5">
          {!duocSua && <p className="text-[13px] text-slate-500">Cần quyền sửa thẻ để điền form này.</p>}
          {nhomTruong(v.form).map(([nhom, ds]) => (
            <section key={nhom} className="space-y-3">
              {nhom && <h3 className="nhan-nho border-b border-slate-100 pb-1 text-slate-500">{nhom}</h3>}
              {ds.map((f) => (
                <div key={f.id}>
                  <span className="nhan-truong">{f.nhan}{f.bat_buoc && ' *'}</span>
                  {o(f)}
                  {f.goi_y && <span className="mt-1 block text-xs text-slate-500">{f.goi_y}</span>}
                </div>))}
            </section>))}
        </fieldset>
        <div className="mt-4"><BaoLoi>{loi}</BaoLoi></div>
        <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiLen(f); }} />
      </HopThoai>
    </div>
  );
}

/** Trình soạn form của mẫu việc: thêm / xoá / lên xuống trường, kiểu, nhãn, bắt buộc, nhóm, gợi ý, lựa chọn. form null = không có form. */
export function SoanForm({ form, doi }) {
  if (!form) {
    return (
      <div className="flex flex-wrap items-center gap-2">
        <span className="min-w-0 flex-1 text-[13px] text-slate-500">Chưa có form. Thêm form khi người làm cần điền phiếu (vd: phiếu khảo sát).</span>
        <button type="button" onClick={() => doi({ tieu_de: 'Phiếu khảo sát', nut: '', truong: [{ id: maMoi('t'), kieu: 'chu', nhan: '', bat_buoc: false }] })}
          className="nut nut-phu !h-9 text-[13px]"><ClipboardList className="size-4" aria-hidden />Thêm form</button>
      </div>);
  }
  const ds = form.truong;
  const datTruong = (i, khac) => doi({ ...form, truong: ds.map((f, j) => (j === i ? { ...f, ...khac } : f)) });
  const dich = (i, h) => { const m = [...ds]; [m[i], m[i + h]] = [m[i + h], m[i]]; doi({ ...form, truong: m }); };
  return (
    <div className="space-y-2">
      <div className="grid gap-2 sm:grid-cols-2">
        <label className="block"><span className="nhan-truong">Tên form</span>
          <input value={form.tieu_de || ''} onChange={(e) => doi({ ...form, tieu_de: e.target.value })} maxLength={200} className="o-nhap !h-9 text-[13px]" /></label>
        <label className="block"><span className="nhan-truong">Chữ trên nút</span>
          <input value={form.nut || ''} onChange={(e) => doi({ ...form, nut: e.target.value })} maxLength={60} placeholder="Bỏ trống = tên form" className="o-nhap !h-9 text-[13px]" /></label>
      </div>
      <ol className="space-y-2">
        {ds.map((f, i) => (
          <li key={f.id} className="space-y-1.5 rounded-lg border border-slate-200 p-2">
            <div className="flex flex-wrap items-center gap-1.5">
              <span className="so w-5 text-center text-xs text-slate-500">{i + 1}</span>
              <input value={f.nhan} onChange={(e) => datTruong(i, { nhan: e.target.value })} maxLength={300} placeholder="Nhãn trường *" aria-label={`Nhãn trường ${i + 1}`}
                className="o-nhap !h-9 min-w-0 flex-1 text-[13px]" />
              <select value={f.kieu} onChange={(e) => datTruong(i, { kieu: e.target.value, ...(LUA_CHON.includes(e.target.value) && !f.lua_chon?.length && { lua_chon: [] }) })}
                aria-label={`Kiểu trường ${i + 1}`} className="o-nhap !h-9 !w-auto text-[13px]">
                {KIEU_TRUONG.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
              <label className="flex h-9 items-center gap-1.5 text-[13px]"><input type="checkbox" checked={!!f.bat_buoc} onChange={(e) => datTruong(i, { bat_buoc: e.target.checked })} className="size-4 accent-accent-600" />Bắt buộc</label>
              <button type="button" onClick={() => dich(i, -1)} disabled={!i} className="rounded p-1.5 text-slate-500 hover:bg-slate-100 disabled:opacity-40" aria-label={`Dời trường ${i + 1} lên`} title="Lên"><ArrowUp className="size-4" /></button>
              <button type="button" onClick={() => dich(i, 1)} disabled={i === ds.length - 1} className="rounded p-1.5 text-slate-500 hover:bg-slate-100 disabled:opacity-40" aria-label={`Dời trường ${i + 1} xuống`} title="Xuống"><ArrowDown className="size-4" /></button>
              <button type="button" onClick={() => doi({ ...form, truong: ds.filter((_, j) => j !== i) })} className="rounded p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600"
                aria-label={`Xoá trường ${i + 1}`} title="Xoá trường"><Trash2 className="size-4" /></button>
            </div>
            <div className="grid gap-1.5 pl-6 sm:grid-cols-[160px_minmax(0,1fr)]">
              <input value={f.nhom || ''} onChange={(e) => datTruong(i, { nhom: e.target.value })} maxLength={100} placeholder="Nhóm (vd: A. Công trình)" aria-label={`Nhóm của trường ${i + 1}`} className="o-nhap !h-8 text-[13px]" />
              <input value={f.goi_y || ''} onChange={(e) => datTruong(i, { goi_y: e.target.value })} maxLength={500} placeholder="Gợi ý dưới ô (không bắt buộc)" aria-label={`Gợi ý của trường ${i + 1}`} className="o-nhap !h-8 text-[13px]" />
            </div>
            {LUA_CHON.includes(f.kieu) && (
              <div className="flex flex-wrap items-center gap-1.5 pl-6">
                {(f.lua_chon || []).map((o) => (
                  <span key={o.id} className="flex h-8 items-center gap-1 rounded-full border border-slate-200 bg-white pl-3 pr-1 text-[13px]">{o.nhan}{o.khac && <span className="text-xs text-slate-500">(ghi rõ)</span>}
                    <button type="button" onClick={() => datTruong(i, { lua_chon: f.lua_chon.filter((x) => x.id !== o.id) })} className="rounded-full p-1 text-slate-500 hover:text-rose-600"
                      aria-label={`Bỏ lựa chọn ${o.nhan}`} title="Bỏ"><X className="size-3.5" /></button></span>))}
                <input placeholder="+ Lựa chọn, Enter" maxLength={200} aria-label={`Thêm lựa chọn cho trường ${i + 1}`} className="o-nhap !h-8 !w-40 text-[13px]"
                  onKeyDown={(e) => {
                    if (e.key !== 'Enter') return;
                    e.preventDefault();
                    const t = e.target.value.trim();
                    if (t && (f.lua_chon || []).length < 50) { datTruong(i, { lua_chon: [...(f.lua_chon || []), { id: maMoi('c'), nhan: t }] }); e.target.value = ''; }
                  }} />
                {!(f.lua_chon || []).some((o) => o.khac) && (
                  <button type="button" onClick={() => datTruong(i, { lua_chon: [...(f.lua_chon || []), { id: 'khac', nhan: 'Khác', khac: true }] })}
                    className="text-xs font-semibold text-accent-700 hover:underline">+ "Khác" có ô ghi rõ</button>)}
              </div>)}
          </li>))}
      </ol>
      <div className="flex flex-wrap items-center gap-2">
        {ds.length < 60 && <button type="button" onClick={() => doi({ ...form, truong: [...ds, { id: maMoi('t'), kieu: 'chu', nhan: '', bat_buoc: false }] })}
          className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Thêm trường</button>}
        <button type="button" onClick={() => doi(null)} className="ml-auto text-xs font-semibold text-rose-600 hover:underline">Bỏ form</button>
      </div>
      <p className="text-xs text-slate-500">Đổi nhãn không mất câu trả lời đã điền; xoá trường thì câu trả lời của trường đó không còn hiện. Tối đa 60 trường.</p>
    </div>
  );
}
