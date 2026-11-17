import { Fragment } from 'react';
import clsx from 'clsx';
import { Copy, CornerUpLeft, Download, FileText, Forward, Pin, PinOff, Undo2 } from 'lucide-react';
import { chuCaiDau } from '../../lib/dinhDang';
import { coTep, laAnh } from '../../lib/chatTep';
import { ChuCai } from '../HuyHieu';

export const CAM_XUC = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
const gio = (s) => new Date(s).toLocaleTimeString('vi-VN', { hour: '2-digit', minute: '2-digit' });
const thoat = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/** Chữ trong tin: link bấm được, "@Tên" thành viên tô đậm (của mình tô vàng). */
function NoiDung({ text, tenThanhVien, tenToi, cuaToi }) {
  const ten = [...tenThanhVien].sort((a, b) => b.length - a.length).map(thoat);
  const re = new RegExp(`(https?://[^\\s]+)${ten.length ? `|(@(?:${ten.join('|')}))` : ''}`, 'g');
  const ra = []; let i = 0; let m;
  while ((m = re.exec(text))) {
    if (m.index > i) ra.push(text.slice(i, m.index));
    if (m[1]) ra.push(<a key={m.index} href={m[1]} target="_blank" rel="noopener noreferrer" className={clsx('underline break-all', cuaToi ? 'text-white' : 'text-accent-700')}>{m[1]}</a>);
    else ra.push(<b key={m.index} className={clsx('rounded px-0.5', m[2] === `@${tenToi}` ? 'bg-amber-200 text-amber-900' : cuaToi ? 'text-white' : 'text-accent-700')}>{m[2]}</b>);
    i = m.index + m[0].length;
  }
  ra.push(text.slice(i));
  return <>{ra.map((x, k) => <Fragment key={k}>{x}</Fragment>)}</>;
}

function TepDinhKem({ tep, urls, cuaToi }) {
  const anh = tep.filter(laAnh); const khac = tep.filter((t) => !laAnh(t));
  return (
    <div className={clsx('flex flex-col gap-1.5', cuaToi ? 'items-end' : 'items-start')}>
      {anh.length > 0 && (
        <div className={clsx('grid gap-1', anh.length > 1 ? 'grid-cols-2' : 'grid-cols-1')}>
          {anh.map((t) => (
            <a key={t.duong} href={urls[t.duong]} target="_blank" rel="noopener noreferrer" className="block overflow-hidden rounded-xl bg-slate-100">
              {urls[t.duong] ? <img src={urls[t.duong]} alt={t.ten} loading="lazy" className={clsx('object-cover', anh.length > 1 ? 'size-28' : 'max-h-60 max-w-full')} />
                : <span className="block size-28 animate-pulse" />}
            </a>))}
        </div>
      )}
      {khac.map((t) => (
        <a key={t.duong} href={urls[t.duong] ? `${urls[t.duong]}&download=${encodeURIComponent(t.ten)}` : undefined}
          className="flex max-w-[260px] items-center gap-2.5 rounded-xl border border-slate-200 bg-white px-3 py-2 text-slate-800 hover:border-accent-600/50">
          <FileText className="size-8 shrink-0 text-accent-600" aria-hidden />
          <span className="min-w-0 flex-1"><span className="block truncate text-[13px] font-semibold">{t.ten}</span><span className="text-[11px] text-slate-500">{coTep(Number(t.co || 0))}</span></span>
          <Download className="size-4 shrink-0 text-slate-400" aria-hidden />
        </a>))}
    </div>
  );
}

/**
 * Một tin nhắn. Bấm vào tin (hoặc rê chuột) để hiện thanh thao tác.
 * ht: { toiId, tenToi, nhieuNguoi, tenThanhVien, urls, ghimIds, chon, setChon, traLoi, chuyenTiep, camXuc, thuHoi, ghim, cuonDen }
 */
export default function TinNhan({ t, dauCum, cuoiCum, ht }) {
  const cuaToi = t.nguoi_gui === ht.toiId;
  if (t.loai === 'he_thong') return <div className="my-2 text-center text-[11.5px] text-slate-500">{t.noi_dung} · {gio(t.tao_luc)}</div>;
  const thuHoi = !!t.thu_hoi_luc;
  const nhacToi = (t.nhac_ten || []).includes(ht.toiId);
  const dangChon = ht.chon === t.id;
  const daGhim = ht.ghimIds.has(t.id);
  const nhom = Object.entries((t.cam_xuc || []).reduce((a, c) => ({ ...a, [c.cx]: [...(a[c.cx] || []), c] }), {}));
  const nut = 'rounded-full p-1.5 text-slate-500 hover:bg-slate-100 hover:text-slate-800';

  return (
    <div id={`tin-${t.id}`} className={clsx('group flex items-end gap-2', cuaToi ? 'justify-end' : 'justify-start', dauCum && 'mt-2')}>
      {!cuaToi && ht.nhieuNguoi && <span className="w-7 shrink-0">{cuoiCum && <ChuCai chu={chuCaiDau(t.ten_nguoi_gui)} co="ti" />}</span>}
      <div className={clsx('relative max-w-[78%]', cuaToi && 'flex flex-col items-end')}>
        {!cuaToi && ht.nhieuNguoi && dauCum && <div className="mb-0.5 px-2 text-[11px] font-semibold text-slate-500">{t.ten_nguoi_gui}</div>}
        {t.chuyen_tiep && !thuHoi && <div className="mb-0.5 flex items-center gap-1 px-2 text-[11px] italic text-slate-400"><Forward className="size-3" aria-hidden />Đã chuyển tiếp</div>}
        {t.tra_loi && !thuHoi && (
          <button onClick={() => ht.cuonDen(t.tra_loi.id)} className={clsx('mb-0.5 max-w-full rounded-xl border-l-4 px-2.5 py-1 text-left text-[12px]', cuaToi ? 'border-accent-300 bg-accent-50 text-slate-600' : 'border-slate-300 bg-slate-100 text-slate-600')}>
            <span className="block font-semibold">{t.tra_loi.ten_nguoi_gui}</span>
            <span className="line-clamp-2">{t.tra_loi.thu_hoi ? <i>Tin nhắn đã được thu hồi</i> : t.tra_loi.noi_dung}</span>
          </button>
        )}
        <div onClick={() => ht.setChon(dangChon ? null : t.id)} className="flex cursor-pointer flex-col gap-1">
          {thuHoi ? (
            <div className="rounded-2xl border border-slate-200 px-3.5 py-2 text-[13px] italic text-slate-400">Tin nhắn đã được thu hồi</div>
          ) : <>
            {t.tep?.length > 0 && <TepDinhKem tep={t.tep} urls={ht.urls} cuaToi={cuaToi} />}
            {t.noi_dung && (
              <div title={gio(t.tao_luc)} className={clsx('whitespace-pre-wrap break-words px-3.5 py-2 text-[14px] leading-snug rounded-2xl',
                cuaToi ? 'bg-accent-600 text-white' : 'bg-white text-slate-800 shadow-[0_1px_1px_rgba(15,23,42,.06)]',
                cuaToi ? (cuoiCum ? 'rounded-br-md' : '') : (cuoiCum ? 'rounded-bl-md' : ''), nhacToi && 'ring-2 ring-amber-400', dangChon && 'opacity-90')}>
                <NoiDung text={t.noi_dung} tenThanhVien={ht.tenThanhVien} tenToi={ht.tenToi} cuaToi={cuaToi} />
              </div>
            )}
          </>}
        </div>
        {nhom.length > 0 && (
          <div className={clsx('-mt-1.5 flex gap-0.5', cuaToi ? 'justify-end pr-2' : 'pl-2')}>
            {nhom.map(([cx, ds]) => (
              <button key={cx} onClick={() => ht.camXuc(t.id, cx)} title={ds.map((c) => c.ten).join(', ')}
                className={clsx('flex items-center gap-0.5 rounded-full border bg-white px-1.5 text-[12px] shadow-sm', ds.some((c) => c.nv === ht.toiId) ? 'border-accent-600/60' : 'border-slate-200')}>
                {cx}{ds.length > 1 && <span className="so text-[10.5px] text-slate-500">{ds.length}</span>}</button>))}
          </div>
        )}
        {cuoiCum && <div className="mt-0.5 flex items-center gap-1 px-1 text-[10.5px] text-slate-400">{daGhim && <Pin className="size-3 text-amber-500" aria-label="Đã ghim" />}{gio(t.tao_luc)}{ht.trangThai?.(t)}</div>}

        {/* thanh thao tác: rê chuột (máy tính) hoặc bấm vào tin (điện thoại) */}
        {!thuHoi && (
          <div className={clsx('absolute -top-9 z-10 items-center gap-0.5 rounded-full border border-slate-200 bg-white px-1 py-0.5 shadow-lg',
            cuaToi ? 'right-0' : 'left-0', dangChon ? 'flex' : 'hidden md:group-hover:flex')} role="toolbar" aria-label="Thao tác tin nhắn">
            {CAM_XUC.map((cx) => <button key={cx} onClick={() => { ht.camXuc(t.id, cx); ht.setChon(null); }} className="rounded-full px-1 text-[17px] leading-7 transition hover:scale-125" aria-label={`Thả ${cx}`}>{cx}</button>)}
            <span className="mx-0.5 h-5 w-px bg-slate-200" aria-hidden />
            <button onClick={() => { ht.traLoi(t); ht.setChon(null); }} className={nut} aria-label="Trả lời" title="Trả lời"><CornerUpLeft className="size-4" /></button>
            <button onClick={() => { ht.chuyenTiep(t); ht.setChon(null); }} className={nut} aria-label="Chuyển tiếp" title="Chuyển tiếp"><Forward className="size-4" /></button>
            <button onClick={() => { ht.ghim(t.id, !daGhim); ht.setChon(null); }} className={nut} aria-label={daGhim ? 'Bỏ ghim' : 'Ghim'} title={daGhim ? 'Bỏ ghim' : 'Ghim'}>
              {daGhim ? <PinOff className="size-4" /> : <Pin className="size-4" />}</button>
            {t.noi_dung && <button onClick={() => { navigator.clipboard?.writeText(t.noi_dung); ht.setChon(null); }} className={nut} aria-label="Sao chép" title="Sao chép"><Copy className="size-4" /></button>}
            {cuaToi && <button onClick={() => { if (window.confirm('Thu hồi tin nhắn này với mọi người?')) ht.thuHoi(t.id); ht.setChon(null); }} className={clsx(nut, 'hover:text-rose-600')} aria-label="Thu hồi" title="Thu hồi"><Undo2 className="size-4" /></button>}
          </div>
        )}
      </div>
    </div>
  );
}
