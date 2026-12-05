/**
 * Khối Hành trình deal + Phát sinh (130) — module bật "hanh_trinh" / "phat_sinh" (CRM).
 * Hành trình: dải CRM → Sản xuất → Lắp đặt với các thẻ liên kết (giai đoạn, hạn, người phụ trách); chưa có thẻ Sản xuất thì tạo từ deal.
 *   Chỉ tóm tắt, không có tiền của bên kia; thẻ mình không có quyền xem thì không mở được.
 * Phát sinh: có phí sinh một hoá đơn (vào công nợ, thu tiền ở khối Chứng từ); số tiền chỉ người xem được tiền thấy.
 *   425: Giảm tiền (khách bớt hạng mục) = hoá đơn điều chỉnh âm, bắt lý do; Ảnh hưởng hạn N ngày → hộp gợi ý gia hạn (bấm mới dời).
 *   471: thẻ Lắp đặt, loại "Sự cố…" → chọn mức (ai được báo); sự cố không xoá, chỉ Đóng kèm cách xử lý (SuCo.jsx).
 *   483: deal — Có phí "chờ khách đồng ý" (chưa lập hoá đơn) → nút Khách đồng ý. Ghi trùng (cùng loại, ngày, số tiền) thì hỏi lại một lần.
 */
import { Fragment, useEffect, useState } from 'react';
import clsx from 'clsx';
import { Link } from 'react-router-dom';
import { CalendarClock, ChevronRight, Factory, Loader2, Plus, Receipt, Route, Trash2, Truck } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN, tienVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { OSo, TrangThai } from './KhoiChungTu';
import { HopBanGiaoLD, HopBanGiaoSX } from './KhoiSanXuat';
import HopGiaHanPhatSinh from './HopGiaHanPhatSinh';
import OPhatSinh, { useOPhatSinh } from './OPhatSinh';
import { CachXuLy, ChonMucSuCo, HopDongSuCo, NhanSuCo, taiAnhSuCo, useSuCo } from './SuCo';
import { laSuCo } from '../../../lib/lapDat';
import { trungPhatSinh } from '../../../lib/tienDeal';

import { TIEU_DE_KHOI as tieuDe } from '../Khoi';
export const CHANG = [['crm', 'CRM', Route], ['san_xuat', 'Sản xuất', Factory], ['ldvc', 'Lắp đặt', Truck]];   // 266: dùng lại ở Tổng quan dự án
const MAU_BUOC = { thang: 'xanh', huy: 'do', bat_dau: 'lam' };

export function TheNho({ x, dong }) {
  const noiDung = <>
    <span className="block truncate font-semibold text-navy-900">#{x.so} {x.tieu_de}</span>
    <span className="mt-1 flex flex-wrap items-center gap-1"><Nhan mau={MAU_BUOC[x.buoc_loai] || 'xam'}>{x.buoc || '—'}</Nhan>
      {x.han_chot && <span className={clsx('text-xs', x.qua_han ? 'font-semibold text-rose-600' : 'text-slate-500')}>{x.qua_han ? 'Quá hạn ' : 'Hạn '}{ngayVN(x.han_chot)}</span>}</span>
    <span className="mt-0.5 block truncate text-xs text-slate-500">{x.phu_trach || 'Chưa giao'}{x.cong_ty && ` · ${x.cong_ty}`}</span>
  </>;
  return x.mo_duoc
    ? <Link to={`/modules/${x.module_ma}?record=${x.id}`} onClick={dong} className="block rounded-lg border border-slate-200 bg-white px-3 py-2 text-[13px] hover:border-accent-600/50 hover:bg-accent-50/40">{noiDung}</Link>
    : <div className="rounded-lg border border-dashed border-slate-200 bg-white px-3 py-2 text-[13px]" title="Bạn chỉ xem được tóm tắt thẻ này">{noiDung}</div>;
}

function HanhTrinh({ the, dong, xong }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [hop, setHop] = useState(false);   // 260: hộp bàn giao (xưởng, phân loại, ngày lắp)
  const [hopLd, setHopLd] = useState(false);   // 262: thẻ Sản xuất → bàn giao Lắp đặt
  const tai = () => api.get(`/hanh-trinh/${the.id}`).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
  useEffect(() => { setLoi(''); tai(); }, [the.id, the.buoc_id]); // eslint-disable-line react-hooks/exhaustive-deps
  if (!d) return loi ? <BaoLoi>{loi}</BaoLoi> : <div className="the h-28 animate-pulse" />;
  // cột: CRM (thẻ gốc) → Sản xuất → Lắp đặt → module khác nếu luồng đi tiếp
  const khac = [...new Map(d.the.filter((x) => !CHANG.some(([m]) => m === x.module_ma)).map((x) => [x.module_ma, [x.module_ma, x.module, Route]])).values()];
  const cot = [...CHANG, ...khac].map(([ma, ten, Icon]) => [ma, ten, Icon, ma === d.goc.module_ma ? [d.goc] : d.the.filter((x) => x.module_ma === ma)]);
  return (
    <div className="the space-y-4 p-5">
      <h3 className={tieuDe}><Route className="size-3.5" aria-hidden />Hành trình deal</h3>
      <BaoLoi>{loi}</BaoLoi>
      <ol className="flex flex-col gap-2 md:flex-row md:items-stretch">
        {cot.map(([ma, ten, Icon, ds], i) => (
          <Fragment key={ma}>
            {i > 0 && <li aria-hidden className="flex justify-center text-slate-300 md:items-center"><ChevronRight className="size-4 rotate-90 md:rotate-0" /></li>}
            <li className="min-w-0 flex-1 rounded-xl bg-slate-50 p-2">
              <div className="mb-1.5 flex items-center gap-1.5 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><Icon className="size-3.5" aria-hidden />{ten}</div>
              <div className="space-y-1.5">
                {ds.map((x) => <TheNho key={x.id} x={x} dong={dong} />)}
                {!ds.length && (ma === 'san_xuat' && d.tao_sx
                  ? <button onClick={() => setHop(true)} className="nut nut-phu !h-9 w-full text-[13px]">
                      <Plus className="size-4" aria-hidden />Bàn giao Sản xuất</button>
                  : ma === 'ldvc' && d.tao_ld
                    ? <button onClick={() => setHopLd(true)} className="nut nut-phu !h-9 w-full text-[13px]"><Plus className="size-4" aria-hidden />Bàn giao Lắp đặt</button>
                  : <p className="px-1 py-2 text-[13px] text-slate-400">Chưa có</p>)}
              </div>
            </li>
          </Fragment>))}
      </ol>
      {hopLd && <HopBanGiaoLD the={the} dong={() => setHopLd(false)} xong={() => { setHopLd(false); tai(); xong(); }} />}
      {hop && <HopBanGiaoSX the={the} dong={() => setHop(false)} xong={(tb) => { setHop(false); setLoi(tb || ''); tai(); xong(); }} />}
    </div>
  );
}

function PhatSinh({ the, module, xong }) {
  const [d, setD] = useState(null);
  const [loai, setLoai] = useState([]);
  const [mo, setMo] = useState(false);
  const [f, setF] = useState({});
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [xoa, setXoa] = useState(null);   // phát sinh đang hỏi xoá (HopThoai thay window.confirm)
  const [hoiDongY, setHoiDongY] = useState(null);   // G9: phát sinh đang hỏi lại trước khi lập hoá đơn
  const [giaHan, setGiaHan] = useState(null);   // 425: phát sinh ảnh hưởng hạn đang gợi ý gia hạn
  const [sc, taiSc] = useSuCo(the.id, module.ma === 'ldvc');   // 471
  const [dongSc, setDongSc] = useState(null);
  const [oPs, taiO] = useOPhatSinh(the.id);   // 538: ô liên vai dưới từng phát sinh
  const tai = () => Promise.all([api.get(`/hanh-trinh/${the.id}/phat-sinh`).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e))), taiSc(), taiO()]);
  useEffect(() => { setLoi(''); tai(); }, [the.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const q = d?.quyen || {};
  const coPhiDuoc = q.xem_tien && q.chot;
  useEffect(() => {
    if (!mo) return;
    api.get('/cai-dat-module/phat-sinh-loai', { params: { module_id: module.id } }).then((r) => setLoai(r.data.filter((x) => x.dang_dung))).catch(() => setLoai([]));
  }, [mo, module.id]);
  const suCo = laSuCo(module.ma, loai.find((x) => x.id === f.loai_id)?.ten);
  // G8: chọn phát sinh cần đảo → điền sẵn đúng loại và số tiền của nó (vẫn sửa được)
  const chonDao = (id) => { const p = d.ds.find((x) => x.id === id); setF((x) => ({ ...x, dao_id: id, ...(p && { so_tien: p.so_tien, loai_id: loai.find((l) => l.ten === p.loai)?.id || x.loai_id }) })); };
  const chonLoai = (id) => { const l = loai.find((x) => x.id === id); setF((x) => ({ ...x, loai_id: id, co_phi: !!(l?.co_phi && coPhiDuoc) })); };

  async function luu(e) {
    e.preventDefault(); setLoi('');
    // K5: ô số tiền là ô chữ (nhận 2.000.000 / 2000000), tự kiểm và báo tiếng Việt thay cho kiểm của trình duyệt
    if (f.co_phi && !(Number(f.so_tien) >= 1)) { setLoi(f.giam ? 'Nhập số tiền giảm lớn hơn 0 đ' : 'Nhập số tiền phát sinh lớn hơn 0 đ'); return; }
    const ten = loai.find((x) => x.id === f.loai_id)?.ten;
    const trung = trungPhatSinh(d.ds, { loai: ten, ngay: f.ngay || homNay(), so_tien: f.co_phi ? f.so_tien : null, giam: f.giam });
    if (trung && f.xac_nhan_trung !== trung.id) {   // bai-hoc-2 #5: cảnh báo, không chặn — bấm Lưu lần nữa là ghi
      setF({ ...f, xac_nhan_trung: trung.id });
      setLoi(`Đã có phát sinh "${ten}" cùng ngày${f.co_phi ? ', cùng số tiền' : ''} (${trung.nguoi || '—'} ghi). Nếu đúng là thêm một lần nữa, bấm Lưu phát sinh lần nữa.`);
      return;
    }
    if (suCo && ['anh_huong', 'thieu_hang'].includes(f.muc) && !f.anh?.length) { setLoi('Chụp ít nhất một ảnh sự cố'); return; }
    setDang(true);
    try {
      const soNgay =f.anh_huong ? Number(f.so_ngay_han) : null;
      const r = await api.post(`/hanh-trinh/${the.id}/${suCo ? 'su-co' : 'phat-sinh'}`, { loai_id: f.loai_id, co_phi: !!f.co_phi, ...(f.co_phi && { so_tien: Math.round(Number(f.so_tien)) }),
        ...(f.giam && { giam: true }), ...(f.cho_khach && { cho_khach: true }), ...(soNgay && { so_ngay_han: soNgay }), ...(f.ngay && { ngay: f.ngay }), ghi_chu: f.ghi_chu?.trim() || null, ...(suCo && { muc: f.muc, can_xuong: !!f.can_xuong }),
        ...(f.giam && f.dao_id && { dao_id: f.dao_id }) });
      const loiAnh = suCo ? await taiAnhSuCo(the.id, f.anh, f.ghi_chu?.trim()) : '';   // 507: sự cố đã ghi; ảnh lỗi thì báo, không mất sự cố
      const dao = f.giam && d.ds.find((p) => p.id === f.dao_id);   // 493: đảo phát sinh tăng có ảnh hưởng hạn → gợi ý rút hạn
      if (soNgay) setGiaHan({ id: r.data, loai: loai.find((x) => x.id === f.loai_id)?.ten || '', ghi_chu: f.ghi_chu?.trim(), so_ngay_han: soNgay });
      else if (dao?.so_ngay_han) setGiaHan({ ...dao, rut: true });
      setF({}); setMo(false); await tai(); xong();
      if (loiAnh) setLoi(`Đã ghi sự cố, nhưng chưa lưu được ảnh: ${loiAnh}`);
    } catch (e2) { setLoi(loiCua(e2)); } finally { setDang(false); }
  }
  async function dongY(p) {   // 483
    setLoi(''); setDang(true);
    try { await api.post(`/hanh-trinh/phat-sinh/${p.id}/dong-y`); await tai(); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); setHoiDongY(null); }
  }
  async function xoaPhatSinh() {
    setLoi(''); setDang(true);
    try { await api.delete(`/hanh-trinh/phat-sinh/${xoa.id}`); setXoa(null); await tai(); xong(); } catch (e) { setLoi(loiCua(e)); setXoa(null); } finally { setDang(false); }
  }
  if (!d) return loi ? <BaoLoi>{loi}</BaoLoi> : null;

  return (
    <div className="the space-y-4 p-5">
      <div className="flex items-center gap-2">
        <h3 className={clsx(tieuDe, 'flex-1')}><Receipt className="size-3.5" aria-hidden />Phát sinh ({d.ds.length})</h3>
        {q.xem_tien && !!d.tong_co_phi && <span className="so text-[13px] text-slate-500">Có phí: <b className="text-navy-900">{tienVN(d.tong_co_phi)}</b></span>}
        {q.sua && !mo && <button onClick={() => setMo(true)} className="nut nut-phu !h-8 text-[13px]"><Plus className="size-4" aria-hidden />Ghi phát sinh</button>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {mo && (
        <form onSubmit={luu} className="grid gap-3 rounded-xl border border-slate-200 bg-slate-50 p-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Loại phát sinh</span>
            <select required value={f.loai_id || ''} onChange={(e) => chonLoai(e.target.value)} className="o-nhap">
              <option value="">{loai.length ? '— Chọn loại —' : 'Chưa có loại — thêm ở Cài đặt → Phát sinh'}</option>
              {loai.map((l) => <option key={l.id} value={l.id}>{l.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Ngày</span>
            <ONgay value={f.ngay || homNay()} onChange={(e) => setF({ ...f, ngay: e.target.value })} className="o-nhap" /></label>
          {suCo && <ChonMucSuCo f={f} setF={setF} />}
          <fieldset className="sm:col-span-2">
            <legend className="nhan-truong">Tính phí</legend>
            <div className="flex flex-wrap gap-4 text-[13px]">
              <label className="flex items-center gap-1.5"><input type="radio" checked={!f.co_phi} onChange={() => setF({ ...f, co_phi: false, giam: false, cho_khach: false })} />Không phí</label>
              <label className={clsx('flex items-center gap-1.5', !coPhiDuoc && 'text-slate-400')}><input type="radio" disabled={!coPhiDuoc} checked={!!f.co_phi && !f.giam && !f.cho_khach} onChange={() => setF({ ...f, co_phi: true, giam: false, cho_khach: false })} />Có phí — lập hoá đơn, cộng vào công nợ</label>
              {module.ma === 'crm' && <label className={clsx('flex items-center gap-1.5', !coPhiDuoc && 'text-slate-400')} data-huong-dan="phat-sinh-cho-khach"><input type="radio" disabled={!coPhiDuoc} checked={!!f.cho_khach} onChange={() => setF({ ...f, co_phi: true, giam: false, cho_khach: true })} />Có phí — chờ khách đồng ý (chưa lập hoá đơn)</label>}
              <label className={clsx('flex items-center gap-1.5', !coPhiDuoc && 'text-slate-400')} data-huong-dan="ghi-phat-sinh-giam"><input type="radio" disabled={!coPhiDuoc} checked={!!f.giam} onChange={() => setF({ ...f, co_phi: true, giam: true, cho_khach: false })} />Giảm tiền — khách bớt hạng mục, lập hoá đơn điều chỉnh giảm</label>
            </div>
            {!coPhiDuoc && <p className="mt-1 text-xs text-slate-500">Ghi phát sinh có phí hoặc giảm tiền cần quyền "Xem giá trị tiền" và "Chốt / thắng" của thẻ.</p>}
            {f.giam && <p className="mt-1 text-xs text-slate-500">Hoá đơn cũ giữ nguyên; doanh thu và còn phải thu giảm theo. Không giảm quá số khách còn phải trả. Xưởng được báo (không kèm số tiền).</p>}
          </fieldset>
          {f.giam && d.ds.some((p) => p.co_phi && p.so_tien > 0 && !p.cho_khach) && <label className="block sm:col-span-2" data-huong-dan="dao-phat-sinh"><span className="nhan-truong">Đảo phát sinh nào (khách bớt đúng phần đã thêm)</span>
            <select value={f.dao_id || ''} onChange={(e) => chonDao(e.target.value)} className="o-nhap">
              <option value="">— Không đảo phát sinh nào —</option>
              {d.ds.filter((p) => p.co_phi && p.so_tien > 0 && !p.cho_khach).map((p) => <option key={p.id} value={p.id}>{p.loai} · {tienVN(p.so_tien)} · {ngayVN(p.ngay)}{p.so_ngay_han ? ` · +${p.so_ngay_han} ngày` : ''}</option>)}</select></label>}
          {f.co_phi && <label className="block"><span className="nhan-truong">{f.giam ? 'Số tiền giảm (đ)' : 'Số tiền (đ)'}</span>
            <OSo value={f.so_tien || ''} onChange={(v) => setF({ ...f, so_tien: v })} placeholder="2.000.000" className="o-nhap so" /></label>}
          <label className={clsx('block', !f.co_phi && 'sm:col-span-2')}><span className="nhan-truong">{f.giam ? 'Lý do giảm *' : suCo ? 'Sự cố gì *' : 'Ghi chú'}</span>
            <input value={f.ghi_chu || ''} onChange={(e) => setF({ ...f, ghi_chu: e.target.value })} maxLength={1000} className="o-nhap"
              required={!!f.giam || suCo} minLength={f.giam || suCo ? 3 : undefined} placeholder={f.giam ? 'Khách bớt tủ trên…' : suCo ? 'Thiếu 2 cánh tủ trên…' : 'Thêm 2 tấm kính 8 ly…'} /></label>
          <div className="flex flex-wrap items-center gap-2 text-[13px] sm:col-span-2">
            <label className="flex items-center gap-1.5"><input type="checkbox" checked={!!f.anh_huong} onChange={(e) => setF({ ...f, anh_huong: e.target.checked })} />Ảnh hưởng hạn</label>
            {f.anh_huong && <><input type="number" required min="1" max="365" step="1" value={f.so_ngay_han || ''} onChange={(e) => setF({ ...f, so_ngay_han: e.target.value })}
              className="o-nhap so !w-24" aria-label="Số ngày ảnh hưởng hạn" /><span className="text-slate-500">ngày — lưu xong sẽ gợi ý gia hạn thẻ</span></>}
          </div>
          <div className="flex justify-end gap-2 sm:col-span-2">
            <button type="button" onClick={() => { setMo(false); setF({}); }} className="nut nut-phu !h-9">Huỷ</button>
            <button disabled={dang || !f.loai_id || (suCo && !f.muc)} className="nut nut-chinh !h-9">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu phát sinh</button>
          </div>
        </form>
      )}
      {d.ds.length > 0 && <ul className="divide-y divide-slate-100">
        {d.ds.map((p) => (
          <li key={p.id} className="flex items-start gap-2 py-2 text-[13px]">
            <div className="min-w-0 flex-1">
              <div className="flex flex-wrap items-center gap-1.5"><span className="font-semibold text-navy-900">{p.loai}</span>
                <Nhan mau={p.so_tien < 0 ? 'xanh' : p.co_phi ? 'vang' : 'xam'}>{p.so_tien < 0 ? 'Giảm tiền' : p.cho_khach ? 'Có phí · chờ khách đồng ý' : p.co_phi ? 'Có phí' : 'Không phí'}</Nhan>
                {p.so_ngay_han && <Nhan mau="do">Ảnh hưởng hạn +{p.so_ngay_han} ngày</Nhan>}
                {sc[p.id] && <NhanSuCo x={sc[p.id]} />}
                {p.so_tien != null && <span className="so font-semibold">{tienVN(p.so_tien)}</span>}
                {p.hoa_don && <Link to={`/modules/crm/docs/${p.hoa_don.id}`} className="text-accent-700 hover:underline">{p.hoa_don.ma}</Link>}
                {p.hoa_don && <TrangThai ma={p.hoa_don.trang_thai} />}</div>
              {p.ghi_chu && <p className="mt-0.5 text-slate-600">{p.ghi_chu}</p>}
              {sc[p.id] && <CachXuLy x={sc[p.id]} />}
              <p className="text-xs text-slate-500">{ngayVN(p.ngay)} · {p.nguoi || '—'}</p>
              {(oPs[p.id]?.length > 0 || q.sua) && <OPhatSinh psId={p.id} ds={oPs[p.id]} theId={the.id} suaDuoc={q.sua} tai={taiO} />}
            </div>
            {q.sua && p.so_ngay_han && <button onClick={() => setGiaHan(p)} data-huong-dan="gia-han-theo-phat-sinh" className="rounded p-1.5 text-slate-400 hover:bg-slate-100 hover:text-navy-900"
              aria-label={`Gia hạn theo phát sinh ${p.loai}`} title="Gia hạn thẻ theo phát sinh"><CalendarClock className="size-3.5" /></button>}
            {q.sua && coPhiDuoc && p.cho_khach && <button onClick={() => setHoiDongY(p)} disabled={dang} className="nut nut-phu !h-9 text-[13px]"
              title="Khách đã đồng ý — lập hoá đơn, cộng vào công nợ">Khách đồng ý</button>}
            {q.sua && sc[p.id] && !sc[p.id].dong_luc && <button onClick={() => setDongSc(p)} data-huong-dan="dong-su-co" className="nut nut-phu !h-9 text-[13px]">Đóng sự cố</button>}
            {q.sua && !sc[p.id] && (!p.co_phi || coPhiDuoc) && <button onClick={() => setXoa(p)} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá phát sinh ${p.loai}`}><Trash2 className="size-3.5" /></button>}
          </li>))}
      </ul>}
      {dongSc && <HopDongSuCo ps={dongSc} dong={() => setDongSc(null)} xong={() => { setDongSc(null); tai(); xong(); }} />}
      {giaHan && <HopGiaHanPhatSinh the={the} ps={giaHan} dong={() => setGiaHan(null)} xong={xong} />}
      {hoiDongY && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setHoiDongY(null); } }}>
          <HopThoai tieuDe="Khách đã đồng ý phát sinh này?" moTa={`${hoiDongY.loai} · ${tienVN(hoiDongY.so_tien)}`} dong={() => setHoiDongY(null)}
            chan={<><button type="button" autoFocus onClick={() => setHoiDongY(null)} className="nut nut-phu">Huỷ</button>
              <button type="button" onClick={() => dongY(hoiDongY)} disabled={dang} className="nut nut-chinh">
                {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Receipt className="size-4" aria-hidden />}Lập hoá đơn</button></>}>
            <p className="text-[13px] text-slate-600">Hệ thống lập ngay một hoá đơn {tienVN(hoiDongY.so_tien)} và cộng vào công nợ của khách.</p>
          </HopThoai>
        </div>)}
      {xoa && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setXoa(null); } }}>
          <HopThoai tieuDe="Xoá phát sinh?" moTa={xoa.loai} dong={() => setXoa(null)}
            chan={<><button type="button" onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
              <button type="button" onClick={xoaPhatSinh} disabled={dang} className="nut nut-huy">
                {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Trash2 className="size-4" aria-hidden />}Xoá phát sinh</button></>}>
            <p className="text-[13px] text-slate-600">Phát sinh bị xoá, không khôi phục được.{xoa.hoa_don && ` Hoá đơn ${xoa.hoa_don.ma} sẽ bị huỷ.`}</p>
          </HopThoai>
        </div>)}
    </div>
  );
}

export default function KhoiHanhTrinh({ the, module, dong, xong }) {
  return <>
    {module.chuc_nang?.hanh_trinh && <HanhTrinh the={the} dong={dong} xong={xong} />}
    {module.chuc_nang?.phat_sinh && <PhatSinh the={the} module={module} xong={xong} />}
  </>;
}
