/**
 * Nhập báo giá từ Excel (QLCV1 ExcelQuotationImport): đọc .xlsx / .xls / .csv ngay trong trình duyệt, chọn sheet + dòng tiêu đề,
 * ánh xạ cột (tự đoán theo tiêu đề), xem trước, rồi ghi vào dòng hàng của thẻ (PUT /chung-tu/ban-ghi/:id/dong — giữ hoặc thay dòng cũ).
 * File gốc lưu thành tệp của thẻ (tab Tài liệu, ghi chú "Báo giá Excel gốc") để mở lại. taoBaoGia: tick sẵn "Tạo báo giá nháp".
 * Thư viện xlsx nạp động khi chọn file (không làm nặng trang).
 */
import { useMemo, useState } from 'react';
import { FileSpreadsheet, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { tienVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { taiTepThe } from './KhoiTep';

const COT = [['ten', 'Tên hàng *'], ['don_vi', 'ĐVT'], ['so_luong', 'Số lượng *'], ['don_gia', 'Đơn giá'], ['chiet_khau', 'Chiết khấu'], ['thanh_tien', 'Thành tiền']];
// như QLCV1: đoán cột theo chữ trong tiêu đề (bỏ dấu, chữ thường); thứ tự quan trọng — "đơn giá" trước "giá"
const DOAN = {
  ten: /(ten (hang|san pham|vat tu|hang muc)|hang muc|san pham|noi dung|dien giai|mo ta|^ten$|ten)/,
  don_vi: /(dvt|don vi)/,
  so_luong: /(so luong|khoi luong|^sl$|^kl$|sl\b)/,
  don_gia: /(don gia|gia ban|^gia$)/,
  chiet_khau: /(chiet khau|^ck\b|giam gia)/,
  thanh_tien: /(thanh tien|tong tien|thanh gia|^tong$)/,
};
const TOI_DA = 200;   // khớp giới hạn PUT dòng hàng
let XL = null;        // thư viện xlsx, nạp lần đầu chọn file
const boDau = (x) => String(x ?? '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase().trim();
// số kiểu VN "1.200.000" / "1,5" / "12 000" hoặc số thật từ Excel
const so = (v) => {
  if (typeof v === 'number') return v;
  let s = String(v ?? '').replace(/[^\d.,-]/g, '');
  if (!s) return null;
  if (/^-?\d{1,3}([.,]\d{3})+$/.test(s)) s = s.replace(/[.,]/g, '');
  else s = s.replace(/\.(?=.*[.,])/g, '').replace(',', '.');
  const n = Number(s);
  return Number.isFinite(n) ? n : null;
};

/** Dòng tiêu đề = dòng đầu tiên (trong 15 dòng) khớp ≥ 2 cột đoán được; không có thì dòng 1. */
function timDongTieuDe(hang) {
  for (let i = 0; i < Math.min(hang.length, 15); i++) {
    const khop = Object.values(DOAN).filter((re) => (hang[i] || []).some((o) => re.test(boDau(o)))).length;
    if (khop >= 2) return i;
  }
  return 0;
}
function doanCot(tieuDe) {
  const dung = new Set();
  return Object.fromEntries(COT.map(([k]) => {
    const i = tieuDe.findIndex((o, j) => !dung.has(j) && DOAN[k].test(boDau(o)));
    if (i >= 0) dung.add(i);
    return [k, i >= 0 ? String(i) : ''];
  }));
}

export default function HopNhapExcel({ theId, taoBaoGia = false, dong, xong }) {
  const [tep, setTep] = useState(null);
  const [sach, setSach] = useState(null);   // workbook của xlsx
  const [sheet, setSheet] = useState('');
  const [dongTd, setDongTd] = useState(0);
  const [cot, setCot] = useState({});
  const [thay, setThay] = useState(false);
  const [baoGia, setBaoGia] = useState(taoBaoGia);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [doc, setDoc] = useState(false);

  const hang = useMemo(() => {
    if (!sach || !sheet) return [];
    return XL.utils.sheet_to_json(sach.Sheets[sheet], { header: 1, raw: true, defval: '', blankrows: false });
  }, [sach, sheet]);
  const tieuDe = hang[dongTd] || [];
  const dsDong = useMemo(() => {
    const lay = (r, k) => (cot[k] === '' || cot[k] == null ? null : r[Number(cot[k])]);
    return hang.slice(dongTd + 1).map((r) => {
      const ten = String(lay(r, 'ten') ?? '').trim();
      const sl = so(lay(r, 'so_luong'));
      let dg = so(lay(r, 'don_gia'));
      const tt = so(lay(r, 'thanh_tien'));
      if (dg == null && tt != null && sl) dg = Math.round(tt / sl);
      let ck = so(lay(r, 'chiet_khau')) || 0;
      if (ck > 0 && ck < 1) ck *= 100;                                   // ô định dạng % trong Excel trả 0.1
      else if (ck > 100 && sl && dg) ck = Math.min(100, (ck / (sl * dg)) * 100);   // chiết khấu ghi bằng tiền
      return { ten: ten.slice(0, 255), don_vi: String(lay(r, 'don_vi') ?? '').trim().slice(0, 30) || null, so_luong: sl, don_gia: dg ?? 0,
        chiet_khau: Math.round(Math.max(0, ck) * 100) / 100 };
    }).filter((d) => d.ten && d.so_luong > 0 && !/^(tong|cong|thue|vat)\b/.test(boDau(d.ten)));   // bỏ dòng trống / dòng tổng cuối bảng
  }, [hang, dongTd, cot]);

  async function chonTep(f) {
    setLoi(''); setTep(f); setSach(null); setDoc(true);
    try {
      if (!XL) XL = await import('xlsx');
      const wb = XL.read(await f.arrayBuffer(), { type: 'array' });
      const s = wb.SheetNames[0];
      const h = XL.utils.sheet_to_json(wb.Sheets[s], { header: 1, raw: true, defval: '', blankrows: false });
      const i = timDongTieuDe(h);
      setSach(wb); setSheet(s); setDongTd(i); setCot(doanCot(h[i] || []));
    } catch { setLoi(`Không đọc được "${f.name}". Chọn file .xlsx, .xls hoặc .csv.`); setTep(null); } finally { setDoc(false); }
  }
  function doiSheet(s) {
    const h = XL.utils.sheet_to_json(sach.Sheets[s], { header: 1, raw: true, defval: '', blankrows: false });
    const i = timDongTieuDe(h);
    setSheet(s); setDongTd(i); setCot(doanCot(h[i] || []));
  }

  async function nhap() {
    setLoi(''); setDang(true);
    try {
      let cu = [];
      if (!thay) {
        const { data } = await api.get(`/chung-tu/ban-ghi/${theId}/dong`);
        cu = data.dong.map((d) => ({ hang_hoa_id: d.hang_hoa_id || null, ten: d.ten?.trim() || null, mo_ta: d.mo_ta?.trim() || null,
          don_vi: d.don_vi?.trim() || null, so_luong: Number(d.so_luong), don_gia: d.don_gia == null ? null : Number(d.don_gia),
          chiet_khau: Number(d.chiet_khau) || 0, thue: Number(d.thue) || 0 }));
      }
      const ds = [...cu, ...dsDong.map((d) => ({ ...d, thue: 0 }))];
      if (ds.length > TOI_DA) throw new Error(`Tối đa ${TOI_DA} dòng hàng (đang có ${ds.length}). Chọn "Thay dòng hàng hiện có" hoặc bớt dòng trong file.`);
      await api.put(`/chung-tu/ban-ghi/${theId}/dong`, { ds });
      // file gốc: lỗi tải lên không làm hỏng dòng hàng đã lưu, chỉ báo
      const loiTep = await taiTepThe(theId, tep, { nhom: 'khac', ghi_chu: 'Báo giá Excel gốc' });
      if (baoGia) await api.post(`/chung-tu/ban-ghi/${theId}/bao-gia`, {});
      xong({ so: dsDong.length, loiTep, baoGia });
    } catch (e) { setLoi(e.response ? loiCua(e) : e.message); setDang(false); }
  }

  const o = 'o-nhap !h-9 text-[13px]';
  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe="Nhập báo giá từ Excel" rong="max-w-3xl" dong={dong}
        moTa="Đọc bảng hàng trong file, ghép cột rồi đổ vào dòng hàng của thẻ. File gốc lưu ở tab Tài liệu để mở lại."
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={nhap} disabled={dang || !dsDong.length || cot.ten === '' || cot.so_luong === ''} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <FileSpreadsheet className="size-4" aria-hidden />}
            Nhập {dsDong.length || ''} dòng</button></>}>
        <div className="space-y-4">
          <BaoLoi>{loi}</BaoLoi>
          <label className="block"><span className="nhan-truong">File báo giá (.xlsx, .xls, .csv) *</span>
            <input type="file" accept=".xlsx,.xls,.csv" disabled={dang} onChange={(e) => e.target.files[0] && chonTep(e.target.files[0])}
              className="block w-full text-[13px] text-slate-600 file:mr-3 file:h-10 file:rounded file:border-0 file:bg-slate-100 file:px-4 file:font-semibold file:text-navy-900 hover:file:bg-slate-200" /></label>
          {doc && <div className="h-24 animate-pulse rounded-lg bg-slate-100" />}
          {sach && (
            <>
              <div className="grid gap-3 sm:grid-cols-2">
                <label className="block"><span className="nhan-truong">Sheet</span>
                  <select value={sheet} onChange={(e) => doiSheet(e.target.value)} className={o}>
                    {sach.SheetNames.map((s) => <option key={s} value={s}>{s}</option>)}</select></label>
                <label className="block"><span className="nhan-truong">Dòng tiêu đề (số dòng trong sheet)</span>
                  <input type="number" min="1" max={Math.max(1, hang.length)} value={dongTd + 1} className={`${o} so`}
                    onChange={(e) => { const i = Math.max(0, Math.min(hang.length - 1, Number(e.target.value) - 1 || 0)); setDongTd(i); setCot(doanCot(hang[i] || [])); }} /></label>
              </div>
              <fieldset>
                <legend className="nhan-truong">Ghép cột (đã tự đoán theo tiêu đề — sửa nếu sai)</legend>
                <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
                  {COT.map(([k, t]) => (
                    <label key={k} className="block"><span className="text-xs text-slate-500">{t}</span>
                      <select value={cot[k] ?? ''} onChange={(e) => setCot((x) => ({ ...x, [k]: e.target.value }))} className={o}>
                        <option value="">— Không có —</option>
                        {tieuDe.map((h, i) => <option key={i} value={String(i)}>{String(h).trim() || `Cột ${i + 1}`}</option>)}</select></label>))}
                </div>
                <p className="mt-1 text-xs text-slate-500">Không có cột đơn giá thì lấy thành tiền ÷ số lượng. Dòng thiếu tên / số lượng và dòng "Tổng cộng" được bỏ qua.</p>
              </fieldset>
              <div>
                <p className="mb-1 text-[13px] font-semibold text-slate-700">Xem trước: {dsDong.length} dòng{dsDong.length > 20 && ' (hiện 20 dòng đầu)'}</p>
                {!dsDong.length ? <p className="py-6 text-center text-[13px] text-slate-500">Chưa ra dòng hàng nào. Kiểm lại dòng tiêu đề và cột Tên hàng / Số lượng.</p> : (
                  <div className="-mx-1 overflow-x-auto">
                    <table className="w-full min-w-[520px] text-[13px]">
                      <thead className="text-left text-[11px] uppercase text-slate-500">
                        <tr><th className="px-1 py-1">Tên hàng</th><th className="px-1">ĐVT</th><th className="px-1 text-right">SL</th><th className="px-1 text-right">Đơn giá</th>
                          <th className="px-1 text-right">CK %</th><th className="px-1 text-right">Thành tiền</th></tr></thead>
                      <tbody className="divide-y divide-slate-100">
                        {dsDong.slice(0, 20).map((d, i) => (
                          <tr key={i}><td className="px-1 py-1">{d.ten}</td><td className="px-1">{d.don_vi}</td><td className="so px-1 text-right">{d.so_luong}</td>
                            <td className="so px-1 text-right">{tienVN(d.don_gia)}</td><td className="so px-1 text-right">{d.chiet_khau || ''}</td>
                            <td className="so px-1 text-right">{tienVN(Math.round(d.so_luong * d.don_gia * (100 - d.chiet_khau) / 100))}</td></tr>))}
                      </tbody>
                    </table>
                  </div>)}
              </div>
              <div className="space-y-1.5 text-[13px]">
                <label className="flex items-center gap-2"><input type="checkbox" checked={thay} onChange={(e) => setThay(e.target.checked)} className="size-4" />
                  Thay dòng hàng hiện có (bỏ trống thì thêm vào sau)</label>
                <label className="flex items-center gap-2"><input type="checkbox" checked={baoGia} onChange={(e) => setBaoGia(e.target.checked)} className="size-4" />
                  Tạo báo giá nháp từ dòng hàng sau khi nhập</label>
              </div>
            </>)}
        </div>
      </HopThoai>
    </div>
  );
}
