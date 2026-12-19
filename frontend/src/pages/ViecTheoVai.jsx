/**
 * Việc theo vai (báo cáo PM 1.6, 420) — /projects/tasks, ba tab cho công ty đang chọn:
 *   Của tôi (viec_cua_toi 253: mình làm / cùng làm) · Tôi giao (mình tạo, người khác làm hoặc chưa có người) · Tôi giám sát (giam_sat_id 240).
 * Chỉ việc chưa xong trên thẻ mình xem được (hàm SQL lọc) — không lộ thêm việc nào. "Tôi giao" / "Tôi giám sát" giữ cả việc còn mở trên deal đã đóng.
 * Bấm việc mở thẻ ở tab Công việc. Tab lưu trên ?role=.
 */
import { useEffect, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { Eye, ListTodo, RefreshCw, Send } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';

const VAI = [
  ['cua_toi', 'Của tôi', ListTodo, 'Bạn không có việc nào đang mở ở công ty này.'],
  ['giao', 'Tôi giao', Send, 'Chưa có việc nào bạn giao cho người khác còn mở. Giao việc ở trang dự án hoặc trong thẻ.'],
  ['giam_sat', 'Tôi giám sát', Eye, 'Bạn chưa giám sát việc nào đang mở. Người giao việc chọn người giám sát trong hộp việc của thẻ.'],
];

export default function ViecTheoVai() {
  const { congTy } = useAuth();
  const [tham, setTham] = useSearchParams();
  const di = useNavigate();
  const vai = VAI.some(([k]) => k === tham.get('role')) ? tham.get('role') : 'cua_toi';
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [lan, setLan] = useState(0);
  useEffect(() => {
    let bo = false;
    setDs(null); setLoi('');
    const goi = vai === 'cua_toi' ? api.get('/theo-doi-module/viec-cua-toi', { params: { cong_ty_id: congTy.id } })
      : api.get('/theo-doi-module/viec-theo-vai', { params: { cong_ty_id: congTy.id, vai } });
    goi.then((r) => { if (!bo) setDs(r.data); }).catch((e) => { if (!bo) { setDs([]); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [congTy.id, vai, lan]);

  const nay = homNay();
  const [, tenVai, , trong] = VAI.find(([k]) => k === vai);
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Việc', tenVai]} tieuDe="Việc theo vai" phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <button onClick={() => setLan((x) => x + 1)} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
      </DauTrang>
      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1 max-md:flex-wrap" role="tablist" aria-label="Vai">
        {VAI.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={vai === k} onClick={() => setTham(k === 'cua_toi' ? {} : { role: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3.5 py-2 text-[13px] font-semibold transition',
              vai === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
            <Icon className="size-4" aria-hidden />{t}{vai === k && ds && <span className="so font-normal text-slate-500">{ds.length}</span>}</button>))}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />
        : !ds.length ? (!loi && <p className="the py-10 text-center text-[13px] text-slate-500">{trong}</p>)
          : (
            <ul className="the divide-y divide-slate-100" aria-label={`Việc ${tenVai.toLowerCase()}`}>
              {ds.map((v) => {
                const qua = v.han && v.han < nay;
                const duong = `/modules/${v.module_ma}?record=${v.ban_ghi_id}&card_tab=${v.ps_nguon || v.phat_sinh ? 'phat_sinh' : 'cong_viec'}`;
                return (
                  <li key={v.id} onClick={(e) => { if (!e.target.closest('a, button')) di(duong); }}
                    className="flex cursor-pointer flex-col gap-1 px-4 py-3 hover:bg-slate-50 sm:flex-row sm:items-center sm:gap-4">
                    <div className="min-w-0 flex-1">
                      <Link to={duong}
                        className="block truncate text-[14px] font-semibold text-navy-900 hover:text-accent-700 hover:underline">{v.tieu_de}</Link>
                      <span className="so block truncate text-xs text-slate-500">#{v.so} {v.the} · {v.module}{v.buoc && ` · ${v.buoc}`}</span>
                    </div>
                    {vai !== 'cua_toi' ? <span className="truncate text-[13px] text-slate-700 sm:w-44">{v.nguoi_lam || <span className="text-amber-700">Chưa có người làm</span>}</span>
                      : v.cung_lam && <Nhan>Cùng làm</Nhan>}
                    <span className={clsx('so shrink-0 text-[13px] sm:w-32 sm:text-right', qua ? 'font-semibold text-rose-700' : 'text-slate-600')}>
                      {v.han ? `${qua ? 'Quá hạn ' : ''}${ngayVN(v.han)}${v.han_gio ? ` ${v.han_gio}` : ''}` : 'Chưa có hạn'}</span>
                  </li>);
              })}
            </ul>)}
    </div>
  );
}
