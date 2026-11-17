import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import clsx from 'clsx';
import { ArrowLeft, Building2, Check, CheckCheck, FileText, Info, Loader2, Paperclip, Pin, Send, Users, X } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { useAuth } from '../../lib/auth';
import { layClient, useChat, xemTruoc } from '../../lib/chat';
import { linkTep, taiLen, TOI_DA } from '../../lib/chatTep';
import { chuCaiDau } from '../../lib/dinhDang';
import { ChuCai } from '../HuyHieu';
import TinNhan from './TinNhan';
import ThongTinHoiThoai from './ThongTinHoiThoai';
import ChuyenTiep from './ChuyenTiep';

function nhanNgay(s) {
  const d = new Date(s); const h = new Date(); const hq = new Date(h); hq.setDate(h.getDate() - 1);
  if (d.toDateString() === h.toDateString()) return 'Hôm nay';
  if (d.toDateString() === hq.toDateString()) return 'Hôm qua';
  return d.toLocaleDateString('vi-VN', { weekday: 'long', day: '2-digit', month: '2-digit', year: d.getFullYear() === h.getFullYear() ? undefined : 'numeric' });
}
const boDau = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').toLowerCase();

export function AnhDaiDien({ h, online, co = 'nho' }) {
  return (
    <span className="relative shrink-0">
      {h.loai === 'truc_tiep' ? <ChuCai chu={chuCaiDau(h.ten)} co={co} />
        : <span className={clsx('flex size-9 items-center justify-center rounded-full', h.loai === 'phong_ban' ? 'bg-emerald-100 text-emerald-700' : 'bg-violet-100 text-violet-700')}>
            {h.loai === 'phong_ban' ? <Building2 className="size-4" aria-hidden /> : <Users className="size-4" aria-hidden />}</span>}
      {online && <span className="absolute -bottom-0.5 -right-0.5 size-3 rounded-full border-2 border-white bg-emerald-500" aria-label="Đang hoạt động" />}
    </span>
  );
}

export default function CuocTroChuyen({ id, quayLai }) {
  const { ds, online, toiId, nghe, daDoc, taiDs } = useChat();
  const { toi } = useAuth();
  const tenToi = toi.nhan_vien.ho_ten;
  const h = ds?.find((x) => x.id === id);
  const [tin, setTin] = useState(null);   // cũ → mới
  const [het, setHet] = useState(false);
  const [info, setInfo] = useState(null);
  const [man, setMan] = useState('chat');
  const [noiDung, setNoiDung] = useState('');
  const [traLoi, setTraLoi] = useState(null);
  const [tepCho, setTepCho] = useState([]);   // [{ khoa, file, xem, ket, loi }]
  const [goiY, setGoiY] = useState(null);     // chuỗi đang gõ sau "@"
  const [chon, setChon] = useState(null);
  const [chuyenTiep, setChuyenTiep] = useState(null);
  const [urls, setUrls] = useState({});
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const [dangGo, setDangGo] = useState({});
  const [keoTha, setKeoTha] = useState(false);
  const [sang, setSang] = useState(null);
  const cuon = useRef(null); const giuDay = useRef(true); const kenhGo = useRef(null); const lanGo = useRef(0);
  const oNhap = useRef(null); const oTep = useRef(null);

  const taiInfo = useCallback(() => api.get(`/chat/${id}/thong-tin`).then((r) => setInfo(r.data)).catch(() => {}), [id]);
  useEffect(() => {
    setTin(null); setHet(false); setLoi(''); setMan('chat'); setTraLoi(null); setTepCho([]); setInfo(null);
    api.get(`/chat/${id}/tin`).then((r) => { setTin(r.data.reverse()); setHet(r.data.length < 40); }).catch((e) => setLoi(loiCua(e)));
    taiInfo(); daDoc(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id]);
  useEffect(() => nghe((t, loai) => {
    if (loai === 'hoi_thoai') { if (t.hoi_thoai_id === id) taiInfo(); return; }
    if (t.hoi_thoai_id !== id) return;
    if (loai === 'moi') {
      setTin((x) => (x && !x.some((y) => y.id === t.id) ? [...x, t] : x));
      setDangGo((g) => { const c = { ...g }; delete c[t.nguoi_gui]; return c; });
    } else {
      setTin((x) => x?.map((y) => (y.id === t.id ? t : y)));
      setInfo((i) => (i && i.ghim.some((g) => g.id === t.id) ? (taiInfo(), i) : i));
    }
  }), [id, nghe, taiInfo]);

  // link xem tệp (có hạn) cho mọi tệp đang hiện
  useEffect(() => {
    const duongs = (tin || []).flatMap((t) => (t.tep || []).map((x) => x.duong)).filter((d) => !urls[d]);
    if (duongs.length) linkTep(duongs).then((m) => setUrls((u) => ({ ...u, ...m }))).catch(() => {});
  }, [tin]); // eslint-disable-line react-hooks/exhaustive-deps

  // "đang soạn": kênh hoi_thoai:<id> (chỉ thành viên vào được — kiểm trong DB)
  useEffect(() => {
    let sb; let kenh; let huy = false;
    layClient().then((c) => {
      if (huy) return;
      sb = c;
      kenh = sb.channel(`hoi_thoai:${id}`, { config: { private: true } })
        .on('broadcast', { event: 'go' }, ({ payload }) => {
          if (payload.nv === toiId) return;
          setDangGo((g) => ({ ...g, [payload.nv]: { ten: payload.ten, den: Date.now() + 4000 } }));
        }).subscribe();
      kenhGo.current = kenh;
    });
    const dem = setInterval(() => setDangGo((g) => { const c = Object.fromEntries(Object.entries(g).filter(([, v]) => v.den > Date.now())); return Object.keys(c).length === Object.keys(g).length ? g : c; }), 1000);
    return () => { huy = true; clearInterval(dem); kenhGo.current = null; if (sb && kenh) sb.removeChannel(kenh); };
  }, [id, toiId]);

  useLayoutEffect(() => { if (giuDay.current && cuon.current) cuon.current.scrollTop = cuon.current.scrollHeight; }, [tin, dangGo, tepCho.length, traLoi]);
  useEffect(() => () => tepCho.forEach((x) => x.xem && URL.revokeObjectURL(x.xem)), []); // eslint-disable-line react-hooks/exhaustive-deps

  async function taiCu() {
    const el = cuon.current; const truocCao = el.scrollHeight;
    const { data } = await api.get(`/chat/${id}/tin`, { params: { truoc: tin[0].tao_luc } });
    setHet(data.length < 40); giuDay.current = false;
    setTin((x) => [...data.reverse(), ...x]);
    requestAnimationFrame(() => { el.scrollTop = el.scrollHeight - truocCao; });
    return data;
  }
  // tới một tin (trích dẫn, ghim, kết quả tìm): chưa tải thì tải thêm tin cũ (tối đa 10 lượt)
  async function cuonDen(tinId) {
    setMan('chat');
    for (let i = 0; i < 10 && !document.getElementById(`tin-${tinId}`); i += 1) {
      // eslint-disable-next-line no-await-in-loop
      const them = await taiCu().catch(() => []);
      if (!them.length) break;
      // eslint-disable-next-line no-await-in-loop
      await new Promise((r) => requestAnimationFrame(r));
    }
    const el = document.getElementById(`tin-${tinId}`);
    if (el) { giuDay.current = false; el.scrollIntoView({ block: 'center', behavior: 'smooth' }); setSang(tinId); setTimeout(() => setSang(null), 1600); }
  }

  function themTep(files) {
    const moi = [...files].map((file) => ({ khoa: crypto.randomUUID(), file, xem: file.type.startsWith('image/') ? URL.createObjectURL(file) : null, ket: null, loi: '' }));
    const quaCo = moi.filter((x) => x.file.size > TOI_DA);
    if (quaCo.length) setLoi(`Tệp tối đa 20 MB: ${quaCo.map((x) => x.file.name).join(', ')}`);
    const hop = moi.filter((x) => x.file.size <= TOI_DA).slice(0, 10 - tepCho.length);
    setTepCho((x) => [...x, ...hop]);
    hop.forEach((x) => taiLen(id, x.file)
      .then((ket) => setTepCho((ds2) => ds2.map((y) => (y.khoa === x.khoa ? { ...y, ket } : y))))
      .catch((e) => setTepCho((ds2) => ds2.map((y) => (y.khoa === x.khoa ? { ...y, loi: e.message } : y)))));
  }
  const boTep = (khoa) => setTepCho((x) => x.filter((y) => { if (y.khoa === khoa && y.xem) URL.revokeObjectURL(y.xem); return y.khoa !== khoa; }));

  const thanhVienKhac = (info?.thanh_vien || []).filter((m) => m.id !== toiId);
  const goiYDs = goiY === null ? [] : thanhVienKhac.filter((m) => boDau(m.ho_ten).includes(boDau(goiY))).slice(0, 6);
  function doiNoiDung(v, viTri) {
    setNoiDung(v);
    const truoc = v.slice(0, viTri ?? v.length);
    const m = h?.loai !== 'truc_tiep' && truoc.match(/(?:^|\s)@([^\s@]{0,30})$/);
    setGoiY(m ? m[1] : null);
    if (v && kenhGo.current && Date.now() - lanGo.current > 2500) {
      lanGo.current = Date.now();
      kenhGo.current.send({ type: 'broadcast', event: 'go', payload: { nv: toiId, ten: tenToi } });
    }
  }
  function chonNhac(m) {
    const el = oNhap.current; const viTri = el.selectionStart;
    const truoc = noiDung.slice(0, viTri).replace(/@([^\s@]{0,30})$/, `@${m.ho_ten} `);
    setNoiDung(truoc + noiDung.slice(viTri)); setGoiY(null);
    requestAnimationFrame(() => { el.focus(); el.setSelectionRange(truoc.length, truoc.length); });
  }

  const dangTai = tepCho.some((x) => !x.ket && !x.loi);
  async function gui(e) {
    e?.preventDefault();
    const nd = noiDung.trim(); const tep = tepCho.filter((x) => x.ket).map((x) => x.ket);
    if ((!nd && !tep.length) || dangGui || dangTai) return;
    setDangGui(true); setLoi('');
    try {
      const nhac = thanhVienKhac.filter((m) => nd.includes(`@${m.ho_ten}`)).map((m) => m.id);
      const { data } = await api.post(`/chat/${id}/tin`, { noi_dung: nd || null, tra_loi_id: traLoi?.id ?? null, tep, nhac });
      setNoiDung(''); setTraLoi(null); tepCho.forEach((x) => x.xem && URL.revokeObjectURL(x.xem)); setTepCho([]); giuDay.current = true;
      setTin((x) => (x && !x.some((y) => y.id === data.id) ? [...x, data] : x));
    } catch (err) { setLoi(loiCua(err)); }
    setDangGui(false);
  }
  const capNhatTin = (t) => setTin((x) => x?.map((y) => (y.id === t.id ? t : y)));
  const thaoTac = (fn) => fn().catch((e) => setLoi(loiCua(e)));

  const tenGo = Object.values(dangGo).map((g) => g.ten).filter(Boolean);
  const onl = h?.loai === 'truc_tiep' && online.has(h.doi_phuong_id);
  const cuoiCuaToi = tin?.filter((t) => t.nguoi_gui === toiId && t.loai !== 'he_thong').at(-1);
  const daXem = h?.loai === 'truc_tiep' && cuoiCuaToi && h.doi_phuong_doc_luc && h.doi_phuong_doc_luc >= cuoiCuaToi.tao_luc;
  const ghimIds = useMemo(() => new Set((info?.ghim || []).map((g) => g.id)), [info]);
  const ht = {
    toiId, tenToi, nhieuNguoi: h && h.loai !== 'truc_tiep', tenThanhVien: (info?.thanh_vien || []).map((m) => m.ho_ten), urls, ghimIds, chon, setChon,
    traLoi: (t) => { setTraLoi(t); oNhap.current?.focus(); }, chuyenTiep: setChuyenTiep, cuonDen,
    camXuc: (tinId, cx) => thaoTac(() => api.post(`/chat/tin/${tinId}/cam-xuc`, { cam_xuc: cx }).then((r) => capNhatTin(r.data))),
    thuHoi: (tinId) => thaoTac(() => api.post(`/chat/tin/${tinId}/thu-hoi`).then((r) => capNhatTin(r.data))),
    ghim: (tinId, bat) => thaoTac(() => api.post(`/chat/tin/${tinId}/ghim`, { ghim: bat }).then(taiInfo)),
    trangThai: (t) => (t.id === cuoiCuaToi?.id && h?.loai === 'truc_tiep'
      ? (daXem ? <span className="flex items-center gap-0.5 text-accent-600"><CheckCheck className="size-3" aria-hidden />Đã xem</span> : <Check className="size-3" aria-label="Đã gửi" />) : null),
  };

  if (man === 'thong_tin') {
    return <ThongTinHoiThoai id={id} h={h} info={info} toiId={toiId} quayLai={() => setMan('chat')} cuonDen={cuonDen}
      daRoi={() => { taiDs(); quayLai(); }} />;
  }
  return (
    <div className="relative flex min-h-0 flex-1 flex-col">
      <div className="flex items-center gap-2 border-b border-slate-100 px-2 py-2">
        <button onClick={quayLai} className="rounded-full p-2 hover:bg-slate-100" aria-label="Quay lại danh sách"><ArrowLeft className="size-5" /></button>
        {h && <AnhDaiDien h={h} online={onl} />}
        <button onClick={() => setMan('thong_tin')} className="min-w-0 flex-1 text-left">
          <div className="truncate text-[14.5px] font-bold">{h?.ten || '…'}</div>
          <div className={clsx('truncate text-[11.5px]', tenGo.length ? 'font-medium text-accent-700' : 'text-slate-500')}>
            {tenGo.length ? `${h?.loai !== 'truc_tiep' ? `${tenGo.join(', ')} ` : ''}đang soạn tin…` : onl ? 'Đang hoạt động' : h?.phu || (h?.loai === 'truc_tiep' ? 'Không hoạt động' : '')}</div>
        </button>
        <button onClick={() => setMan('thong_tin')} className="rounded-full p-2 text-slate-500 hover:bg-slate-100" aria-label="Thông tin cuộc trò chuyện"><Info className="size-5" /></button>
      </div>
      {info?.ghim.length > 0 && (
        <button onClick={() => cuonDen(info.ghim[0].id)} className="flex items-center gap-2 border-b border-amber-100 bg-amber-50/70 px-3 py-1.5 text-left">
          <Pin className="size-4 shrink-0 text-amber-500" aria-hidden />
          <span className="min-w-0 flex-1 truncate text-[12.5px]"><b>{info.ghim[0].ten_nguoi_gui}:</b> {xemTruoc(info.ghim[0])}</span>
          {info.ghim.length > 1 && <span className="text-[11px] font-semibold text-amber-700" onClick={(e) => { e.stopPropagation(); setMan('thong_tin'); }}>+{info.ghim.length - 1}</span>}
        </button>
      )}

      <div ref={cuon} onScroll={(e) => { const el = e.currentTarget; giuDay.current = el.scrollHeight - el.scrollTop - el.clientHeight < 60; }}
        onDragOver={(e) => { if (e.dataTransfer.types.includes('Files')) { e.preventDefault(); setKeoTha(true); } }}
        onDragLeave={() => setKeoTha(false)} onDrop={(e) => { e.preventDefault(); setKeoTha(false); themTep(e.dataTransfer.files); }}
        onClick={(e) => { if (e.target === e.currentTarget) setChon(null); }}
        className={clsx('relative flex-1 space-y-1 overflow-y-auto bg-slate-50/60 px-3 pb-3 pt-10', keoTha && 'ring-2 ring-inset ring-accent-600')} aria-live="polite">
        {keoTha && <div className="pointer-events-none absolute inset-2 z-10 flex items-center justify-center rounded-xl bg-accent-50/90 text-[14px] font-semibold text-accent-700">Thả tệp vào đây để gửi</div>}
        {!tin && !loi && <div className="py-10 text-center"><Loader2 className="mx-auto size-5 animate-spin text-slate-400" aria-hidden /></div>}
        {tin && !het && <div className="pb-2 text-center"><button onClick={taiCu} className="rounded-full bg-white px-3 py-1 text-[12px] font-semibold text-slate-600 shadow-sm hover:text-accent-700">Xem tin cũ hơn</button></div>}
        {tin && !tin.length && <p className="py-10 text-center text-[13px] text-slate-500">Hãy gửi lời chào 👋</p>}
        {tin?.map((t, i) => {
          const truoc = tin[i - 1]; const sau = tin[i + 1];
          const ngayMoi = !truoc || new Date(truoc.tao_luc).toDateString() !== new Date(t.tao_luc).toDateString();
          const cung = (a, b) => a && b && a.nguoi_gui === b.nguoi_gui && a.loai !== 'he_thong' && b.loai !== 'he_thong'
            && Math.abs(new Date(b.tao_luc) - new Date(a.tao_luc)) <= 300000 && new Date(a.tao_luc).toDateString() === new Date(b.tao_luc).toDateString();
          return (
            <div key={t.id} className={clsx('rounded-xl transition-colors', sang === t.id && 'bg-amber-100/70')}>
              {ngayMoi && <div className="my-3 text-center text-[11px] font-semibold text-slate-400">{nhanNgay(t.tao_luc)}</div>}
              <TinNhan t={t} dauCum={!cung(truoc, t)} cuoiCum={!cung(t, sau)} ht={ht} />
            </div>
          );
        })}
        {tenGo.length > 0 && (
          <div className="mt-2 flex"><span className="flex gap-1 rounded-2xl bg-white px-3 py-2.5 shadow-sm" aria-label="Đang soạn tin">
            {[0, 1, 2].map((k) => <span key={k} className="size-1.5 animate-bounce rounded-full bg-slate-400" style={{ animationDelay: `${k * 150}ms` }} />)}</span></div>
        )}
      </div>

      {loi && <p className="mx-3 mt-2 flex items-start gap-2 rounded bg-rose-50 px-3 py-1.5 text-[12px] text-rose-700"><span className="flex-1">{loi}</span><button onClick={() => setLoi('')} aria-label="Ẩn lỗi"><X className="size-3.5" /></button></p>}
      <div className="relative border-t border-slate-100 p-2.5">
        {goiYDs.length > 0 && (
          <ul className="absolute inset-x-2.5 bottom-full z-10 mb-1 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-lg" role="listbox" aria-label="Nhắc tên">
            {goiYDs.map((m, i) => (
              <li key={m.id}><button type="button" onMouseDown={(e) => { e.preventDefault(); chonNhac(m); }} role="option" aria-selected={i === 0}
                className={clsx('flex w-full items-center gap-2 px-3 py-2 text-left text-[13px] hover:bg-slate-50', i === 0 && 'bg-slate-50')}>
                <ChuCai chu={chuCaiDau(m.ho_ten)} co="ti" />{m.ho_ten}</button></li>))}
          </ul>
        )}
        {traLoi && (
          <div className="mb-2 flex items-start gap-2 rounded-xl border-l-4 border-accent-600 bg-accent-50/60 px-3 py-1.5 text-[12.5px]">
            <div className="min-w-0 flex-1"><div className="font-semibold text-accent-700">Trả lời {traLoi.ten_nguoi_gui}</div><div className="truncate text-slate-600">{xemTruoc(traLoi)}</div></div>
            <button onClick={() => setTraLoi(null)} className="text-slate-400 hover:text-slate-700" aria-label="Bỏ trả lời"><X className="size-4" /></button>
          </div>
        )}
        {tepCho.length > 0 && (
          <div className="mb-2 flex gap-2 overflow-x-auto pb-1">
            {tepCho.map((x) => (
              <div key={x.khoa} className={clsx('relative flex size-16 shrink-0 items-center justify-center overflow-hidden rounded-xl border bg-slate-50', x.loi ? 'border-rose-300' : 'border-slate-200')} title={x.loi || x.file.name}>
                {x.xem ? <img src={x.xem} alt={x.file.name} className="size-full object-cover" />
                  : <span className="flex flex-col items-center px-1 text-center"><FileText className="size-5 text-accent-600" aria-hidden /><span className="line-clamp-2 text-[9.5px] leading-tight text-slate-600">{x.file.name}</span></span>}
                {!x.ket && !x.loi && <span className="absolute inset-0 flex items-center justify-center bg-white/60"><Loader2 className="size-4 animate-spin text-accent-600" aria-hidden /></span>}
                {x.loi && <span className="absolute inset-x-0 bottom-0 bg-rose-600 text-center text-[9px] font-semibold text-white">Lỗi</span>}
                <button onClick={() => boTep(x.khoa)} className="absolute right-0.5 top-0.5 rounded-full bg-slate-900/60 p-0.5 text-white" aria-label={`Bỏ ${x.file.name}`}><X className="size-3" /></button>
              </div>))}
          </div>
        )}
        <form onSubmit={gui} className="flex items-end gap-2">
          <input ref={oTep} type="file" multiple hidden onChange={(e) => { themTep(e.target.files); e.target.value = ''; }} />
          <button type="button" onClick={() => oTep.current.click()} disabled={tepCho.length >= 10} className="flex size-10 shrink-0 items-center justify-center rounded-full text-slate-500 hover:bg-slate-100 disabled:opacity-40" aria-label="Đính kèm tệp, ảnh"><Paperclip className="size-5" /></button>
          <textarea ref={oNhap} rows={1} value={noiDung} onChange={(e) => doiNoiDung(e.target.value, e.target.selectionStart)} maxLength={4000}
            placeholder={h?.loai !== 'truc_tiep' ? 'Aa — gõ @ để nhắc tên' : 'Aa'} aria-label="Soạn tin nhắn"
            onPaste={(e) => { if (e.clipboardData.files.length) { e.preventDefault(); themTep(e.clipboardData.files); } }}
            onKeyDown={(e) => {
              if (goiYDs.length && (e.key === 'Enter' || e.key === 'Tab')) { e.preventDefault(); chonNhac(goiYDs[0]); return; }
              if (e.key === 'Escape') { setGoiY(null); setTraLoi(null); return; }
              if (e.key === 'Enter' && !e.shiftKey && !e.nativeEvent.isComposing) { e.preventDefault(); gui(); }
            }}
            className="max-h-32 min-h-10 flex-1 resize-none rounded-2xl bg-slate-100 px-4 py-2.5 text-[14px] leading-snug [field-sizing:content] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/30" />
          <button disabled={(!noiDung.trim() && !tepCho.some((x) => x.ket)) || dangGui || dangTai} className="flex size-10 shrink-0 items-center justify-center rounded-full bg-accent-600 text-white disabled:bg-slate-200 disabled:text-slate-400" aria-label="Gửi">
            {dangGui || dangTai ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}</button>
        </form>
      </div>
      {chuyenTiep && <ChuyenTiep tin={chuyenTiep} dong={() => setChuyenTiep(null)} />}
    </div>
  );
}
