/**
 * ERP đợt 1 — Sản xuất (260, docs/18 §4).
 * HopBanGiaoSX: bàn giao deal cho xưởng — chọn công ty xưởng (mọi công ty có module Sản xuất trong hệ sinh thái), trường của Sản xuất
 *   (Phân loại…), ngày lắp. Mở khi kéo deal vào cột có cờ "Bàn giao Sản xuất" (chuyen_buoc chặn khi chưa có thẻ) hoặc từ Hành trình deal.
 * KhoiSanXuat (cột Thông tin của chi tiết thẻ):
 *   · deal CRM: ngày lắp (lời hứa với khách — thẻ Sản xuất nhận theo, hạn xưởng tính lại, xưởng được báo).
 *   · thẻ Sản xuất: tiếp nhận lệnh, ngày lắp (theo deal), hạng mục KHÔNG giá.
 *   · thẻ Lắp đặt (262): tiếp nhận, ngày giao (sửa ở đây — xưởng + deal được báo), ngày lắp, cổng giao hàng, hạng mục.
 * HopBanGiaoLD (262): thẻ Sản xuất vào cột có cờ "Bàn giao Lắp đặt" → chọn đơn vị lắp đặt + ngày giao.
 * HopGhiDeCong (262): cổng giao hàng chặn (chưa thu đủ đợt tới hạn) → người có quyền chốt ghi đè, lý do ≥ 10 ký tự vào nhật ký.
 */
import { useEffect, useState } from 'react';
import { CalendarClock, CheckCircle2, Factory, Inbox, Loader2, ShieldAlert, ShieldCheck, Truck } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN, ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { OTruong } from '../KhoiTruong';
import { TIEU_DE_KHOI as tieuDe } from '../Khoi';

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
  useEffect(() => {
    api.get(`/hanh-trinh/${the.id}/xuong`).then((r) => {
      setD(r.data); setCt(r.data.cong_ty[0]?.id || ''); setNgay(r.data.ngay_lap || '');
    }).catch((e) => setLoi(loiCua(e)));
  }, [the.id]);
  const thieu = d ? d.truong.filter((f) => f.bat_buoc && (tr[f.id] == null || tr[f.id] === '' || (Array.isArray(tr[f.id]) && !tr[f.id].length))) : [];
  async function gui() {
    setDang(true); setLoi('');
    try {
      const r = await api.post(`/hanh-trinh/${the.id}/san-xuat`, { cong_ty_id: ct, ngay_lap: ngay, truong: tr, ...(buoc && { buoc_id: buoc.id }) });
      // quy trình có nút duyệt trên đường CRM → Sản xuất: thẻ sinh sau khi duyệt, deal chưa chuyển cột
      xong(r.data?.id ? '' : 'Bàn giao đang chờ duyệt theo quy trình — deal chuyển cột sau khi được duyệt.');
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Bàn giao Sản xuất" dong={dong}
      moTa={<>Deal <b>{the.tieu_de}</b>{buoc ? <> vào cột <b>{buoc.ten}</b></> : null} — xưởng nhận lệnh kèm hạng mục của đơn hàng (không có giá).</>}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={!d || !ct || !ngay || thieu.length > 0 || dang} data-huong-dan="ban-giao-san-xuat" className="nut nut-chinh">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Bàn giao</button></>}>
      {!d ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-40 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="space-y-3">
          {!d.cong_ty.length && <BaoLoi>Chưa có công ty nào trong hệ sinh thái dùng module Sản xuất — bật ở trang Công ty / Khối trước.</BaoLoi>}
          <label className="block"><span className="nhan-truong">Xưởng sản xuất</span>
            <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">
              {d.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
          {d.truong.map((f) => (
            <label key={f.id} className="block"><span className="nhan-truong">{f.ten}{f.bat_buoc && <span className="text-rose-600"> *</span>}</span>
              <OTruong f={f} value={tr[f.id]} onDoi={(v) => setTr((x) => ({ ...x, [f.id]: v }))} /></label>))}
          <label className="block"><span className="nhan-truong">Ngày lắp hẹn khách <span className="text-rose-600">*</span></span>
            <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày lắp hẹn khách" />
            <span className="mt-1 block text-xs text-slate-500">Hạn từng giai đoạn ở xưởng tính lùi từ ngày này (Cài đặt Sản xuất → Hạn xử lý).</span></label>
          <BaoLoi>{loi}</BaoLoi>
        </div>)}
    </HopThoai>
  );
}

export function HopBanGiaoLD({ the, buoc, dong, xong }) {
  const [d, setD] = useState(null);
  const [ct, setCt] = useState('');
  const [ngay, setNgay] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    api.get(`/hanh-trinh/${the.id}/lap-dat`).then((r) => { setD(r.data); setCt(r.data.cong_ty[0]?.id || ''); }).catch((e) => setLoi(loiCua(e)));
  }, [the.id]);
  async function gui() {
    setDang(true); setLoi('');
    try { await api.post(`/hanh-trinh/${the.id}/lap-dat`, { cong_ty_id: ct, ngay_giao: ngay, ...(buoc && { buoc_id: buoc.id }) }); xong(); }
    catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Bàn giao Lắp đặt" dong={dong}
      moTa={<>Thẻ <b>{the.tieu_de}</b>{buoc ? <> vào cột <b>{buoc.ten}</b></> : null} — đơn vị lắp đặt nhận lệnh kèm hạng mục, tên + SĐT + địa chỉ khách.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={!d || !ct || !ngay || dang} data-huong-dan="ban-giao-lap-dat" className="nut nut-chinh">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Truck className="size-4" aria-hidden />}Bàn giao</button></>}>
      {!d ? (loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-32 animate-pulse rounded-xl bg-slate-100" />) : (
        <div className="space-y-3">
          {!d.cong_ty.length && <BaoLoi>Chưa có công ty nào trong hệ sinh thái dùng module Lắp đặt – Vận chuyển — bật ở trang Công ty / Khối trước.</BaoLoi>}
          <label className="block"><span className="nhan-truong">Đơn vị lắp đặt</span>
            <select value={ct} onChange={(e) => setCt(e.target.value)} className="o-nhap">
              {d.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Ngày giao hàng <span className="text-rose-600">*</span></span>
            <ONgay value={ngay} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày giao hàng" />
            <span className="mt-1 block text-xs text-slate-500">Ngày lắp theo deal: {d.ngay_lap ? <b className="so">{ngayVN(d.ngay_lap)}</b> : 'chưa hẹn'}.</span></label>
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

function HangMuc({ id }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => { api.get(`/ban-ghi/${id}/hang-muc`).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e))); }, [id]);
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <div className="h-16 animate-pulse rounded-lg bg-slate-100" />;
  if (!ds.length) return <p className="text-[13px] text-slate-400">Chưa có hạng mục (deal chưa có dòng hàng / đơn hàng).</p>;
  return (
    <ul className="divide-y divide-slate-100 text-[13px]">
      {ds.map((h, i) => (
        <li key={i} className="flex items-start gap-3 py-1.5">
          <span className="min-w-0 flex-1">
            {h.nhom && (i === 0 || ds[i - 1].nhom !== h.nhom) && <span className="block text-[11px] font-semibold uppercase tracking-wide text-slate-400">{h.nhom}</span>}
            <span className="font-medium text-slate-800">{h.ten}</span>{h.tang && <span className="ml-1 text-xs text-emerald-700">(tặng)</span>}
            {h.quy_cach && <span className="block text-xs text-slate-500">{h.quy_cach}</span>}
          </span>
          <span className="so shrink-0 text-slate-700">{Number(h.so_luong).toLocaleString('vi-VN')} {h.don_vi}</span>
        </li>))}
    </ul>
  );
}

export default function KhoiSanXuat({ the: d, module, duocSua, xong }) {
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const lam = async (goi) => { setLoi(''); setDang(true); try { await goi(); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); } };
  if (module.ma === 'crm') {
    // chỉ hiện khi pipeline có cột bàn giao Sản xuất hoặc deal đã có ngày lắp
    if (!d.ngay_lap && !module.buoc?.some((b) => b.tao_san_xuat)) return null;
    return (
      <div>
        <h3 className={tieuDe}><Truck className="size-3.5" aria-hidden />Ngày lắp hẹn khách</h3>
        {duocSua
          ? <div className="mt-2" data-huong-dan="ngay-lap"><ONgay value={d.ngay_lap || ''} disabled={dang} className="o-nhap" aria-label="Ngày lắp hẹn khách"
              onChange={(e) => (e.target.value || null) !== d.ngay_lap && lam(() => api.put(`/ban-ghi/${d.id}/ngay-lap`, { ngay_lap: e.target.value || null }))} /></div>
          : <p className="so mt-1 text-[14px]">{d.ngay_lap ? ngayVN(d.ngay_lap) : <span className="text-slate-400">Chưa hẹn</span>}</p>}
        <p className="mt-1 text-xs text-slate-500">Đổi ngày thì thẻ Sản xuất nhận theo, hạn xưởng tính lại và xưởng được báo.</p>
        <BaoLoi>{loi}</BaoLoi>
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
          <Inbox className="size-4 shrink-0" aria-hidden /><span className="min-w-0 flex-1">Chưa tiếp nhận lệnh từ <b>#{nguon.so} {nguon.tieu_de}</b> ({nguon.cong_ty}).</span>
          {duocSua && <button onClick={() => lam(() => api.post(`/ban-ghi/${d.id}/tiep-nhan`))} disabled={dang} data-huong-dan="tiep-nhan-san-xuat" className="nut nut-chinh !h-9 text-[13px]">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CheckCircle2 className="size-4" aria-hidden />}Tiếp nhận</button>}
        </div>)}
      {d.tiep_nhan_luc && <p className="flex items-center gap-1.5 text-[13px] text-emerald-700"><CheckCircle2 className="size-4" aria-hidden />
        Đã tiếp nhận · {d.tiep_nhan_ten || '—'} · <span className="so">{gioNgayVN(d.tiep_nhan_luc)}</span></p>}
      {ld && (duocSua
        ? <label className="block" data-huong-dan="ngay-giao"><span className="nhan-truong">Ngày giao hàng</span>
            <ONgay value={d.ngay_giao || ''} disabled={dang} className="o-nhap" aria-label="Ngày giao hàng"
              onChange={(e) => e.target.value && e.target.value !== d.ngay_giao && lam(() => api.put(`/ban-ghi/${d.id}/ngay-giao`, { ngay_giao: e.target.value }))} />
            <span className="mt-1 block text-xs text-slate-500">Đổi ngày thì xưởng và người phụ trách deal được báo.</span></label>
        : <p className="flex items-center gap-1.5 text-[13px] text-slate-700"><Truck className="size-4 text-slate-400" aria-hidden />
            Ngày giao: {d.ngay_giao ? <b className="so">{ngayVN(d.ngay_giao)}</b> : <span className="text-slate-400">chưa đặt</span>}</p>)}
      <p className="flex items-center gap-1.5 text-[13px] text-slate-700"><CalendarClock className="size-4 text-slate-400" aria-hidden />
        Ngày lắp: {d.ngay_lap ? <b className="so">{ngayVN(d.ngay_lap)}</b> : <span className="text-slate-400">chưa hẹn</span>}
        <span className="text-xs text-slate-500">(theo deal)</span></p>
      {ld && <CongGiaoHang id={d.id} lan={d.cap_nhat_luc} />}
      <div>
        <p className="mb-1 text-[12px] font-semibold text-slate-500">Hạng mục</p>
        <HangMuc id={d.id} />
      </div>
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
