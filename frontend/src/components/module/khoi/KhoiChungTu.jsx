/**
 * Khối Dòng hàng + Chứng từ của thẻ (085, 086) — hiện khi module bật "chung_tu" và mình xem được tiền của thẻ.
 * Dòng hàng sửa tại chỗ rồi bấm Lưu (giá trị thẻ = tổng sau thuế). Báo giá chụp dòng hàng lúc tạo; đơn / hoá đơn chuyển từ chứng từ trước.
 * Quyền do hàm SQL quyết: báo giá / đợt cần sửa thẻ; đơn, hoá đơn, thu tiền cần quyền chốt.
 * 250: dòng hàng có nhóm hạng mục (tổng nhóm), quy cách, hệ số, hàng tặng, thành tiền khoá theo Excel.
 * 191: hộp thoại lập / chuyển (hạn, ghi chú, điều khoản, chiết khấu tổng), diễn giải dòng, ô tìm hàng, nhãn "Hết hạn", xoá báo giá nháp.
 * lanTai (từ ChiTietBanGhi) đổi khi khối Hành trình ghi phát sinh có phí → khối Chứng từ tải lại.
 */
import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { ArrowRight, ChevronDown, Coins, FileSpreadsheet, FileText, Layers, Loader2, Lock, Package, Plus, Search, Trash2, Wallet } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { docSoVN, homNay, ngayVN, tienVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';
import { tienBangChu } from '../../../lib/tienChu';
import { canhBaoBanKhac, dotQuaHan, lechTongDot } from '../../../lib/dotCoc';
import { soHoaDonChinh } from '../../../lib/tienDeal';
import { useHoiLyDo } from '../HopLyDo';
import HopNhapExcel from './HopNhapExcel';
import OQuyCach from './OQuyCach';
import { tinhHeSo } from '../../../lib/quyCach';
import { XemExcelThe } from './XemExcel';

export const TEN_LOAI = { bao_gia: 'Báo giá', don_hang: 'Đơn hàng', hoa_don: 'Hoá đơn' };
// [nhãn, màu Nhan] theo trạng thái
export const TT = {
  nhap: ['Nháp', 'xam'], da_gui: ['Đã gửi', 'lam'], chap_nhan: ['Chấp nhận', 'xanh'], tu_choi: ['Từ chối', 'do'],
  moi: ['Mới', 'lam'], dang_lam: ['Đang làm', 'vang'], hoan_thanh: ['Hoàn thành', 'xanh'], huy: ['Huỷ', 'do'],
  chua_thu: ['Chưa thu', 'vang'], thu_mot_phan: ['Thu một phần', 'lam'], da_thu: ['Đã thu đủ', 'xanh'],
};
export const TT_THEO_LOAI = {
  bao_gia: ['nhap', 'da_gui', 'chap_nhan', 'tu_choi'], don_hang: ['moi', 'dang_lam', 'hoan_thanh', 'huy'],
  hoa_don: ['chua_thu', 'thu_mot_phan', 'da_thu', 'huy'],
};
export const HINH_THUC = { chuyen_khoan: 'Chuyển khoản', tien_mat: 'Tiền mặt', khac: 'Khác' };
export const TrangThai = ({ ma, hetHan }) => (
  <>{hetHan && <><Nhan mau="do">Hết hạn</Nhan>{' '}</>}<Nhan mau={TT[ma]?.[1]}>{TT[ma]?.[0] || ma}</Nhan></>);
const congNgay = (iso, n) => { const d = new Date(`${iso}T00:00:00Z`); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
/** G11: ngày hết hiệu lực của báo giá + nhãn "Sắp hết hạn" (còn nháp / đã gửi, hạn trong 3 ngày tới). Nhãn "Hết hạn" đã có ở TrangThai (máy chủ tính). */
export const HanBaoGia = ({ x }) => (x.han ? <span className="so whitespace-nowrap text-slate-500">Hết hạn {ngayVN(x.han)}
  {!x.het_han && ['nhap', 'da_gui'].includes(x.trang_thai) && x.han >= homNay() && x.han <= congNgay(homNay(), 3) && <>{' '}<Nhan mau="vang">Sắp hết hạn</Nhan></>}</span> : null);
export const DIEU_KHOAN_MAU = [
  'Thanh toán 100% khi ký hợp đồng.',
  'Đặt cọc 50% khi ký hợp đồng, thanh toán 50% còn lại khi bàn giao.',
  'Đặt cọc 30% khi ký hợp đồng, 70% còn lại sau khi bàn giao và nghiệm thu.',
  'Thanh toán trong 7 ngày kể từ ngày xuất hoá đơn.',
  'Thanh toán trong 30 ngày kể từ ngày xuất hoá đơn.',
];
const boDau = (x) => (x || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase();

/**
 * Hộp thoại lập báo giá (den = bao_gia) hoặc chuyển sang đơn / hoá đơn: hạn (báo giá +15 ngày, hoá đơn +7 ngày), ghi chú, điều khoản
 * (chọn mẫu hoặc gõ), chiết khấu tổng (chỉ khi lập báo giá — đơn / hoá đơn chép từ gốc). gui(body) ném lỗi thì hiện trong hộp.
 * 489: hetHan = báo giá gốc đã hết hạn → bắt lý do (≥ 10 ký tự, máy chủ kiểm); canhBao = dòng cảnh báo vàng (thẻ đã có bản chấp nhận khác).
 */
export function HopChungTu({ den, goc, dong, gui, hetHan, canhBao }) {
  const laBaoGia = den === 'bao_gia';
  const [f, setF] = useState({ han: den === 'don_hang' ? '' : congNgay(homNay(), laBaoGia ? 15 : 7), ghi_chu: '', dieu_khoan: '', chiet_khau: '', chiet_khau_kieu: 'phan_tram', ly_do: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const dat = (k, v) => setF((x) => ({ ...x, [k]: v }));
  async function luu(e) {
    e.preventDefault(); setLoi(''); setDang(true);
    const body = { ...(den !== 'don_hang' && { han: f.han || null }), ghi_chu: f.ghi_chu.trim() || null, dieu_khoan: f.dieu_khoan.trim() || null,
      ...(laBaoGia && { chiet_khau: Number(f.chiet_khau) || 0, chiet_khau_kieu: f.chiet_khau_kieu }), ...(hetHan && { ly_do: f.ly_do.trim() }) };
    try { await gui(body); } catch (er) { setLoi(loiCua(er)); setDang(false); }
  }
  const tieuDe = laBaoGia ? 'Tạo báo giá' : den === 'don_hang' ? 'Lập đơn hàng' : 'Lập hoá đơn';
  return (
    <HopThoai tieuDe={tieuDe} dong={dong} moTa={laBaoGia ? 'Chụp dòng hàng đã lưu của thẻ thành một phiên bản báo giá.'
      : `Từ ${goc}. Dòng hàng và chiết khấu tổng chép từ chứng từ gốc; ghi chú, điều khoản bỏ trống thì giữ như ${goc}.`}
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="submit" form="hop-chung-tu" disabled={dang} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}{tieuDe}</button></>}>
      <form id="hop-chung-tu" onSubmit={luu} className="space-y-3">
        <BaoLoi>{loi}</BaoLoi>
        {canhBao && <p className="rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-800">{canhBao}</p>}
        {hetHan && <label className="block"><span className="nhan-truong">{goc} đã hết hạn — lý do vẫn lập đơn theo giá cũ *</span>
          <textarea value={f.ly_do} onChange={(e) => dat('ly_do', e.target.value)} required minLength={10} maxLength={500} rows={2} autoFocus
            className="o-nhap !h-auto py-2" placeholder="VD: Khách ký trong hạn nhưng chuyển cọc trễ 2 ngày" /></label>}
        {den !== 'don_hang' && <label className="block"><span className="nhan-truong">{laBaoGia ? 'Hiệu lực đến' : 'Hạn thanh toán'}</span>
          <ONgay value={f.han} onChange={(e) => dat('han', e.target.value || '')} min={laBaoGia ? homNay() : undefined} className="o-nhap" /></label>}
        {laBaoGia && (
          <div className="grid grid-cols-[1fr_auto] gap-2">
            <label className="block"><span className="nhan-truong">Chiết khấu tổng</span>
              <input type="number" min="0" max={f.chiet_khau_kieu === 'phan_tram' ? 100 : undefined} step={f.chiet_khau_kieu === 'phan_tram' ? 0.5 : 1000}
                value={f.chiet_khau} onChange={(e) => dat('chiet_khau', e.target.value)} className="o-nhap so" placeholder="0" /></label>
            <label className="block"><span className="nhan-truong">Tính theo</span>
              <select value={f.chiet_khau_kieu} onChange={(e) => dat('chiet_khau_kieu', e.target.value)} className="o-nhap !w-auto">
                <option value="phan_tram">% tiền hàng</option><option value="tien">Số tiền (đ)</option></select></label>
          </div>)}
        <div><span className="nhan-truong">Điều khoản thanh toán</span>
          <select value="" onChange={(e) => e.target.value && dat('dieu_khoan', e.target.value)} className="o-nhap mb-1.5" aria-label="Chọn điều khoản mẫu">
            <option value="">Chọn mẫu có sẵn…</option>{DIEU_KHOAN_MAU.map((x) => <option key={x} value={x}>{x}</option>)}</select>
          <textarea value={f.dieu_khoan} onChange={(e) => dat('dieu_khoan', e.target.value)} maxLength={2000} rows={2} className="o-nhap !h-auto py-2"
            aria-label="Điều khoản thanh toán" /></div>
        <label className="block"><span className="nhan-truong">Ghi chú</span>
          <textarea value={f.ghi_chu} onChange={(e) => dat('ghi_chu', e.target.value)} maxLength={2000} rows={2} className="o-nhap !h-auto py-2" /></label>
      </form>
    </HopThoai>
  );
}

/** Ô tìm hàng trong danh mục theo mã / tên (gõ không dấu cũng được); Enter hoặc bấm để thêm dòng. */
function ChonHang({ hang, chon }) {
  const [q, setQ] = useState('');
  const [mo, setMo] = useState(false);
  const [i, setI] = useState(0);
  const kq = useMemo(() => { const k = boDau(q.trim()); return (k ? hang.filter((h) => boDau(`${h.ma} ${h.ten}`).includes(k)) : hang).slice(0, 30); }, [q, hang]);
  const lay = (h) => { if (h) { chon(h); setQ(''); setMo(false); setI(0); } };
  function phim(e) {
    if (e.key === 'ArrowDown') { e.preventDefault(); setMo(true); setI((x) => Math.min(x + 1, kq.length - 1)); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setI((x) => Math.max(x - 1, 0)); }
    else if (e.key === 'Enter') { e.preventDefault(); lay(kq[i]); }
    else if (e.key === 'Escape') setMo(false);
  }
  return (
    <div className="relative min-w-0 flex-1">
      <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
      <input value={q} onChange={(e) => { setQ(e.target.value); setMo(true); setI(0); }} onFocus={() => setMo(true)} onBlur={() => setMo(false)}
        onKeyDown={phim} disabled={!hang.length} placeholder={hang.length ? 'Tìm hàng theo mã / tên để thêm…' : 'Danh mục hàng hoá trống'}
        className="o-nhap !h-9 pl-9 text-[13px]" role="combobox" aria-expanded={mo && kq.length > 0} aria-controls="ds-chon-hang"
        aria-activedescendant={mo && kq[i] ? `chon-hang-${kq[i].id}` : undefined} aria-label="Tìm hàng trong danh mục" />
      {mo && kq.length > 0 && (
        <ul id="ds-chon-hang" role="listbox" className="absolute z-20 mt-1 max-h-64 w-full overflow-y-auto rounded-lg border border-slate-200 bg-white py-1 text-[13px] shadow-lg">
          {kq.map((h, j) => (
            <li key={h.id} id={`chon-hang-${h.id}`} role="option" aria-selected={j === i} onMouseDown={(e) => { e.preventDefault(); lay(h); }} onMouseEnter={() => setI(j)}
              className={`flex cursor-pointer justify-between gap-2 px-3 py-1.5 ${j === i ? 'bg-accent-50' : ''}`}>
              <span className="min-w-0 truncate"><span className="font-mono text-[11.5px] text-slate-500">{h.ma}</span> {h.ten}</span>
              <span className="so shrink-0 text-slate-500">{tienVN(h.gia_ban)}</span></li>))}
        </ul>)}
    </div>
  );
}
import { NUT_CHU, OBieuTuong, TIEU_DE_KHOI as tieuDe, TIEU_DE_NHO } from '../Khoi';
const so = (v) => (v === '' || v == null ? null : Number(v));
// cùng công thức với cột sinh của ban_ghi_dong (250): tặng = 0; có khoá thì giữ đúng số khoá (vd. số trong Excel); không thì SL × hệ số × ĐG × (100 − CK%)
/** Ô số trong bảng: lúc không gõ hiện kiểu Việt (5.257.000 · 5,175), lúc gõ là số thô; chấp nhận dấu phẩy thập phân. */
export function OSo({ value, onChange, ...p }) {
  const [go, setGo] = useState(false);
  const hien = value === '' || value == null ? '' : go || !Number.isFinite(Number(value)) ? String(value).replace('.', ',') : Number(value).toLocaleString('vi-VN', { maximumFractionDigits: 4 });
  return <input {...p} type="text" inputMode="decimal" value={hien} onFocus={() => setGo(true)} onBlur={() => setGo(false)}
    onChange={(e) => onChange(docSoVN(e.target.value))} />;
}
/** 258: lãi gộp một dòng = thành tiền − giá vốn × SL × hệ số (hàng tặng: thành tiền 0, vẫn tính vốn); chưa có giá vốn → null. */
export const laiDong = (d) => (d.gia_von == null || d.gia_von === '' ? null
  : tinhDong(d)[0] - Math.round(Number(d.gia_von) * (Number(d.so_luong) || 0) * (Number(d.he_so) || 1)));
/** Tổng vốn / lãi của các dòng có giá vốn; doanh thu tính trên chính các dòng đó để % lãi không bị lệch bởi dòng chưa nhập vốn. */
export function tinhVon(ds) {
  let von = 0; let dt = 0; let n = 0;
  for (const d of ds) {
    const l = laiDong(d);
    if (l == null) continue;
    const tt = tinhDong(d)[0];
    n += 1; dt += tt; von += tt - l;
  }
  return { coVon: n > 0, soDong: n, tongDong: ds.length, von, doanhThu: dt, lai: dt - von, tyLe: dt ? Math.round(((dt - von) / dt) * 1000) / 10 : null };
}
/** Khối tóm tắt giá vốn / lãi gộp (không in). */
export function LaiGop({ v, ckTong = 0 }) {
  if (!v.coVon) return <p className="rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-800">Chưa có dòng nào nhập giá vốn — nhập ở cột Giá vốn (hoặc giá vốn trong danh mục Hàng hoá) để thấy lãi gộp.</p>;
  // C-16: còn dòng thiếu giá vốn thì không hiện số tạm tính (lãi trên một phần dòng dễ đọc nhầm là lãi thật)
  if (v.soDong < v.tongDong) return <p className="rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-800">Lãi gộp: Chưa có giá vốn / giá đặt xưởng — còn {v.tongDong - v.soDong} dòng chưa nhập giá vốn.</p>;
  const lai = v.lai - ckTong; const tyLe = v.doanhThu - ckTong > 0 ? Math.round((lai / (v.doanhThu - ckTong)) * 1000) / 10 : null;
  return (
    <dl className="ml-auto grid w-full max-w-sm grid-cols-2 gap-x-4 gap-y-1 rounded-xl border border-amber-200 bg-amber-50/60 px-4 py-3 text-[13px]">
      <dt className="text-amber-900/80">Doanh thu</dt><dd className="so text-right">{tienVN(v.doanhThu)}</dd>
      {ckTong > 0 && <><dt className="text-amber-900/80">Chiết khấu tổng</dt><dd className="so text-right">−{tienVN(ckTong)}</dd></>}
      <dt className="text-amber-900/80">Giá vốn</dt><dd className="so text-right">−{tienVN(v.von)}</dd>
      <dt className="border-t border-amber-200 pt-1.5 font-bold text-amber-900">Lãi gộp</dt>
      <dd className={`so border-t border-amber-200 pt-1.5 text-right text-base font-bold ${lai < 0 ? 'text-rose-600' : 'text-emerald-700'}`}>{tienVN(lai)}{tyLe != null && <span className="ml-1 text-[12px] font-semibold">({tyLe}%)</span>}</dd>
    </dl>
  );
}
export const tinhDong = (d) => {
  const tt = d.tang ? 0 : d.thanh_tien_khoa != null && d.thanh_tien_khoa !== ''
    ? Number(d.thanh_tien_khoa)
    : Math.round((so(d.so_luong) || 0) * (so(d.he_so) || 1) * (so(d.don_gia) || 0) * (100 - (so(d.chiet_khau) || 0)) / 100);
  return [tt, Math.round(tt * (so(d.thue) || 0) / 100)];
};
/** Gom dòng liền nhau cùng nhóm thành khối (giữ thứ tự): [{ nhom, dau, cuoi }] — chỉ số trong ds. */
export const khoiNhom = (ds) => ds.reduce((a, d, i) => {
  const n = d.nhom || '';
  if (a.length && a[a.length - 1].nhom === n) a[a.length - 1].cuoi = i; else a.push({ nhom: n, dau: i, cuoi: i });
  return a;
}, []);

/** Bảng dòng hàng kiểu tờ báo giá. Mặc định là dòng hàng của thẻ (tự tải / lưu).
 *  ngoai = { ds, setDs, sua } (254): bảng do nơi khác giữ — vd. sửa dòng của đơn hàng / hoá đơn; không tự tải / lưu, không nhập Excel, không tự tính tổng. */
export function DongHang({ the, xong, ngoai }) {
  const [dsTrong, setDsTrong] = useState(null);
  const ds = ngoai ? ngoai.ds : dsTrong;
  const setDs = ngoai ? ngoai.setDs : setDsTrong;
  const [hang, setHang] = useState([]);
  const [suaTrong, setDuocSua] = useState(false);
  const duocSua = ngoai ? ngoai.sua : suaTrong;
  const [doi, setDoi] = useState(false);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [nhapExcel, setNhapExcel] = useState(false);   // 244: hộp nhập báo giá từ Excel
  const [mo, setMo] = useState(() => new Set());       // dòng đang mở phần chi tiết (diễn giải, quy cách, nhóm, hệ số, tặng)
  const tai = () => api.get(`/chung-tu/ban-ghi/${the.id}/dong`).then(({ data }) => { setDs(data.dong); setDuocSua(data.sua); setDoi(false); })
    .catch((e) => { setDs([]); setLoi(loiCua(e)); });
  useEffect(() => { if (ngoai) return; setLoi(''); tai(); }, [the.id]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    if (!duocSua) return;
    api.get('/hang-hoa', { params: { he_sinh_thai_id: the.he_sinh_thai_id, cong_ty_id: the.cong_ty_id } })
      .then(({ data }) => setHang(data.filter((h) => h.dang_dung))).catch(() => setHang([]));
  }, [duocSua, the.he_sinh_thai_id, the.cong_ty_id]);
  const [nhomQc, setNhomQc] = useState([]);   // 563: nhóm hàng có mẫu quy cách
  useEffect(() => {
    if (ngoai) return;
    api.get('/hang-hoa/nhom', { params: { he_sinh_thai_id: the.he_sinh_thai_id, cong_ty_id: the.cong_ty_id } })
      .then(({ data }) => setNhomQc(data.filter((n) => n.quy_cach_mau))).catch(() => setNhomQc([]));
  }, [ngoai, the.he_sinh_thai_id, the.cong_ty_id]);
  const apQc = (i, x) => { setDs((ds_) => ds_.map((d, j) => (j !== i ? d : { ...d, ...x, ...('he_so' in x && { thanh_tien_khoa: null }) }))); setDoi(true); };

  // sửa SL / hệ số / đơn giá / CK của dòng đang khoá thành tiền → bỏ khoá để số tính lại theo ô vừa sửa
  const dat = (i, k, v) => {
    setDs((x) => x.map((d, j) => (j !== i ? d : { ...d, [k]: v, ...(['so_luong', 'he_so', 'don_gia', 'chiet_khau'].includes(k) && { thanh_tien_khoa: null }) })));
    setDoi(true);
  };
  const doiNhom = (k, ten) => { setDs((x) => x.map((d, j) => (j >= k.dau && j <= k.cuoi ? { ...d, nhom: ten } : d))); setDoi(true); };
  const nhomCuoi = (x) => (x.length ? x[x.length - 1].nhom || null : null);
  const them = (h) => {
    setDs((x) => [...x, h ? { hang_hoa_id: h.id, ma: h.ma, ten: h.ten, don_vi: h.don_vi, so_luong: 1, don_gia: h.gia_ban, chiet_khau: 0, thue: Number(h.thue) || 0, he_so: 1, quy_cach: h.quy_cach || null, ...('gia_von' in h && { gia_von: h.gia_von }), nhom: nhomCuoi(x),
        ...(h.nhom?.quy_cach_mau && h.quy_cach_ct && { quy_cach_ct: { nhom_id: h.nhom.id, gt: h.quy_cach_ct }, he_so: tinhHeSo(h.nhom.quy_cach_mau, h.quy_cach_ct) || 1 }) }
      : { ten: '', don_vi: 'cái', so_luong: 1, don_gia: 0, chiet_khau: 0, thue: 0, he_so: 1, nhom: nhomCuoi(x) }]);
    setDoi(true);
  };
  const themNhom = () => {
    const ten = `Nhóm ${khoiNhom(ds || []).filter((k) => k.nhom).length + 1}`;
    setDs((x) => [...x, { ten: '', don_vi: 'cái', so_luong: 1, don_gia: 0, chiet_khau: 0, thue: 0, he_so: 1, nhom: ten }]); setDoi(true);
  };
  const doiMo = (i) => setMo((s) => { const x = new Set(s); if (x.has(i)) x.delete(i); else x.add(i); return x; });
  async function luu() {
    setLoi(''); setDang(true);
    try {
      await api.put(`/chung-tu/ban-ghi/${the.id}/dong`, { ds: ds.map((d) => ({ hang_hoa_id: d.hang_hoa_id || null, ten: d.ten?.trim() || null, mo_ta: d.mo_ta?.trim() || null,
        don_vi: d.don_vi?.trim() || null, so_luong: so(d.so_luong), don_gia: so(d.don_gia), chiet_khau: so(d.chiet_khau) || 0, thue: so(d.thue) || 0,
        nhom: d.nhom?.trim() || null, quy_cach: d.quy_cach?.trim() || null, he_so: so(d.he_so) || 1, tang: !!d.tang,
        thanh_tien_khoa: d.thanh_tien_khoa == null || d.thanh_tien_khoa === '' ? null : Number(d.thanh_tien_khoa),
        // 602: danh mục không trả giá vốn (không có quyền) → dòng không có khoá gia_von → không gửi, máy chủ tự lấy giá vốn hàng hoá (563), không xoá về null
        ...('gia_von' in d && { gia_von: so(d.gia_von) }),
        quy_cach_ct: d.quy_cach_ct || null })) });
      await tai(); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  const tong = (ds || []).reduce((a, d) => { const [tt, th] = tinhDong(d); return [a[0] + tt, a[1] + th]; }, [0, 0]);
  // 258: giá vốn / lãi gộp — bật / tắt (nhớ theo máy), không in lên báo giá
  const [von, setVon] = useState(() => { try { return localStorage.getItem('dong-hang.von') === '1'; } catch { return false; } });
  const doiVon = () => setVon((x) => { try { localStorage.setItem('dong-hang.von', x ? '0' : '1'); } catch { /* riêng tư */ } return !x; });
  const vonTong = tinhVon(ds || []);
  const soCot = von ? 12 : 10;
  // ô nhập liền lưới như tờ báo giá: không viền, hiện nền khi rê / gõ
  const o = 'w-full rounded bg-transparent px-1.5 py-1 text-[12.5px] text-slate-900 outline-none transition placeholder:text-slate-300 enabled:hover:bg-slate-50 focus:bg-white focus:ring-2 focus:ring-accent-500/40 disabled:text-slate-700';
  const oSo = `${o} so text-right`;
  const td = 'border border-slate-200 p-0.5 align-top';
  const coNhom = (ds || []).some((d) => d.nhom);

  const dongHang = (d, i) => {
    const [tt] = tinhDong(d);
    const khoa = d.thanh_tien_khoa != null && d.thanh_tien_khoa !== '' && !d.tang;
    return [
      <tr key={`d${i}`} className="group/dong">
        <td className={`${td} so w-10 py-1.5 text-center text-slate-500`}>{i + 1}</td>
        <td className={td}>
          <textarea value={d.ten || ''} onChange={(e) => dat(i, 'ten', e.target.value.replace(/\n/g, ' '))} disabled={!duocSua} maxLength={255} rows={1} placeholder="Tên hàng hoá / dịch vụ"
            className={`${o} field-sizing-content resize-none font-medium leading-snug`} aria-label={`Tên dòng ${i + 1}`} />
          {(d.ma || d.mo_ta) && !mo.has(i) && (
            <p className="mx-1.5 mb-1 line-clamp-2 text-[11.5px] leading-snug text-slate-500" title={d.mo_ta || undefined}>
              {d.ma && <span className="mr-1 font-mono text-slate-400">{d.ma}</span>}{d.mo_ta}</p>)}</td>
        <td className={td}><textarea value={d.quy_cach || ''} onChange={(e) => dat(i, 'quy_cach', e.target.value)} disabled={!duocSua} maxLength={200} rows={1}
          placeholder="—" className={`${o} field-sizing-content resize-none text-[11.5px] leading-snug`} aria-label={`Quy cách dòng ${i + 1}`} />
          {!ngoai && <OQuyCach d={d} i={i} dsNhom={nhomQc} nhomHang={hang.find((h) => h.id === d.hang_hoa_id)?.nhom?.id} sua={duocSua} ap={(x) => apQc(i, x)} />}</td>
        <td className={td}><input value={d.don_vi || ''} onChange={(e) => dat(i, 'don_vi', e.target.value)} disabled={!duocSua} maxLength={30} className={`${o} text-center`} aria-label={`Đơn vị dòng ${i + 1}`} /></td>
        <td className={td}><OSo value={d.so_luong} onChange={(v) => dat(i, 'so_luong', v)} disabled={!duocSua} className={oSo} aria-label={`Số lượng dòng ${i + 1}`} />
          {Number(d.he_so) !== 1 && d.he_so != null && d.he_so !== '' && <span className="so block px-1.5 text-right text-[10.5px] text-slate-500" title="Hệ số (m², quy cách)">× {Number(d.he_so).toLocaleString('vi-VN')}</span>}</td>
        <td className={td}>{d.tang ? <span className="block px-1.5 py-1 text-right text-slate-400">—</span>
          : <OSo value={d.don_gia} onChange={(v) => dat(i, 'don_gia', v)} disabled={!duocSua} className={oSo} aria-label={`Đơn giá dòng ${i + 1}`} />}</td>
        <td className={td}>{d.tang ? null : <OSo value={d.chiet_khau || ''} onChange={(v) => dat(i, 'chiet_khau', v)} disabled={!duocSua} placeholder="0" className={oSo} aria-label={`Chiết khấu % dòng ${i + 1}`} />}</td>
        <td className={td}><OSo value={d.thue || ''} onChange={(v) => dat(i, 'thue', v)} disabled={!duocSua || d.tang} placeholder="0" className={oSo} aria-label={`Thuế % dòng ${i + 1}`} /></td>
        <td className={`${td} so px-1.5 py-1.5 text-right font-semibold text-slate-900`}>
          {d.tang ? <i className="font-semibold text-emerald-700">Tặng</i> : tienVN(tt)}
          {khoa && <button type="button" onClick={() => duocSua && dat(i, 'thanh_tien_khoa', null)} disabled={!duocSua}
            title={duocSua ? 'Thành tiền giữ đúng như file Excel — bấm để bỏ khoá, tính lại theo SL × ĐG' : 'Thành tiền giữ đúng như file Excel'}
            className="mt-0.5 flex w-full items-center justify-end gap-0.5 text-[10.5px] font-normal text-amber-700 enabled:hover:underline">
            <Lock className="size-3" aria-hidden />theo Excel</button>}</td>
        {von && <>
          <td className={`${td} bg-amber-50/40`}><OSo value={d.gia_von ?? ''} onChange={(v) => dat(i, 'gia_von', v)} disabled={!duocSua} placeholder="—" className={oSo} aria-label={`Giá vốn dòng ${i + 1}`} /></td>
          <td className={`${td} so bg-amber-50/40 px-1.5 py-1.5 text-right text-[12px]`}>{(() => { const l = laiDong(d); return l == null ? <span className="text-slate-300">—</span>
            : <span className={l < 0 ? 'font-semibold text-rose-600' : 'text-emerald-700'}>{tienVN(l)}</span>; })()}</td></>}
        <td className="w-16 whitespace-nowrap border-y border-slate-200 pl-1 align-top">
          <button type="button" onClick={() => doiMo(i)} aria-expanded={mo.has(i)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"
            aria-label={`Chi tiết dòng ${i + 1}`} title="Diễn giải, nhóm, hệ số, hàng tặng"><ChevronDown className={`size-3.5 transition ${mo.has(i) ? 'rotate-180' : ''}`} /></button>
          {duocSua && <button onClick={() => { setDs((x) => x.filter((_, j) => j !== i)); setMo(new Set()); setDoi(true); }} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600"
            aria-label={`Bỏ dòng ${i + 1}`} title="Bỏ dòng"><Trash2 className="size-3.5" /></button>}</td>
      </tr>,
      mo.has(i) && (
        <tr key={`c${i}`}><td colSpan={soCot} className="border border-slate-200 bg-slate-50 p-2">
          <div className="grid gap-2 sm:grid-cols-[1fr_14rem_auto]">
            <label className="block"><span className="text-[11px] text-slate-500">Diễn giải (in dưới tên hàng)</span>
              <textarea value={d.mo_ta || ''} onChange={(e) => dat(i, 'mo_ta', e.target.value)} disabled={!duocSua} maxLength={1000} rows={2} placeholder="Chất liệu, màu, ghi chú…"
                className="o-nhap !h-auto py-1.5 text-[12.5px] disabled:bg-white" /></label>
            <label className="block"><span className="text-[11px] text-slate-500">Nhóm hạng mục</span>
              <input value={d.nhom || ''} onChange={(e) => dat(i, 'nhom', e.target.value)} disabled={!duocSua} maxLength={200} placeholder="I. TỦ BẾP" list={`nhom-${the.id}`}
                className="o-nhap !h-9 text-[12.5px] disabled:bg-white" /></label>
            <div className="flex items-end gap-3">
              <label className="block w-24"><span className="text-[11px] text-slate-500">Hệ số</span>
                <OSo value={d.he_so ?? 1} onChange={(v) => dat(i, 'he_so', v)} disabled={!duocSua} className="o-nhap so !h-9 text-right text-[12.5px] disabled:bg-white" /></label>
              <label className="flex h-9 items-center gap-1.5 whitespace-nowrap text-[12.5px]"><input type="checkbox" checked={!!d.tang} onChange={(e) => dat(i, 'tang', e.target.checked)} disabled={!duocSua}
                className="size-4 accent-emerald-600" />Hàng tặng</label>
            </div>
          </div></td></tr>),
    ];
  };

  return (
    <div className="the space-y-4 p-5">
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h3 className={tieuDe}><Package className="size-3.5" aria-hidden />{ngoai ? 'Dòng hàng' : 'Bảng báo giá'}</h3>
        {ds?.length > 0 && <span className="flex flex-wrap items-center gap-2 text-[12px] text-slate-500">{ds.length} dòng{coNhom && ` · ${khoiNhom(ds).filter((k) => k.nhom).length} nhóm`}{duocSua && ' · bấm vào ô để sửa'}
          <button type="button" onClick={doiVon} aria-pressed={von} title="Giá vốn / đơn vị và lãi gộp từng dòng — không in lên báo giá"
            className={`inline-flex h-7 items-center gap-1 rounded-md border px-2 font-semibold transition ${von ? 'border-amber-300 bg-amber-50 text-amber-800' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50'}`}>
            <Coins className="size-3.5" aria-hidden />{von ? 'Ẩn giá vốn' : 'Giá vốn & lãi'}</button></span>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-20 animate-pulse rounded-lg bg-slate-100" /> : (
        <>
          {!ds.length && <p className="py-2 text-center text-[13px] text-slate-500">Chưa có dòng hàng.{duocSua && ' Chọn hàng từ danh mục, thêm dòng tự nhập hoặc nhập từ file Excel báo giá.'}</p>}
          {ds.length > 0 && (
            <div className="-mx-1 overflow-x-auto px-1">
              <datalist id={`nhom-${the.id}`}>{[...new Set(ds.map((d) => d.nhom).filter(Boolean))].map((n) => <option key={n} value={n} />)}</datalist>
              {/* như tờ in báo giá (ChungTuChiTiet): kẻ ô, STT, quy cách riêng cột, nhóm in đậm có tổng nhóm */}
              <table className={`w-full border-collapse text-[12.5px] ${von ? 'min-w-[1160px]' : 'min-w-[920px]'}`}>
                <thead>
                  <tr className="bg-slate-100 text-[11px] font-semibold uppercase tracking-wide text-slate-600">
                    <th className="border border-slate-200 px-1 py-2 text-center">STT</th><th className="border border-slate-200 px-2 text-left">Hàng hoá / dịch vụ</th>
                    <th className="w-40 border border-slate-200 px-2 text-left">Quy cách</th><th className="w-16 border border-slate-200 px-1 text-center">ĐVT</th>
                    <th className="w-20 border border-slate-200 px-2 text-right">SL</th><th className="w-28 border border-slate-200 px-2 text-right">Đơn giá</th>
                    <th className="w-14 border border-slate-200 px-2 text-right">CK %</th><th className="w-14 border border-slate-200 px-2 text-right" title="Thuế %">VAT %</th>
                    <th className="w-32 border border-slate-200 px-2 text-right">Thành tiền</th>
                    {von && <><th className="w-28 border border-slate-200 bg-amber-50 px-2 text-right text-amber-800" title="Giá vốn / đơn vị">Giá vốn</th>
                      <th className="w-28 border border-slate-200 bg-amber-50 px-2 text-right text-amber-800" title="Thành tiền − giá vốn × SL × hệ số">Lãi gộp</th></>}
                    <th className="w-16 border-y border-slate-200" /></tr>
                </thead>
                {khoiNhom(ds).map((k) => {
                  const tongNhom = ds.slice(k.dau, k.cuoi + 1).reduce((a, d) => a + tinhDong(d)[0], 0);
                  return (
                    <tbody key={`${k.dau}-${k.nhom}`}>
                      {k.nhom && (
                        <tr className="bg-slate-50">
                          <td colSpan={8} className="border border-slate-200 p-0.5">
                            <textarea value={k.nhom} onChange={(e) => doiNhom(k, e.target.value.replace(/\n/g, ' '))} disabled={!duocSua} maxLength={200} rows={1}
                              className={`${o} field-sizing-content resize-none font-bold uppercase leading-snug !text-navy-900`} aria-label={`Tên nhóm ${k.nhom}`} /></td>
                          <td className="so border border-slate-200 px-1.5 py-1.5 text-right font-bold text-navy-900">{tienVN(tongNhom)}</td>
                          {von && (() => { const v = tinhVon(ds.slice(k.dau, k.cuoi + 1)); return <><td className="border border-slate-200 bg-amber-50/40" />
                            <td className="so border border-slate-200 bg-amber-50/40 px-1.5 py-1.5 text-right font-bold text-emerald-800">{v.coVon ? tienVN(v.lai) : ''}</td></>; })()}
                          <td className="border-y border-slate-200" /></tr>)}
                      {ds.slice(k.dau, k.cuoi + 1).flatMap((d, j) => dongHang(d, k.dau + j))}
                    </tbody>);
                })}
              </table>
            </div>
          )}
          {ds.length > 0 && von && <LaiGop v={vonTong} />}
          {ds.length > 0 && !ngoai && (
            <div className="flex flex-col items-end gap-1">
              <dl className="grid w-full max-w-sm grid-cols-2 gap-x-4 gap-y-1 rounded-xl bg-slate-50 px-4 py-3 text-[13px]">
                <dt className="text-slate-500">Cộng tiền hàng</dt><dd className="so text-right">{tienVN(tong[0])}</dd>
                <dt className="text-slate-500">Thuế</dt><dd className="so text-right">{tienVN(tong[1])}</dd>
                <dt className="border-t border-slate-200 pt-1.5 font-bold">Tổng cộng</dt>
                <dd className="so border-t border-slate-200 pt-1.5 text-right text-base font-bold text-navy-900">{tienVN(tong[0] + tong[1])}</dd>
              </dl>
              <p className="max-w-xl text-right text-[12.5px] italic text-slate-600"><span className="not-italic text-slate-500">Bằng chữ: </span>{tienBangChu(tong[0] + tong[1])}.</p>
            </div>
          )}
          {duocSua && (
            <div className="flex flex-wrap items-center gap-2">
              <ChonHang hang={hang} chon={them} />
              <button onClick={() => them(null)} className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Dòng tự nhập</button>
              <button onClick={themNhom} className="nut nut-phu !h-9 text-[13px]" title="Thêm nhóm hạng mục (I. Tủ bếp, II. Đá…) — dòng trong nhóm có tổng nhóm"><Layers className="size-4" aria-hidden />Thêm nhóm</button>
              {!ngoai && <><button onClick={() => setNhapExcel(true)} disabled={doi} title={doi ? 'Lưu dòng hàng đang sửa trước' : 'Đổ dòng hàng từ file Excel báo giá'}
                className="nut nut-phu !h-9 text-[13px]"><FileSpreadsheet className="size-4" aria-hidden />Nhập từ Excel</button>
              <button onClick={luu} disabled={!doi || dang} className="nut nut-chinh !h-9 text-[13px]">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu dòng hàng</button></>}
            </div>
          )}
          {nhapExcel && <HopNhapExcel theId={the.id} dong={() => setNhapExcel(false)} xong={async () => { setNhapExcel(false); await tai(); xong(); }} />}
          {doi && !ngoai && <p className="text-[11.5px] text-amber-700">Chưa lưu — giá trị thẻ và báo giá mới chỉ lấy dòng hàng đã lưu.</p>}
        </>
      )}
    </div>
  );
}

/** Đợt thanh toán của thẻ: sửa tại chỗ cả danh sách. */
function DotThanhToan({ the, dot, duocSua, xong, daThu, tongHd }) {
  const [ds, setDs] = useState(null);   // null = đang xem; mảng = đang sửa
  const [loi, setLoi] = useState('');
  const [hoiLyDo, hopLyDo] = useHoiLyDo();
  const hom = homNay();
  const qua = dotQuaHan(dot, daThu, hom);   // K4: đợt quá hạn chưa thu đủ (cùng cách cổng giao hàng) tô đỏ
  const lech = lechTongDot(ds || dot, tongHd);
  const canhBao = lech != null && <p className="text-[11.5px] text-amber-700">Tổng các đợt {tienVN(lech)} khác tổng hoá đơn {tienVN(tongHd)}.</p>;
  async function luu(lyDo) {
    setLoi('');
    try {
      await api.put(`/chung-tu/ban-ghi/${the.id}/dot`, { ds: ds.map((d) => ({ ...(d.id && { id: d.id }), ten: d.ten, so_tien: so(d.so_tien), han: d.han || null })),
        ...(lyDo && { ly_do: lyDo }) });
      setDs(null); xong();
    } catch (e) {
      // 481: dời / bỏ hạn / xoá đợt đã tới hạn khi chưa thu đủ → máy chủ đòi lý do; hỏi rồi lưu lại
      const m = loiCua(e);
      const ly = !lyDo && m.startsWith('Cần lý do') && await hoiLyDo('Lý do dời hạn đợt đã tới hạn', true, { moTa: m, nut: 'Lưu đợt', toiThieu: 10 });
      if (ly) return luu(ly);
      setLoi(m);
    }
  }
  if (!ds) {
    return (
      <div>
        <div className="mb-1 flex items-center justify-between text-[12px] font-semibold text-slate-600">Đợt thanh toán
          {duocSua && <button onClick={() => setDs(dot.length ? dot : [{ ten: 'Đặt cọc', so_tien: '', han: '' }])} className="text-accent-700 hover:underline">Sửa</button>}</div>
        {!dot.length ? <p className="text-[12.5px] text-slate-400">Chưa chia đợt.</p> : (
          <ul className="space-y-1 text-[12.5px]">{dot.map((d, i) => (
            <li key={d.id} className="flex justify-between gap-2"><span>{d.ten}{d.han && <span className={qua.has(i) ? 'font-semibold text-rose-600' : 'text-slate-500'}>
              {qua.has(i) ? ' · quá hạn ' : ' · hạn '}{ngayVN(d.han)}</span>}</span>
              <span className="so whitespace-nowrap">{tienVN(d.da_thu)} / {tienVN(d.so_tien)}</span></li>))}</ul>)}
        {canhBao}
      </div>
    );
  }
  const dat = (i, k, v) => setDs((x) => x.map((d, j) => (j === i ? { ...d, [k]: v } : d)));
  return (
    <div className="space-y-2 rounded-lg bg-slate-50 p-2 sm:col-span-2">
      <BaoLoi>{loi}</BaoLoi>
      {ds.map((d, i) => (
        <div key={i} className="flex flex-wrap gap-1.5">
          <input value={d.ten} onChange={(e) => dat(i, 'ten', e.target.value)} maxLength={100} placeholder="Tên đợt" className="o-nhap !h-8 min-w-[8rem] flex-1 text-[12.5px]" aria-label="Tên đợt" />
          <input type="number" min="0" step="1000" value={d.so_tien} onChange={(e) => dat(i, 'so_tien', e.target.value)} placeholder="Số tiền" className="o-nhap so !h-8 w-32 text-[12.5px]" aria-label="Số tiền đợt" />
          <ONgay value={d.han || ''} onChange={(e) => dat(i, 'han', e.target.value)} className={`o-nhap !h-8 w-32 text-[12.5px] ${d.han && d.han < hom ? '!border-rose-400 text-rose-600' : ''}`}
            aria-label="Hạn đợt" title={d.han && d.han < hom ? 'Hạn đã qua' : undefined} />
          <button onClick={() => setDs((x) => x.filter((_, j) => j !== i))} className="rounded p-1.5 text-slate-400 hover:text-rose-600" aria-label="Bỏ đợt"><Trash2 className="size-3.5" /></button>
        </div>))}
      {canhBao}
      <div className="flex gap-2">
        <button onClick={() => setDs((x) => [...x, { ten: '', so_tien: '', han: '' }])} className="nut nut-phu !h-8 text-[12.5px]"><Plus className="size-3.5" aria-hidden />Thêm đợt</button>
        <button onClick={() => luu()} className="nut nut-chinh !h-8 text-[12.5px]">Lưu</button>
        <button onClick={() => setDs(null)} className="nut nut-phu !h-8 text-[12.5px]">Huỷ</button>
      </div>
      {hopLyDo}
    </div>
  );
}

function ChungTu({ the, lanTai, xong }) {
  const [c, setC] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [hop, setHop] = useState(null);   // { den, goc_id?, goc? } — hộp thoại lập / chuyển đang mở
  const tai = () => api.get(`/chung-tu/ban-ghi/${the.id}`).then((r) => setC(r.data)).catch((e) => setLoi(loiCua(e)));
  useEffect(() => { setLoi(''); tai(); }, [the.id, lanTai]); // eslint-disable-line react-hooks/exhaustive-deps
  async function lam(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  if (!c) return <div className="the p-5"><BaoLoi>{loi}</BaoLoi>{!loi && <div className="h-16 animate-pulse rounded-lg bg-slate-100" />}</div>;
  const conNo = Number(c.tong_hoa_don) - Number(c.da_thu);
  return (
    <div className="the space-y-4 p-5">
      <div className="flex items-center gap-2">
        <h3 className={`${tieuDe} flex-1`}><FileText className="size-3.5" aria-hidden />Báo giá · Đơn · Hoá đơn</h3>
        {c.quyen.sua && <button onClick={() => setHop({ den: 'bao_gia' })} disabled={dang} className="nut nut-phu !h-8 text-[12.5px]">
          <Plus className="size-3.5" aria-hidden />Tạo báo giá</button>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {soHoaDonChinh(c.chung_tu) > 1 && <p className="rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-800">
        Deal có {soHoaDonChinh(c.chung_tu)} hoá đơn chưa huỷ lập từ đơn — kiểm lại có lập trùng không (huỷ hoá đơn thừa khi chưa thu).</p>}
      {hop && <HopChungTu den={hop.den} goc={hop.goc} hetHan={hop.hetHan} canhBao={hop.canhBao} dong={() => setHop(null)} gui={async (body) => {
        await api.post(hop.goc_id ? `/chung-tu/${hop.goc_id}/chuyen` : `/chung-tu/ban-ghi/${the.id}/bao-gia`, body);
        setHop(null); await tai(); xong();
      }} />}
      {!c.chung_tu.length ? <p className="text-[12.5px] text-slate-500">Chưa có chứng từ. "Tạo báo giá" chụp dòng hàng đã lưu thành một phiên bản báo giá.</p> : (
        <ul className="divide-y divide-slate-100 text-[12.5px]">
          {c.chung_tu.map((x) => (
            <li key={x.id} className="flex flex-wrap items-center gap-x-2 gap-y-1 py-1.5">
              <Link to={`/modules/crm/docs/${x.id}`} className="font-mono font-semibold text-accent-700 hover:underline">{x.ma}</Link>
              <TrangThai ma={x.trang_thai} hetHan={x.het_han} />
              <span className="text-slate-500">{ngayVN(x.ngay)}</span>
              {x.loai === 'bao_gia' && <HanBaoGia x={x} />}
              <span className="so ml-auto font-semibold">{tienVN(x.tong_tien)}</span>
              {x.loai !== 'hoa_don' && c.quyen.chot && !x.co_tiep && !['tu_choi', 'huy'].includes(x.trang_thai) && (
                <button onClick={() => setHop({ den: x.loai === 'bao_gia' ? 'don_hang' : 'hoa_don', goc_id: x.id, goc: x.ma, hetHan: x.het_han, canhBao: canhBaoBanKhac(c.chung_tu, x) })} disabled={dang}
                  className="flex items-center gap-0.5 rounded-full bg-accent-50 px-2 py-0.5 text-[11.5px] font-semibold text-accent-700 hover:bg-accent-100">
                  <ArrowRight className="size-3" aria-hidden />{x.loai === 'bao_gia' ? 'Lập đơn' : 'Lập hoá đơn'}</button>)}
              {x.loai === 'bao_gia' && x.trang_thai === 'nhap' && c.quyen.sua && (
                <button onClick={() => window.confirm(`Xoá báo giá nháp ${x.ma}? Không khôi phục được.`) && lam(() => api.delete(`/chung-tu/${x.id}`))} disabled={dang}
                  className="rounded p-1 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá báo giá nháp ${x.ma}`} title="Xoá báo giá nháp">
                  <Trash2 className="size-3.5" /></button>)}
            </li>))}
        </ul>)}
      <div className="grid gap-3 border-t border-slate-100 pt-3 sm:grid-cols-2">
        <DotThanhToan the={the} dot={c.dot} duocSua={c.quyen.sua} xong={() => lam(async () => {})} daThu={c.da_thu}
          tongHd={c.chung_tu.some((x) => x.loai === 'hoa_don' && x.trang_thai !== 'huy') ? c.tong_hoa_don : null} />
        <div>
          <div className="mb-1 flex items-center gap-1 text-[12px] font-semibold text-slate-600"><Wallet className="size-3.5" aria-hidden />Công nợ</div>
          <dl className="grid grid-cols-2 text-[12.5px]">
            <dt className="text-slate-500">Hoá đơn</dt><dd className="so text-right">{tienVN(c.tong_hoa_don)}</dd>
            <dt className="text-slate-500">Đã thu</dt><dd className="so text-right text-emerald-700">{tienVN(c.da_thu)}</dd>
            <dt className="font-semibold">Còn nợ</dt><dd className={`so text-right font-bold ${conNo > 0 ? 'text-rose-600' : ''}`}>{tienVN(conNo)}</dd>
          </dl>
          {c.thu.length > 0 && <ul className="mt-2 space-y-0.5 text-[11.5px] text-slate-500">{c.thu.slice(0, 5).map((k) => (
            <li key={k.id}>{ngayVN(k.ngay)} · {tienVN(k.so_tien)} · {k.hoa_don}{k.dot && ` · ${k.dot}`}</li>))}</ul>}
          {c.chung_tu.some((x) => x.loai === 'hoa_don') && <p className="mt-1 text-[11.5px] text-slate-400">Ghi khoản thu: mở hoá đơn.</p>}
        </div>
      </div>
    </div>
  );
}

/** Khối gọn trong cột / tab Thông tin của thẻ: chứng từ của thẻ (mã, trạng thái, tổng), còn nợ; nút mở bảng dòng hàng + báo giá đầy đủ
 *  trong hộp lớn (cột Thông tin hẹp, không đủ chỗ cho bảng 8 cột). Đóng hộp thì tải lại tóm tắt và thẻ. */
/** Hộp lớn "Dòng hàng & báo giá" của thẻ; nút xem file Excel gốc kế bên để so sánh khi sửa. */
export function HopBaoGia({ the, dong, xong }) {
  const [canh, setCanh] = useState(false);
  return (
    <HopThoai tieuDe="Dòng hàng & báo giá" moTa={the.tieu_de} rong={canh ? 'max-w-[min(98vw,120rem)]' : 'max-w-6xl'} dong={dong}>
      <div className="mb-4 flex justify-end">
        <button type="button" onClick={() => setCanh((x) => !x)} aria-pressed={canh}
          className={`inline-flex h-9 items-center gap-1.5 rounded-lg border px-3 text-[13px] font-semibold transition ${canh ? 'border-emerald-300 bg-emerald-50 text-emerald-800' : 'border-slate-200 bg-white text-slate-700 hover:bg-slate-50'}`}>
          <FileSpreadsheet className="size-4" aria-hidden />{canh ? 'Ẩn file Excel' : 'Xem file Excel gốc kế bên'}</button>
      </div>
      <div className={canh ? 'grid gap-5 lg:grid-cols-[minmax(0,5fr)_minmax(0,6fr)]' : ''}>
        {canh && <div className="min-w-0 lg:sticky lg:top-0 lg:max-h-[calc(90vh-12rem)] lg:self-start lg:overflow-auto"><XemExcelThe theId={the.id} /></div>}
        <div className="min-w-0 space-y-5"><KhoiChungTu the={the} xong={xong} /></div>
      </div>
    </HopThoai>
  );
}

export function TomTatBaoGia({ the, xong }) {
  const [c, setC] = useState(null);
  const [mo, setMo] = useState(false);
  const tai = () => api.get(`/chung-tu/ban-ghi/${the.id}`).then((r) => setC(r.data)).catch(() => setC(false));
  useEffect(() => { tai(); }, [the]); // eslint-disable-line react-hooks/exhaustive-deps -- thẻ tải lại (vd. úp báo giá ở việc) → tải lại chứng từ
  const conNo = c ? Number(c.tong_hoa_don) - Number(c.da_thu) : 0;
  return (
    <div>
      <div className="flex items-center justify-between gap-2">
        <h3 className={TIEU_DE_NHO}><OBieuTuong Icon={FileText} mau="vang" />Báo giá · Hoá đơn</h3>
        <button type="button" onClick={() => setMo(true)} className={`${NUT_CHU} shrink-0 whitespace-nowrap`}>Mở</button>
      </div>
      {c === null ? <div className="mt-2 h-10 animate-pulse rounded-lg bg-slate-100" />
        : !c ? <p className="mt-1 text-[12.5px] text-slate-500">Không tải được chứng từ.</p>
          : !c.chung_tu.length ? <p className="mt-1 text-[12.5px] text-slate-500">Chưa có báo giá. Bấm "Mở" để nhập dòng hàng (hoặc nhập từ Excel) rồi tạo báo giá.</p> : (
            <ul className="mt-1.5 space-y-1 text-[12.5px]">
              {c.chung_tu.slice(0, 5).map((x) => (
                <li key={x.id} className="flex flex-wrap items-center gap-x-1.5 gap-y-0.5">
                  <Link to={`/modules/crm/docs/${x.id}`} className="font-mono font-semibold text-accent-700 hover:underline">{x.ma}</Link>
                  <TrangThai ma={x.trang_thai} hetHan={x.het_han} />
                  <span className="so ml-auto font-semibold">{tienVN(x.tong_tien)}</span></li>))}
              {c.chung_tu.length > 5 && <li className="text-slate-500">… và {c.chung_tu.length - 5} chứng từ nữa</li>}
              {Number(c.tong_hoa_don) > 0 && <li className="flex justify-between border-t border-slate-100 pt-1"><span className="text-slate-500">Còn nợ</span>
                <span className={`so font-bold ${conNo > 0 ? 'text-rose-600' : 'text-emerald-700'}`}>{tienVN(conNo)}</span></li>}
            </ul>)}
      {mo && <HopBaoGia the={the} dong={() => { setMo(false); tai(); xong(); }} xong={() => { tai(); xong(); }} />}
    </div>
  );
}

export default function KhoiChungTu({ the, xong, lanTai = 0 }) {
  const [lan, setLan] = useState(0);
  return (
    <>
      <DongHang the={the} xong={() => { setLan((x) => x + 1); xong(); }} />
      <ChungTu the={the} lanTai={lan + lanTai} xong={xong} />
    </>
  );
}
