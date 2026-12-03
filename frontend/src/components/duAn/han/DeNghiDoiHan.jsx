/** Tab "Đề nghị đổi hạn" của trang Hạn: chờ tôi duyệt (DeNghiHanCho 415 — dùng chung với chuông) + tôi đã gửi (445). */
import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { BEN } from '../../../lib/hanDuAn';
import { BaoLoi, Nhan } from '../../HuyHieu';
import { DeNghiHanCho } from '../../module/DeNghiHan';

const TRANG_THAI = { cho: ['vang', 'Chờ duyệt'], duyet: ['xanh', 'Đã duyệt'], tu_choi: ['do', 'Bị từ chối'] };
const TEN_BEN = Object.fromEntries(BEN);

export default function DeNghiDoiHan({ lan }) {
  const [cho, setCho] = useState(null);
  const [gui, setGui] = useState(null);
  const [loi, setLoi] = useState('');
  const tai = useCallback(() => Promise.all([api.get('/han/de-nghi'), api.get('/han/de-nghi/toi-gui')])
    .then(([a, b]) => { setCho(a.data || []); setGui(b.data || []); setLoi(''); })
    .catch((e) => { setCho((x) => x || []); setGui((x) => x || []); setLoi(loiCua(e)); }), []);
  useEffect(() => { tai(); }, [tai, lan]);

  if (cho === null) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  return (
    <div className="space-y-4">
      <BaoLoi>{loi}</BaoLoi>
      {cho.length ? <div className="the overflow-hidden"><DeNghiHanCho ds={cho} tai={tai} /></div>
        : <p className="the px-4 py-6 text-center text-[13px] text-slate-500">Không có đề nghị đổi hạn nào chờ bạn duyệt.</p>}
      <section aria-label="Tôi đã gửi">
        <h2 className="mb-1.5 px-1 text-[12px] font-bold uppercase tracking-wide text-slate-600">Tôi đã gửi <span className="so font-semibold">· {gui.length}</span></h2>
        {!gui.length ? <p className="the px-4 py-6 text-center text-[13px] text-slate-500">Bạn chưa gửi đề nghị nào trong 30 ngày qua. Gửi từ thẻ Sản xuất / Lắp đặt (nút Đề nghị đổi hạn / Xin dời ngày lắp).</p>
          : (
            <ul className="the divide-y divide-slate-100">
              {gui.map((r) => {
                const [mau, chu] = TRANG_THAI[r.trang_thai];
                return (
                  <li key={r.id} className="flex flex-col gap-1 px-4 py-3 sm:flex-row sm:items-center sm:gap-4">
                    <div className="min-w-0 flex-1 text-[13px]">
                      {r.the_gui ? <Link to={`/modules/${r.module_ma}?record=${r.the_gui}`} className="block truncate text-[14px] font-semibold text-navy-900 hover:text-accent-700 hover:underline">
                        {r.loai === 'ngay_lap' ? 'Dời ngày lắp' : 'Đổi hạn'} · {r.ten_the}</Link>
                        : <span className="block truncate text-[14px] font-semibold">{r.loai === 'ngay_lap' ? 'Dời ngày lắp' : 'Đổi hạn'} · {r.ten_the}</span>}
                      <span className="so block text-xs text-slate-600">{r.han_cu ? ngayVN(r.han_cu) : 'chưa có'} → <b>{ngayVN(r.han_moi)}</b>{r.ben_tre && ` · ${TEN_BEN[r.ben_tre]}`} · {r.ly_do}</span>
                      {r.trang_thai !== 'cho' && <span className="block text-xs text-slate-500">{r.nguoi_duyet}{r.tra_loi && `: ${r.tra_loi}`}</span>}
                    </div>
                    <Nhan mau={mau}>{chu}</Nhan>
                  </li>);
              })}
            </ul>)}
      </section>
    </div>
  );
}
