/** Tab "Sắp tới" của trang Hạn (445): mốc chia Quá hạn · Hôm nay · N ngày tới. Không nút trên dòng — bấm tên mở thẻ. */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { AlarmClock, Factory, Package, UserCheck, Wallet, Wrench } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { LOAI_MOC, PHAN, mocXuong, nhomHan, soNgay } from '../../../lib/hanDuAn';
import { congNgay } from '../../../lib/lichLap';
import { BaoLoi } from '../../HuyHieu';
import { NhanPhan } from '../DangO';

const ICON = { han_the: AlarmClock, hoan_thien: Factory, lay_hang: Package, ngay_lap: Wrench, han_khach: UserCheck, dot_tt: Wallet };
const TEN_PHAN = Object.fromEntries(PHAN);

export default function HanSapToi({ congTy, sap, loc, lan }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [xuong, setXuong] = useState([]);   // G14: thẻ Sản xuất (ngày hoàn thiện, ngày lắp) — chỉ tải khi có quyền xem Sản xuất; lỗi thì bỏ qua, không chặn trang
  const xemSx = useAuth().coQuyen('san_xuat.xem', congTy);
  useEffect(() => {
    let bo = false;
    setDs(null); setLoi(''); setXuong([]);
    api.get('/han/sap-toi', { params: { cong_ty_id: congTy, sap } }).then((r) => { if (!bo) setDs(r.data || []); })
      .catch((e) => { if (!bo) { setDs([]); setLoi(loiCua(e)); } });
    if (xemSx) api.get('/ban-ghi/ke-hoach-xuong', { params: { cong_ty_id: congTy, tu: homNay(), den: congNgay(homNay(), sap) } })
      .then((r) => { if (!bo) setXuong(r.data?.the || []); }).catch(() => {});
    return () => { bo = true; };
  }, [congTy, sap, lan, xemSx]);

  if (ds === null) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  const nay = homNay();
  const tat = [...ds, ...mocXuong(xuong, congNgay(nay, sap), ds)].sort((a, b) => (a.ngay < b.ngay ? -1 : a.ngay > b.ngay ? 1 : a.so - b.so));
  const n = nhomHan(tat.filter((m) => (!loc.phan || m.phan === loc.phan) && (!loc.cua_toi || m.cua_toi)), nay);
  const nhom = [['qua_han', 'Quá hạn', 'text-rose-700'], ['hom_nay', 'Hôm nay', 'text-orange-700'], ['sap_toi', `${sap} ngày tới`, 'text-slate-600']];
  return <>
    <BaoLoi>{loi}</BaoLoi>
    {!loi && !nhom.some(([k]) => n[k].length) && <p className="the py-10 text-center text-[13px] text-slate-500">Không có mốc nào quá hạn hoặc tới hạn trong {sap} ngày tới.</p>}
    <div className="space-y-4">
      {nhom.filter(([k]) => n[k].length).map(([k, ten, mau]) => (
        <section key={k} aria-label={ten}>
          <h2 className={clsx('mb-1.5 px-1 text-[12px] font-bold uppercase tracking-wide', mau)}>{ten} <span className="so font-semibold">· {n[k].length}</span></h2>
          <ul className="the divide-y divide-slate-100">
            {n[k].map((m) => {
              const Icon = ICON[m.loai];
              const tre = soNgay(m.ngay, nay);
              return (
                <li key={`${m.loai}-${m.ban_ghi_id}-${m.noi_dung || ''}-${m.ngay}`} className="flex flex-col gap-1 px-4 py-3 sm:flex-row sm:items-center sm:gap-4">
                  <span className="flex min-w-0 flex-1 items-center gap-3">
                    <span className="grid size-8 shrink-0 place-items-center rounded-full bg-slate-100 text-slate-600" title={LOAI_MOC[m.loai]}><Icon className="size-4" aria-hidden /></span>
                    <span className="min-w-0">
                      <Link to={`/modules/${m.phan}?record=${m.ban_ghi_id}`} className="block truncate text-[14px] font-semibold text-navy-900 hover:text-accent-700 hover:underline">
                        {LOAI_MOC[m.loai]}{m.noi_dung && `: ${m.noi_dung}`}</Link>
                      <span className="so block truncate text-xs text-slate-500">#{m.so} {m.ten}{m.phu_trach && ` · ${m.phu_trach}`}</span>
                    </span>
                  </span>
                  <NhanPhan phan={m.phan} ten={TEN_PHAN[m.phan]} />
                  <span className={clsx('so shrink-0 text-[13px] sm:w-36 sm:text-right', k === 'qua_han' ? 'font-semibold text-rose-700' : k === 'hom_nay' ? 'font-semibold text-orange-700' : 'text-slate-600')}>
                    {k === 'qua_han' ? `Quá ${tre} ngày · ${ngayVN(m.ngay)}` : k === 'hom_nay' ? `Hôm nay${m.gio ? ` · ${m.gio}` : ''}` : `${ngayVN(m.ngay)}${m.gio ? ` ${m.gio}` : ''}`}</span>
                </li>);
            })}
          </ul>
        </section>))}
    </div>
  </>;
}
