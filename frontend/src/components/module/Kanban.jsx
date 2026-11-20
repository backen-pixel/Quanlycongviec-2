import { useState } from 'react';
import clsx from 'clsx';
import { CalendarClock, CheckCircle2, Clock, Flag, MessageSquare, MessagesSquare, Plus, UserPlus, XCircle } from 'lucide-react';
import { chuCaiDau, gioNgayVN, ngayCuaLuc, ngayVN } from '../../lib/dinhDang';
import { ketThuc, nhomHan } from '../../lib/module';
import { ChuCai } from '../HuyHieu';
import { kenhCua } from '../mxh/kenh';

// Lead tự tạo có tiêu đề "Tên — SĐT": tách SĐT ra dòng riêng; tiêu đề khác giữ nguyên.
const tachSdt = (t) => { const m = /^(.+?)\s+—\s+(\+?[\d .]{8,15})$/.exec(t); return m ? [m[1], m[2]] : [t, null]; };
// "Vừa xong / 5 phút / 3 giờ / 2 ngày" — để biết thẻ nằm yên bao lâu
function truoc(luc) {
  const p = Math.floor((Date.now() - new Date(luc)) / 60000);
  if (p < 1) return 'Vừa xong';
  if (p < 60) return `${p} phút`;
  if (p < 1440) return `${Math.floor(p / 60)} giờ`;
  return `${Math.floor(p / 1440)} ngày`;
}

const MAU_KENH = { facebook: 'bg-[#1877f2]/10 text-[#1877f2]', zalo: 'bg-sky-100 text-sky-600' };
const NGUON_TEN = { facebook: 'Facebook', zalo: 'Zalo', nhap_tay: 'Nhập tay', web: 'Web' };

/** Nguồn marketing của thẻ: kênh + Trang / OA đã mang lead về (050). Dùng ở cột "Nguồn" của Danh sách. */
export function NguonLead({ b }) {
  const k = (b.kenh || [])[0];
  const trang = (b.trang || []).join(', ');
  if (!k && !b.nguon) return <span className="text-slate-400">—</span>;
  const Icon = k ? kenhCua(k).Icon : null;
  const ten = trang || NGUON_TEN[b.nguon] || b.nguon;
  return (
    <span className="inline-flex max-w-[200px] items-center gap-1.5" title={[k && kenhCua(k).ten, trang].filter(Boolean).join(' · ') || ten}>
      {Icon && <Icon className="size-3.5 shrink-0 text-slate-400" aria-hidden />}<span className="truncate">{ten}</span>
    </span>
  );
}

/** Biểu tượng kênh của lead (FB / Zalo), số tin khách chưa đọc nằm ở góc. */
function HuyHieuKenh({ kenh, chuaDoc }) {
  const { ten, Icon } = kenhCua(kenh[0]);
  const so = chuaDoc >= 99 ? '99+' : chuaDoc;
  return (
    <span className={clsx('relative flex size-8 shrink-0 items-center justify-center rounded-full', MAU_KENH[kenh[0]])}
      title={`${kenh.map((k) => kenhCua(k).ten).join(' + ')}${chuaDoc > 0 ? ` · ${so} tin chưa đọc` : ''}`}>
      <Icon className="size-4" aria-label={ten} />
      {kenh.length > 1 && <span className="absolute -bottom-0.5 -right-0.5 size-3 rounded-full bg-sky-500 ring-2 ring-white" aria-label="Có thêm Zalo" />}
      {chuaDoc > 0 && <span className="so absolute -right-1.5 -top-1.5 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-rose-500 px-1 text-[10px] font-bold text-white ring-2 ring-white">{so}</span>}
    </span>
  );
}

/** Thẻ bản ghi dùng chung cho Kanban / Hoạt động. */
export function TheBanGhi({ b, onMo, keo }) {
  const han = nhomHan(b.han_chot);
  const mo = !b.ket_thuc_luc;
  const [ten, sdt] = tachSdt(b.tieu_de);
  const kenh = b.kenh || [];   // 046: thiếu (DB chưa áp) thì không hiện
  const mauHan = !mo ? 'bg-slate-100 text-slate-500' : han === 'qua_han' ? 'bg-rose-50 text-rose-700' : han === 'hom_nay' ? 'bg-amber-50 text-amber-700' : 'bg-slate-100 text-slate-600';
  return (
    <button type="button" draggable={!!keo} onDragStart={keo ? (e) => { e.dataTransfer.setData('text/plain', b.id); keo(b.id); } : undefined}
      onDragEnd={keo ? () => keo(null) : undefined} onClick={() => onMo(b.id)}
      className="block w-full rounded-xl border border-slate-200/80 bg-white p-3.5 text-left shadow-[0_1px_2px_rgba(15,23,42,.04)] transition hover:border-slate-300 hover:shadow-[0_6px_16px_-4px_rgba(15,23,42,.12)] focus-visible:outline-2 focus-visible:outline-accent-600">
      <div className="flex items-start gap-2.5">
        {kenh.length > 0 && <HuyHieuKenh kenh={kenh} chuaDoc={b.tin_chua_doc || 0} />}
        <div className="min-w-0 flex-1">
          <div className="flex items-start gap-1.5">
            <span className="line-clamp-2 block flex-1 text-[13.5px] font-semibold leading-5 text-slate-900">{ten}</span>
            {b.uu_tien === 'cao' && mo && <Flag className="mt-0.5 size-3.5 shrink-0 fill-rose-500 text-rose-500" aria-label="Ưu tiên cao" />}
          </div>
          {sdt && <span className="so mt-0.5 block text-[12.5px] text-slate-500">{sdt}</span>}
          {b.trang?.length > 0 && <span className="mt-0.5 block truncate text-[11px] text-slate-400" title={`Lead từ ${b.trang.join(', ')}`}>{b.trang.join(', ')}</span>}
        </div>
      </div>
      {b.gia_tri != null && <span className="so mt-2.5 block text-[15px] font-semibold tracking-tight text-slate-900">{Number(b.gia_tri).toLocaleString('vi-VN')} <span className="text-[12px] font-medium text-slate-400">đ</span></span>}
      <div className="mt-3 flex items-center gap-3 border-t border-slate-100 pt-2.5 text-[12px] text-slate-500">
        {b.han_chot && <span className={clsx('so inline-flex items-center gap-1 rounded-md px-1.5 py-0.5 font-medium', mauHan)} title="Hạn chót">
          <CalendarClock className="size-3.5" aria-hidden />{mo && han === 'hom_nay' ? 'Hôm nay' : ngayVN(b.han_chot)}</span>}
        {b.so_binh_luan > 0 && <span className="so inline-flex items-center gap-1" title="Bình luận"><MessageSquare className="size-3.5 text-slate-400" aria-hidden />{b.so_binh_luan}</span>}
        <span className="so inline-flex items-center gap-1" title={b.tin_cuoi_khach ? `Khách nhắn lần cuối ${gioNgayVN(b.tin_cuoi_khach)}` : `Cập nhật ${ngayCuaLuc(b.cap_nhat_luc)}`}>
          {b.tin_cuoi_khach ? <MessagesSquare className="size-3.5 text-slate-400" aria-hidden /> : <Clock className="size-3.5 text-slate-400" aria-hidden />}
          {truoc(b.tin_cuoi_khach || b.cap_nhat_luc)}</span>
        <span className="ml-auto">{b.phu_trach
          ? <span title={`Phụ trách: ${b.phu_trach}`}><ChuCai chu={chuCaiDau(b.phu_trach)} co="ti" /></span>
          : <span className="flex size-6 items-center justify-center rounded-full border border-dashed border-amber-400 text-amber-500" title="Chưa giao"><UserPlus className="size-3.5" aria-label="Chưa giao" /></span>}</span>
      </div>
    </button>
  );
}

function TaoNhanh({ onTao }) {
  const [mo, setMo] = useState(false);
  const [t, setT] = useState('');
  if (!mo) return <button onClick={() => setMo(true)} className="flex w-full items-center gap-1.5 rounded-lg px-2 py-1.5 text-[12.5px] font-medium text-slate-500 transition hover:bg-white hover:text-accent-700"><Plus className="size-4" aria-hidden />Tạo nhanh</button>;
  return (
    <form onSubmit={async (e) => { e.preventDefault(); if (t.trim() && await onTao(t.trim())) { setT(''); setMo(false); } }} className="space-y-1.5">
      <input autoFocus value={t} onChange={(e) => setT(e.target.value)} onKeyDown={(e) => e.key === 'Escape' && setMo(false)} maxLength={300}
        placeholder="Tiêu đề, Enter để tạo" className="o-nhap !h-9 text-[13px]" aria-label="Tiêu đề bản ghi mới" />
    </form>
  );
}

export default function Kanban({ buoc, ds, hienKetThuc, onMo, onChuyen, onTao, coTao }) {
  const [keo, setKeo] = useState(null);
  const [tren, setTren] = useState(null);
  const cot = buoc.filter((b) => hienKetThuc || !ketThuc(b));
  const cuoi = buoc.filter(ketThuc);
  const tha = (buocId) => (e) => { e.preventDefault(); const id = e.dataTransfer.getData('text/plain'); setTren(null); setKeo(null); if (id) onChuyen(id, buocId); };
  const vung = (buocId) => ({ onDragOver: (e) => { e.preventDefault(); setTren(buocId); }, onDragLeave: () => setTren(null), onDrop: tha(buocId) });

  return (
    <div className="relative">
      <div className="hien-dan flex gap-3 overflow-x-auto pb-3">
        {cot.map((g, i) => {
          const dsCot = ds.filter((b) => b.buoc_id === g.id);
          const tong = dsCot.reduce((a, b) => a + Number(b.gia_tri || 0), 0);
          return (
            <section key={g.id} {...vung(g.id)} aria-label={`Giai đoạn ${g.ten}`}
              className={clsx('flex w-[300px] shrink-0 flex-col rounded-2xl bg-slate-100/70 p-2 transition', tren === g.id && 'bg-accent-50 ring-2 ring-accent-600/40')}>
              <header className="mb-1.5 px-2 pb-2 pt-1.5">
                <div className="flex items-center gap-2">
                  <span className={clsx('size-2 shrink-0 rounded-full', g.loai === 'thang' ? 'bg-emerald-500' : g.loai === 'huy' ? 'bg-rose-500' : 'bg-accent-600')} aria-hidden />
                  <h3 className="min-w-0 flex-1 truncate text-[13px] font-semibold text-slate-800">{g.ten}</h3>
                  <span className="so rounded-full bg-white px-2 py-px text-[11.5px] font-semibold text-slate-500 shadow-[0_1px_1px_rgba(15,23,42,.05)]">{dsCot.length}</span>
                </div>
                <p className="so mt-1 pl-4 text-[12px] text-slate-500">{tong > 0 ? `${tong.toLocaleString('vi-VN')} đ` : ' '}</p>
              </header>
              {i === 0 && coTao && !ketThuc(g) && <div className="mb-2"><TaoNhanh onTao={(t) => onTao(t, g.id)} /></div>}
              <div className="flex min-h-[80px] flex-1 flex-col gap-2">
                {dsCot.map((b) => <TheBanGhi key={b.id} b={b} onMo={onMo} keo={setKeo} />)}
                {!dsCot.length && <p className="rounded-xl border border-dashed border-slate-300/80 py-8 text-center text-[12px] text-slate-400">Kéo thẻ vào đây</p>}
              </div>
            </section>
          );
        })}
      </div>
      {/* đang kéo: hiện vùng thả cho giai đoạn kết thúc (giống Bitrix) */}
      {keo && !hienKetThuc && (
        <div className="sticky bottom-3 z-10 mt-2 grid grid-cols-2 gap-3">
          {cuoi.map((g) => (
            <div key={g.id} {...vung(g.id)} className={clsx('flex h-16 items-center justify-center gap-2 rounded-xl border-2 border-dashed text-[14px] font-bold shadow-lg backdrop-blur',
              g.loai === 'thang' ? 'border-emerald-400 bg-emerald-50/95 text-emerald-700' : 'border-rose-300 bg-rose-50/95 text-rose-700',
              tren === g.id && 'scale-[1.02] ring-4 ring-current/20')}>
              {g.loai === 'thang' ? <CheckCircle2 className="size-5" aria-hidden /> : <XCircle className="size-5" aria-hidden />}{g.ten}
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
