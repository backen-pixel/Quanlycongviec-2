/**
 * Kế hoạch SX & VC/LĐ (270, theo QLCV1 "Thiết lập kế hoạch SX & VC/LĐ" ở đầu chi tiết deal) — mở từ nút Thao tác của deal.
 *   · Chưa có thẻ Sản xuất: chọn xưởng, trường của Sản xuất (Phân loại…), ngày lắp hẹn khách, xem lịch lùi theo cột của xưởng → bàn giao
 *     (deal không đổi cột — muốn chuyển cột thì kéo vào cột có cờ "Bàn giao Sản xuất" như cũ).
 *   · Đã có: thẻ Sản xuất (xưởng, cột, tiếp nhận, hạn) + đổi ngày lắp (thẻ SX nhận theo, hạn tính lại, xưởng được báo).
 *   · Vận chuyển – Lắp đặt: thẻ lắp đặt (đơn vị, cột, ngày giao, tiếp nhận); chưa có thì (271) chọn đơn vị lắp + ngày lấy hàng + ghi chú VC
 *     → tạo trước thẻ Lắp đặt (như cột "Lắp đặt tạm" QLCV1), hoặc để trống cho xưởng bàn giao sau.
 *   Quyền do hàm SQL quyết (cần quyền sửa deal).
 */
import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { CalendarClock, CheckCircle2, Factory, Inbox, Loader2, Truck } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { demNgayLamViec, lichLui, ngayTiepNhan, quyDinh7Ngay } from '../../../lib/keHoachSx';
import { congNgay } from '../../../lib/lichLap';
import { useLichCongTy } from '../../../lib/lich';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { OTruong } from '../KhoiTruong';
import LichKeHoach from './LichKeHoach';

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
        {x.module_ma === 'ldvc' && <span>Giao: {x.ngay_giao ? <b className="so">{ngayVN(x.ngay_giao)}{x.gio_giao ? ` · ${x.gio_giao.slice(0, 5)}` : ''}</b> : 'chưa đặt'}</span>}
        {x.han_chot && !x.ket_thuc_luc && <span className={clsx(x.qua_han && 'font-semibold text-rose-600')}>Hạn cột: <span className="so">{ngayVN(x.han_chot)}</span></span>}
        {x.phu_trach && <span>{x.phu_trach}</span>}
      </p>
    </li>
  );
}

// Giờ nhanh Sáng 08:00 / Chiều 14:00 + ô giờ khác (giờ lắp, giờ lấy hàng — như QLCV1)
function ChonGio({ gio, doi, nhan, tat }) {
  return (
    <div className="flex items-center gap-1">
      {[['08:00', 'Sáng'], ['14:00', 'Chiều']].map(([g, t]) => (
        <button key={g} type="button" disabled={tat} onClick={() => doi(gio === g ? '' : g)} aria-pressed={gio === g}
          className={clsx('h-9 rounded-lg border px-2.5 text-xs font-semibold disabled:opacity-40', gio === g ? 'border-teal-600 bg-teal-600 text-white' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>{t}</button>))}
      <input type="time" value={gio} disabled={tat} onChange={(e) => doi(e.target.value)} className="o-nhap so !h-9 !w-28 text-[13px]" aria-label={nhan} /></div>
  );
}

// 281: đèn ưu tiên cho xưởng (QLCV1): Đỏ = cao, Xanh = thấp; không chọn = theo ưu tiên của deal
const DEN = [['cao', 'Đỏ · Quá gấp', 'bg-rose-500', 'border-rose-500 bg-rose-500 text-white'], ['thap', 'Xanh · Có thể chậm', 'bg-emerald-500', 'border-emerald-500 bg-emerald-500 text-white']];

export default function HopKeHoachSx({ the, dong, xong }) {
  const [ht, setHt] = useState(null);     // hành trình: { the: [...] }
  const [xg, setXg] = useState(null);     // ds_cong_ty_xuong: { cong_ty: [{ id, ten, buoc }], truong, ngay_lap }
  const [ct, setCt] = useState('');
  const [tr, setTr] = useState({});
  const [ngay, setNgay] = useState(the.ngay_lap || '');
  const [xacNhan, setXacNhan] = useState(false);
  const [vc, setVc] = useState({ ct: '', ngay: '', gio: '', ghi: '' });
  const [den, setDen] = useState('');   // 271: kế hoạch lắp đặt — trống đơn vị = để xưởng bàn giao sau
  const [gio, setGio] = useState(the.gio_lap?.slice(0, 5) || '');   // 279: giờ lắp (Sáng 08:00 / Chiều 14:00 / giờ khác)
  const [soNgay, setSoNgay] = useState(the.so_ngay_lap || 1);       // 279: lắp nhiều ngày liền
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const tai = useCallback(() => Promise.all([api.get(`/hanh-trinh/${the.id}`), api.get(`/hanh-trinh/${the.id}/xuong`)])
    .then(([a, b]) => {
      setHt(a.data); setXg(b.data); setCt((c) => c || b.data.cong_ty[0]?.id || '');
      // 281: chưa bàn giao, deal chưa có ngày lắp → mặc định hôm nay + 9 (QLCV1)
      if (!the.ngay_lap && !a.data.the.some((x) => x.module_ma === 'san_xuat')) setNgay((n) => n || congNgay(homNay(), 9));
    })
    .catch((e) => setLoi(loiCua(e))), [the.id, the.ngay_lap]);
  useEffect(() => { tai(); }, [tai]);

  const sx = (ht?.the || []).filter((x) => x.module_ma === 'san_xuat');
  const ld = (ht?.the || []).filter((x) => x.module_ma === 'ldvc');
  const coSx = sx.length > 0;
  // lịch lùi theo cột của xưởng đã nhận (có thẻ) hoặc xưởng đang chọn
  const xuong = xg?.cong_ty.find((c) => c.id === (coSx ? sx[0].cong_ty_id : ct));
  const lich = lichLui(xuong?.buoc, ngay, homNay());
  const conNgay = ngay ? Math.round((new Date(`${ngay}T00:00`) - new Date(`${homNay()}T00:00`)) / 864e5) : null;
  const thieu = xg ? xg.truong.filter((f) => f.bat_buoc && (tr[f.id] == null || tr[f.id] === '' || (Array.isArray(tr[f.id]) && !tr[f.id].length))) : [];
  const doiNgay = coSx && (ngay || null) !== (the.ngay_lap || null);
  const doiLich = coSx && ((gio || null) !== (the.gio_lap?.slice(0, 5) || null) || soNgay !== (the.so_ngay_lap || 1));
  const chuaChot = !coSx && xg && !xg.da_chot;   // 279: chỉ bàn giao khi deal đã chốt
  // 279: ngày làm việc (lịch công ty của deal) + ngày xưởng tiếp nhận dự kiến (lịch công ty xưởng)
  const hom = homNay();
  const lichDeal = useLichCongTy(the.cong_ty_id);
  const lichXuong = useLichCongTy(coSx ? sx[0]?.cong_ty_id : ct);
  const namLap = Number((ngay || hom).slice(0, 4));
  const { napNam: napDeal } = lichDeal; const { napNam: napXuong } = lichXuong;
  useEffect(() => {
    for (const n of new Set([Number(hom.slice(0, 4)), namLap])) { napDeal(n); napXuong(n); }
  }, [hom, namLap, napDeal, napXuong]);
  const ngayLv = ngay && lichDeal.lich ? demNgayLamViec(hom, ngay, lichDeal.congNgay) : null;
  const tiepNhan = !coSx && lichXuong.lich ? ngayTiepNhan(hom, new Date().getHours(), lichXuong.congNgay) : null;
  // 280: quy định 7 ngày — bàn giao mới: sớm nhất = tiếp nhận dự kiến + 6 (chặn); đổi ngày lắp sau bàn giao: chỉ báo gấp
  const q7 = quyDinh7Ngay(ngay, coSx ? null : tiepNhan);
  const gap = doiNgay && ngay && ngay < congNgay(hom, 6);
  const lapVc = !ld.length && !!vc.ct;   // có lập kế hoạch lắp đặt lần này
  const vcThieu = lapVc && !vc.ngay;
  const vcSauLap = lapVc && vc.ngay && ngay && vc.ngay > ngay;

  // bàn giao SX (chưa có) → đổi ngày lắp (đã có, nếu đổi) → lập kế hoạch lắp đặt (nếu chọn đơn vị). Bước sau lỗi thì tải lại, báo phần đã xong.
  async function gui() {
    setDang(true); setLoi('');
    const xongDs = [];
    try {
      if (!coSx) {
        const r = await api.post(`/hanh-trinh/${the.id}/san-xuat`, { cong_ty_id: ct, ngay_lap: ngay, truong: tr, gio_lap: gio || null, so_ngay_lap: soNgay, uu_tien: den || null });
        if (!r.data?.id) { xong('Bàn giao đang chờ duyệt theo quy trình — lập kế hoạch lắp đặt sau khi được duyệt.'); return; }
        xongDs.push('đã bàn giao Sản xuất');
      } else if (doiNgay) {
        await api.put(`/ban-ghi/${the.id}/ngay-lap`, { ngay_lap: ngay || null });
        xongDs.push('đã đổi ngày lắp (thẻ Sản xuất nhận theo)');
      }
      if (doiLich) {
        await api.put(`/ban-ghi/${the.id}/lich-lap`, { gio_lap: gio || null, so_ngay_lap: soNgay });
        xongDs.push('đã đổi giờ / số ngày lắp');
      }
      if (lapVc) {
        await api.post(`/hanh-trinh/${the.id}/ke-hoach-lap-dat`, { cong_ty_id: vc.ct, ngay_giao: vc.ngay, gio_giao: vc.gio || null, ghi_chu: vc.ghi.trim() || null });
        xongDs.push(`đã lập kế hoạch lắp đặt với ${xg.cong_ty_ld.find((c) => c.id === vc.ct)?.ten} — đội lắp được báo`);
      }
      const m = xongDs.join(', ');
      xong(m.charAt(0).toUpperCase() + m.slice(1) + '.');
    } catch (e) {
      setLoi(xongDs.length ? `Đã xong: ${xongDs.join(', ')}. Bước sau lỗi: ${loiCua(e)}` : loiCua(e));
      setDang(false);
      if (xongDs.length) tai();
    }
  }

  const sanSang = ht && xg;
  return (
    <HopThoai tieuDe="Kế hoạch SX & VC/LĐ" dong={dong} rong="max-w-6xl"
      moTa={<>Deal <b>{the.tieu_de}</b> — xưởng sản xuất, ngày lắp hẹn khách và đơn vị lắp đặt. Hạn từng cột ở xưởng tính lùi từ ngày lắp.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        {sanSang && (coSx
          ? <button onClick={gui} disabled={!(doiNgay || doiLich || lapVc) || vcThieu || dang} data-huong-dan="ke-hoach-sx-ld" className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}Lưu kế hoạch</button>
          : <button onClick={gui} disabled={!ct || !ngay || thieu.length > 0 || !xacNhan || vcThieu || chuaChot || q7.du === false || dang} data-huong-dan="ke-hoach-sx-ld" className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Bàn giao Sản xuất</button>)}</>}>
      {!sanSang ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-48 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="grid gap-5 lg:grid-cols-[minmax(0,22rem)_minmax(0,1fr)] lg:items-start">
        <div className="space-y-5">
          <section className="space-y-2">
            <h4 className={TIEU}><Factory className="size-3.5" aria-hidden />Sản xuất</h4>
            {coSx ? <ul className="space-y-2">{sx.map((x) => <DongThe key={x.id} x={x} dong={dong} />)}</ul> : <>
              {chuaChot && <BaoLoi>Deal chưa chốt — {xg.cot_ban_giao ? <>chuyển deal tới cột "{xg.cot_ban_giao}" (hoặc cột thắng)</> : 'chuyển deal sang cột thắng'} rồi mới bàn giao Sản xuất.</BaoLoi>}
              {!xg.cong_ty.length &&<BaoLoi>Chưa có công ty nào trong hệ sinh thái dùng module Sản xuất — bật ở trang Công ty / Khối trước.</BaoLoi>}
              <label className="block"><span className="nhan-truong">Xưởng sản xuất <span className="text-rose-600">*</span></span>
                <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">
                  {xg.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
              <div className="grid gap-3">
                {xg.truong.map((f) => (
                  <label key={f.id} className="block"><span className="nhan-truong">{f.ten}{f.bat_buoc && <span className="text-rose-600"> *</span>}</span>
                    <OTruong f={f} value={tr[f.id]} onDoi={(v) => setTr((x) => ({ ...x, [f.id]: v }))} /></label>))}
              </div></>}
            <label className="block"><span className="nhan-truong">Ngày lắp hẹn khách {!coSx && <span className="text-rose-600">*</span>}</span>
              <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày lắp hẹn khách" />
              {conNgay != null && <span className={clsx('mt-1 block text-xs', conNgay < 0 ? 'text-rose-600' : 'text-slate-500')}>
                {conNgay < 0 ? `Đã qua ${-conNgay} ngày — chọn ngày từ hôm nay` : conNgay === 0 ? 'Hôm nay'
                  : `Còn ${conNgay} ngày${ngayLv != null ? ` (${ngayLv} ngày làm việc)` : ''} tới ngày lắp`}</span>}
              {!ngay && q7.somNhat && <span className="mt-1 block text-xs text-slate-500">Sớm nhất theo quy định 7 ngày: <b className="so">{ngayVN(q7.somNhat)}</b></span>}</label>
            {/* 279: giờ lắp + số ngày lắp (như QLCV1 Sáng / Chiều, lắp nhiều ngày) */}
            <div className="flex flex-wrap items-end gap-2">
              <div><span className="nhan-truong">Giờ lắp</span><ChonGio gio={gio} doi={setGio} nhan="Giờ lắp khác" /></div>
              <label><span className="nhan-truong">Số ngày lắp</span>
                <select value={soNgay} onChange={(e) => setSoNgay(Number(e.target.value))} className="o-nhap !h-9 !w-24 text-[13px]">
                  {[1, 2, 3, 4, 5, 6, 7].map((n) => <option key={n} value={n}>{n} ngày</option>)}</select></label>
            </div>
            {!coSx && (
              <div><span className="nhan-truong">Đèn ưu tiên cho xưởng</span>
                <div className="flex flex-wrap gap-1.5" role="group" aria-label="Đèn ưu tiên">
                  {DEN.map(([k, t, cham, bat]) => (
                    <button key={k} type="button" onClick={() => setDen(den === k ? '' : k)} aria-pressed={den === k}
                      className={clsx('flex h-8 items-center gap-1.5 rounded-lg border px-2.5 text-xs font-semibold', den === k ? bat : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>
                      <span className={clsx('size-2.5 rounded-full', cham, den === k && 'ring-1 ring-white/70')} />{t}</button>))}
                </div>
                <span className="mt-1 block text-xs text-slate-500">{den ? 'Thẻ Sản xuất mang mức này.' : 'Không chọn: thẻ Sản xuất theo ưu tiên của deal.'}</span></div>)}
            {tiepNhan && <p className="text-xs text-slate-500">Xưởng tiếp nhận dự kiến: <b className="so">{ngayVN(tiepNhan)}</b> (bàn giao trước 12h tính hôm nay, từ 12h tính ngày làm việc kế tiếp).</p>}
          </section>

          {/* 280: quy định 7 ngày (QLCV1 "Kế hoạch SX — ngày lịch, tính từ lắp ngược lại") + ngày hoàn thành SX = lắp − 2 */}
          {ngay && (
            <section className={clsx('rounded-xl border px-3 py-2.5', q7.du === false ? 'border-rose-200 bg-rose-50/70' : 'border-emerald-100 bg-emerald-50/60')} data-huong-dan="quy-dinh-7-ngay">
              <h4 className={clsx(TIEU, q7.du === false ? '!text-rose-800' : '!text-emerald-800')}><CalendarClock className="size-3.5" aria-hidden />Quy định 7 ngày · lắp {ngayVN(ngay)}</h4>
              <ol className="mt-2 space-y-1 text-[13px]">
                {q7.buoc.map((b) => (
                  <li key={b.ten} className="flex items-baseline gap-2">
                    <span className="min-w-0 flex-1 text-slate-700">{b.ten}</span>
                    <span className={clsx('so text-right font-semibold', b.tu > b.den ? 'text-rose-600' : 'text-slate-800')}>
                      {b.tu > b.den ? 'không đủ ngày' : b.tu === b.den ? ngayVN(b.den) : b.tu ? `${ngayVN(b.tu)} → ${ngayVN(b.den)}` : `tới ${ngayVN(b.den)}`}</span>
                  </li>))}
                <li className="flex items-baseline gap-2 border-t border-emerald-100 pt-1 font-semibold text-emerald-900">
                  <span className="flex-1">Ngày hoàn thành SX</span><span className="so text-right">{ngayVN(q7.hoanThanh)}</span></li>
              </ol>
              {q7.du === false && <p className="mt-2 text-xs font-medium text-rose-700">
                Chưa đủ 7 ngày — xưởng tiếp nhận {ngayVN(tiepNhan)}, ngày lắp sớm nhất <b className="so">{ngayVN(q7.somNhat)}</b>.{' '}
                <button type="button" onClick={() => setNgay(q7.somNhat)} className="font-semibold underline">Chọn ngày này</button></p>}
              {gap && <p className="mt-2 text-xs font-medium text-amber-700">Ngày lắp mới gần hơn 7 ngày — xưởng phải làm gấp, báo xưởng trước khi lưu.</p>}
              <p className="mt-1.5 text-[11px] text-slate-500">Ngày hoàn thành SX ghi vào thẻ Sản xuất (xưởng chỉnh được trên trang Kế hoạch sản xuất) và lịch hẹn Sự kiện.</p>
            </section>)}

          {ngay && xuong && lich.length > 0 && (
            <section className="rounded-xl border border-indigo-100 bg-indigo-50/60 px-3 py-2.5">
              <h4 className={clsx(TIEU, '!text-indigo-800')}><CalendarClock className="size-3.5" aria-hidden />Hạn từng cột · {xuong.ten}</h4>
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
                </ol>) : null}
              {lich.some((r) => r.daQua) && <p className="mt-2 text-xs font-medium text-rose-700">Có cột đã quá hạn ngay từ đầu — nên lùi ngày lắp hoặc báo xưởng làm gấp.</p>}
            </section>)}

          <section className="space-y-2">
            <h4 className={TIEU}><Truck className="size-3.5" aria-hidden />Vận chuyển – Lắp đặt</h4>
            {ld.length ? <ul className="space-y-2">{ld.map((x) => <DongThe key={x.id} x={x} dong={dong} />)}</ul>
              : !xg.cong_ty_ld?.length ? <p className="text-[13px] text-slate-600">Chưa có công ty nào dùng module Lắp đặt – Vận chuyển.</p> : <>
              <div className="grid gap-3">
                <label className="block"><span className="nhan-truong">Đơn vị lắp đặt</span>
                  <select value={vc.ct} onChange={(e) => setVc((x) => ({ ...x, ct: e.target.value }))} className="o-nhap">
                    <option value="">— Để xưởng bàn giao sau —</option>
                    {xg.cong_ty_ld.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
                <label className="block"><span className="nhan-truong">Ngày lấy hàng tại xưởng {vc.ct && <span className="text-rose-600">*</span>}</span>
                  <ONgay value={vc.ngay} onChange={(e) => setVc((x) => ({ ...x, ngay: e.target.value || '' }))} disabled={!vc.ct} className="o-nhap" aria-label="Ngày lấy hàng tại xưởng" />
                  {vcSauLap && <span className="mt-1 block text-xs text-rose-600">Lấy hàng sau ngày lắp — kiểm lại.</span>}</label>
                {vc.ct && <div><span className="nhan-truong">Giờ lấy hàng tại xưởng</span>
                  <ChonGio gio={vc.gio} doi={(g) => setVc((x) => ({ ...x, gio: g }))} nhan="Giờ lấy hàng khác" /></div>}
              </div>
              {vc.ct && <label className="block"><span className="nhan-truong">Ghi chú cho VC / đội lắp</span>
                <textarea rows={2} value={vc.ghi} onChange={(e) => setVc((x) => ({ ...x, ghi: e.target.value }))} maxLength={1000} className="o-nhap !h-auto py-2"
                  placeholder="vd. hàng dễ vỡ, gọi trước 30 phút, thang máy nhỏ — cần tháo cánh" /></label>}
              <p className="text-xs text-slate-500">{vc.ct
                ? 'Lưu thì đơn vị lắp nhận thẻ Lắp đặt ngay (thấy trên Kanban và Lịch lắp tuần); xưởng tới cột "Bàn giao Lắp đặt" thì đội lắp được báo hàng sẵn sàng.'
                : 'Không chọn: khi thẻ Sản xuất tới cột có cờ "Bàn giao Lắp đặt", xưởng chọn đơn vị lắp và ngày giao.'}</p></>}
          </section>

          {!coSx && (
            <label className="flex items-start gap-2.5 rounded-xl border border-accent-600/20 bg-accent-50/60 px-3 py-2.5 text-[13px]">
              <input type="checkbox" checked={xacNhan} onChange={(e) => setXacNhan(e.target.checked)} className="mt-0.5 size-4" />
              <span><b>Tôi xác nhận</b> xưởng, phân loại, ngày lắp{vc.ct ? ', đơn vị lắp và ngày lấy hàng' : ''} bên trên là đúng trước khi bàn giao.</span></label>)}
          <BaoLoi>{loi}</BaoLoi>
        </div>
        {/* 278: bảng lịch như QLCV1 — số đơn lắp / lấy hàng theo ngày của xưởng + đơn vị lắp đang chọn; bấm ngày để điền */}
        <div className="lg:sticky lg:top-0">
          <LichKeHoach theId={the.id} congTyId={the.cong_ty_id} xuong={coSx ? sx[0].cong_ty_id : ct} ld={ld[0]?.cong_ty_id || vc.ct || null}
            ngayLap={ngay} soNgayLap={soNgay} lapTu={coSx ? null : q7.somNhat} ngayGiao={ld[0]?.ngay_giao || vc.ngay} coGiao={!ld.length && !!vc.ct}
            chonLap={(n) => setNgay(n)} chonGiao={(n) => setVc((x) => ({ ...x, ngay: n }))} />
        </div>
        </div>)}
    </HopThoai>
  );
}
