import { useState } from 'react';
import clsx from 'clsx';
import { ngayVN } from '../lib/dinhDang';

// Biểu đồ cột một chuỗi, một màu (accent-600 — đã kiểm tương phản ≥3:1 trên nền trắng).
// Theo skill dataviz: cột ≤24px, đầu dữ liệu bo 4px, gốc vuông, lưới nhạt, tooltip khi rê/focus, có bảng số cho trình đọc màn hình.

/** Thanh ngang: hạng mục (phòng ban…) — số ở đầu thanh. */
export function CotNgang({ ds, donVi = '', tieuDe }) {
  const max = Math.max(1, ...ds.map((x) => x.so));
  return (
    <figure>
      <ul className="space-y-2.5" aria-hidden>
        {ds.map((x) => (
          <li key={x.ten} className="grid grid-cols-[minmax(0,9rem)_1fr] items-center gap-3 text-[13px]">
            <span className="truncate text-slate-600" title={x.ten}>{x.ten}</span>
            <span className="flex items-center gap-2">
              <span className="moc-ngang h-4 rounded-r-[4px] bg-accent-600 transition-[width] duration-500" style={{ width: `${Math.max(2, (x.so / max) * 85)}%` }} />
              <span className="so font-semibold text-navy-900">{x.so}</span>
            </span>
          </li>
        ))}
      </ul>
      <BangSo tieuDe={tieuDe} cot={['Hạng mục', donVi || 'Số']} dong={ds.map((x) => [x.ten, x.so])} />
    </figure>
  );
}

// trục ngang chỉ dd/mm cho gọn; tooltip và bảng số đầy đủ dd/mm/yyyy
const nhanNgay = (n) => { const [, m, d] = n.split('-'); return `${d}/${m}`; };

/** Cột đứng theo ngày — chỉ ghi số ở cột hôm nay và cột cao nhất; số các ngày khác xem bằng rê chuột / phím Tab. */
export function CotNgay({ ds, donVi = '', tieuDe, cao = 140 }) {
  const [chon, setChon] = useState(null);
  const max = Math.max(1, ...ds.map((x) => x.so));
  const iMax = ds.reduce((b, x, i) => (x.so > ds[b].so ? i : b), 0);
  const tron = Math.ceil(max / 2) * 2; // vạch lưới giữa là số chẵn cho dễ đọc
  return (
    <figure onMouseLeave={() => setChon(null)}>
      <div className="relative" style={{ height: cao }}>
        {[1, 0.5].map((t) => (
          <div key={t} className="absolute inset-x-0 flex items-center gap-2" style={{ bottom: `${t * 100}%` }} aria-hidden>
            <span className="so w-6 shrink-0 text-right text-[10.5px] text-slate-400">{Math.round(tron * t)}</span>
            <span className="h-px flex-1 bg-slate-100" />
          </div>
        ))}
        <div className="absolute inset-y-0 left-8 right-0 flex items-end gap-[2px] border-b border-slate-200">
          {ds.map((x, i) => {
            const nhan = i === ds.length - 1 || (i === iMax && x.so > 0);
            return (
              <button key={x.ngay} type="button" onMouseEnter={() => setChon(i)} onFocus={() => setChon(i)} onBlur={() => setChon(null)}
                aria-label={`${ngayVN(x.ngay)}: ${x.so} ${donVi}`}
                className="group relative flex h-full flex-1 cursor-default items-end justify-center focus-visible:outline-offset-0">
                {/* vùng bấm cao hết khung, cột thật ≤24px */}
                <span className={clsx('moc-dung w-full max-w-6 rounded-t-[4px] transition-[height,background-color] duration-500', chon === i ? 'bg-cham-600' : 'bg-accent-600', !x.so && 'bg-slate-200')}
                  style={{ height: x.so ? `${(x.so / tron) * 100}%` : 2 }} />
                {nhan && <span className="so absolute text-[11px] font-semibold text-navy-900" style={{ bottom: `calc(${(x.so / tron) * 100}% + 4px)` }}>{x.so}</span>}
              </button>
            );
          })}
        </div>
        {chon !== null && (
          <div role="status" className="pointer-events-none absolute z-10 -translate-x-1/2 whitespace-nowrap rounded-lg bg-navy-900 px-2.5 py-1.5 text-[12px] text-white shadow-lg"
            style={{ left: `calc(2rem + (100% - 2rem) * ${(chon + 0.5) / ds.length})`, bottom: `calc(${(ds[chon].so / tron) * 100}% + 22px)` }}>
            <b className="so">{ds[chon].so}</b> {donVi} <span className="text-slate-300">· {ngayVN(ds[chon].ngay)}</span>
          </div>
        )}
      </div>
      <div className="ml-8 mt-1.5 flex text-[10.5px] text-slate-400" aria-hidden>
        {ds.map((x, i) => <span key={x.ngay} className="so flex-1 text-center">{i % 3 === 1 || i === ds.length - 1 ? (i === ds.length - 1 ? 'Nay' : nhanNgay(x.ngay)) : ''}</span>)}
      </div>
      <BangSo tieuDe={tieuDe} cot={['Ngày', donVi || 'Số']} dong={ds.map((x) => [ngayVN(x.ngay), x.so])} />
    </figure>
  );
}

// bảng số đầy đủ cho trình đọc màn hình (biểu đồ không bao giờ là cách duy nhất để đọc số)
function BangSo({ tieuDe, cot, dong }) {
  return (
    <table className="sr-only">
      {tieuDe && <caption>{tieuDe}</caption>}
      <thead><tr>{cot.map((c) => <th key={c}>{c}</th>)}</tr></thead>
      <tbody>{dong.map(([a, b]) => <tr key={a}><td>{a}</td><td>{b}</td></tr>)}</tbody>
    </table>
  );
}
