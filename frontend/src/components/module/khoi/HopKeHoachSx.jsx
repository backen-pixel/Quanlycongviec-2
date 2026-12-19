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
import KhungCoc, { tuCoc, useCoc } from './KhungCoc';
import ONgay from '../../ONgay';
import { OTruong } from '../KhoiTruong';
import LichKeHoach from './LichKeHoach';
import OLichGiao from './OLichGiao';
import DoiXuongSx from './DoiXuongSx';
import HopDoiNgayLap from '../XemTruocNgayLap';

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

/** 402: Sale (PM) điều khiển Lắp đặt từ deal — đổi ngày / giờ lấy hàng khi thẻ chưa xong; đổi đơn vị lắp khi đơn vị cũ chưa tiếp nhận. Quyền do hàm SQL quyết. */
function DieuKhienLd({ theId, ld, dsCt, xong }) {
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [doi, setDoi] = useState(null);   // { ct, ly } khi mở đổi đơn vị
  if (ld.ket_thuc_luc) return null;
  const lam = async (fn) => { setDang(true); setLoi(''); try { await fn(); setDoi(null); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); } };
  const khac = dsCt.filter((c) => c.id !== ld.cong_ty_id);
  return (
    <div className="space-y-2 rounded-xl border border-sky-200 bg-sky-50/60 p-3 text-[13px]">
      {/* 470: ngày + giờ lấy hàng lưu bằng nút Lưu, đổi lịch đã hẹn ghi lý do */}
      <OLichGiao the={ld} xong={xong} nho oGio={(g, doiGio) => <ChonGio gio={g} tat={dang} nhan="Giờ lấy hàng" doi={doiGio} />} />
      {!ld.tiep_nhan_luc && khac.length > 0 && (doi ? (
        <div className="space-y-2">
          <div className="grid gap-2 sm:grid-cols-2">
            <select value={doi.ct} onChange={(e) => setDoi((x) => ({ ...x, ct: e.target.value }))} className="o-nhap !h-9" aria-label="Đơn vị lắp mới">
              <option value="">— Đơn vị lắp mới —</option>{khac.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select>
            <input value={doi.ly} onChange={(e) => setDoi((x) => ({ ...x, ly: e.target.value }))} maxLength={500} placeholder="Lý do *" className="o-nhap !h-9" aria-label="Lý do đổi đơn vị lắp" />
          </div>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setDoi(null)} className="nut nut-phu !h-8 text-xs">Thôi</button>
            <button type="button" disabled={dang || !doi.ct || doi.ly.trim().length < 3} onClick={() => lam(() => api.post(`/hanh-trinh/${theId}/doi-lap-dat`, { cong_ty_id: doi.ct, ly_do: doi.ly.trim() }))}
              className="nut nut-chinh !h-8 text-xs">{dang && <Loader2 className="size-3.5 animate-spin" aria-hidden />}Đổi đơn vị lắp</button>
          </div>
        </div>)
        : <button type="button" onClick={() => setDoi({ ct: '', ly: '' })} className="text-xs font-semibold text-accent-700 hover:underline"
            title="Đơn vị lắp chưa tiếp nhận — đổi được; hai bên được báo">Đổi đơn vị lắp</button>)}
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}

// 281: đèn ưu tiên cho xưởng (QLCV1): Đỏ = cao, Xanh = thấp; không chọn = theo ưu tiên của deal
const DEN = [['cao', 'Gấp', 'bg-rose-500', 'border-rose-500 bg-rose-500 text-white'], ['thap', 'Chậm được', 'bg-emerald-500', 'border-emerald-500 bg-emerald-500 text-white']];

// 280: màu từng mốc trong dải quy định 7 ngày: kế hoạch · gia công · hoàn thiện · giao · lắp
const MOC = ['bg-slate-200 text-slate-800', 'bg-amber-200 text-amber-950', 'bg-indigo-600 text-white', 'bg-sky-200 text-sky-950', 'bg-teal-600 text-white'];
const dm = (d) => (d ? `${d.slice(8, 10)}/${d.slice(5, 7)}` : '');

export default function HopKeHoachSx({ the, dong, xong }) {
  const [ht, setHt] = useState(null);     // hành trình: { the: [...] }
  const [xg, setXg] = useState(null);     // ds_cong_ty_xuong: { cong_ty: [{ id, ten, buoc }], truong, ngay_lap }
  const [ct, setCt] = useState('');
  const [tr, setTr] = useState({});
  const [ngay, setNgay] = useState(the.ngay_lap || '');
  const [xacNhan, setXacNhan] = useState(false);
  const [vc, setVc] = useState({ ct: '', nguoi: '', ngay: '', gio: '', ghi: '' });
  const [den, setDen] = useState('');   // 271: kế hoạch lắp đặt — trống đơn vị = để xưởng bàn giao sau
  const [gio, setGio] = useState(the.gio_lap?.slice(0, 5) || '');   // 279: giờ lắp (Sáng 08:00 / Chiều 14:00 / giờ khác)
  const [soNgay, setSoNgay] = useState(the.so_ngay_lap || 1);       // 279: lắp nhiều ngày liền
  const [boTv, setBoTv] = useState([]);   // 293: người trong đội xưởng CRM bỏ ra, không vào dự án
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [hoiLap, setHoiLap] = useState(false);   // 416: đổi ngày lắp đã hẹn → hỏi lý do + xem trước trước khi lưu
  const [coc, setCoc, don] = useCoc(the.id);   // 490: đợt đã tới hạn chưa thu đủ → khung đỏ + lý do (chỉ lúc bàn giao); 645: don = đơn đang chờ / bị từ chối ở CRM xưởng
  const [lyCoc, setLyCoc] = useState('');
  const tai = useCallback(() => Promise.all([api.get(`/hanh-trinh/${the.id}`), api.get(`/hanh-trinh/${the.id}/xuong`)])
    .then(([a, b]) => {
      setHt(a.data); setXg(b.data); setCt((c) => c || (b.data.cong_ty.length === 1 ? b.data.cong_ty[0].id : ''));   // nhiều xưởng: bắt chọn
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
  const chuaChon = [!ct && 'xưởng', ...thieu.map((f) => f.ten.toLowerCase()), !ngay && 'ngày lắp'].filter(Boolean);   // bàn giao phải đủ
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
  const q7 = quyDinh7Ngay(ngay, coSx ? null : tiepNhan, lichXuong.lich ? lichXuong.congNgay : null);   // 466: hoàn thiện lùi ngày nghỉ của xưởng
  const gap = doiNgay && ngay && ngay < congNgay(hom, 6);
  const lapVc = !ld.length && !!vc.ct;   // có lập kế hoạch lắp đặt lần này
  const dsNguoiLd = xg?.cong_ty_ld?.find((c) => c.id === vc.ct)?.nguoi || [];   // 574: người lắp của đơn vị đang chọn
  const vcThieu = lapVc && (!vc.ngay || !vc.nguoi);
  const vcSauLap = lapVc && vc.ngay && ngay && vc.ngay > ngay;

  // bàn giao SX (chưa có) → đổi ngày lắp (đã có, nếu đổi) → lập kế hoạch lắp đặt (nếu chọn đơn vị). Bước sau lỗi thì tải lại, báo phần đã xong.
  async function gui(lap) {   // lap: { ly_do, ben_tre } khi đổi ngày lắp đã hẹn (416)
    if (doiNgay && the.ngay_lap && !lap) { setHoiLap(true); return; }
    setDang(true); setLoi('');
    const xongDs = [];
    try {
      if (!coSx) {
        const r = await api.post(`/hanh-trinh/${the.id}/san-xuat`, { cong_ty_id: ct, ngay_lap: ngay, truong: tr, gio_lap: gio || null, so_ngay_lap: soNgay, uu_tien: den || null,
          thanh_vien: (xuong?.thanh_vien || []).map((n) => n.id).filter((id) => !boTv.includes(id)), ...(coc && { ly_do_coc: lyCoc.trim() }) });
        if (!r.data?.id) { xong(r.data?.don || 'Bàn giao đang chờ duyệt theo quy trình — lập kế hoạch lắp đặt sau khi được duyệt.'); return; }   // 645: don = đơn vào CRM của xưởng
        xongDs.push('đã bàn giao Sản xuất');
      } else if (doiNgay) {
        await api.put(`/ban-ghi/${the.id}/ngay-lap`, { ngay_lap: ngay || null, ...lap });
        xongDs.push('đã đổi ngày lắp (thẻ Sản xuất nhận theo)');
      }
      if (doiLich) {
        await api.put(`/ban-ghi/${the.id}/lich-lap`, { gio_lap: gio || null, so_ngay_lap: soNgay });
        xongDs.push('đã đổi giờ / số ngày lắp');
      }
      if (lapVc) {
        await api.post(`/hanh-trinh/${the.id}/ke-hoach-lap-dat`, { cong_ty_id: vc.ct, phu_trach_id: vc.nguoi, ngay_giao: vc.ngay, gio_giao: vc.gio || null, ghi_chu: vc.ghi.trim() || null });
        xongDs.push(`đã lập kế hoạch lắp đặt với ${xg.cong_ty_ld.find((c) => c.id === vc.ct)?.ten} — đội lắp được báo`);
      }
      const m = xongDs.join(', ');
      xong(m.charAt(0).toUpperCase() + m.slice(1) + '.');
    } catch (e) {
      if (!xongDs.length && tuCoc(loiCua(e))) { setCoc(tuCoc(loiCua(e))); setDang(false); return; }
      setLoi(xongDs.length ? `Đã xong: ${xongDs.join(', ')}. Bước sau lỗi: ${loiCua(e)}` : loiCua(e));
      setDang(false);
      if (xongDs.length) tai();
    }
  }

  const sanSang = ht && xg;
  return (
    <HopThoai tieuDe="Kế hoạch SX & VC/LĐ" dong={dong} rong="!max-w-[97vw] !h-[97vh] !max-h-[97vh]"
      moTa={<>Deal <b>{the.tieu_de}</b></>}
      chan={<>{sanSang && !coSx && chuaChon.length > 0 && <span className="mr-auto self-center text-sm font-semibold text-rose-600">Chưa chọn: {chuaChon.join(', ')}</span>}
        <button onClick={dong} className="nut nut-phu">Đóng</button>
        {sanSang && (coSx
          ? <button onClick={() => gui()} disabled={!(doiNgay || doiLich || lapVc) || vcThieu || dang} data-huong-dan="ke-hoach-sx-ld" className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CalendarClock className="size-4" aria-hidden />}Lưu kế hoạch</button>
          : <button onClick={() => gui()} disabled={!ct || !ngay || thieu.length > 0 || !xacNhan || vcThieu || chuaChot || q7.du === false || (coc && lyCoc.trim().length < 3) || dang} data-huong-dan="ke-hoach-sx-ld" className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Bàn giao Sản xuất</button>)}</>}>
      {!sanSang ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-48 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="grid gap-5 lg:grid-cols-[minmax(0,24rem)_minmax(0,1fr)] lg:items-start">
        <div className="space-y-4">
          <section className="space-y-2.5">
            <h4 className={TIEU}><Factory className="size-3.5" aria-hidden />Sản xuất</h4>
            {coSx ? <><ul className="space-y-2">{sx.map((x) => <DongThe key={x.id} x={x} dong={dong} />)}</ul>
              <DoiXuongSx theId={the.id} sx={sx[0]} xg={xg} xong={tai} /></> : <>
              {don && <p role="status" className="rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-800">{don}</p>}
              {chuaChot && <BaoLoi>Deal chưa chốt — chuyển sang cột {xg.cot_ban_giao ? `"${xg.cot_ban_giao}"` : 'thắng'} trước.</BaoLoi>}
              {!xg.cong_ty.length && <BaoLoi>Chưa có xưởng sản xuất.</BaoLoi>}
              <div className="grid grid-cols-2 gap-2">
                <label className={clsx('block rounded-lg', !ct && 'ring-2 ring-rose-400 ring-offset-2')}><span className={clsx('nhan-truong', !ct && '!text-rose-600')}>Xưởng <span className="text-rose-600">*</span></span>
                  <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">
                    <option value="" disabled>— Chọn xưởng —</option>
                    {xg.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
                {xg.truong.map((f) => { const thieuF = thieu.includes(f); return (
                  <label key={f.id} className={clsx('block rounded-lg', thieuF && 'ring-2 ring-rose-400 ring-offset-2')}><span className={clsx('nhan-truong', thieuF && '!text-rose-600')}>{f.ten}{f.bat_buoc && <span className="text-rose-600"> *</span>}</span>
                    <OTruong f={f} value={tr[f.id]} onDoi={(v) => setTr((x) => ({ ...x, [f.id]: v }))} /></label>); })}
              </div>
              {/* 293: đội thành viên dự án cài ở Cài đặt Sản xuất của xưởng — bỏ tích thì người đó không vào dự án */}
              {xuong?.thanh_vien?.length > 0 && (
                <fieldset><legend className="nhan-truong">Thành viên dự án</legend>
                  <div className="flex flex-wrap gap-1.5">
                    {xuong.thanh_vien.map((n) => { const co = !boTv.includes(n.id); return (
                      <label key={n.id} className={clsx('flex h-8 cursor-pointer items-center gap-1.5 rounded-full border px-2.5 text-[13px]', co ? 'border-teal-500 bg-teal-50 text-teal-900' : 'border-slate-200 bg-white text-slate-500')}>
                        <input type="checkbox" checked={co} className="size-3.5"
                          onChange={() => setBoTv((b) => (co ? [...b, n.id] : b.filter((x) => x !== n.id)))} />{n.ho_ten}</label>); })}
                  </div></fieldset>)}</>}
            {/* Hai ngày cần nhìn kỹ: ngày lắp (teal) và ngày hoàn thiện = lắp − 2 (indigo) */}
            <label className="block rounded-xl border-2 border-teal-500 bg-teal-50 px-3 py-2">
              <span className="flex items-baseline justify-between text-xs font-bold uppercase tracking-wide text-teal-800">Ngày lắp {!coSx && '*'}
                {conNgay != null && <span className={clsx('so normal-case', conNgay < 0 ? 'text-rose-600' : 'text-teal-700')}>
                  {conNgay < 0 ? `qua ${-conNgay} ngày` : conNgay === 0 ? 'hôm nay' : `còn ${conNgay} ngày${ngayLv != null ? ` · ${ngayLv} LV` : ''}`}</span>}</span>
              <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap mt-1 !h-11 border-teal-300 !text-lg font-bold text-teal-900" aria-label="Ngày lắp" /></label>
            <div className="rounded-xl border-2 border-indigo-400 bg-indigo-50 px-3 py-2" title="Ngày hoàn thiện sản xuất = ngày lắp − 2">
              <span className="text-xs font-bold uppercase tracking-wide text-indigo-800">Ngày hoàn thiện <span className="font-semibold normal-case text-indigo-500">lắp − 2</span></span>
              <p className="so mt-0.5 text-lg font-bold text-indigo-900" aria-label="Ngày hoàn thiện">{q7.hoanThanh ? ngayVN(q7.hoanThanh) : '—'}</p></div>
            <div className="flex flex-wrap items-end gap-2">
              <div><span className="nhan-truong">Giờ lắp</span><ChonGio gio={gio} doi={setGio} nhan="Giờ lắp khác" /></div>
              <label><span className="nhan-truong">Số ngày</span>
                <select value={soNgay} onChange={(e) => setSoNgay(Number(e.target.value))} className="o-nhap !h-9 !w-20 text-[13px]">
                  {[1, 2, 3, 4, 5, 6, 7].map((n) => <option key={n} value={n}>{n}</option>)}</select></label>
              {!coSx && (
                <div title="Đèn ưu tiên cho xưởng — không chọn: theo ưu tiên của deal"><span className="nhan-truong">Ưu tiên</span>
                  <div className="flex gap-1" role="group" aria-label="Đèn ưu tiên">
                    {DEN.map(([k, t, cham, bat]) => (
                      <button key={k} type="button" onClick={() => setDen(den === k ? '' : k)} aria-pressed={den === k}
                        className={clsx('flex h-9 items-center gap-1.5 rounded-lg border px-2 text-xs font-semibold', den === k ? bat : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>
                        <span className={clsx('size-2.5 rounded-full', cham, den === k && 'ring-1 ring-white/70')} />{t}</button>))}
                  </div></div>)}
            </div>
          </section>

          {/* 280: quy định 7 ngày — dải mốc ngày lùi từ lắp (QLCV1) */}
          {ngay && (
            <section className={clsx('rounded-xl border px-2.5 py-2', q7.du === false ? 'border-rose-300 bg-rose-50' : 'border-slate-200 bg-slate-50')} data-huong-dan="quy-dinh-7-ngay">
              <ol className="grid grid-cols-5 gap-1 text-center">
                {q7.buoc.map((b, i) => {
                  const thieu = b.tu > b.den;
                  return (
                    <li key={b.ten} className={clsx('rounded-lg px-1 py-1.5', thieu ? 'bg-rose-600 text-white' : MOC[i])}>
                      <p className="truncate text-[10px] font-bold uppercase leading-tight">{['Kế hoạch', 'Gia công', 'H.thiện', 'Giao', 'Lắp'][i]}</p>
                      <p className="so text-base font-extrabold">{thieu ? 'thiếu' : dm(b.den)}</p>
                      {!thieu && b.tu && b.tu !== b.den && <p className="so text-[10px] opacity-70">từ {dm(b.tu)}</p>}
                    </li>);
                })}
              </ol>
              {q7.du === false && <p className="mt-1.5 text-xs font-semibold text-rose-700">Chưa đủ 7 ngày — sớm nhất <span className="so">{ngayVN(q7.somNhat)}</span>{' '}
                <button type="button" onClick={() => setNgay(q7.somNhat)} className="underline">Chọn</button></p>}
              {gap && <p className="mt-1.5 text-xs font-semibold text-amber-700">Dưới 7 ngày — báo xưởng.</p>}
            </section>)}

          {ngay && xuong && lich.length > 0 && (
            <section className="rounded-xl border-2 border-indigo-300 bg-indigo-50 px-3 py-2">
              <h4 className="flex items-center gap-1.5 text-xs font-bold uppercase tracking-wide text-indigo-800"><CalendarClock className="size-3.5" aria-hidden />Hạn cột · {xuong.ten}</h4>
              <ol className="mt-1.5 space-y-1 text-sm">
                {lich.map((r, i) => (
                  <li key={i} className="flex items-baseline gap-2">
                    <span className="min-w-0 flex-1 font-semibold text-indigo-900">{r.ten}</span>
                    <span className={clsx('so rounded px-1.5 font-bold', r.daQua ? 'bg-rose-600 text-white' : 'bg-white text-indigo-900')}>{ngayVN(r.ngay)}</span>
                  </li>))}
              </ol>
            </section>)}

          <section className="space-y-2.5">
            <h4 className={TIEU}><Truck className="size-3.5" aria-hidden />Lắp đặt</h4>
            {ld.length ? <><ul className="space-y-2">{ld.map((x) => <DongThe key={x.id} x={x} dong={dong} />)}</ul>
              <DieuKhienLd theId={the.id} ld={ld[0]} dsCt={xg.cong_ty_ld || []} xong={tai} /></>
              : !xg.cong_ty_ld?.length ? <p className="text-[13px] text-slate-500">Chưa có đội lắp.</p> : <>
              <label className="block"><span className="nhan-truong">Đội lắp</span>
                <select value={vc.ct} onChange={(e) => { const c = xg.cong_ty_ld.find((d) => d.id === e.target.value); setVc((x) => ({ ...x, ct: e.target.value, nguoi: c?.nguoi?.find((n) => n.mac_dinh)?.id || '' })); }} className="o-nhap">
                  <option value="">— Xưởng chọn sau —</option>
                  {xg.cong_ty_ld.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
              {vc.ct && <>
                <label className="block"><span className="nhan-truong">Người lắp nhận lệnh <span className="text-rose-600">*</span></span>
                  <select value={vc.nguoi} onChange={(e) => setVc((x) => ({ ...x, nguoi: e.target.value }))} className="o-nhap" aria-label="Người lắp nhận lệnh">
                    <option value="">— Chọn người lắp —</option>
                    {dsNguoiLd.map((n) => <option key={n.id} value={n.id}>{n.ten}{n.mac_dinh ? ' (mặc định)' : ''}</option>)}</select>
                  {!dsNguoiLd.length && <span className="mt-1 block text-xs text-rose-600">Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước.</span>}
                  {dsNguoiLd.length > 0 && !vc.nguoi && <span className="mt-1 block text-xs text-amber-700">Chọn người lắp để lưu kế hoạch.</span>}</label>
                <div className={clsx('rounded-xl border-2 px-3 py-2', vcSauLap ? 'border-rose-400 bg-rose-50' : 'border-sky-400 bg-sky-50')}>
                  <span className={clsx('text-xs font-bold uppercase tracking-wide', vcSauLap ? 'text-rose-700' : 'text-sky-800')}>Lấy hàng *{vcSauLap && <span className="normal-case"> — sau ngày lắp</span>}</span>
                  <ONgay value={vc.ngay} onChange={(e) => setVc((x) => ({ ...x, ngay: e.target.value || '' }))} className="o-nhap mt-1 !h-11 border-sky-300 !text-lg font-bold text-sky-900" aria-label="Ngày lấy hàng" />
                  <div className="mt-1.5"><ChonGio gio={vc.gio} doi={(g) => setVc((x) => ({ ...x, gio: g }))} nhan="Giờ lấy hàng" /></div>
                </div>
                <textarea rows={2} value={vc.ghi} onChange={(e) => setVc((x) => ({ ...x, ghi: e.target.value }))} maxLength={1000} className="o-nhap !h-auto py-2"
                  aria-label="Ghi chú cho đội lắp" placeholder="Ghi chú cho đội lắp" /></>}</>}
          </section>

          {!coSx && <KhungCoc coc={coc} ly={lyCoc} doiLy={setLyCoc} />}
          {!coSx && (
            <label className="flex items-center gap-2.5 rounded-xl border border-accent-600/20 bg-accent-50/60 px-3 py-2 text-[13px] font-semibold">
              <input type="checkbox" checked={xacNhan} onChange={(e) => setXacNhan(e.target.checked)} className="size-4" />Đã kiểm tra, thông tin đúng</label>)}
          <BaoLoi>{loi}</BaoLoi>
        </div>
        {/* 278: bảng lịch như QLCV1 — số đơn lắp / lấy hàng theo ngày của xưởng + đơn vị lắp đang chọn; bấm ngày để điền */}
        <div className="lg:sticky lg:top-0">
          <LichKeHoach theId={the.id} congTyId={the.cong_ty_id} xuong={coSx ? sx[0].cong_ty_id : ct} ld={ld[0]?.cong_ty_id || vc.ct || null}
            ngayLap={ngay} ngayXong={q7.hoanThanh} soNgayLap={soNgay} lapTu={coSx ? null : q7.somNhat} ngayGiao={ld[0]?.ngay_giao || vc.ngay} coGiao={!ld.length && !!vc.ct}
            chonLap={(n) => setNgay(n)} chonGiao={(n) => setVc((x) => ({ ...x, ngay: n }))} />
        </div>
        </div>)}
      {hoiLap && <HopDoiNgayLap deal={the.id} cu={the.ngay_lap} moi={ngay || null} dong={() => setHoiLap(false)} luu={async (x) => { setHoiLap(false); await gui(x); return ''; }} />}
    </HopThoai>
  );
}
