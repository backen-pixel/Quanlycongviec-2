/**
 * Kế hoạch SX & VC/LĐ (270, theo QLCV1 "Thiết lập kế hoạch SX & VC/LĐ" ở đầu chi tiết deal) — mở từ nút Thao tác của deal.
 *   · Chưa có thẻ Sản xuất: chọn xưởng, trường của Sản xuất (Phân loại…), ngày lắp hẹn khách, xem lịch lùi theo cột của xưởng → bàn giao
 *     (deal không đổi cột — muốn chuyển cột thì kéo vào cột có cờ "Bàn giao Sản xuất" như cũ).
 *   · Đã có: thẻ Sản xuất (xưởng, cột, tiếp nhận, hạn) + đổi ngày lắp (thẻ SX nhận theo, hạn tính lại, xưởng được báo).
 *   · Vận chuyển – Lắp đặt: thẻ lắp đặt (đơn vị, cột, ngày giao, tiếp nhận) hoặc nhắc khi nào được bàn giao.
 *   Quyền do hàm SQL quyết (cần quyền sửa deal).
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { CalendarClock, CheckCircle2, Factory, Inbox, Loader2, Truck } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { lichLui } from '../../../lib/keHoachSx';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { OTruong } from '../KhoiTruong';

const TIEU = 'flex items-center gap-1.5 text-[12px] font-semibold uppercase tracking-wide text-slate-500';

// Một thẻ trong chuỗi (tóm tắt từ hành trình): số + tên (mở được thì là link), công ty, cột, tiếp nhận, ngày giao / hạn
function DongThe({ x, dong }) {
  const ten = <><span className="so text-accent-600">#{x.so}</span> {x.tieu_de}</>;
  return (
    <li className="rounded-lg border border-slate-200 bg-white px-3 py-2 text-[13px]">
      <p className="font-medium text-slate-800">{x.mo_duoc ? <Link to={`/modules/${x.module_ma}?record=${x.id}`} onClick={dong} className="hover:underline">{ten}</Link> : ten}</p>
      <p className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1 text-slate-600">
        <span>{x.cong_ty}</span>
        {x.buoc && <Nhan mau={x.buoc_loai === 'thang' ? 'xanh' : x.buoc_loai === 'huy' ? 'do' : 'lam'}>{x.buoc}</Nhan>}
        {x.tiep_nhan_luc
          ? <span className="flex items-center gap-1 text-emerald-700"><CheckCircle2 className="size-3.5" aria-hidden />Đã tiếp nhận</span>
          : <span className="flex items-center gap-1 text-amber-700"><Inbox className="size-3.5" aria-hidden />Chờ tiếp nhận</span>}
        {x.module_ma === 'ldvc' && <span>Giao: {x.ngay_giao ? <b className="so">{ngayVN(x.ngay_giao)}</b> : 'chưa đặt'}</span>}
        {x.han_chot && !x.ket_thuc_luc && <span className={clsx(x.qua_han && 'font-semibold text-rose-600')}>Hạn cột: <span className="so">{ngayVN(x.han_chot)}</span></span>}
        {x.phu_trach && <span>{x.phu_trach}</span>}
      </p>
    </li>
  );
}

export default function HopKeHoachSx({ the, dong, xong }) {
  const [ht, setHt] = useState(null);     // hành trình: { the: [...] }
  const [xg, setXg] = useState(null);     // ds_cong_ty_xuong: { cong_ty: [{ id, ten, buoc }], truong, ngay_lap }
  const [ct, setCt] = useState('');
  const [tr, setTr] = useState({});
  const [ngay, setNgay] = useState(the.ngay_lap || '');
  const [xacNhan, setXacNhan] = useState(false);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    Promise.all([api.get(`/hanh-trinh/${the.id}`), api.get(`/hanh-trinh/${the.id}/xuong`)])
      .then(([a, b]) => { setHt(a.data); setXg(b.data); setCt(b.data.cong_ty[0]?.id || ''); })
      .catch((e) => setLoi(loiCua(e)));
  }, [the.id]);

  const sx = (ht?.the || []).filter((x) => x.module_ma === 'san_xuat');
  const ld = (ht?.the || []).filter((x) => x.module_ma === 'ldvc');
  const coSx = sx.length > 0;
  // lịch lùi theo cột của xưởng đã nhận (có thẻ) hoặc xưởng đang chọn
  const xuong = xg?.cong_ty.find((c) => c.id === (coSx ? sx[0].cong_ty_id : ct));
  const lich = lichLui(xuong?.buoc, ngay, homNay());
  const conNgay = ngay ? Math.round((new Date(`${ngay}T00:00`) - new Date(`${homNay()}T00:00`)) / 864e5) : null;
  const thieu = xg ? xg.truong.filter((f) => f.bat_buoc && (tr[f.id] == null || tr[f.id] === '' || (Array.isArray(tr[f.id]) && !tr[f.id].length))) : [];
  const doiNgay = coSx && (ngay || null) !== (the.ngay_lap || null);

  async function gui() {
    setDang(true); setLoi('');
    try {
      if (coSx) { await api.put(`/ban-ghi/${the.id}/ngay-lap`, { ngay_lap: ngay || null }); xong('Đã đổi ngày lắp — thẻ Sản xuất nhận theo, hạn xưởng tính lại.'); return; }
      const r = await api.post(`/hanh-trinh/${the.id}/san-xuat`, { cong_ty_id: ct, ngay_lap: ngay, truong: tr });
      xong(r.data?.id ? 'Đã bàn giao Sản xuất — xưởng được báo.' : 'Bàn giao đang chờ duyệt theo quy trình.');
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }

  const sanSang = ht && xg;
  return (
    <HopThoai tieuDe="Kế hoạch SX & VC/LĐ" dong={dong} rong="max-w-2xl"
      moTa={<>Deal <b>{the.tieu_de}</b> — xưởng sản xuất, ngày lắp hẹn khách và đơn vị lắp đặt. Hạn từng cột ở xưởng tính lùi từ ngày lắp.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        {sanSang && (coSx
          ? <button onClick={gui} disabled={!doiNgay || dang} data-huong-dan="ke-hoach-sx-ld" className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}Lưu ngày lắp</button>
          : <button onClick={gui} disabled={!ct || !ngay || thieu.length > 0 || !xacNhan || dang} data-huong-dan="ke-hoach-sx-ld" className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Bàn giao Sản xuất</button>)}</>}>
      {!sanSang ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-48 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="space-y-5">
          <section className="space-y-2">
            <h4 className={TIEU}><Factory className="size-3.5" aria-hidden />Sản xuất</h4>
            {coSx ? <ul className="space-y-2">{sx.map((x) => <DongThe key={x.id} x={x} dong={dong} />)}</ul> : <>
              {!xg.cong_ty.length && <BaoLoi>Chưa có công ty nào trong hệ sinh thái dùng module Sản xuất — bật ở trang Công ty / Khối trước.</BaoLoi>}
              <label className="block"><span className="nhan-truong">Xưởng sản xuất <span className="text-rose-600">*</span></span>
                <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">
                  {xg.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
              <div className="grid gap-3 sm:grid-cols-2">
                {xg.truong.map((f) => (
                  <label key={f.id} className="block"><span className="nhan-truong">{f.ten}{f.bat_buoc && <span className="text-rose-600"> *</span>}</span>
                    <OTruong f={f} value={tr[f.id]} onDoi={(v) => setTr((x) => ({ ...x, [f.id]: v }))} /></label>))}
              </div></>}
            <label className="block"><span className="nhan-truong">Ngày lắp hẹn khách {!coSx && <span className="text-rose-600">*</span>}</span>
              <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày lắp hẹn khách" />
              {conNgay != null && <span className={clsx('mt-1 block text-xs', conNgay < 0 ? 'text-rose-600' : 'text-slate-500')}>
                {conNgay < 0 ? `Đã qua ${-conNgay} ngày` : conNgay === 0 ? 'Hôm nay' : `Còn ${conNgay} ngày tới ngày lắp`}</span>}</label>
          </section>

          {ngay && xuong && (
            <section className="rounded-xl border border-indigo-100 bg-indigo-50/60 px-3 py-2.5">
              <h4 className={clsx(TIEU, '!text-indigo-800')}><CalendarClock className="size-3.5" aria-hidden />Lịch theo ngày lắp {ngayVN(ngay)} · {xuong.ten}</h4>
              {lich.length ? (
                <ol className="mt-2 space-y-1 text-[13px]">
                  {lich.map((r, i) => (
                    <li key={i} className="flex items-baseline gap-2">
                      <span className="min-w-0 flex-1 text-slate-700">{r.ten}</span>
                      <span className="text-xs text-slate-500">lắp − {r.so_ngay} ngày</span>
                      <span className={clsx('so w-24 text-right font-semibold', r.daQua ? 'text-rose-600' : 'text-slate-800')}>{ngayVN(r.ngay)}</span>
                    </li>))}
                  <li className="flex items-baseline gap-2 border-t border-indigo-100 pt-1 font-semibold text-indigo-900">
                    <span className="flex-1">Lắp đặt tại nhà khách</span><span className="so w-24 text-right">{ngayVN(ngay)}</span></li>
                </ol>) : <p className="mt-1 text-[13px] text-slate-600">Xưởng chưa cài số ngày trước lắp cho cột nào (Cài đặt Sản xuất → Hạn xử lý) — thẻ chưa có hạn theo ngày lắp.</p>}
              {lich.some((r) => r.daQua) && <p className="mt-2 text-xs font-medium text-rose-700">Có cột đã quá hạn ngay từ đầu — nên lùi ngày lắp hoặc báo xưởng làm gấp.</p>}
            </section>)}

          <section className="space-y-2">
            <h4 className={TIEU}><Truck className="size-3.5" aria-hidden />Vận chuyển – Lắp đặt</h4>
            {ld.length ? <ul className="space-y-2">{ld.map((x) => <DongThe key={x.id} x={x} dong={dong} />)}</ul>
              : <p className="text-[13px] text-slate-600">Chưa bàn giao lắp đặt. Khi thẻ Sản xuất tới cột có cờ "Bàn giao Lắp đặt", xưởng chọn đơn vị lắp và ngày giao hàng.</p>}
          </section>

          {!coSx && (
            <label className="flex items-start gap-2.5 rounded-xl border border-accent-600/20 bg-accent-50/60 px-3 py-2.5 text-[13px]">
              <input type="checkbox" checked={xacNhan} onChange={(e) => setXacNhan(e.target.checked)} className="mt-0.5 size-4" />
              <span><b>Tôi xác nhận</b> xưởng, phân loại và ngày lắp bên trên là đúng trước khi bàn giao.</span></label>)}
          <BaoLoi>{loi}</BaoLoi>
        </div>)}
    </HopThoai>
  );
}
