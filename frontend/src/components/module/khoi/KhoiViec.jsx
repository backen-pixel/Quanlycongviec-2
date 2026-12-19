/** Khối Việc của thẻ (061) — hiện khi module bật "viec". Việc: tên, ghi chú, người làm, hạn, ưu tiên, xong/chưa (ai xong, lúc nào — 215),
 *  checklist con, cờ chặn chuyển giai đoạn (180). Xem theo giai đoạn / theo hạn / theo người / lịch tháng; mỗi nhóm có tiến độ và "Xong hết".
 *  240: hạn có giờ (sửa ngay trên dòng), người giám sát, người cùng làm, minh chứng (tệp gắn việc / ghi chú kết quả, đánh giá Đủ / Chưa đủ),
 *  checklist có người làm + ghi chú, khôi phục checklist theo mẫu, kéo thả / Lên-Xuống sắp xếp trong nhóm giai đoạn, việc chờ lượt (bộ tuần tự).
 *  242: việc có form → nút "Điền …" trên dòng + tóm tắt câu trả lời khi mở; mục checklist có ưu tiên và tệp riêng. */
import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { AlertTriangle, ArrowDown, ArrowUp, Camera, Check, CheckCheck, ChevronDown, ClipboardList, CopyPlus, Download, FileSpreadsheet, FileText, Flag, GripVertical, ListChecks, Loader2, Lock, Paperclip, Pencil, Plus,
  RotateCcw, Settings2, Trash2, Upload, Users, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { homNay, ngayCuaLuc, ngayVN } from '../../../lib/dinhDang';
import { congNgay } from '../../../lib/lichLap';
import ONgay from '../../ONgay';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { TabViecMau } from '../caiDat/TabViecMau';
import { acceptLoaiTep, tenLoaiTep } from '../../../lib/module';
import LichThang from '../LichThang';
import { kyLink, taiTepThe } from './KhoiTep';
import { HopForm, TomTatForm, chuNut, daDien, taiTepLayId, thieuBatBuoc } from './HopForm';
import HopNhapExcel from './HopNhapExcel';
import { HopBaoGia } from './KhoiChungTu';

// giống TIEU_DE_KHOI trong ../Khoi (bản vẽ 02)
const tieuDe = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';
const UU_TIEN = [['thap', 'Thấp'], ['thuong', 'Thường'], ['cao', 'Cao']];
const KIEU = [['giai_doan', 'Giai đoạn'], ['han', 'Theo hạn'], ['nguoi', 'Theo người'], ['lich', 'Lịch tháng']];
const KY_HAN = [['qua', 'Quá hạn'], ['nay', 'Hôm nay'], ['tuan', 'Tuần này'], ['sau', 'Sau tuần này'], ['khong', 'Chưa có hạn'], ['xong', 'Đã xong']];
const phanTram = (xong, tong) => (tong ? Math.round((xong / tong) * 100) : 0);
const gioNay = () => { const d = new Date(); return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`; };
/** Quá hạn: ngày đã qua, hoặc hôm nay mà giờ hạn đã qua. */
const NUT_BG = 'inline-flex items-center gap-1 rounded-md border border-emerald-200 bg-emerald-50 px-2 py-0.5 font-semibold text-emerald-700 hover:bg-emerald-100';
const quaHan = (v) => !v.xong && !!v.han && (v.han < homNay() || (v.han === homNay() && !!v.han_gio && v.han_gio < gioNay()));
const chuHan = (v) => `${ngayVN(v.han)}${v.han_gio ? ` ${v.han_gio}` : ''}`;
// lịch tháng: tô theo trạng thái (LichThang dùng buoc_id → { ten, loai })
const TRANG_LICH = { xong: { ten: 'Đã xong', loai: 'thang' }, qua: { ten: 'Quá hạn' }, mo: { ten: 'Chưa xong' } };

/** Gom việc thành nhóm [{ khoa, ten, ds, hienTai? }] theo kiểu xem. Việc trong nhóm giữ thứ tự máy chủ trả (đã xếp tay trước, chưa xong trước, hạn gần trước). */
function chiaNhom(ds, kieu, giaiDoan, buocId) {
  if (kieu === 'han') {
    const nay = homNay();
    const c = new Date(`${nay}T00:00:00Z`);
    c.setUTCDate(c.getUTCDate() + ((7 - c.getUTCDay()) % 7));   // Chủ nhật của tuần này
    const cuoiTuan = c.toISOString().slice(0, 10);
    const ky = (v) => (v.xong ? 'xong' : !v.han ? 'khong' : quaHan(v) ? 'qua' : v.han === nay ? 'nay' : v.han <= cuoiTuan ? 'tuan' : 'sau');
    return KY_HAN.map(([khoa, ten]) => ({ khoa, ten, ds: ds.filter((v) => ky(v) === khoa) })).filter((n) => n.ds.length);
  }
  const nhom = new Map();
  const them = (khoa, ten, v, khac) => { if (!nhom.has(khoa)) nhom.set(khoa, { khoa, ten, ds: [], ...khac }); nhom.get(khoa).ds.push(v); };
  if (kieu === 'nguoi') {
    ds.forEach((v) => them(v.nguoi_lam_id || '', v.nguoi_lam || 'Chưa giao', v));
    return [...nhom.values()].sort((a, b) => !a.khoa - !b.khoa || a.ten.localeCompare(b.ten, 'vi'));
  }
  // theo giai đoạn: tên lấy ở pipeline thẻ đang đi trước, pipeline khác sau; việc không mã vào giai đoạn hiện tại
  const ht = giaiDoan.find((b) => b.id === buocId);
  const thu = [...giaiDoan.filter((b) => b.pipeline_id === ht?.pipeline_id), ...giaiDoan.filter((b) => b.pipeline_id !== ht?.pipeline_id)];
  ds.forEach((v) => {
    // việc phát sinh không thuộc bước nào của quy trình (dù lúc tạo bị gắn mã cột thẻ đang đứng) → nhóm riêng, đầu danh sách
    if (v.ps_nguon) return them('phat_sinh', 'Phát sinh', v, { viTri: -1 });
    const b = !v.ma_chuan || v.ma_chuan === ht?.ma_chuan ? ht : thu.find((x) => x.ma_chuan === v.ma_chuan);
    them(b ? b.ma_chuan || b.id : '', b?.ten || 'Giai đoạn khác', v, { hienTai: !!b && b === ht, viTri: b ? thu.indexOf(b) : thu.length, soNgay: b?.so_ngay_truoc_lap });
  });
  return [...nhom.values()].sort((a, b) => a.viTri - b.viTri);
}

function ThanhTienDo({ xong, tong, nhan, lop }) {
  const pt = phanTram(xong, tong);
  return (
    <div className={clsx('h-1.5 overflow-hidden rounded-full bg-slate-100', lop)} role="progressbar" aria-valuenow={pt} aria-valuemin={0} aria-valuemax={100} aria-label={nhan}>
      <div className="h-full rounded-full bg-accent-600" style={{ width: `${pt}%` }} />
    </div>
  );
}

/** Sửa hạn tại chỗ trên dòng việc: ngày + giờ (không bắt buộc). Enter lưu, Esc thôi (không đóng ngăn thẻ phía sau). */
function SuaHan({ v, luu, xong }) {
  const [ngay, setNgay] = useState(v.han || homNay());
  const [gio, setGio] = useState(v.han_gio || '');
  const ok = () => { luu(v, { han: ngay || null, han_gio: ngay && gio ? gio : null }); xong(); };
  return (
    <span className="flex flex-wrap items-center gap-1.5"
      onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); xong(); } else if (e.key === 'Enter') { e.preventDefault(); ok(); } }}>
      <span className="w-36"><ONgay value={ngay} onChange={(e) => setNgay(e.target.value)} className="o-nhap !h-9 text-[13px]" aria-label={`Ngày hạn: ${v.tieu_de}`} /></span>
      <input type="time" value={gio} onChange={(e) => setGio(e.target.value)} disabled={!ngay} className="o-nhap so !h-9 !w-28 text-[13px]" aria-label="Giờ hạn (không bắt buộc)" />
      <button type="button" onClick={ok} className="nut nut-chinh !h-9 !px-2.5" aria-label="Lưu hạn" title="Lưu hạn"><Check className="size-4" /></button>
      <button type="button" onClick={xong} className="nut nut-phu !h-9 !px-2.5" aria-label="Thôi sửa hạn" title="Thôi"><X className="size-4" /></button>
    </span>
  );
}

/** Tệp minh chứng của một việc: tải lên / dán ảnh (Ctrl+V khi đang ở trong việc) — tệp vẫn hiện ở tab Tài liệu, có nhãn tên việc. */
export function TepViec({ id, v, duocSua, taiLai, nhanDan }) {
  const [ds, setDs] = useState(null);
  const [link, setLink] = useState({});
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [xoa, setXoa] = useState(null);
  const oTep = useRef(null);
  const oAnh = useRef(null);
  useEffect(() => {
    let bo = false;
    api.get(`/ban-ghi/${id}/tep`).then(async (r) => {
      const cua = r.data.filter((t) => t.viec_id === v.id);
      const l = await kyLink(cua);
      if (!bo) { setDs(cua); setLink(l); }
    }).catch((e) => { if (!bo) { setDs([]); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [id, v.id, v.so_tep]);

  async function taiLen(files) {
    if (!files.length) return;
    if (dang) { setLoi('Đang tải tệp khác lên — chờ xong rồi dán lại.'); return; }
    setDang(true); setLoi('');
    for (const f of files) { const l = await taiTepThe(id, f, { viec_id: v.id }); if (l) setLoi(l); }
    setDang(false); taiLai();
  }
  // khối cha nhận sự kiện dán và chuyển tệp vào đây
  useEffect(() => { nhanDan.current = duocSua ? taiLen : null; });

  return (
    <div>
      <span className="nhan-truong">Tệp minh chứng{v.loai_tep?.length > 0 && ` — cần: ${tenLoaiTep(v.loai_tep)}`}</span>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-9 animate-pulse rounded-lg bg-slate-100" /> : ds.length > 0 && (
        <ul className="space-y-1">
          {ds.map((t) => (
            <li key={t.id} className="flex items-center gap-2 text-[13px]">
              <FileText className="size-4 shrink-0 text-accent-600" aria-hidden />
              <a href={link[t.duong]} target="_blank" rel="noreferrer" className="min-w-0 flex-1 truncate font-medium text-navy-900 hover:underline">{t.ten}</a>
              <a href={link[t.duong] && `${link[t.duong]}&download=${encodeURIComponent(t.ten)}`} className="rounded p-1.5 text-slate-500 hover:bg-accent-50 hover:text-accent-700"
                aria-label={`Tải về ${t.ten}`} title="Tải về"><Download className="size-4" aria-hidden /></a>
              {duocSua && <button type="button" onClick={() => setXoa(t)} className="rounded p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600"
                aria-label={`Xoá ${t.ten}`} title="Xoá tệp"><Trash2 className="size-4" aria-hidden /></button>}
            </li>))}
        </ul>)}
      {duocSua && (
        <div className="mt-1 flex flex-wrap items-center gap-2">
          <input ref={oTep} type="file" multiple hidden accept={acceptLoaiTep(v.loai_tep)} onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiLen(f); }} />
          <button type="button" onClick={() => oTep.current.click()} disabled={dang} className="nut nut-phu !h-9 text-[13px]">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Upload className="size-4" aria-hidden />}Tải tệp</button>
          {(!v.loai_tep?.length || v.loai_tep.includes('anh')) && <>
            <input ref={oAnh} type="file" accept="image/*" capture="environment" hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiLen(f); }} />
            <span className="hidden pointer-coarse:inline-flex"><button type="button" onClick={() => oAnh.current.click()} disabled={dang} className="nut nut-chinh !h-11 text-[13px]">
              <Camera className="size-4" aria-hidden />Chụp ảnh</button></span></>}
          <span className="text-xs text-slate-500"><span className="pointer-coarse:hidden">hoặc bấm vào việc này rồi dán ảnh (Ctrl+V). </span>Tối đa 20 MB mỗi tệp.</span>
        </div>)}
      {xoa && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setXoa(null); } }}>
          <HopThoai tieuDe="Xoá tệp?" moTa={xoa.ten} dong={() => setXoa(null)}
            chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
              <button onClick={async () => {
                setDang(true);
                try { await api.delete(`/ban-ghi/${id}/tep/${xoa.id}`); setXoa(null); taiLai(); } catch (e) { setLoi(loiCua(e)); setXoa(null); } finally { setDang(false); }
              }} disabled={dang} className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá</button></>}>
            <p className="text-[13px] text-slate-600">Tệp bị xoá khỏi việc, khỏi tab Tài liệu và khỏi kho, không khôi phục được.</p>
          </HopThoai>
        </div>)}
    </div>
  );
}

/** Một mục checklist: tích, tên, người làm + ghi chú + ưu tiên (sửa tại chỗ), tệp của mục (242: id tệp nằm trong mục), bỏ. */
function MucChecklist({ id, m, i, v, duocSua, nguoiDs, tenNguoi, datCl }) {
  const [sua, setSua] = useState(false);
  const [dangTep, setDangTep] = useState(false);
  const [loiTep, setLoiTep] = useState('');
  const oTep = useRef(null);
  const doi = (khac) => datCl(v.checklist.map((x, j) => (j === i ? { ...x, ...khac } : x)));
  const soTep = m.tep?.length || 0;
  const taiLen = async (files) => {
    if (!files.length) return;
    setDangTep(true); setLoiTep('');
    try {
      const kq = await taiTepLayId(id, v.id, files);
      if (kq.loi) setLoiTep(kq.loi);
      if (kq.ids.length) doi({ tep: [...(m.tep || []), ...kq.ids].slice(0, 20) });
    } catch (e) { setLoiTep(loiCua(e)); } finally { setDangTep(false); }
  };
  return (
    <li className="text-[13px]">
      <div className="flex items-center gap-2">
        <label className="grid shrink-0 place-items-center pointer-coarse:-my-2 pointer-coarse:size-11">
          <input type="checkbox" checked={m.xong} disabled={!duocSua} className="size-4 accent-accent-600 pointer-coarse:size-6" aria-label={m.ten} onChange={(e) => doi({ xong: e.target.checked })} /></label>
        <span className={clsx('min-w-0 flex-1', m.xong && 'text-slate-500 line-through')}>{m.ten}
          {m.nguoi_id && <span className="ml-1.5 text-xs text-slate-500 no-underline">· {tenNguoi(m.nguoi_id)}</span>}</span>
        {m.uu_tien === 'cao' && !m.xong && <Nhan mau="do"><Flag className="size-3" aria-hidden />Cao</Nhan>}
        {m.uu_tien === 'thap' && !m.xong && <span className="text-xs text-slate-500">Ưu tiên thấp</span>}
        {(duocSua || soTep > 0) && <>
          {duocSua && <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiLen(f); }} />}
          <button type="button" onClick={() => duocSua && oTep.current.click()} disabled={dangTep || !duocSua}
            title={duocSua ? `Tải tệp cho mục này${soTep ? ` (đang có ${soTep} tệp — xem ở "Tệp minh chứng")` : ''}` : `${soTep} tệp`}
            aria-label={duocSua ? `Tải tệp cho mục ${m.ten}` : `${soTep} tệp của mục ${m.ten}`}
            className={clsx('flex h-7 items-center gap-1 rounded px-1 text-xs font-semibold hover:text-accent-700', soTep ? 'text-accent-700' : 'text-slate-500')}>
            {dangTep ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <Paperclip className="size-3.5" aria-hidden />}{soTep > 0 && <span className="so">{soTep}</span>}</button></>}
        {duocSua && <button type="button" onClick={() => setSua(!sua)} aria-expanded={sua} className="rounded p-1 text-slate-500 hover:text-accent-700"
          aria-label={`Người làm, ưu tiên và ghi chú mục ${m.ten}`} title="Người làm, ưu tiên, ghi chú"><Pencil className="size-3.5" /></button>}
        {duocSua && <button type="button" onClick={() => datCl(v.checklist.filter((_, j) => j !== i))} className="rounded p-1 text-slate-500 hover:text-rose-600"
          aria-label={`Bỏ mục ${m.ten}`} title="Bỏ mục"><X className="size-3.5" /></button>}
      </div>
      {m.ghi_chu && !sua && <p className="ml-6 text-xs text-slate-500">{m.ghi_chu}</p>}
      {loiTep && <p className="ml-6 text-xs font-medium text-rose-600" role="alert">{loiTep}</p>}
      {sua && duocSua && (
        <div className="ml-6 mt-1 grid gap-1.5 sm:grid-cols-[180px_120px_minmax(0,1fr)]">
          <select value={m.nguoi_id || ''} onChange={(e) => doi({ nguoi_id: e.target.value || null })} aria-label={`Người làm mục ${m.ten}`} className="o-nhap !h-9 text-[13px]">
            <option value="">— Chưa giao —</option>
            {m.nguoi_id && !nguoiDs.some((n) => n.id === m.nguoi_id) && <option value={m.nguoi_id}>{tenNguoi(m.nguoi_id)}</option>}
            {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>
          <select value={m.uu_tien || 'thuong'} onChange={(e) => doi({ uu_tien: e.target.value === 'thuong' ? null : e.target.value })} aria-label={`Ưu tiên mục ${m.ten}`} className="o-nhap !h-9 text-[13px]">
            {UU_TIEN.map(([k, t]) => <option key={k} value={k}>Ưu tiên {t.toLowerCase()}</option>)}</select>
          <input defaultValue={m.ghi_chu || ''} maxLength={500} placeholder="Ghi chú mục" aria-label={`Ghi chú mục ${m.ten}`} className="o-nhap !h-9 text-[13px]"
            onBlur={(e) => e.target.value.trim() !== (m.ghi_chu || '') && doi({ ghi_chu: e.target.value.trim() || null })} />
        </div>)}
    </li>
  );
}

// mo / doiMo do KhoiViec giữ: việc đổi hạn / người làm / xong là nhảy sang nhóm khác (remount) — không được tự gập lại
function Viec({ id, v, duocSua, quyenSua, nguoiDs, toiId, phuTrachId, luu, xoa, mo, doiMo, taiLai, dich, keo, moForm, doiThe, the, hanCot, nhay }) {
  const [muc, setMuc] = useState('');
  const [bg, setBg] = useState(null);   // 253: 'excel' = hộp úp báo giá Excel · 'sua' = bảng dòng hàng & báo giá (việc đã xong)
  const [suaHan, setSuaHan] = useState(false);
  const nhanDan = useRef(null);
  // tải tệp ngay trên dòng (nút kẹp giấy hoặc kéo tệp thả vào dòng) — không cần mở việc
  const oTep = useRef(null);
  const oAnh = useRef(null);   // ô chụp ảnh: capture mở máy ảnh ngay trên điện thoại (đội lắp chụp tại công trình)
  const [dangTep, setDangTep] = useState(false);
  const [loiTep, setLoiTep] = useState('');
  const [thaTep, setThaTep] = useState(false);
  const taiNhanh = async (files) => {
    if (!files.length || dangTep) return;
    setDangTep(true); setLoiTep('');
    for (const f of files) { const l = await taiTepThe(id, f, { viec_id: v.id }); if (l) setLoiTep(l); }
    setDangTep(false); taiLai();
  };
  const coTep = (e) => [...(e.dataTransfer?.types || [])].includes('Files');
  const qua = quaHan(v);
  const xongMuc = v.checklist.filter((m) => m.xong).length;
  const datCl = (cl) => luu(v, { checklist: cl });
  const ten = Object.fromEntries([...nguoiDs.map((n) => [n.id, n.ho_ten]), ...v.nguoi_cung.map((n) => [n.id, n.ho_ten])]);
  const tenNguoi = (nid) => ten[nid] || (nid === v.nguoi_lam_id && v.nguoi_lam) || 'Người khác';
  const cungIds = v.nguoi_cung.map((n) => n.id);
  const coDien = daDien(v);
  const thieuForm = v.form ? thieuBatBuoc(v.form, v.form_du_lieu) : [];
  const laCung = toiId && cungIds.includes(toiId);
  // như luu_viec_ban_ghi 240: phụ trách thẻ, hoặc giám sát không làm / cùng làm việc này
  const danhGiaDuoc = v.xong && toiId && (toiId === phuTrachId || (toiId === v.giam_sat_id && toiId !== v.nguoi_lam_id && !laCung));
  const chonNguoi = (gt, nhan, doi, bo = []) => (
    <select value={gt || ''} onChange={(e) => doi(e.target.value || null)} className="o-nhap !h-9 text-[13px]" aria-label={nhan}>
      <option value="">— Chưa giao —</option>
      {gt && !nguoiDs.some((n) => n.id === gt) && <option value={gt}>{tenNguoi(gt)}</option>}
      {nguoiDs.filter((n) => !bo.includes(n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>
  );
  return (
    <li data-viec={v.id} className={clsx('scroll-mt-32 py-2', keo?.dangKeo && 'opacity-50', nhay && '-mx-2 rounded-lg bg-amber-50 px-2 ring-2 ring-amber-400 transition')}>
      <div className={clsx('group/viec flex items-start gap-2 rounded-lg', thaTep && 'bg-accent-50 ring-2 ring-accent-600/40')} draggable={!!keo} onDragStart={keo?.batDau}
        onDragOver={(e) => { if (coTep(e)) { if (duocSua) { e.preventDefault(); setThaTep(true); } } else keo?.qua?.(e); }}
        onDragLeave={() => setThaTep(false)}
        onDrop={(e) => { if (coTep(e)) { e.preventDefault(); setThaTep(false); if (duocSua) taiNhanh([...e.dataTransfer.files]); } else keo?.tha?.(e); }}
        onDragEnd={keo?.xong}>
        {keo && <GripVertical className="mt-2 size-4 shrink-0 cursor-grab text-slate-400" aria-hidden />}
        <label className="mt-2 grid shrink-0 place-items-center pointer-coarse:mt-0 pointer-coarse:size-11">
          <input type="checkbox" checked={v.xong} disabled={!duocSua} onChange={(e) => luu(v, { xong: e.target.checked })}
            className="size-4 accent-accent-600 pointer-coarse:size-6" aria-label={`Đánh dấu xong: ${v.tieu_de}`} /></label>
        <div className="min-w-0 flex-1">
          <div className="flex items-center gap-1">
            <button onClick={doiMo} className="flex min-w-0 flex-1 items-center gap-2 text-left" aria-expanded={mo}>
              <span className={clsx('min-w-0 flex-1 truncate text-[13px] font-medium', v.xong && 'text-slate-500 line-through')}>{v.tieu_de}</span>
            </button>
            {/* chức năng của việc, luôn hiện (như dòng nhiệm vụ QLCV1): tệp · checklist · ghi chú kết quả · xoá · mở */}
            <span className="flex shrink-0 items-center gap-0.5">
              {v.form && (duocSua || coDien) && (
                <button type="button" onClick={() => moForm(v)} title={`${v.form.tieu_de}${coDien ? ' — đã điền' : ''}`} aria-label={`${chuNut(v.form)}: ${v.tieu_de}`}
                  className={clsx('flex h-8 items-center gap-1 rounded-lg px-2 text-xs font-semibold transition hover:bg-accent-50 hover:text-accent-700', coDien ? 'text-accent-700' : 'text-slate-500')}>
                  <ClipboardList className="size-4" aria-hidden /><span className="max-w-[140px] truncate max-sm:hidden">{duocSua ? chuNut(v.form) : v.form.nut}</span></button>)}
              {duocSua && <input ref={oTep} type="file" multiple hidden accept={acceptLoaiTep(v.loai_tep)} onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiNhanh(f); }} />}
              {(duocSua || v.so_tep > 0) && (
                <button type="button" onClick={() => (duocSua ? oTep.current.click() : doiMo())} disabled={dangTep}
                  title={duocSua ? `Tải tệp lên việc này${v.so_tep ? ` (đang có ${v.so_tep} tệp)` : ''} — hoặc kéo tệp thả vào dòng` : `${v.so_tep} tệp`}
                  aria-label={duocSua ? `Tải tệp lên việc ${v.tieu_de}` : `${v.so_tep} tệp của việc ${v.tieu_de}`}
                  className={clsx('flex h-8 items-center gap-1 rounded-lg px-2 text-xs font-semibold transition hover:bg-accent-50 hover:text-accent-700', v.so_tep ? 'text-accent-700' : 'text-slate-500')}>
                  {dangTep ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Paperclip className="size-4" aria-hidden />}
                  {v.so_tep > 0 ? <span className="so">{v.so_tep} tệp</span> : duocSua && <span className="max-sm:hidden">Tải tệp</span>}</button>)}
              {duocSua && (!v.loai_tep?.length || v.loai_tep.includes('anh')) && <>
                <input ref={oAnh} type="file" accept="image/*" capture="environment" hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiNhanh(f); }} />
                <button type="button" onClick={() => oAnh.current.click()} disabled={dangTep} data-huong-dan="chup-anh-viec" aria-label={`Chụp ảnh cho việc ${v.tieu_de}`}
                  className="hidden h-11 items-center gap-1 rounded-lg px-2 text-xs font-semibold text-slate-500 hover:bg-accent-50 hover:text-accent-700 pointer-coarse:flex">
                  <Camera className="size-4" aria-hidden />Chụp</button></>}
              {!v.xong && (v.cho_giai_doan || v.cho_luot || v.can_minh_chung) && (() => {
                // ổ khoá thay các nhãn "Chờ giai đoạn / Chờ lượt / Cần minh chứng": rê chuột xem lý do
                const ly = [v.cho_giai_doan && 'Chờ giai đoạn — tới giai đoạn đó mới tính hạn và báo người làm',
                  v.cho_luot && 'Chờ lượt — bộ việc tuần tự, xong việc trước mới tới',
                  v.can_minh_chung && 'Cần minh chứng — phải có tệp hoặc ghi chú kết quả mới đánh dấu xong'].filter(Boolean);
                return <span role="img" title={ly.join('\n')} aria-label={ly.join('. ')}
                  className={clsx('flex size-8 items-center justify-center rounded-lg', v.can_minh_chung ? 'text-amber-600' : 'text-slate-400')}><Lock className="size-4" aria-hidden /></span>;
              })()}
              {v.checklist.length > 0 && <button type="button" onClick={doiMo} title={`Checklist ${xongMuc}/${v.checklist.length}`}
                aria-label={`Checklist của việc ${v.tieu_de}`}
                className={clsx('flex h-8 items-center gap-1 rounded-lg px-2 text-xs font-semibold transition hover:bg-accent-50 hover:text-accent-700',
                  v.checklist.length ? (xongMuc === v.checklist.length ? 'text-emerald-600' : 'text-accent-700') : 'text-slate-500')}>
                <ListChecks className="size-4" aria-hidden />{v.checklist.length > 0 && <span className={clsx('so rounded-full px-1.5 py-0.5',
                  xongMuc === v.checklist.length ? 'bg-emerald-50 text-emerald-700' : 'bg-amber-50 text-amber-700')}>{xongMuc}/{v.checklist.length}</span>}</button>}
              {duocSua && <button type="button" onClick={() => xoa(v)} title="Xoá việc" aria-label={`Xoá việc ${v.tieu_de}`}
                className="flex size-8 items-center justify-center rounded-lg text-slate-500 transition hover:bg-rose-50 hover:text-rose-600 sm:opacity-0 sm:group-hover/viec:opacity-100 sm:focus-visible:opacity-100">
                <Trash2 className="size-4" aria-hidden /></button>}
              <button type="button" onClick={doiMo} aria-expanded={mo} aria-label={mo ? 'Thu gọn việc' : 'Mở chi tiết việc'} title={mo ? 'Thu gọn' : 'Chi tiết: người làm, giám sát, hạn, minh chứng…'}
                className="flex size-8 items-center justify-center rounded-lg text-slate-400 hover:bg-slate-100">
                <ChevronDown className={clsx('size-4 transition', mo && 'rotate-180')} aria-hidden /></button>
            </span>
          </div>
          <div className="mt-1 flex flex-wrap items-center gap-x-2 gap-y-1 text-xs text-slate-500 empty:hidden">
            {/* 245: phân công phát sinh (tạo / sửa ở tab Phát sinh) */}
            {v.ps_nguon && <span title="Phân công phát sinh — xem ở tab Phát sinh"><Nhan mau="lam">Phát sinh</Nhan></span>}
            {/* 253: như nút Upload Excel BG của QLCV1. Việc đã xong: sửa báo giá (dòng hàng → báo giá phiên bản mới) hoặc úp file mới */}
            {v.up_bao_gia && duocSua && !v.xong && <button type="button" onClick={() => setBg('excel')} title="Chọn file Excel báo giá → dòng hàng + báo giá nháp, xong việc"
              className={NUT_BG}><FileSpreadsheet className="size-3.5" aria-hidden />Úp báo giá</button>}
            {v.up_bao_gia && duocSua && v.xong && the && <>
              <button type="button" onClick={() => setBg('sua')} title="Sửa dòng hàng rồi tạo báo giá mới (phiên bản sau)" className={NUT_BG}>
                <Pencil className="size-3.5" aria-hidden />Sửa báo giá</button>
              <button type="button" onClick={() => setBg('excel')} title="Chọn file Excel báo giá mới → thay dòng hàng + báo giá nháp mới" className={NUT_BG}>
                <FileSpreadsheet className="size-3.5" aria-hidden />Úp báo giá mới</button></>}
            {v.uu_tien === 'cao' && !v.xong && <Nhan mau="do"><Flag className="size-3" aria-hidden />Ưu tiên cao</Nhan>}
            {v.chan_chuyen && !v.xong && <span title="Phải xong việc này mới chuyển tiếp / chốt được thẻ"><Nhan mau="vang">Chặn</Nhan></span>}
            {v.loai_tep?.length > 0 && !v.xong && <span title="Phải có ít nhất một tệp đúng loại gắn việc này mới đánh dấu xong được"><Nhan mau="vang">Cần: {tenLoaiTep(v.loai_tep)}</Nhan></span>}
            {v.form && (coDien
              ? <span title={thieuForm.length ? `Còn trống: ${thieuForm.map((f) => f.nhan).join(', ')}` : v.form.tieu_de}>
                  <Nhan mau={thieuForm.length ? 'vang' : 'xanh'}>{thieuForm.length ? 'Điền dở' : 'Đã điền'}</Nhan></span>
              : !v.xong && thieuForm.length > 0 && <span title="Phải điền các trường bắt buộc của form mới đánh dấu xong được"><Nhan mau="vang">Cần điền form</Nhan></span>)}
            {v.xong && v.danh_gia && <Nhan mau={v.danh_gia === 'du' ? 'xanh' : 'vang'}>{v.danh_gia === 'du' ? 'Minh chứng đủ' : 'Minh chứng chưa đủ'}</Nhan>}
            {toiId && v.nguoi_lam_id === toiId && <Nhan mau="lam">Giao cho bạn</Nhan>}
            {laCung && <Nhan mau="lam">Bạn cùng làm</Nhan>}
            {v.xong ? <span>Xong {ngayCuaLuc(v.xong_luc)}{v.nguoi_xong && ` · ${v.nguoi_xong}`}</span> : (<>
              {suaHan ? <SuaHan v={v} luu={luu} xong={() => setSuaHan(false)} />
                : v.han ? (duocSua
                  ? <button type="button" onClick={() => setSuaHan(true)} title="Bấm để sửa hạn"
                      className={clsx('so rounded hover:bg-slate-100 hover:underline', qua && 'font-semibold text-rose-600')}>{qua ? 'Quá hạn' : 'Hạn'} {chuHan(v)}</button>
                  : <span className={clsx('so', qua && 'font-semibold text-rose-600')}>{qua ? 'Quá hạn' : 'Hạn'} {chuHan(v)}</span>)
                  : duocSua && !v.cho_giai_doan && !v.cho_luot && <button type="button" onClick={() => setSuaHan(true)} className="rounded font-medium text-accent-700 hover:underline">+ Đặt hạn</button>}
              {/* hạn việc muộn hơn hạn cột theo ngày lắp (sửa tay / chờ giai đoạn) — xưởng dễ trễ lịch mà không thấy */}
              {hanCot && v.han > hanCot && <span title={`Hạn cột theo ngày lắp là ${ngayVN(hanCot)} — việc này hạn muộn hơn`}><Nhan mau="vang">Sau hạn cột {ngayVN(hanCot).slice(0, 5)}</Nhan></span>}
              {v.nguoi_lam && v.nguoi_lam_id !== toiId && <span className="max-w-[160px] truncate">{v.nguoi_lam}</span>}
            </>)}
            {v.nguoi_cung.length > 0 && <span className="flex items-center gap-1" title={`Cùng làm: ${v.nguoi_cung.map((n) => n.ho_ten).join(', ')}`}>
              <Users className="size-3.5" aria-hidden />+{v.nguoi_cung.length}</span>}
          </div>
          {loiTep && <p className="mt-1 text-xs font-medium text-rose-600" role="alert">{loiTep}</p>}
          {bg === 'excel' && <HopNhapExcel theId={id} viecId={v.id} taoBaoGia dong={() => setBg(null)}
            xong={async () => { setBg(null); if (!v.xong) await luu(v, { xong: true }); taiLai(); doiThe?.(); }} />}
          {bg === 'sua' && the && (
            <HopBaoGia the={the} dong={() => { setBg(null); doiThe?.(); }} xong={() => doiThe?.()} />)}
        </div>
      </div>
      {mo && (
        // tabIndex -1: bấm vào vùng việc để dán ảnh (Ctrl+V) làm minh chứng cho đúng việc này
        <div tabIndex={-1} className="ml-6 mt-2 space-y-3 rounded-lg bg-slate-50 p-3 focus:outline-none focus-visible:ring-2 focus-visible:ring-accent-600"
          onPaste={(e) => { const f = [...(e.clipboardData?.files || [])]; if (f.length && nhanDan.current) { e.preventDefault(); nhanDan.current(f); } }}>
          <fieldset disabled={!duocSua} className="grid gap-2 sm:grid-cols-3">
            <label className="block sm:col-span-3"><span className="nhan-truong">Tên việc *</span>
              <input defaultValue={v.tieu_de} key={v.tieu_de} maxLength={300} className="o-nhap !h-9 text-[13px]"
                onBlur={(e) => e.target.value.trim() && e.target.value.trim() !== v.tieu_de && luu(v, { tieu_de: e.target.value })} /></label>
            <label className="block sm:col-span-3"><span className="nhan-truong">Ghi chú</span>
              <textarea defaultValue={v.mo_ta || ''} key={v.mo_ta || ''} maxLength={2000} rows={2} className="o-nhap !h-auto py-2 text-[13px]"
                onBlur={(e) => e.target.value.trim() !== (v.mo_ta || '') && luu(v, { mo_ta: e.target.value.trim() || null })} /></label>
            <label className="block"><span className="nhan-truong">Người làm</span>
              {chonNguoi(v.nguoi_lam_id, 'Người làm', (x) => luu(v, { nguoi_lam_id: x }))}</label>
            <label className="block"><span className="nhan-truong">Hạn</span>
              <ONgay value={v.han || ''} onChange={(e) => (e.target.value || null) !== v.han && luu(v, { han: e.target.value || null })} className="o-nhap !h-9 text-[13px]" /></label>
            <label className="block"><span className="nhan-truong">Giờ hạn</span>
              <input type="time" defaultValue={v.han_gio || ''} key={`${v.han}-${v.han_gio}`} disabled={!duocSua || !v.han} className="o-nhap so !h-9 text-[13px]"
                title={v.han ? 'Bỏ trống = cả ngày' : 'Đặt ngày hạn trước'}
                onBlur={(e) => (e.target.value || null) !== (v.han_gio || null) && luu(v, { han_gio: e.target.value || null })} /></label>
            <label className="block"><span className="nhan-truong">Người giám sát</span>
              {chonNguoi(v.giam_sat_id, 'Người giám sát', (x) => luu(v, { giam_sat_id: x }))}</label>
            <label className="block"><span className="nhan-truong">Ưu tiên</span>
              <select value={v.uu_tien || 'thuong'} onChange={(e) => luu(v, { uu_tien: e.target.value })} className="o-nhap !h-9 text-[13px]">
                {UU_TIEN.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
            <div className="block sm:col-span-3">
              <span className="nhan-truong">Người cùng làm</span>
              <div className="flex flex-wrap items-center gap-1.5">
                {v.nguoi_cung.map((n) => (
                  <span key={n.id} className="flex h-8 items-center gap-1 rounded-full border border-slate-200 bg-white pl-3 pr-1 text-[13px]">{n.ho_ten}
                    {duocSua && <button type="button" onClick={() => luu(v, { nguoi_cung: cungIds.filter((x) => x !== n.id) })} className="rounded-full p-1 text-slate-500 hover:text-rose-600"
                      aria-label={`Bỏ ${n.ho_ten} khỏi người cùng làm`} title="Bỏ"><X className="size-3.5" /></button>}</span>))}
                {duocSua && cungIds.length < 20 && (
                  <select value="" onChange={(e) => e.target.value && luu(v, { nguoi_cung: [...cungIds, e.target.value] })} aria-label="Thêm người cùng làm" className="o-nhap !h-8 !w-auto text-[13px]">
                    <option value="">+ Thêm người…</option>
                    {nguoiDs.filter((n) => n.id !== v.nguoi_lam_id && !cungIds.includes(n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>)}
                {!duocSua && !v.nguoi_cung.length && <span className="text-[13px] text-slate-500">Không có</span>}
              </div>
            </div>
            {/* cờ chặn chuyển / cần minh chứng / loại tệp / úp báo giá: đặt ở Cài đặt → Mẫu việc (nhãn trên dòng việc cho biết) */}
            <label className="block sm:col-span-3"><span className="nhan-truong">Ghi chú kết quả</span>
              <textarea defaultValue={v.ket_qua || ''} key={v.ket_qua || ''} maxLength={2000} rows={2} placeholder="Đã làm gì, kết quả ra sao" className="o-nhap !h-auto py-2 text-[13px]"
                onBlur={(e) => e.target.value.trim() !== (v.ket_qua || '') && luu(v, { ket_qua: e.target.value.trim() || null })} /></label>
          </fieldset>
          {v.form && (
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="nhan-truong !mb-0 flex-1">{v.form.tieu_de}</span>
                {(duocSua || coDien) && <button type="button" onClick={() => moForm(v)} className="flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline">
                  <ClipboardList className="size-3.5" aria-hidden />{duocSua ? (coDien ? 'Sửa câu trả lời' : chuNut(v.form)) : 'Xem đủ'}</button>}
              </div>
              {coDien ? <div className="mt-1"><TomTatForm v={v} /></div> : <p className="mt-1 text-[13px] text-slate-500">Chưa điền.</p>}
            </div>)}
          <TepViec id={id} v={v} duocSua={duocSua} taiLai={taiLai} nhanDan={nhanDan} />
          {v.xong && (v.danh_gia || danhGiaDuoc) && (
            <div>
              <span className="nhan-truong">Đánh giá minh chứng</span>
              {danhGiaDuoc ? (
                <div className="inline-flex rounded-xl bg-slate-100 p-1" role="group" aria-label="Đánh giá minh chứng">
                  {[['du', 'Đủ'], ['chua_du', 'Chưa đủ']].map(([k, t]) => (
                    <button key={k} type="button" aria-pressed={v.danh_gia === k} onClick={() => luu(v, { danh_gia: v.danh_gia === k ? null : k })}
                      className={clsx('h-9 rounded-lg px-3 text-[13px] font-semibold transition', v.danh_gia === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
                </div>
              ) : <Nhan mau={v.danh_gia === 'du' ? 'xanh' : 'vang'}>{v.danh_gia === 'du' ? 'Đủ' : 'Chưa đủ'}</Nhan>}
              {v.giam_sat && <p className="mt-1 text-xs text-slate-500">Người giám sát: {v.giam_sat}</p>}
            </div>)}
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <span className="nhan-truong !mb-0 flex-1">Checklist</span>
              {duocSua && v.mau_id && <button type="button" onClick={() => luu(v, { khoi_phuc_checklist: true })} className="flex items-center gap-1 text-xs font-semibold text-accent-700 hover:underline"
                title="Thêm lại các mục của mẫu đã bị xoá; mục đang có giữ nguyên"><RotateCcw className="size-3.5" aria-hidden />Khôi phục</button>}
            </div>
            <ul className="mt-1 space-y-1">
              {v.checklist.map((m, i) => <MucChecklist key={`${i}-${m.ten}`} id={id} m={m} i={i} v={v} duocSua={duocSua} nguoiDs={nguoiDs} tenNguoi={tenNguoi} datCl={datCl} />)}
            </ul>
            {/* quyenSua: duocSua tắt trong lúc lưu — giữ ô nhập (con trỏ + chữ đang gõ), chỉ chặn gửi tới khi lưu xong */}
            {quyenSua && v.checklist.length < 50 && (
              <form onSubmit={(e) => { e.preventDefault(); if (duocSua && muc.trim()) { datCl([...v.checklist, { ten: muc.trim(), xong: false }]); setMuc(''); } }} className="mt-1 flex gap-2">
                <input value={muc} onChange={(e) => setMuc(e.target.value)} maxLength={300} placeholder="Thêm mục…" aria-label="Thêm mục checklist" className="o-nhap !h-8 flex-1 text-[13px]" />
                <button disabled={!muc.trim()} className="nut nut-phu !h-8 !px-2.5" aria-label="Thêm mục" title="Thêm mục"><Plus className="size-4" /></button>
              </form>
            )}
          </div>
          {duocSua && (
            <div className="flex flex-wrap items-center gap-2">
              {dich && <>
                <button type="button" onClick={() => dich(-1)} disabled={!dich.len} className="nut nut-phu !size-8 !p-0" title="Dời việc lên trong nhóm" aria-label="Dời việc lên">
                  <ArrowUp className="size-4" aria-hidden /></button>
                <button type="button" onClick={() => dich(1)} disabled={!dich.xuong} className="nut nut-phu !size-8 !p-0" title="Dời việc xuống trong nhóm" aria-label="Dời việc xuống">
                  <ArrowDown className="size-4" aria-hidden /></button></>}
              <button onClick={() => xoa(v)} className="ml-auto flex items-center gap-1 text-xs font-semibold text-rose-600 hover:underline"><Trash2 className="size-3.5" aria-hidden />Xoá việc</button>
            </div>)}
        </div>
      )}
    </li>
  );
}

// the: thẻ (khi xem được chứng từ) — sửa báo giá từ việc. ngayLap: thẻ Sản xuất / Lắp đặt — nhóm giai đoạn hiện hạn cột (ngày lắp − số ngày trước lắp)
export default function KhoiViec({ id, duocSua, nguoiDs, doiNguoi, giaiDoan = [], buocId, moduleId, congTyId, khuVucId, phuTrachId, lanTai, the, ngayLap, truong, viecDau }) {   // truong: giá trị trường tự thêm của thẻ (291 — lấy phân loại)
  const { toi, laQuanTriHst } = useAuth();
  const toiId = toi?.nhan_vien?.id;
  const [lyDoXoa, setLyDoXoa] = useState('');
  const [boMo, setBoMo] = useState(false);   // hộp Bộ nhiệm vụ (235)
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [moi, setMoi] = useState('');
  const [dang, setDang] = useState(false);
  const [xoa, setXoa] = useState(null);
  const [thieu, setThieu] = useState(0);   // việc mẫu (140, 235) của bộ hiện tại còn thiếu
  const [kieu, setKieu] = useState('giai_doan');
  const [moNhom, setMoNhom] = useState({});   // `${kieu}:${khoa}` → người dùng đã tự mở / đóng nhóm
  const [moViec, setMoViec] = useState({});   // id việc → đang mở chi tiết
  const [xongHet, setXongHet] = useState(null);   // { ten, ds: việc chưa xong của nhóm }
  const [keo, setKeo] = useState(null);   // id việc đang kéo (240)
  const [form, setForm] = useState(null); // việc đang mở hộp điền form (242)

  const [dsBo, setDsBo] = useState([]);   // bộ mẫu của module (236)
  const [daGan, setDaGan] = useState([]); // id bộ đã gắn vào thẻ
  const tai = () => Promise.all([api.get(`/ban-ghi/${id}/viec`).then((r) => setDs(r.data)).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); }),
    api.get(`/ban-ghi/${id}/viec-mau-thieu`).then((r) => setThieu(r.data.thieu)).catch(() => setThieu(0)),
    api.get(`/ban-ghi/${id}/viec-bo`).then((r) => setDaGan(r.data)).catch(() => setDaGan([])),
    moduleId && api.get('/cai-dat-module/viec-bo', { params: { module_id: moduleId } }).then((r) => setDsBo(r.data)).catch(() => setDsBo([]))]);
  useEffect(() => { setDs(null); setLoi(''); setThieu(0); setMoNhom({}); setMoViec(viecDau ? { [viecDau]: true } : {}); tai(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps
  // trang dự án trỏ tới một việc: việc mở sẵn (nhóm chứa nó tự mở theo moViec), cuộn tới giữa và tô viền vài giây — một lần khi tải xong
  const [nhay, setNhay] = useState(viecDau);
  useEffect(() => {
    if (!ds || !nhay) return undefined;
    // ngăn thẻ còn nạp thêm khối phía trên (cảnh báo, thanh tiến độ) làm việc trôi xuống → cuộn lại vài lần tới khi bố cục đứng yên
    const cuon = () => document.querySelector(`[data-viec="${nhay}"]`)?.scrollIntoView({ block: 'start' });   // việc mở sẵn chi tiết nên dài: đưa tên việc lên đầu, chừa thanh tab (scroll-mt)
    const ts = [200, 800, 1600, 2600].map((ms) => setTimeout(cuon, ms));
    ts.push(setTimeout(() => setNhay(null), 5000));
    return () => ts.forEach(clearTimeout);
  }, [ds, nhay]);
  // hộp việc chặn ở ngăn thẻ vừa tích xong việc → tải lại, giữ nhóm / việc đang mở
  useEffect(() => { if (lanTai) tai(); }, [lanTai]); // eslint-disable-line react-hooks/exhaustive-deps
  // 291: phân loại của thẻ (giá trị trường "Phân loại") — chỉ tải định nghĩa trường khi module có bộ theo loại
  const [plId, setPlId] = useState(null);
  const coBoLoai = dsBo.some((x) => x.phan_loai);
  useEffect(() => {
    if (coBoLoai && moduleId) api.get('/cai-dat-module/truong', { params: { module_id: moduleId } })
      .then((r) => setPlId(r.data.find((f) => f.ten === 'Phân loại')?.id || null)).catch(() => {});
  }, [coBoLoai, moduleId]);
  const phanLoai = (plId && truong?.[plId]) || '';

  async function goi(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  // giao người làm / giám sát / cùng làm → người đó vào "người tham gia" của thẻ: báo thẻ tải lại.
  // Tích xong bị chặn (thường do thiếu minh chứng) → mở chi tiết việc để thêm tệp / kết quả.
  const luu = async (v, body) => {
    const ok = await goi(() => api.patch(`/ban-ghi/${id}/viec/${v.id}`, body));
    if (ok && (body.nguoi_lam_id || body.giam_sat_id || body.nguoi_cung)) doiNguoi?.();
    if (!ok && body.xong) setMoViec((x) => ({ ...x, [v.id]: true }));
  };
  // tích xong lần lượt; hỏng giữa chừng vẫn tải lại để thấy việc nào đã xong
  const lamXongHet = (dsViec) => goi(async () => {
    try { for (const v of dsViec) await api.patch(`/ban-ghi/${id}/viec/${v.id}`, { xong: true }); } catch (e) { await tai(); throw e; }
  });
  // 240: xếp lại trong một nhóm giai đoạn — gửi cả thứ tự của nhóm
  const xep = (dsNhom, tu, den) => {
    const ids = dsNhom.map((v) => v.id);
    const a = ids.indexOf(tu);
    if (a < 0 || den < 0 || den >= ids.length || a === den) return;
    ids.splice(a, 1); ids.splice(den, 0, tu);
    goi(() => api.put(`/ban-ghi/${id}/viec-thu-tu`, { ids }));
  };
  const nhomHt = giaiDoan.find((b) => b.id === buocId)?.nhom;
  const loaiHt = nhomHt === 'lead' ? 'lead' : nhomHt === 'deal' || nhomHt === 'khach' ? 'deal' : 'chung';
  const boDung = dsBo.filter((x) => daGan.includes(x.id));
  // 237: chỉ bộ cùng chỗ hoặc rộng hơn chỗ của thẻ (dùng chung / công ty / khu vực)
  const hopCho = (x) => (!x.cong_ty_id || (x.cong_ty_id === congTyId && (!x.khu_vuc_id || x.khu_vuc_id === khuVucId)))
    && (!x.phan_loai || x.phan_loai === phanLoai);   // 291: bộ theo phân loại chỉ gắn vào thẻ cùng loại
  const boChua = dsBo.filter((x) => x.loai === loaiHt && hopCho(x) && !daGan.includes(x.id));
  const xong = ds?.filter((v) => v.xong).length || 0;
  const soQuaHan = ds?.filter(quaHan).length || 0;
  const nhom = ds?.length && kieu !== 'lich' ? chiaNhom(ds, kieu, giaiDoan, buocId) : [];
  const coXep = duocSua && !dang && kieu === 'giai_doan';

  return (
    <div className="the space-y-4 p-5">
      <div className="flex items-center gap-2">
        <h3 className={clsx(tieuDe, 'min-w-0 flex-1 [&>span>svg]:!text-current')}><span className="flex size-8 shrink-0 items-center justify-center rounded-full bg-accent-50 text-accent-600" aria-hidden><ListChecks className="size-4" /></span>Việc{ds?.length ? ` (${xong}/${ds.length})` : ''}
          {dang && <Loader2 className="size-3.5 animate-spin text-accent-600" aria-hidden />}</h3>
        {moduleId && (
          <button onClick={() => setBoMo(true)} className="nut nut-phu !h-9 shrink-0 !px-2.5 text-[13px]" title="Bộ nhiệm vụ — việc tự có khi thẻ vào giai đoạn">
            <Settings2 className="size-4" aria-hidden /><span className="max-sm:sr-only">Bộ nhiệm vụ</span></button>)}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="text-center text-[13px] text-slate-500">Chưa có việc nào.{duocSua && ' Thêm việc cần làm cho thẻ này ở dưới.'}</p>
      ) : (<>
        <div>
          <div className="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 text-xs text-slate-500">
            <span><b className="so text-[13px] text-slate-900">{phanTram(xong, ds.length)}%</b> hoàn thành</span>
            {soQuaHan > 0
              ? <span className="flex items-center gap-1 font-semibold text-rose-600"><AlertTriangle className="size-3.5" aria-hidden />{soQuaHan} việc quá hạn</span>
              : <span>Không có việc quá hạn</span>}
          </div>
          <ThanhTienDo xong={xong} tong={ds.length} nhan="Tiến độ việc của thẻ" lop="mt-1.5" />
        </div>
        <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="group" aria-label="Kiểu xem việc">
          {KIEU.map(([k, t]) => (
            <button key={k} onClick={() => setKieu(k)} aria-pressed={kieu === k}
              className={clsx('h-9 shrink-0 whitespace-nowrap rounded-lg px-3 text-[13px] font-semibold transition', kieu === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
        </div>
        {kieu === 'lich' ? (
          // bấm một việc trên lịch → về kiểu Giai đoạn, mở sẵn việc đó
          <LichThang donVi="việc" goiY=" — xem ở kiểu Giai đoạn" tenBuoc={TRANG_LICH}
            ds={ds.map((v) => ({ id: v.id, tieu_de: v.tieu_de, han_chot: v.han, buoc_id: v.xong ? 'xong' : quaHan(v) ? 'qua' : 'mo' }))}
            onMo={(vid) => { setKieu('giai_doan'); setMoViec((x) => ({ ...x, [vid]: true })); }} />
        ) : (
          <div className="space-y-2">
            {nhom.map((n) => {
              const con = n.ds.filter((v) => !v.xong);
              const khoa = `${kieu}:${n.khoa}`;
              // mặc định: đóng nhóm đã xong hết, trừ giai đoạn đang đứng và nhóm có việc đang mở chi tiết (vừa tích xong việc đang sửa thì không bị giấu)
              const mo = moNhom[khoa] ?? (n.hienTai || con.length > 0 || n.ds.some((v) => moViec[v.id]));
              const trongNhom = keo && n.ds.some((v) => v.id === keo);
              const hanCot = kieu === 'giai_doan' && ngayLap && n.soNgay != null ? congNgay(ngayLap, -n.soNgay) : null;
              return (
                <section key={khoa} className="rounded-lg border border-slate-200">
                  <div className="flex items-center gap-2 px-3 py-1.5">
                    <button onClick={() => setMoNhom((x) => ({ ...x, [khoa]: !mo }))} aria-expanded={mo} className="flex min-h-9 min-w-0 flex-1 items-center gap-2 text-left">
                      <ChevronDown className={clsx('size-4 shrink-0 text-slate-500 transition', !mo && '-rotate-90')} aria-hidden />
                      <span className={clsx('min-w-0 truncate text-[13px] font-semibold', n.khoa === 'qua' && kieu === 'han' && 'text-rose-600')}>{n.ten}</span>
                      {n.hienTai && <Nhan mau="lam">Đang ở</Nhan>}
                      {hanCot && <span title={`Hạn cột = ngày lắp ${ngayVN(ngayLap)} − ${n.soNgay} ngày`}
                        className={clsx('so shrink-0 text-xs', con.length && hanCot < homNay() ? 'font-semibold text-rose-600' : 'text-slate-500')}>hạn cột {ngayVN(hanCot).slice(0, 5)}</span>}
                      <span className="so shrink-0 text-xs text-slate-500">{n.ds.length - con.length}/{n.ds.length}</span>
                    </button>
                    <ThanhTienDo xong={n.ds.length - con.length} tong={n.ds.length} nhan={`Tiến độ nhóm ${n.ten}`} lop="w-14 shrink-0 max-sm:hidden" />
                    {duocSua && con.length > 0 && (
                      <button onClick={() => setXongHet({ ten: n.ten, ds: con })} disabled={dang} title={`Đánh dấu xong hết nhóm ${n.ten}`} className="nut nut-phu !h-9 shrink-0 !px-2.5 text-xs">
                        <CheckCheck className="size-4" aria-hidden /><span className="max-sm:sr-only">Xong hết</span></button>
                    )}
                  </div>
                  {mo && (
                    <ul className="divide-y divide-slate-100 border-t border-slate-100 px-3">
                      {n.ds.map((v, i) => {
                        const dich = coXep && n.ds.length > 1 ? Object.assign((h) => xep(n.ds, v.id, i + h), { len: i > 0, xuong: i < n.ds.length - 1 }) : null;
                        const keoV = coXep && n.ds.length > 1 ? {
                          dangKeo: keo === v.id,
                          batDau: (e) => { setKeo(v.id); e.dataTransfer.effectAllowed = 'move'; e.dataTransfer.setData('text/plain', v.id); },
                          qua: (e) => { if (trongNhom) e.preventDefault(); },
                          tha: (e) => { e.preventDefault(); if (trongNhom) xep(n.ds, keo, i); setKeo(null); },
                          xong: () => setKeo(null),
                        } : null;
                        return <Viec key={v.id} id={id} v={v} duocSua={duocSua && !dang} quyenSua={duocSua} nguoiDs={nguoiDs} toiId={toiId} phuTrachId={phuTrachId} luu={luu} xoa={setXoa}
                          mo={!!moViec[v.id]} doiMo={() => setMoViec((x) => ({ ...x, [v.id]: !x[v.id] }))} taiLai={tai} dich={dich} keo={keoV} moForm={setForm} doiThe={doiNguoi} the={the} hanCot={hanCot} nhay={nhay === v.id} />;
                      })}
                    </ul>
                  )}
                </section>
              );
            })}
          </div>
        )}
      </>)}
      {(boDung.length > 0 || (duocSua && boChua.length > 0)) && (
        <div className="flex flex-wrap items-center gap-2 text-xs text-slate-500">
          {boDung.length > 0 && <span className="min-w-0 flex-1">Bộ mẫu đang dùng: <b className="font-semibold text-slate-700">{boDung.map((x) => x.ten).join(', ')}</b></span>}
          {duocSua && boChua.length > 0 && (
            <label className="relative ml-auto"><span className="sr-only">Gắn thêm bộ mẫu</span>
              <select value="" disabled={dang} onChange={(e) => e.target.value && goi(() => api.post(`/ban-ghi/${id}/viec-bo`, { bo_id: e.target.value })).then((ok) => ok && doiNguoi?.())}
                className="o-nhap !h-9 text-[13px]">
                <option value="">+ Gắn thêm bộ mẫu…</option>
                {boChua.map((x) => <option key={x.id} value={x.id}>{x.ten}{x.mac_dinh ? ' (tự động)' : ''}</option>)}</select></label>)}
        </div>)}
      {duocSua && thieu > 0 && (
        <button onClick={() => goi(() => api.post(`/ban-ghi/${id}/viec-mau-thieu`)).then((ok) => ok && doiNguoi?.())} disabled={dang} className="nut nut-phu !h-9 w-full text-[13px]">
          <CopyPlus className="size-4" aria-hidden />Bù việc còn thiếu ({thieu}) theo bộ nhiệm vụ</button>
      )}
      {duocSua && (
        <form onSubmit={async (e) => { e.preventDefault(); if (moi.trim() && await goi(() => api.post(`/ban-ghi/${id}/viec`, { tieu_de: moi }))) setMoi(''); }} className="flex gap-2">
          <input value={moi} onChange={(e) => setMoi(e.target.value)} maxLength={300} placeholder="Thêm việc, vd: Đo đạc tại nhà" aria-label="Tên việc mới" className="o-nhap !h-9 flex-1 text-[13px]" />
          <button disabled={dang || !moi.trim()} className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Thêm</button>
        </form>
      )}
      {xoa && (
        <HopThoai tieuDe="Xoá việc?" moTa={xoa.tieu_de} dong={() => { setXoa(null); setLyDoXoa(''); }}
          chan={<><button onClick={() => { setXoa(null); setLyDoXoa(''); }} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => {
              // việc bắt buộc: lý do ghi thành bình luận trên thẻ (dòng thời gian) trước khi xoá — route xoá việc không lưu lý do
              const ok = await goi(async () => {
                if (xoa.chan_chuyen) await api.post(`/ban-ghi/${id}/binh-luan`, { noi_dung: `Xoá việc bắt buộc "${xoa.tieu_de}": ${lyDoXoa.trim()}`.slice(0, 5000) });
                await api.delete(`/ban-ghi/${id}/viec/${xoa.id}`);
              });
              if (ok) { setXoa(null); setLyDoXoa(''); } }}
              disabled={dang || (xoa.chan_chuyen && lyDoXoa.trim().length < 10)} className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Việc và checklist của nó bị xoá, không khôi phục được.{xoa.so_tep > 0 && ' Tệp minh chứng vẫn ở tab Tài liệu.'}</p>
          {xoa.chan_chuyen && (
            <div className="mt-2 space-y-2 text-[13px]">
              <p className="rounded-lg bg-amber-50 p-2 font-semibold text-amber-800">Việc này bắt buộc để qua giai đoạn "{giaiDoan.find((b) => b.id === buocId)?.ten || 'hiện tại'}". Xoá xong vẫn không chuyển được giai đoạn — hệ thống sẽ đòi tạo lại việc này, phiếu / tệp đã điền sẽ mất.</p>
              <label className="block"><span className="nhan-truong">Lý do xoá (ít nhất 10 ký tự, ghi vào bình luận của thẻ)</span>
                <textarea value={lyDoXoa} onChange={(e) => setLyDoXoa(e.target.value)} rows={2} maxLength={500} className="o-nhap w-full" /></label>
            </div>
          )}
        </HopThoai>
      )}
      {boMo && (
        <HopThoai tieuDe="Bộ nhiệm vụ" rong="max-w-3xl" dong={() => { setBoMo(false); tai(); }}
          moTa={laQuanTriHst() ? 'Sửa ở đây áp cho mọi thẻ của mục này từ nay; thẻ đang có bấm "Bù việc còn thiếu".' : 'Chỉ quản trị hệ sinh thái sửa được bộ nhiệm vụ.'}
          chan={<button onClick={() => { setBoMo(false); tai(); }} className="nut nut-chinh">Xong</button>}>
          <TabViecMau module={{ id: moduleId }} sua={laQuanTriHst()} choDau={{ cong_ty_id: congTyId, khu_vuc_id: khuVucId, phan_loai: phanLoai }}
            boDau={['deal', 'khach'].includes(giaiDoan.find((b) => b.id === buocId)?.nhom) ? 'deal' : 'lead'} />
        </HopThoai>
      )}
      {form && <HopForm id={id} v={form} duocSua={duocSua} dong={() => setForm(null)} daLuu={tai} />}
      {xongHet && (
        <HopThoai tieuDe={`Đánh dấu xong ${xongHet.ds.length} việc?`} moTa={`Nhóm: ${xongHet.ten}`} dong={() => setXongHet(null)}
          chan={<><button onClick={() => setXongHet(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { await lamXongHet(xongHet.ds); setXongHet(null); }} disabled={dang} className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CheckCheck className="size-4" aria-hidden />}Đánh dấu xong hết</button></>}>
          <ul className="list-disc space-y-1 pl-5 text-[13px] text-slate-700">
            {xongHet.ds.map((v) => <li key={v.id}>{v.tieu_de}</li>)}
          </ul>
          <p className="mt-3 text-[13px] text-slate-500">Các việc này được ghi là do bạn làm xong hôm nay. Muốn bỏ thì bỏ tích từng việc.
            {xongHet.ds.some((v) => v.can_minh_chung) && ' Việc cần minh chứng mà chưa có tệp hoặc ghi chú kết quả sẽ dừng lại ở việc đó.'}</p>
        </HopThoai>
      )}
    </div>
  );
}
