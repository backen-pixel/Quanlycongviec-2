/**
 * Trục chính × 4 luồng của trang một dự án (614, docs/36 B1 · C1 · C4 — theo bản vẽ thử design/prototype-truc-chinh-du-an.html).
 * Trình bày như dòng thời gian dựng video: thước 10 chặng, vạch đỏ ở chặng đang làm; mỗi luồng một RÃNH — Hứa (CRM) · Thực hiện hứa (SX, LĐ) ·
 * Công nợ (thu tiền) · Mua hàng. Tới chặng nào rãnh mới có ĐOẠN ở chặng đó (chưa tới để trống); bấm đoạn → việc / vật tư hiện bên dưới
 * (lib/trucChinh.js xếp). Mở sẵn danh sách việc ở chặng đang làm. Khung đoạn có nút điều khiển (16/12): mỗi việc đánh dấu xong / mở lại
 * và mở thẻ ở tab Công việc; mỗi vật tư (619 trả thẻ) mở thẻ (deal: tab Thu mua) và trang Mua hàng; đầu khung mở từng thẻ của đoạn, luồng Công nợ / Mua hàng mở tab Vật tư – Tiền. Quyền do CSDL chặn (luu_viec_ban_ghi).
 * Ẩn / hiện: bật tắt từng luồng, ẩn việc đã xong.
 * Trên thước: "Để qua chặng … còn thiếu" (620, A2 đợt 1 — chỉ nhắc, chưa chặn).
 */
import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Check, Circle, ExternalLink, Loader2, Package, Plus, Route, ShoppingCart } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { changLuoi } from '../../../lib/duAnChiTiet';
import { CHANG10, LUONG, trangThaiChang, vatTuTre, viTriThe, xepLuoi } from '../../../lib/trucChinh';
import { BaoLoi } from '../../HuyHieu';
import { TieuDeThe } from '../../hoSo/TheHoSo';
import ConThieu from './ConThieu';
import { SuaViecO, ThemViecO, TheTrenO } from './ViecTrenLuoi';

const DOAN = { hua: 'border-blue-300 bg-blue-100 text-blue-900', lam: 'border-teal-300 bg-teal-100 text-teal-900', tien: 'border-violet-300 bg-violet-100 text-violet-900', mua: 'border-amber-300 bg-amber-100 text-amber-900' };
const TEN_VT = { cho_mua: 'chờ mua', da_dat: 'đã đặt', da_ve: 'đã về', tam_dung: 'tạm dừng' };
const CAN_THEO = { yeu_cau: '', xuong_xong: ' (xưởng xong)', ngay_lap: ' (ngày lắp)' };   // 621: ngày cần lấy từ đâu
const TEN_TRE = { qua_hen: 'quá ngày hẹn về', muon: 'về muộn hơn ngày cần', chua_ve: 'quá ngày cần, chưa có ngày về' };
const chip = (bat) => clsx('inline-flex h-8 items-center gap-1.5 rounded-full border px-3 text-xs font-semibold transition',
  bat ? 'border-navy-900 bg-navy-900 text-white' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50');
export default function LuoiTrucChinh({ d, moThe, mo, lamMoi }) {
  const [truc, setTruc] = useState(null);
  const [loi, setLoi] = useState('');
  const [an, setAn] = useState([]);           // luồng đang ẩn
  const [chon, setChon] = useState(null);     // đoạn đang chọn 'luong:chang'
  const [hienXong, setHienXong] = useState(true);
  const [dang, setDang] = useState(null);     // id việc đang lưu
  const [loiViec, setLoiViec] = useState('');
  const [dk, setDk] = useState(null);       // 620: còn thiếu gì để qua chặng; lỗi (CSDL chưa có 620) → không hiện
  const deal = d.deal;
  useEffect(() => {
    let con = true; setTruc(null); setLoi('');
    api.get(`/du-an/${deal.id}/truc`).then((r) => con && setTruc(r.data)).catch((e) => con && setLoi(loiCua(e)));
    api.get(`/du-an/${deal.id}/dieu-kien`).then((r) => con && setDk(r.data)).catch(() => con && setDk(null));
    return () => { con = false; };
  }, [deal.id, d]);
  const hom = homNay();
  const luoi = useMemo(() => (truc ? xepLuoi(d, truc, changLuoi(d), hom) : null), [d, truc, hom]);
  // như bản vẽ: mở sẵn danh sách việc ở chặng đang làm (luồng đầu tiên có việc ở chặng đó)
  useEffect(() => {
    if (!luoi || chon) return;
    const l = LUONG.find(([m]) => luoi.o[`${m}:${luoi.hien}`]?.length);
    if (l) setChon(`${l[0]}:${luoi.hien}`);
  }, [luoi, chon]);

  if (loi) return <div className="mb-4"><BaoLoi>{loi}</BaoLoi></div>;
  if (!luoi) return <div className="mb-4 h-56 animate-pulse rounded-2xl bg-slate-100" />;
  const iHien = CHANG10.findIndex(([m]) => m === luoi.hien);
  const luong = LUONG.filter(([m]) => !an.includes(m));
  const soTre = (truc.vat_tu || []).filter((y) => vatTuTre(y, hom)).length;   // 621
  const vt = (truc.vat_tu || []).reduce((t, y) => ({ ...t, [y.trang_thai]: (t[y.trang_thai] || 0) + 1 }), {});
  // dòng phụ dưới tên rãnh (nút điều khiển đã lên thanh điều khiển nhanh và chuỗi thẻ bên trái)
  const tomTat = { mua: Object.keys(vt).length ? [...Object.entries(TEN_VT).filter(([k]) => vt[k]).map(([k, t]) => `${vt[k]} ${t}`), soTre && `${soTre} trễ`].filter(Boolean).join(' · ') : null };

  const daToi = (c) => CHANG10.findIndex(([m]) => m === c) <= iHien;   // chặng đã tới: rãnh mới có đoạn
  const theO = viTriThe(d, luoi.hien);   // 650: thẻ của dự án hiện ở ô chặng nó đang đứng
  const dsChon = chon ? (luoi.o[chon] || []).filter((x) => hienXong || !x.xong) : [];
  const [lChon, cChon] = chon ? chon.split(':') : [];
  const theCua = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  const moDuoc = (x) => x && x.mo_duoc !== false;
  const theDoan = [...new Set(dsChon.map((x) => x.the).filter(Boolean))].map((id) => theCua.get(id)).filter(moDuoc);
  // 650: thẻ nhận việc mới của ô đang chọn — Hứa / Công nợ: deal; Thực hiện hứa: thẻ Sản xuất / Lắp đặt mở được (thẻ ở đúng ô trước,
  // từ Chờ giao trở đi ưu tiên Lắp đặt, trước đó ưu tiên Sản xuất); Mua hàng: không (nút Vật tư). Thẻ công ty khác không mở được → không có nút, CSDL cũng chặn.
  const iChon = CHANG10.findIndex(([m]) => m === cChon);
  const theLam = (d.the || []).filter((x) => ['san_xuat', 'ldvc'].includes(x.module_ma) && !x.ket_thuc_luc && moDuoc(x));
  const coDich = { hua: d.deal.xem && moDuoc(d.deal), tien: d.deal.xem && moDuoc(d.deal), lam: theLam.length > 0 };   // luồng có thẻ nhận việc thì ô trống mới có "+"
  const uuTien = (x) => (x.module_ma === 'ldvc') === (iChon >= 6) ? 0 : 1;
  const dichThem = !chon ? null : lChon === 'hua' || lChon === 'tien' ? (d.deal.xem && moDuoc(d.deal) ? { ...d.deal, la_deal: true } : null)
    : lChon === 'lam' ? (theO[chon] || []).find((x) => theLam.includes(x)) || [...theLam].sort((a, b) => uuTien(a) - uuTien(b))[0] || null : null;
  const datXong = async (x) => {
    setDang(x.id); setLoiViec('');
    try { await api.patch(`/ban-ghi/${x.the}/viec/${x.id}`, { xong: !x.xong }); lamMoi?.(); }
    catch (e) { setLoiViec(`${x.ten}: ${loiCua(e)}`); } finally { setDang(null); }
  };
  return (
    <section className="the mb-4 p-4 sm:p-5" aria-label="Trục chính và bốn luồng" data-huong-dan="truc-chinh-du-an">
      <TieuDeThe icon={Route} phu="Như dòng thời gian dựng video: tới chặng nào thì rãnh của luồng mới hiện đoạn ở chặng đó — bấm một đoạn để xem việc">Trục chính và bốn luồng</TieuDeThe>
      <div className="mb-3 flex flex-wrap items-center gap-2" role="group" aria-label="Ẩn hiện phần trình bày">
        <span className="nhan-nho mr-1">Hiện luồng</span>
        {LUONG.map(([m, ten, , mau]) => (
          <button key={m} type="button" aria-pressed={!an.includes(m)} onClick={() => setAn((a) => (a.includes(m) ? a.filter((x) => x !== m) : [...a, m]))} className={chip(!an.includes(m))}>
            <span className={clsx('size-2 rounded-full', mau)} aria-hidden />{ten}</button>))}
        <span className="mx-1 h-5 w-px bg-slate-200" aria-hidden />
        <button type="button" aria-pressed={hienXong} onClick={() => setHienXong((h) => !h)} className={chip(hienXong)}>Hiện việc đã xong</button>
      </div>
      <ConThieu ds={dk?.[luoi.hien]} tenChang={CHANG10[iHien]?.[1]} />
      <div className="overflow-x-auto rounded-xl border border-slate-200 bg-slate-50/70">
        <div className="grid min-w-[52rem]" style={{ gridTemplateColumns: '9.5rem repeat(10, minmax(0,1fr))' }}>
          {/* thước: 10 chặng, vạch đỏ ở chặng đang làm */}
          <div className="sticky left-0 z-10 flex flex-col justify-center border-b border-r border-slate-200 bg-white px-3 py-2">
            <span className="text-[13px] font-semibold text-navy-900">Trục chính</span><span className="text-[11px] text-slate-500">10 chặng</span></div>
          {CHANG10.map(([m, ten], i) => {
            const tt = trangThaiChang(m, luoi.hien);
            return (
              <div key={m} aria-current={tt === 'dang' ? 'step' : undefined}
                className={clsx('relative border-b border-slate-200 bg-white px-1.5 pb-2 pt-1.5', i > 0 && 'border-l border-l-slate-200/70', tt === 'chua' ? 'text-slate-400' : 'text-navy-900')}>
                <span className={clsx('block truncate text-[10.5px] font-semibold uppercase tracking-wide', tt === 'dang' && 'text-rose-600')} title={ten}>{i + 1} · {ten}</span>
                <span className={clsx('mt-1 block h-1.5 rounded-full', tt === 'xong' ? 'bg-emerald-500' : tt === 'dang' ? 'bg-rose-500' : 'bg-slate-200')} aria-hidden />
                {tt === 'dang' && <span className="absolute -bottom-px left-1/2 z-10 -translate-x-1/2 border-x-[6px] border-t-[7px] border-x-transparent border-t-rose-500" aria-hidden />}
              </div>);
          })}
          {/* rãnh: mỗi luồng một hàng, đoạn chỉ có ở chặng đã tới */}
          {luong.map(([l, ten, phu, mau]) => [
            <div key={l} className="sticky left-0 z-10 flex flex-col gap-1.5 border-b border-r border-slate-200 bg-white p-2.5">
              <span className="flex items-center gap-1.5 text-[13px] font-semibold text-navy-900"><span className={clsx('size-2 rounded-full', mau)} aria-hidden />{ten}</span>
              <span className="text-[11px] text-slate-500">{phu} · <span className="so">{luoi.dem[l][0]}/{luoi.dem[l][1]}</span> việc xong</span>
              {tomTat[l] && <span className="text-[11px] text-slate-600">{tomTat[l]}</span>}
            </div>,
            ...CHANG10.map(([c, tenC], i) => {
              const k = `${l}:${c}`;
              const ds = luoi.o[k] || [];
              const xong = ds.filter((x) => x.xong).length; const tre = ds.some((x) => x.tre);
              const choHet = ds.length > 0 && ds.every((x) => x.cho);   // 649: ô chỉ có việc mẫu chờ chặng → đoạn mờ, cả ở chặng chưa tới
              return (
                <div key={k} className={clsx('relative border-b border-slate-200 px-0.5 py-2', i > 0 && 'border-l border-l-slate-200/40')}>
                  {c === luoi.hien && <span className="absolute inset-y-0 left-1/2 w-0.5 -translate-x-1/2 bg-rose-500/80" aria-hidden />}
                  {theO[k] && <div className="relative z-[1] mb-1 space-y-0.5">{theO[k].map((x, j) => <TheTrenO key={x.id || j} x={x} moThe={moThe} />)}</div>}
                  {(daToi(c) || choHet) && ds.length > 0 && (
                    <button type="button" onClick={() => setChon(chon === k ? null : k)} aria-pressed={chon === k} title={`${ten} · ${tenC}: ${xong}/${ds.length} xong`}
                      className={clsx('relative flex h-full min-h-14 w-full flex-col justify-start gap-0.5 overflow-hidden rounded-md border px-1.5 pb-2 pt-1 text-left shadow-sm transition hover:brightness-95',
                        DOAN[l], choHet && 'border-dashed opacity-50', chon === k && 'ring-2 ring-navy-900 ring-offset-1')}>
                      <span className="truncate text-[11px] font-semibold">{tenC}</span>
                      <span className="flex items-center gap-1 text-[10.5px]"><span className="so">{xong}/{ds.length}</span>{tre && <span className="size-1.5 rounded-full bg-rose-600" aria-label="Có việc quá hạn" />}</span>
                      <span className="absolute inset-x-0 bottom-0 h-1 bg-black/10" aria-hidden><span className="block h-full bg-black/30" style={{ width: `${(xong / ds.length) * 100}%` }} /></span>
                    </button>)}
                  {!((daToi(c) || choHet) && ds.length > 0) && coDich[l] && (   /* 650: ô trống bấm được để thêm việc */
                    <button type="button" onClick={() => setChon(chon === k ? null : k)} aria-pressed={chon === k} aria-label={`Chọn ô ${ten} · ${tenC} để thêm việc`}
                      className={clsx('relative flex min-h-8 w-full items-center justify-center rounded-md text-slate-400 transition hover:bg-white focus:opacity-100',
                        chon === k ? 'bg-white opacity-100 ring-2 ring-navy-900 ring-offset-1' : 'opacity-0 hover:opacity-100 pointer-coarse:opacity-50')}><Plus className="size-3.5" aria-hidden /></button>)}
                </div>);
            }),
          ])}
        </div>
      </div>
      {/* việc của đoạn đang chọn */}
      <div className="mt-3 rounded-xl border border-slate-200 p-3" aria-live="polite">
        {!chon ? <p className="text-[12.5px] text-slate-500">Bấm một đoạn trên rãnh để xem việc của luồng đó ở chặng đó.</p> : (<>
          <div className="mb-2 flex flex-wrap items-center gap-2">
            <p className="mr-auto text-[13px] font-semibold text-navy-900">{LUONG.find(([m]) => m === lChon)[1]} · {CHANG10.find(([m]) => m === cChon)[1]}</p>
            {moThe && theDoan.map((t) => (
              <button key={t.id} type="button" onClick={() => moThe({ ...t, tab: 'cong_viec' })} className="nut nut-phu !h-8 !px-3 text-xs">
                <ExternalLink className="size-3.5" aria-hidden />Mở thẻ #{t.so}</button>))}
            {mo && ((lChon === 'tien' && d.deal.xem) || lChon === 'mua') && (
              <button type="button" onClick={() => mo(lChon === 'tien' ? 'tien' : 'vat_tu')} className="nut nut-phu !h-8 !px-3 text-xs"><Package className="size-3.5" aria-hidden />{lChon === 'tien' ? 'Tiền' : 'Vật tư'}</button>)}
          </div>
          {dichThem && <ThemViecO key={chon} the={dichThem} chang={cChon} luong={lChon} chuaToi={!daToi(cChon)} xong={() => lamMoi?.()} />}
          <BaoLoi>{loiViec}</BaoLoi>
          {!dsChon.length ? <p className="text-[12.5px] text-slate-500">{(luoi.o[chon] || []).length ? 'Không còn việc chưa xong.' : 'Ô này chưa có việc.'}</p> : (
            <ul className="grid gap-1.5 sm:grid-cols-2 xl:grid-cols-3">
              {dsChon.map((x) => (
                <li key={x.id} className={clsx('flex flex-wrap items-start gap-1.5 rounded-md border bg-white px-1.5 py-1.5 text-[12.5px] leading-snug',
                  x.tu_sinh || x.cho ? 'border-dashed border-slate-300' : 'border-slate-200', x.cho && 'text-slate-500', x.tre && 'border-rose-300 text-rose-800', x.xong && 'text-slate-400')}>
                  {/* việc: bấm vòng tròn = xong / mở lại; vật tư (không có thẻ) chỉ hiện dấu */}
                  {x.the && !x.vat_tu && moDuoc(theCua.get(x.the)) ? (
                    <button type="button" onClick={() => datXong(x)} disabled={!!dang} aria-label={x.xong ? `Mở lại việc ${x.ten}` : `Đánh dấu xong ${x.ten}`}
                      title={x.xong ? 'Mở lại việc' : 'Đánh dấu xong'} className="-m-1 flex size-7 shrink-0 items-center justify-center rounded-md hover:bg-slate-100 disabled:opacity-50">
                      {dang === x.id ? <Loader2 className="size-4 animate-spin text-slate-400" aria-hidden />
                        : x.xong ? <Check className="size-4 text-emerald-600" aria-hidden /> : <Circle className="size-4 text-slate-400" aria-hidden />}</button>)
                    : x.xong && <Check className="mt-0.5 size-3.5 shrink-0 text-emerald-600" aria-label="Đã xong" />}
                  <span className="min-w-0 flex-1"><span className={clsx('line-clamp-2', x.xong && 'line-through')}>{x.ten}</span>
                    <span className="block text-[11px] text-slate-500">{[x.cho && 'Chờ dự án tới chặng này', x.nguoi, x.han && `hạn ${ngayVN(x.han)}`, x.vat_tu && TEN_VT[x.vat_tu], x.ve && `về ${ngayVN(x.ve)}`,
                      x.vat_tu && x.vat_tu !== 'da_ve' && x.can && `cần ${ngayVN(x.can)}${CAN_THEO[x.can_theo] || ''}`].filter(Boolean).join(' · ')}</span>
                    {x.vat_tu && x.tre && <span className="block text-[11px] font-semibold text-rose-600">{TEN_TRE[x.tre]}</span>}</span>
                  {x.vat_tu && (
                    <Link to={`/purchasing?tab=${x.vat_tu === 'cho_mua' ? 'yeu_cau' : 'don'}`} aria-label={`Mở Mua hàng cho ${x.ten}`} title={x.vat_tu === 'cho_mua' ? 'Mua hàng: yêu cầu chờ mua' : 'Mua hàng: đơn mua'}
                      className="-m-1 flex size-7 shrink-0 items-center justify-center rounded-md text-slate-400 hover:bg-slate-100 hover:text-slate-700"><ShoppingCart className="size-3.5" aria-hidden /></Link>)}
                  {!x.vat_tu && x.the && moDuoc(theCua.get(x.the)) && <SuaViecO x={x} xong={() => lamMoi?.()} onLoi={setLoiViec} />}
                  {x.the && moThe && moDuoc(theCua.get(x.the)) && (
                    <button type="button" onClick={() => moThe({ ...theCua.get(x.the), tab: x.vat_tu ? (x.the === d.deal.id ? 'thu_mua' : null) : 'cong_viec', viec: x.vat_tu ? null : x.id })} aria-label={`Mở thẻ của ${x.vat_tu ? 'vật tư' : 'việc'} ${x.ten}`} title={x.vat_tu ? 'Mở thẻ chứa vật tư' : 'Mở thẻ, đi thẳng tới việc này (giao người, đặt hạn, điền form)'}
                      className="-m-1 flex size-7 shrink-0 items-center justify-center rounded-md text-slate-400 hover:bg-slate-100 hover:text-slate-700"><ExternalLink className="size-3.5" aria-hidden /></button>)}
                </li>))}
            </ul>)}
        </>)}
      </div>
      <p className="mt-2 text-[11px] text-slate-500">Vạch đỏ = chặng đang làm · chặng chưa tới chưa có đoạn · chấm đỏ = có việc quá hạn · viền đứt = việc phát sinh · đoạn mờ = việc chờ dự án tới chặng · bấm ô trống (dấu +) để thêm việc · việc ở cột chưa gắn chặng xếp vào chặng đang làm.</p>
    </section>
  );
}
