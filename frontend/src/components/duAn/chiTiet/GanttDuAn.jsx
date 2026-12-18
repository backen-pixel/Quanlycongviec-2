/**
 * Gantt toàn dự án (5.8) — tab Tiến độ của Chi tiết dự án. Chỉ đọc, vẽ bằng CSS: mỗi thẻ của chuỗi một thanh (CRM tới bàn giao ·
 * Sản xuất tới ngày hoàn thiện · Lắp đặt từ ngày lấy hàng tới ngày lắp cuối), dải quy định 7 ngày, vạch hôm nay. Số liệu: lib/ganttDuAn.js.
 * 18/12: trục chia theo chặng (hàng "Chặng") và mỗi chặng có việc một hàng "Việc · chặng": chấm ở ngày hạn, nền xám là vùng ngày của chặng đó.
 */
import clsx from 'clsx';
import { GanttChart } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { chang7ChiTiet } from '../../../lib/duAnChiTiet';
import { ganttDuAn, hangChang, nhanTruc, viTri, vungChang } from '../../../lib/ganttDuAn';
import { xepLuoi } from '../../../lib/trucChinh';
import { TieuDeThe } from '../../hoSo/TheHoSo';
import { ICON_PHAN, MAU_PHAN } from '../DangO';
import { useLay } from './chung';

const MAU_THANH = { crm: 'bg-blue-500', san_xuat: 'bg-indigo-500', ldvc: 'bg-teal-500' };
const TEN_NHOM = { crm: 'CRM', san_xuat: 'Sản xuất', ldvc: 'Lắp đặt' };
const TRANG_THAI = { xong: 'đã xong', dang: 'đang làm', tre: 'trễ', chua_ngay: 'chưa có ngày' };
const ngan = (iso) => ngayVN(iso).slice(0, 5);

export default function GanttDuAn({ d }) {
  const g = ganttDuAn(d, homNay());
  // việc thuộc chặng nào: cùng nguồn với lưới Trục chính (614); chưa tải xong / lỗi thì chỉ thiếu các hàng "Việc · chặng"
  const truc = useLay(`/du-an/${d.deal.id}/truc`, d).data;
  const vung = vungChang(g);
  const hangC = truc ? hangChang(g, xepLuoi(d, truc, chang7ChiTiet(d), g.hom_nay)) : [];
  const hom = viTri(g, g.hom_nay, g.hom_nay);
  const vach = <span aria-hidden className="pointer-events-none absolute inset-y-0 w-0.5 bg-rose-500/70" style={{ left: `${hom.left + hom.width / 2}%` }} />;
  const hang = (key, nhan, than) => (
    <li key={key} className="grid grid-cols-[11rem_1fr] items-center gap-3 border-t border-slate-100 py-1.5">
      <div className="min-w-0 text-[12px]">{nhan}</div>
      <div className="relative h-7">{vach}{than}</div>
    </li>);
  return (
    <section className="the mb-4 p-5 sm:p-6">
      <TieuDeThe icon={GanttChart} phu="Kế hoạch cả chuỗi theo ngày — chỉ xem. Đổi ngày ở hộp Kế hoạch SX & VC/LĐ hoặc trong thẻ.">Gantt dự án</TieuDeThe>
      <div className="overflow-x-auto">
        <ol className="relative" style={{ minWidth: `calc(11rem + ${Math.max(g.so_ngay * 22, 360)}px)` }} aria-label={`Gantt dự án từ ${ngayVN(g.tu)} đến ${ngayVN(g.den)}`}>
          {hang('truc', <span className="text-slate-500">Hôm nay {ngan(g.hom_nay)}</span>,
            nhanTruc(g).map(({ ngay, i }) => (
              <span key={ngay} className={clsx('so absolute top-1 -translate-x-1/2 text-[10px]', ngay === g.hom_nay ? 'font-semibold text-rose-600' : 'text-slate-400')}
                style={{ left: `${((i + 0.5) / g.so_ngay) * 100}%` }}>{ngan(ngay)}</span>)))}
          {vung.length > 0 && hang('vung', <span className="font-medium text-slate-600">Chặng</span>,
            vung.map((z) => {
              const p = viTri(g, z.tu, z.den); const t = `Chặng ${z.ten}: ${ngayVN(z.tu)} → ${ngayVN(z.den)}`;
              return (
                <span key={z.ma} role="img" aria-label={t} title={t} style={{ left: `${p.left}%`, width: `${p.width}%` }}
                  className="absolute inset-y-1 flex items-center overflow-hidden border-x border-slate-400 bg-slate-200/70 px-1 text-[10px] font-semibold text-slate-700">
                  <span className="truncate">{z.ten}</span></span>);
            }))}
          {g.hang.map((h) => {
            const Icon = ICON_PHAN[h.nhom];
            const p = h.tu && viTri(g, h.tu, h.den);
            const moTa = `${TEN_NHOM[h.nhom]} ${h.ten}: ${h.tu_chua_ro ? 'chưa rõ ngày bắt đầu' : ngayVN(h.tu)} → ${ngayVN(h.den)}, ${TRANG_THAI[h.trang_thai]}${h.ghi_chu ? ` (${h.ghi_chu})` : ''}`;
            return hang(h.ma, (
              <span className="flex min-w-0 items-center gap-1.5" title={h.ten}>
                <Icon className={clsx('size-3.5 shrink-0', MAU_PHAN[h.nhom][2])} aria-hidden />
                <span className="truncate font-medium text-slate-800">{h.ten}</span>
              </span>),
              p ? (
                <span role="img" aria-label={moTa} title={moTa} style={{ left: `${p.left}%`, width: `${p.width}%` }}
                  className={clsx('absolute inset-y-1 flex items-center overflow-hidden rounded px-1.5 text-[10px] font-semibold text-white', MAU_THANH[h.nhom],
                    h.trang_thai === 'xong' && 'opacity-50', h.trang_thai === 'tre' && 'ring-2 ring-rose-500 ring-offset-1',
                    h.tu_chua_ro && 'rounded-l-none',h.den_chua_ro && 'rounded-r-none border-r-2 border-dashed border-white')}>
                  <span className="truncate">{h.trang_thai === 'tre' ? 'Trễ' : h.trang_thai === 'xong' ? 'Xong' : h.ghi_chu || ''}</span>
                </span>)
                : <span className="absolute inset-y-0 left-1 flex items-center text-[12px] text-slate-500">{h.ghi_chu || 'Chưa có ngày'}</span>);
          })}
          {hangC.map((c) => hang(`chang-${c.ma}`, (
            <span className="flex min-w-0 items-baseline gap-1.5" title={`Việc của chặng ${c.ten}`}>
              <span className="truncate font-medium text-slate-800">Việc · {c.ten}</span>
              {c.chua_han > 0 && <span className="shrink-0 text-[11px] text-slate-500">{c.chua_han} chưa hạn</span>}
            </span>), (<>
            {c.vung && <span aria-hidden className="absolute inset-y-0 bg-slate-400/15" style={(({ left, width }) => ({ left: `${left}%`, width: `${width}%` }))(viTri(g, c.vung.tu, c.vung.den))} />}
            {c.moc.map((m) => {
              const p = viTri(g, m.han, m.han);
              const t = `${m.ds.map((x) => x.ten).join(' · ')}: hạn ${ngayVN(m.han)}${m.xong ? ', đã xong' : m.tre ? ', quá hạn' : ''}${m.ngoai ? `, hạn nằm ngoài vùng chặng ${c.vung.ten}` : ''}`;
              return (
                <span key={m.han} role="img" aria-label={t} title={t} style={{ left: `${p.left + p.width / 2}%` }}
                  className={clsx('so absolute top-1/2 flex size-4 -translate-x-1/2 -translate-y-1/2 items-center justify-center rounded-full text-[9px] font-bold text-white',
                    m.xong ? 'bg-emerald-500' : m.tre ? 'bg-rose-500' : 'bg-navy-900', m.ngoai && 'ring-2 ring-amber-400')}>{m.ds.length > 1 ? m.ds.length : ''}</span>);
            })}</>)))}
          {g.moc7.length > 0 && hang('moc7', <span className="font-medium text-slate-600">Quy định 7 ngày</span>,
            g.moc7.map((m) => {
              const p = viTri(g, m.tu, m.den);
              return (
                <span key={m.ten} role="img" aria-label={`${m.ten}: ${ngayVN(m.tu)} → ${ngayVN(m.den)}`} title={`${m.ten}: ${ngayVN(m.tu)} → ${ngayVN(m.den)}`}
                  style={{ left: `${p.left}%`, width: `${p.width}%` }}
                  className="absolute inset-y-1 flex items-center overflow-hidden rounded border border-amber-300 bg-amber-50 px-1 text-[10px] font-semibold text-amber-800">
                  <span className="truncate">{m.ten}</span></span>);
            }))}
        </ol>
      </div>
      <p className="mt-3 flex flex-wrap gap-x-4 gap-y-1 text-[11px] text-slate-500">
        <span><span className="mr-1 inline-block h-2 w-3 rounded-sm bg-blue-500 align-middle" />CRM: tạo deal → bàn giao Sản xuất</span>
        <span><span className="mr-1 inline-block h-2 w-3 rounded-sm bg-indigo-500 align-middle" />Sản xuất: bàn giao → hoàn thiện (lắp − 2)</span>
        <span><span className="mr-1 inline-block h-2 w-3 rounded-sm bg-teal-500 align-middle" />Lắp đặt: lấy hàng → lắp</span>
        <span><span className="mr-1 inline-block h-3 w-0.5 bg-rose-500 align-middle" />Hôm nay</span>
        <span>Viền đỏ = quá ngày mà chưa xong · nét đứt = chưa có ngày cuối, vẽ tới hôm nay</span>
        <span>Hàng Việc: nền xám = vùng ngày của chặng · chấm = hạn của việc (xanh đã xong, đỏ quá hạn, số = nhiều việc cùng ngày) · viền vàng = hạn nằm ngoài vùng chặng</span>
      </p>
    </section>
  );
}
