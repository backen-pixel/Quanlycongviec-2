/**
 * ERP đợt 1 — Sản xuất (260, docs/18 §4).
 * HopBanGiaoSX: bàn giao deal cho xưởng — chọn công ty xưởng (mọi công ty có module Sản xuất trong hệ sinh thái), trường của Sản xuất
 *   (Phân loại…), ngày lắp. Mở khi kéo deal vào cột có cờ "Bàn giao Sản xuất" (chuyen_buoc chặn khi chưa có thẻ) hoặc từ Hành trình deal.
 * KhoiSanXuat (cột Thông tin của chi tiết thẻ):
 *   · deal CRM: ngày lắp (lời hứa với khách — thẻ Sản xuất nhận theo, hạn xưởng tính lại, xưởng được báo).
 *   · thẻ Sản xuất: tiếp nhận lệnh, ngày lắp (theo deal), hạng mục KHÔNG giá.
 *   · thẻ Lắp đặt (262): tiếp nhận, ngày giao (sửa ở đây — xưởng + deal được báo), ngày lắp, cổng giao hàng, hạng mục.
 * HopBanGiaoLD (262, 298): thẻ Sản xuất vào cột có cờ "Bàn giao Lắp đặt" → chọn đơn vị lắp đặt + ngày giao, giờ lấy hàng, ghi chú VC.
 * HopGhiDeCong (262): cổng giao hàng chặn (chưa thu đủ đợt tới hạn) → người có quyền "Ghi đè cổng giao hàng" ghi đè, lý do ≥ 10 ký tự vào nhật ký.
 * XemSdt (298, docs/13 TT6 luật 6): thẻ Lắp đặt không ghi SĐT khách — bấm xem, mỗi lần ghi nhật ký.
 */
import { useEffect, useState } from 'react';
import { CalendarClock, CheckCircle2, Factory, Inbox, Loader2, MessageSquareShare, PackagePlus, Phone, ScanSearch, ShieldAlert, ShieldCheck, Trash2, Truck } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN, ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { OTruong } from '../KhoiTruong';
import { TIEU_DE_KHOI as tieuDe } from '../Khoi';
import ThongTinLenh from './ThongTinLenh';
import OLichGiao from './OLichGiao';
import LichCongDoan from './LichCongDoan';
import HopDoiNgayLap from '../XemTruocNgayLap';
import { NutDeNghiHan } from '../DeNghiHan';
import BaoKhachDoiLich from './BaoKhachDoiLich';
import TamDungLenh from './TamDungLenh';
import KhungCoc, { tuCoc, useCoc } from './KhungCoc';
import NutLenhSanXuat from './NutLenhSanXuat';
import { TT_DON } from '../../thuMua/HopDonMua';
import HangMuc from './HangMucSx';
import { DoiXuongTheSx } from './DoiXuongSx';
import { HopNgayLapRieng, SuCoChoXuong, ThongTinLap, TinhHinhLap } from './KhoiLapDat';

export const LOI_BAN_GIAO = 'Cần bàn giao Sản xuất';
export const LOI_BAN_GIAO_LD = 'Cần bàn giao Lắp đặt';
export const LOI_CONG = 'Chưa qua cổng giao hàng';

export function HopBanGiaoSX({ the, buoc, dong, xong }) {
  const [d, setD] = useState(null);
  const [ct, setCt] = useState('');
  const [tr, setTr] = useState({});
  const [ngay, setNgay] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [coc, setCoc, don] = useCoc(the.id);   // 490; 645: don = đơn đang chờ ở CRM của xưởng
  const [lyCoc, setLyCoc] = useState('');
  useEffect(() => {
    api.get(`/hanh-trinh/${the.id}/xuong`).then((r) => {
      setD(r.data); setCt(r.data.cong_ty[0]?.id || ''); setNgay(r.data.ngay_lap || '');
    }).catch((e) => setLoi(loiCua(e)));
  }, [the.id]);
  const thieu = d ? d.truong.filter((f) => f.bat_buoc && (tr[f.id] == null || tr[f.id] === '' || (Array.isArray(tr[f.id]) && !tr[f.id].length))) : [];
  async function gui() {
    setDang(true); setLoi('');
    try {
      const r = await api.post(`/hanh-trinh/${the.id}/san-xuat`, { cong_ty_id: ct, ngay_lap: ngay, truong: tr, ...(buoc && { buoc_id: buoc.id }), ...(coc && { ly_do_coc: lyCoc.trim() }) });
      // quy trình có nút duyệt trên đường CRM → Sản xuất: thẻ sinh sau khi duyệt, deal chưa chuyển cột
      // 645: xưởng nhận đơn qua CRM trước — thẻ sinh khi xưởng chốt đơn (máy chủ trả câu báo ở don)
      xong(r.data?.id ? '' : r.data?.don || 'Bàn giao đang chờ duyệt theo quy trình — deal chuyển cột sau khi được duyệt.');
    } catch (e) { const m = loiCua(e); if (tuCoc(m)) setCoc(tuCoc(m)); else setLoi(m); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Bàn giao Sản xuất" dong={dong}
      moTa={<>Deal <b>{the.tieu_de}</b>{buoc ? <> vào cột <b>{buoc.ten}</b></> : null} — xưởng nhận lệnh kèm hạng mục của đơn hàng (không có giá).</>}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={!d || !ct || !ngay || thieu.length > 0 || (coc && lyCoc.trim().length < 3) || dang} data-huong-dan="ban-giao-san-xuat" className="nut nut-chinh">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Bàn giao</button></>}>
      {!d ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-40 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="space-y-3">
          {don && <p role="status" className="rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-800">{don}</p>}
          {!d.cong_ty.length && <BaoLoi>Chưa có công ty nào trong hệ sinh thái dùng mục Sản xuất — bật ở trang Công ty / Khối trước.</BaoLoi>}
          <label className="block"><span className="nhan-truong">Xưởng sản xuất</span>
            <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">
              {d.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
          {d.truong.map((f) => (
            <label key={f.id} className="block"><span className="nhan-truong">{f.ten}{f.bat_buoc && <span className="text-rose-600"> *</span>}</span>
              <OTruong f={f} value={tr[f.id]} onDoi={(v) => setTr((x) => ({ ...x, [f.id]: v }))} /></label>))}
          <label className="block"><span className="nhan-truong">Ngày lắp hẹn khách <span className="text-rose-600">*</span></span>
            <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày lắp hẹn khách" />
            <span className="mt-1 block text-xs text-slate-500">Hạn từng giai đoạn ở xưởng tính lùi từ ngày này (Cài đặt Sản xuất → Hạn xử lý).</span></label>
          <KhungCoc coc={coc} ly={lyCoc} doiLy={setLyCoc} />
          <BaoLoi>{loi}</BaoLoi>
        </div>)}
    </HopThoai>
  );
}

export function HopBanGiaoLD({ the, buoc, dong, xong }) {
  const [d, setD] = useState(null);
  const [ct, setCt] = useState('');
  const [nguoi, setNguoi] = useState('');   // 573: người lắp nhận lệnh — trước đây thẻ Lắp đặt sinh ra "Chưa giao" (vòng 12 L1)
  const [ngay, setNgay] = useState('');
  const [gio, setGio] = useState('');
  const [ghi, setGhi] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    api.get(`/hanh-trinh/${the.id}/lap-dat`).then((r) => { setD(r.data); doiCt(r.data.cong_ty[0]); }).catch((e) => setLoi(loiCua(e)));
  }, [the.id]);
  const doiCt = (c) => { setCt(c?.id || ''); setNguoi(c?.nguoi?.find((n) => n.mac_dinh)?.id || ''); };   // 577: chỉ chọn sẵn người mặc định, không thì để trống
  const dsNguoi = d?.cong_ty.find((c) => c.id === ct)?.nguoi || [];
  async function gui() {
    setDang(true); setLoi('');
    try { await api.post(`/hanh-trinh/${the.id}/lap-dat`, { cong_ty_id: ct, phu_trach_id: nguoi, ngay_giao: ngay, ...(gio && { gio_giao: gio }), ...(ghi.trim() && { ghi_chu: ghi.trim() }), ...(buoc && { buoc_id: buoc.id }) }); xong(); }
    catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Bàn giao Lắp đặt" dong={dong}
      moTa={<>Thẻ <b>{the.tieu_de}</b>{buoc ? <> vào cột <b>{buoc.ten}</b></> : null} — đơn vị lắp đặt nhận lệnh kèm hạng mục, tên viết tắt + địa chỉ khách (SĐT bấm xem, có ghi nhật ký).</>}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={!d || d.co_ldvc || !ct || !nguoi || !ngay || dang} data-huong-dan="ban-giao-lap-dat" className="nut nut-chinh">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Truck className="size-4" aria-hidden />}Bàn giao</button></>}>
      {!d ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-32 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="space-y-3">
          {d.co_ldvc && <BaoLoi>Thẻ Sản xuất này đã bàn giao Lắp đặt — không bàn giao lần nữa.</BaoLoi>}
          {!d.cong_ty.length && <BaoLoi>Chưa có công ty nào trong hệ sinh thái dùng mục Lắp đặt – Vận chuyển — bật ở trang Công ty / Khối trước.</BaoLoi>}
          <label className="block"><span className="nhan-truong">Đơn vị lắp đặt</span>
            <select value={ct} onChange={(e) => doiCt(d.cong_ty.find((c) => c.id === e.target.value))} className="o-nhap">
              {d.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Người lắp nhận lệnh <span className="text-rose-600">*</span></span>
            <select value={nguoi} onChange={(e) => setNguoi(e.target.value)} className="o-nhap" aria-label="Người lắp nhận lệnh">
              <option value="">— Chọn người lắp —</option>
              {dsNguoi.map((n) => <option key={n.id} value={n.id}>{n.ten}{n.mac_dinh ? ' (mặc định)' : ''}</option>)}</select>
            {ct && !dsNguoi.length && <span className="mt-1 block text-xs text-rose-600">Đơn vị này chưa có ai có quyền Lắp đặt — nhờ quản trị cấp quyền trước khi bàn giao.</span>}
            {dsNguoi.length > 0 && !nguoi && <span className="mt-1 block text-xs text-amber-700">Chọn người lắp để bàn giao.</span>}
            <span className="mt-1 block text-xs text-slate-500">Người này phụ trách thẻ Lắp đặt và được báo ngay.</span></label>
          <label className="block"><span className="nhan-truong">Ngày giao hàng <span className="text-rose-600">*</span></span>
            <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày giao hàng" />
            <span className="mt-1 block text-xs text-slate-500">Ngày lắp theo deal: {d.ngay_lap ? <b className="so">{ngayVN(d.ngay_lap)}</b> : 'chưa hẹn'}.</span></label>
          <label className="block"><span className="nhan-truong">Giờ lấy hàng</span>
            <input type="time" value={gio} onChange={(e) => setGio(e.target.value)} className="o-nhap so" aria-label="Giờ lấy hàng" /></label>
          <label className="block"><span className="nhan-truong">Ghi chú vận chuyển</span>
            <input value={ghi} onChange={(e) => setGhi(e.target.value)} maxLength={1000} placeholder="Vd: thang máy nhỏ, gọi trước 30 phút" className="o-nhap" /></label>
          <BaoLoi>{loi}</BaoLoi>
        </div>)}
    </HopThoai>
  );
}

export function HopGhiDeCong({ the, buoc, lyDoChan, dong, xong }) {
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  async function gui() {
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${the.id}/ghi-de-cong`, { buoc_id: buoc.id, ly_do: ly.trim() }); xong(); }
    catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Chưa qua cổng giao hàng" dong={dong} moTa={<>Thẻ <b>{the.tieu_de}</b> vào cột <b>{buoc.ten}</b>.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        <button onClick={gui} disabled={ly.trim().length < 10 || dang} data-huong-dan="ghi-de-cong-giao" className="nut nut-huy">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <ShieldAlert className="size-4" aria-hidden />}Ghi đè và chuyển</button></>}>
      <div className="space-y-3">
        <p className="rounded-lg bg-rose-50 px-3 py-2.5 text-[13px] text-rose-800">{lyDoChan}</p>
        <label className="block"><span className="nhan-truong">Lý do ghi đè (ít nhất 10 ký tự — lưu vào nhật ký)</span>
          <textarea rows={3} value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} className="o-nhap !h-auto py-2"
            placeholder="vd. Khách đã chuyển khoản cọc, kế toán xác nhận sau" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

function CongGiaoHang({ id, lan }) {
  const [c, setC] = useState(null);
  useEffect(() => { api.get(`/ban-ghi/${id}/cong`).then((r) => setC(r.data)).catch(() => setC(false)); }, [id, lan]);
  if (!c) return null;
  return c.dat
    ? <p className="flex items-center gap-1.5 text-[13px] text-emerald-700"><ShieldCheck className="size-4" aria-hidden />Cổng giao hàng: đã thu đủ các đợt tới hạn</p>
    : <p className="flex items-start gap-1.5 text-[13px] text-rose-700"><ShieldAlert className="mt-0.5 size-4 shrink-0" aria-hidden />Cổng giao hàng chưa đạt: {c.ly_do}</p>;
}

// 264: vật tư cần mua cho thẻ Sản xuất — gửi yêu cầu (quyền sửa thẻ), xem trạng thái (chờ mua → đã đặt → đã về), huỷ khi còn chờ mua
export const TT_YC = { cho_mua: ['Chờ mua', 'vang'], da_dat: ['Đã đặt', 'lam'], da_ve: ['Đã về', 'xanh'], huy: ['Huỷ', 'xam'], tam_dung: ['Tạm dừng', 'do'] };   // 468: deal gốc huỷ / xoá
export const LOAI_MUA = { phu_kien: 'Phụ kiện', da: 'Đá', kinh: 'Kính', thiet_bi: 'Thiết bị' };   // 268, 299: yêu cầu tự tạo từ báo giá
function VatTu({ the: d, duocSua }) {
  const [ds, setDs] = useState(null);
  const [hang, setHang] = useState(null);
  const [form, setForm] = useState(null);   // dòng đang soạn
  const [huy, setHuy] = useState(null);     // { id, ly }
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const tai = () => api.get(`/ban-ghi/${d.id}/vat-tu`).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e)));
  useEffect(() => { tai(); }, [d.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const moForm = () => {
    setForm([{ hang_hoa_id: '', ten: '', don_vi: '', so_luong: '', can_ngay: '' }]);
    if (!hang) api.get('/hang-hoa', { params: { he_sinh_thai_id: d.he_sinh_thai_id, cong_ty_id: d.cong_ty_id } }).then((r) => setHang(r.data.filter((x) => x.dang_dung))).catch(() => setHang([]));
  };
  const doi = (i, k, v) => setForm((f) => f.map((l, j) => (j === i ? { ...l, [k]: v } : l)));
  async function lam(goi) { setDang(true); setLoi(''); try { await goi(); await tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); } }
  const gui = async () => {
    const ok = await lam(() => api.post(`/ban-ghi/${d.id}/vat-tu`, { ds: form.filter((l) => (l.hang_hoa_id || l.ten.trim()) && Number(l.so_luong) > 0).map((l) => ({
      hang_hoa_id: l.hang_hoa_id || null, ten: l.hang_hoa_id ? null : l.ten.trim(), don_vi: l.don_vi || null, so_luong: Number(l.so_luong), can_ngay: l.can_ngay || null })) }));
    if (ok) setForm(null);
  };
  const hopLe = form?.some((l) => (l.hang_hoa_id || l.ten.trim()) && Number(l.so_luong) > 0);
  return (
    <div data-huong-dan="khoi-vat-tu">
      <div className="mb-1 flex items-center justify-between gap-2"><p className="text-[12px] font-semibold text-slate-500">Vật tư cần mua</p>
        {duocSua && !d.ket_thuc_luc && !form && <span className="flex flex-wrap items-center justify-end gap-x-3 gap-y-1">
          <button disabled={dang} onClick={async () => { setTb(''); let so = 0; if (await lam(async () => { so = (await api.post(`/ban-ghi/${d.id}/vat-tu/tu-bao-gia`)).data.so; })) setTb(so ? `Đã tạo ${so} yêu cầu mua phụ kiện / đá từ báo giá.` : 'Không có phụ kiện / đá mới trong báo giá.'); }}
            data-huong-dan="mua-tu-bao-gia" title="Đọc hạng mục báo giá / đơn hàng của thẻ: dòng phụ kiện, đá chưa yêu cầu thì tạo yêu cầu mua"
            className="flex items-center gap-1 text-[12px] font-semibold text-accent-700 hover:underline disabled:opacity-50"><ScanSearch className="size-3.5" aria-hidden />Phụ kiện & đá từ báo giá</button>
          <button onClick={moForm} data-huong-dan="yeu-cau-vat-tu" className="flex items-center gap-1 text-[12px] font-semibold text-accent-700 hover:underline">
            <PackagePlus className="size-3.5" aria-hidden />Yêu cầu vật tư</button></span>}</div>
      {tb && <p role="status" className="mb-1 text-[12px] text-emerald-700">{tb}</p>}
      {!ds ? <div className="h-10 animate-pulse rounded-lg bg-slate-100" /> : (
        <ul className="divide-y divide-slate-100 text-[13px]">
          {ds.map((y) => (
            <li key={y.id} className="py-1.5">
              <div className="flex items-start gap-2">
                <span className="min-w-0 flex-1"><span className={clsxLite(y.trang_thai === 'huy' && 'text-slate-400 line-through')}>{y.ten}</span>
                  <span className="block text-[11.5px] text-slate-500">{[y.can_ngay && `cần ${ngayVN(y.can_ngay)}`,
                    // 492: trạng thái + ngày hẹn giao của đơn mua (không giá) — chỉ người cùng công ty với thẻ
                    y.don_mua && [y.don_mua, y.don_mua_trang_thai && TT_DON[y.don_mua_trang_thai]?.[0], y.ngay_hen_giao && `hẹn giao ${ngayVN(y.ngay_hen_giao)}`].filter(Boolean).join(' '),
                    y.nguoi_tao].filter(Boolean).join(' · ')}</span></span>
                <span className="so shrink-0">{Number(y.so_luong).toLocaleString('vi-VN')} {y.don_vi}</span>
                {y.loai_mua && <Nhan mau="xam">{LOAI_MUA[y.loai_mua]}</Nhan>}
                <Nhan mau={TT_YC[y.trang_thai][1]}>{TT_YC[y.trang_thai][0]}</Nhan>
                {duocSua && y.trang_thai === 'tam_dung' && <button disabled={dang} onClick={() => lam(() => api.post(`/thu-mua/yeu-cau/${y.id}/tiep-tuc`))} data-huong-dan="mua-tiep-vat-tu"
                  className="rounded px-1.5 py-0.5 text-[12px] font-semibold text-accent-700 hover:bg-accent-50" title="Đơn mua đã huỷ — vẫn cần thì chuyển lại Chờ mua">Mua tiếp</button>}
                {duocSua && ['cho_mua', 'tam_dung'].includes(y.trang_thai) && <button onClick={() => setHuy({ id: y.id, ly: '' })} className="rounded p-1 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Huỷ yêu cầu ${y.ten}`}><Trash2 className="size-3.5" /></button>}
              </div>
              {huy?.id === y.id && <div className="mt-1 flex gap-1.5"><input autoFocus value={huy.ly} onChange={(e) => setHuy({ ...huy, ly: e.target.value })} maxLength={500} placeholder="Lý do huỷ" className="o-nhap !h-8 min-w-0 flex-1 text-[12.5px]" aria-label="Lý do huỷ yêu cầu" />
                <button disabled={huy.ly.trim().length < 3 || dang} onClick={async () => { if (await lam(() => api.post(`/thu-mua/yeu-cau/${y.id}/huy`, { ly_do: huy.ly.trim() }))) setHuy(null); }} className="nut nut-huy !h-8 text-[12px]">Huỷ</button>
                <button onClick={() => setHuy(null)} className="nut nut-phu !h-8 text-[12px]">Thôi</button></div>}
            </li>))}
          {!ds.length && !form && <li className="py-1 text-slate-400">Chưa yêu cầu vật tư.</li>}
        </ul>)}
      {form && (
        <div className="mt-2 space-y-2 rounded-lg border border-slate-200 p-2.5">
          {form.map((l, i) => (
            <div key={i} className="grid grid-cols-[minmax(0,1fr)_5.5rem] gap-1.5">
              <select value={l.hang_hoa_id} onChange={(e) => { const h = hang?.find((x) => x.id === e.target.value); doi(i, 'hang_hoa_id', e.target.value); if (h) doi(i, 'don_vi', h.don_vi || ''); }}
                className="o-nhap !h-8 col-span-2 text-[12.5px]" aria-label={`Vật tư dòng ${i + 1}`}>
                <option value="">— Vật tư ngoài danh mục (gõ tên) —</option>{(hang || []).map((h) => <option key={h.id} value={h.id}>{h.ma ? `${h.ma} · ` : ''}{h.ten}</option>)}</select>
              {!l.hang_hoa_id && <input value={l.ten} onChange={(e) => doi(i, 'ten', e.target.value)} maxLength={300} placeholder="Tên vật tư" className="o-nhap !h-8 col-span-2 text-[12.5px]" aria-label={`Tên vật tư dòng ${i + 1}`} />}
              <input type="number" min="0" step="any" value={l.so_luong} onChange={(e) => doi(i, 'so_luong', e.target.value)} placeholder="Số lượng" className="o-nhap so !h-8 text-[12.5px]" aria-label={`Số lượng dòng ${i + 1}`} />
              <input value={l.don_vi} onChange={(e) => doi(i, 'don_vi', e.target.value)} maxLength={30} placeholder="ĐVT" className="o-nhap !h-8 text-[12.5px]" aria-label={`Đơn vị dòng ${i + 1}`} />
              <div className="col-span-2"><ONgay value={l.can_ngay} onChange={(e) => doi(i, 'can_ngay', e.target.value || '')} className="o-nhap !h-8 text-[12.5px]" aria-label={`Ngày cần dòng ${i + 1}`} /></div>
            </div>))}
          <div className="flex flex-wrap gap-1.5">
            <button onClick={() => setForm([...form, { hang_hoa_id: '', ten: '', don_vi: '', so_luong: '', can_ngay: '' }])} className="nut nut-phu !h-8 text-[12px]">+ Dòng</button>
            <span className="flex-1" />
            <button onClick={() => setForm(null)} className="nut nut-phu !h-8 text-[12px]">Huỷ</button>
            <button onClick={gui} disabled={!hopLe || dang} className="nut nut-chinh !h-8 text-[12px]">{dang && <Loader2 className="size-3.5 animate-spin" aria-hidden />}Gửi yêu cầu</button>
          </div>
          <p className="text-[11.5px] text-slate-500">Người mua hàng của công ty được báo; bạn được báo khi đặt mua và khi vật tư về.</p>
        </div>)}
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
const clsxLite = (x) => x || undefined;

/** 298: SĐT khách của lệnh lắp — không ghi trong mô tả; bấm xem, mỗi lần ghi nhật ký (docs/13 TT6 luật 6) */
function XemSdt({ id }) {
  const [sdt, setSdt] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { setSdt(null); setLoi(''); }, [id]);
  const xem = async () => { setDang(true); setLoi(''); try { setSdt((await api.get(`/ban-ghi/${id}/sdt-khach`)).data.sdt || ''); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); } };
  return (
    <p className="flex flex-wrap items-center gap-1.5 text-[13px] text-slate-700"><Phone className="size-4 text-slate-400" aria-hidden />SĐT khách:
      {sdt ? <a href={`tel:${sdt}`} className="so font-semibold text-accent-700 hover:underline">{sdt}</a>
        : sdt === '' ? <span className="text-slate-400">chưa có</span>
        : <button type="button" onClick={xem} disabled={dang} className="text-xs font-semibold text-accent-700 hover:underline" title="Mỗi lần xem được ghi nhật ký">Xem SĐT</button>}
      {loi && <span className="text-xs text-rose-600">{loi}</span>}</p>
  );
}

/** banGiao / keHoach (275): có quyền "Bàn giao Sản xuất / Lắp đặt" (đổi ngày lắp ở deal) / "Xếp kế hoạch sản xuất" (ngày xong ở thẻ SX). */
export default function KhoiSanXuat({ the: d, module, duocSua, banGiao, keHoach, xong, tenKhach }) {
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [doiLap, setDoiLap] = useState(undefined);   // 416: ngày lắp mới khi đổi ngày đã hẹn (hỏi lý do + xem trước)
  const [baoKhach, setBaoKhach] = useState(null);    // #17: { cu, moi } vừa dời → mẫu tin báo khách
  const [doiRieng, setDoiRieng] = useState(false);   // 531: hộp đổi ngày lắp lần 2 của đơn có ngày lắp riêng
  const lam = async (goi) => { setLoi(''); setDang(true); try { await goi(); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); } };
  if (module.ma === 'crm') {
    // chỉ hiện khi pipeline có cột bàn giao Sản xuất hoặc deal đã có ngày lắp
    const lenh = <NutLenhSanXuat the={d} xong={xong} />;   // 645: thẻ đơn của công ty khác → nút "Lệnh sản xuất"; thẻ thường không hiện
    if (!d.ngay_lap && !module.buoc?.some((b) => b.tao_san_xuat)) return lenh;
    return (
      <div>
        {lenh}
        <h3 className={tieuDe}><Truck className="size-3.5" aria-hidden />Ngày lắp hẹn khách</h3>
        {duocSua && banGiao
          ? <div className="mt-2" data-huong-dan="ngay-lap"><ONgay value={d.ngay_lap || ''} disabled={dang} className="o-nhap" aria-label="Ngày lắp hẹn khách"
              onChange={(e) => { const v = e.target.value || null; if (v === d.ngay_lap) return; if (d.ngay_lap) setDoiLap(v); else lam(() => api.put(`/ban-ghi/${d.id}/ngay-lap`, { ngay_lap: v })); }} /></div>
          : <p className="so mt-1 text-[14px]">{d.ngay_lap ? ngayVN(d.ngay_lap) : <span className="text-slate-400">Chưa hẹn</span>}</p>}
        {(d.gio_lap || d.so_ngay_lap > 1) && <p className="so mt-1 text-[13px] text-slate-700">{[d.gio_lap?.slice(0, 5), d.so_ngay_lap > 1 && `${d.so_ngay_lap} ngày`].filter(Boolean).join(' · ')}</p>}
        <p className="mt-1 text-xs text-slate-500">Đổi ngày đã hẹn thì ghi lý do; thẻ Sản xuất / Lắp đặt nhận theo, hạn xưởng tính lại, xưởng và đội lắp được báo. Giờ / số ngày lắp đổi ở Thao tác → Kế hoạch SX & VC/LĐ.</p>
        <div className="mt-3"><ThongTinLap the={d} laDeal xong={xong} /></div>
        <BaoLoi>{loi}</BaoLoi>
        {doiLap !== undefined && <HopDoiNgayLap deal={d.id} cu={d.ngay_lap} moi={doiLap} gioLap={d.gio_lap} dong={() => setDoiLap(undefined)} luu={async (x) => {
          try { await api.put(`/ban-ghi/${d.id}/ngay-lap`, { ngay_lap: doiLap, ...x }); } catch (e) { return loiCua(e); }
          setBaoKhach({ cu: d.ngay_lap, moi: doiLap }); setDoiLap(undefined); xong(); return ''; }} />}
        {/* Stitch 197de1b9 (docs/31): dải tạm dừng rồi MỘT hàng hai nút "Ghi đã báo khách" + "Tạm dừng / Mở lại lệnh" */}
        <TamDungLenh deal={d.id} duocSua={duocSua} nutKhac={!baoKhach && duocSua &&
          <button type="button" onClick={() => setBaoKhach({})} data-huong-dan="ghi-da-bao-khach" className="nut nut-phu !h-9 text-[13px]">
            <MessageSquareShare className="size-4" aria-hidden />Ghi đã báo khách</button>} />
        {baoKhach && <BaoKhachDoiLich the={d.id} khach={tenKhach} {...baoKhach} dong={() => setBaoKhach(null)} xong={xong} />}
      </div>
    );
  }
  const ld = module.ma === 'ldvc';
  if (module.ma !== 'san_xuat' && !ld) return null;
  const nguon = d.lien_ket?.find((x) => x.chieu === 've');
  return (
    <div className="space-y-3">
      <h3 className={tieuDe}>{ld ? <Truck className="size-3.5" aria-hidden /> : <Factory className="size-3.5" aria-hidden />}{ld ? 'Lệnh lắp đặt' : 'Lệnh sản xuất'}</h3>
      {nguon && !d.tiep_nhan_luc && (
        <div className="flex flex-wrap items-center gap-2 rounded-lg bg-amber-50 px-3 py-2.5 text-[13px] text-amber-800">
          <Inbox className="size-4 shrink-0" aria-hidden /><span className="min-w-0 flex-1" title={`Lệnh từ #${nguon.so} ${nguon.tieu_de} (${nguon.cong_ty})`}>Chưa tiếp nhận <b>#{nguon.so}</b></span>
          {duocSua && <button onClick={() => lam(() => api.post(`/ban-ghi/${d.id}/tiep-nhan`))} disabled={dang} data-huong-dan="tiep-nhan-san-xuat" className="nut nut-chinh !h-9 text-[13px]">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CheckCircle2 className="size-4" aria-hidden />}Tiếp nhận</button>}
        </div>)}
      {d.tiep_nhan_luc && <p className="flex items-center gap-1.5 text-[13px] text-emerald-700"><CheckCircle2 className="size-4" aria-hidden />
        Đã tiếp nhận · {d.tiep_nhan_ten || '—'} · <span className="so">{gioNgayVN(d.tiep_nhan_luc)}</span></p>}
      {!ld && nguon && duocSua && <DoiXuongTheSx the={d} xong={xong} />}
      <ThongTinLenh the={d} module={module} duocSua={duocSua && keHoach} lan={d.cap_nhat_luc} xong={xong} />
      <LichCongDoan the={d} module={module} />
      {ld && (duocSua   // 470: ngày + giờ lấy hàng gom vào nút Lưu, đổi lịch đã hẹn ghi lý do
        ? <OLichGiao the={d} xong={xong} />
        : <p className="flex items-center gap-1.5 text-[13px] text-slate-700"><Truck className="size-4 text-slate-400" aria-hidden />
            Ngày lấy hàng: {d.ngay_giao ? <b className="so">{ngayVN(d.ngay_giao)}</b> : <span className="text-slate-400">chưa đặt</span>}
            {d.gio_giao && <span className="so">{d.gio_giao.slice(0, 5)}</span>}</p>)}
      {ld && <XemSdt id={d.id} />}
      <p className="flex items-center gap-1.5 text-[13px] text-slate-700"><CalendarClock className="size-4 text-slate-400" aria-hidden />
        Ngày lắp: {d.ngay_lap ? <b className="so">{ngayVN(d.ngay_lap)}</b> : <span className="text-slate-400">chưa hẹn</span>}
        {d.gio_lap && <span className="so">{d.gio_lap.slice(0, 5)}</span>}{d.so_ngay_lap > 1 && <span>· {d.so_ngay_lap} ngày</span>}
        <span className="text-xs text-slate-500">{d.lap_rieng ? '(lần 2 — ngày riêng của đơn này, không dời theo deal)' : '(Sale hẹn khách)'}</span></p>
      {/* 531: đơn làm lại có ngày lắp riêng — đổi ngay ở thẻ (hàm SQL kiểm quyền), không xin Sale dời ngày lắp deal */}
      {d.lap_rieng && !ld && !d.ket_thuc_luc && <button type="button" onClick={() => setDoiRieng(true)} data-huong-dan="doi-ngay-lap-lan-2"
        className="-mt-2 flex min-h-9 items-center gap-1 text-xs font-semibold text-accent-700 hover:underline pointer-coarse:min-h-11">
        <CalendarClock className="size-3.5" aria-hidden />Đổi ngày lắp lần 2</button>}
      {doiRieng && <HopNgayLapRieng the={d} dong={() => setDoiRieng(false)} xong={() => { setDoiRieng(false); xong(); }} />}
      {/* 415: xưởng / đội lắp xin Sale dời ngày lắp — Sale duyệt thì cả chuỗi đổi */}
      {d.ngay_lap && !d.ket_thuc_luc && !d.lap_rieng && <div className="-mt-2" data-huong-dan="xin-doi-ngay-lap"><NutDeNghiHan id={d.id} ten={`${module.ten} #${d.so}`} cu={d.ngay_lap} ngayLap nho /></div>}
      <ThongTinLap the={d} xong={xong} />
      {ld && module.buoc?.some((b) => b.cong_giao_hang) && <CongGiaoHang id={d.id} lan={d.cap_nhat_luc} />}
      {ld ? <TinhHinhLap the={d} duocSua={duocSua} xong={xong} /> : <SuCoChoXuong the={d} xong={xong} />}
      {!ld && <VatTu the={d} duocSua={duocSua} />}
      <div>
        <p className="mb-1 text-[12px] font-semibold text-slate-500">Hạng mục</p>
        <HangMuc id={d.id} duocSua={duocSua} />
      </div>
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
