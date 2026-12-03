/** 425 (2.7): hộp gợi ý gia hạn theo phát sinh ảnh hưởng hạn. Liệt kê thẻ trong chuỗi (thẻ này + Sản xuất / Lắp đặt đi ra từ nó) với hạn mới
 *  = hạn cũ + N ngày; người dùng chọn bên gây trễ (465: không chọn sẵn), bỏ chọn thẻ không muốn dời rồi bấm Gia hạn.
 *  POST /hanh-trinh/phat-sinh/:id/gia-han (gia_han_theo_phat_sinh 465): máy chủ tính hạn mới, gia hạn từng thẻ qua sua_ban_ghi 405
 *  (lý do "Phát sinh: …"), mỗi phát sinh một lần. Không tự dời gì khi chưa bấm. */
import { useEffect, useState } from 'react';
import { CalendarClock, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { goiYGiaHan, lyDoGiaHan } from '../../../lib/giaHanPhatSinh';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { BEN } from '../HopGiaHan';

export default function HopGiaHanPhatSinh({ the, ps, dong, xong }) {
  const [ds, setDs] = useState(null);
  const [bo, setBo] = useState({});   // id thẻ bỏ chọn
  const [ketQua, setKetQua] = useState({});   // id → 'ok' | câu lỗi
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const [ben, setBen] = useState('');
  useEffect(() => {
    api.get(`/hanh-trinh/${the.id}`).then((r) => setDs(goiYGiaHan(r.data, ps.so_ngay_han))).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [the.id, ps.so_ngay_han]);
  const chon = (ds || []).filter((x) => !bo[x.id] && ketQua[x.id] !== 'ok');
  const ly = lyDoGiaHan(ps);

  async function giaHan() {
    setDang(true); setLoi('');
    let kq;
    try { kq = { ...ketQua, ...(await api.post(`/hanh-trinh/phat-sinh/${ps.id}/gia-han`, { ben_tre: ben, the: chon.map((x) => x.id) })).data }; }
    catch (e) { setLoi(loiCua(e)); setDang(false); return; }
    setKetQua(kq); setDang(false);
    if (Object.values(kq).some((v) => v === 'ok')) xong();
    if (chon.every((x) => kq[x.id] === 'ok')) dong();
  }

  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={`Gia hạn theo phát sinh (+${ps.so_ngay_han} ngày)`} moTa={ps.loai} dong={dong}
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Bỏ qua</button>
          <button type="button" onClick={giaHan} disabled={dang || !chon.length || !ben || !ps.id} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}Gia hạn {chon.length} thẻ</button></>}>
        {!ds ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" />
          : !ds.length ? <p className="text-[13px] text-slate-500">Không có thẻ nào đang mở và có hạn để gia hạn.</p>
          : <ul className="space-y-2">{ds.map((x) => (
            <li key={x.id} className="rounded-lg border border-slate-200 px-3 py-2 text-[13px]">
              <label className="flex items-start gap-2">
                <input type="checkbox" className="mt-0.5" checked={!bo[x.id]} disabled={ketQua[x.id] === 'ok'} onChange={(e) => setBo({ ...bo, [x.id]: !e.target.checked })} />
                <span className="min-w-0 flex-1"><span className="block truncate font-semibold text-navy-900">{x.module} #{x.so} {x.tieu_de}</span>
                  <span className="text-slate-600">Hạn {ngayVN(x.cu)} → <b>{ngayVN(x.moi)}</b></span>
                  {ketQua[x.id] === 'ok' && <span className="ml-2 font-semibold text-emerald-700">Đã gia hạn</span>}
                  {ketQua[x.id] && ketQua[x.id] !== 'ok' && <span className="block text-rose-600">{ketQua[x.id]}</span>}</span>
              </label>
            </li>))}</ul>}
        <fieldset className="mt-3"><legend className="nhan-truong">Bên gây trễ *</legend>
          <div className="flex flex-wrap gap-2">{BEN.map(([k, t]) => (
            <label key={k} className="flex items-center gap-1.5 text-sm"><input type="radio" name="ben_tre_ps" checked={ben === k} onChange={() => setBen(k)} />{t}</label>))}</div>
        </fieldset>
        <p className="mt-3 text-xs text-slate-500">Lý do ghi vào nhật ký thẻ: {ly}. Mỗi phát sinh chỉ gia hạn một lần.</p>
        <BaoLoi>{loi}</BaoLoi>
      </HopThoai>
    </div>
  );
}
