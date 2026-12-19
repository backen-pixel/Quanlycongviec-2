/** Tab "Lịch sử gia hạn" của trang Hạn (445): ô đếm theo bên gây trễ (bấm để lọc) + bảng các lần đổi hạn có lý do. Chỉ xem. */
import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN, ngayVN } from '../../../lib/dinhDang';
import { BEN, PHAN, benCua, demTheoBen, docLyDo, soNgay } from '../../../lib/hanDuAn';
import { BaoLoi } from '../../HuyHieu';
import { NhanPhan } from '../DangO';

const MAU = { khach: ['bg-violet-500', 'text-violet-700'], noi_bo: ['bg-amber-500', 'text-amber-700'], ben_thu_ba: ['bg-sky-500', 'text-sky-700'], khong_ghi: ['bg-slate-400', 'text-slate-600'] };
const TEN_BEN = Object.fromEntries(BEN);
const TEN_PHAN = Object.fromEntries(PHAN);

export default function LichSuGiaHan({ congTy, ngay, loc, chonBen, lan }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [thu, setThu] = useState(0);
  useEffect(() => {
    let bo = false;
    setDs(null); setLoi('');
    api.get('/han/lich-su', { params: { cong_ty_id: congTy, ngay } }).then((r) => { if (!bo) setDs(r.data || []); })
      .catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [congTy, ngay, lan, thu]);
  const theoPhan = useMemo(() => (ds || []).filter((r) => !loc.phan || r.phan === loc.phan), [ds, loc.phan]);
  const dem = useMemo(() => demTheoBen(theoPhan), [theoPhan]);

  // lỗi: chỉ báo lỗi, không vẽ bốn ô "0 lần" như thể không ai đổi hạn
  if (loi) return <BaoLoi thuLai={() => setThu((x) => x + 1)}>{loi}</BaoLoi>;
  if (ds === null) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  const tong = BEN.reduce((s, [k]) => s + dem[k].lan, 0);
  const hien = theoPhan.filter((r) => !loc.ben || benCua(r) === loc.ben);
  return <>
    <section className="the mb-4 p-4" aria-label="Chậm do ai">
      <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
        {BEN.map(([k, t]) => (
          <button key={k} onClick={() => chonBen(k)} aria-pressed={loc.ben === k}
            className={clsx('rounded-xl border p-3 text-left transition', loc.ben === k ? 'border-accent-600 ring-2 ring-accent-100' : 'border-slate-200 hover:border-slate-300')}>
            <span className={clsx('flex items-center gap-1.5 text-[12px] font-bold uppercase tracking-wide', MAU[k][1])}><span className={clsx('size-2 rounded-full', MAU[k][0])} />{t}</span>
            <span className="so mt-1 block text-2xl font-semibold text-navy-900">{dem[k].lan} <span className="text-[13px] font-normal text-slate-500">lần</span></span>
            <span className="so block text-xs text-slate-500">{dem[k].ngay} ngày bị dời</span>
          </button>))}
      </div>
      {tong > 0 && (
        <div className="mt-3 flex h-2.5 overflow-hidden rounded-full bg-slate-100" role="img"
          aria-label={BEN.map(([k, t]) => `${t} ${Math.round((dem[k].lan / tong) * 100)}%`).join(', ')}>
          {BEN.map(([k]) => dem[k].lan > 0 && <span key={k} className={MAU[k][0]} style={{ width: `${(dem[k].lan / tong) * 100}%` }} />)}
        </div>)}
    </section>
    {!hien.length ? (<p className="the py-10 text-center text-[13px] text-slate-500">Không có lần đổi hạn nào{loc.ben && ` do ${TEN_BEN[loc.ben].toLowerCase()}`} trong khoảng này.</p>)
      : (
        <div className="the overflow-x-auto">
          <table className="bang-dinh w-full min-w-[820px] text-[13px]">
            <thead className="border-b border-slate-200 text-left text-[11px] font-bold uppercase tracking-wide text-slate-500">
              <tr><th className="px-4 py-2.5">Lúc</th><th className="px-3 py-2.5">Thẻ</th><th className="px-3 py-2.5">Loại</th><th className="px-3 py-2.5">Từ → sang</th>
                <th className="px-3 py-2.5">Bên gây trễ</th><th className="px-3 py-2.5">Người đổi</th><th className="px-4 py-2.5">Lý do</th></tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {hien.map((r, i) => {
                const { loai, noiDung } = docLyDo(r.ly_do);
                const ben = benCua(r);
                const lech = soNgay(r.tu, r.sang);
                return (
                  <tr key={`${r.ban_ghi_id}-${r.luc}-${i}`} className="align-top">
                    <td className="so whitespace-nowrap px-4 py-2.5 text-slate-600">{gioNgayVN(r.luc)}</td>
                    <td className="max-w-56 px-3 py-2.5">
                      <Link to={`/modules/${r.phan}?record=${r.ban_ghi_id}`} className="block truncate font-semibold text-navy-900 hover:text-accent-700 hover:underline">#{r.so} {r.ten}</Link>
                      <span className="mt-1 inline-block"><NhanPhan phan={r.phan} ten={TEN_PHAN[r.phan]} /></span>
                    </td>
                    <td className="whitespace-nowrap px-3 py-2.5">{loai}</td>
                    <td className="so whitespace-nowrap px-3 py-2.5">{r.tu ? ngayVN(r.tu) : 'chưa có'} → {r.sang ? ngayVN(r.sang) : 'bỏ'}
                      {lech != null && lech !== 0 && <span className={clsx('ml-1.5 text-xs font-semibold', lech > 0 ? 'text-rose-700' : 'text-emerald-700')}>{lech > 0 ? `+${lech}` : lech} ngày</span>}</td>
                    <td className={clsx('whitespace-nowrap px-3 py-2.5 font-semibold', ben ? MAU[ben][1] : 'text-slate-400')}>{ben ? TEN_BEN[ben] : '—'}</td>
                    <td className="whitespace-nowrap px-3 py-2.5">{r.nguoi || '—'}</td>
                    <td className="max-w-72 truncate px-4 py-2.5 text-slate-600" title={noiDung}>{noiDung}</td>
                  </tr>);
              })}
            </tbody>
          </table>
        </div>)}
  </>;
}
