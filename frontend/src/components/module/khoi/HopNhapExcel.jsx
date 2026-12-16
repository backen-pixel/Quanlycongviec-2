/**
 * Nhập báo giá từ Excel (QLCV1 ExcelQuotationImport + quotationExcelParser, 250): đọc .xlsx / .xls ngay trong trình duyệt bằng
 * lib/docExcelBaoGia — nhiều bảng con có tiêu đề lặp lại, quy cách Cao/Ngang/Sâu, SL ở cột Dài, nhóm I/II/III, CK nhóm / CK tiền,
 * hàng tặng, khách / phụ trách đầu file, cọc, ghi chú, tổng cộng. Xem trước theo nhóm rồi ghi vào dòng hàng của thẻ
 * (thành tiền khoá đúng số Excel; giữ hoặc thay dòng cũ). File gốc lưu thành tệp của thẻ (tab Tài liệu).
 * Tạo báo giá nháp: tổng file nhỏ hơn tổng các dòng thì phần chênh thành chiết khấu tổng (như QLCV1), ghi chú file chép vào báo giá.
 * Thư viện xlsx nạp động khi chọn file (không làm nặng trang).
 * Xem lại trước khi nhập: sửa được từng dòng (tên, quy cách, ĐVT, SL, đơn giá, CK, thành tiền; bỏ dòng), chiết khấu tổng, ghi chú báo giá;
 * phải tích "Đã kiểm tra thông tin báo giá" mới nhập được.
 */
import { useState } from 'react';
import clsx from 'clsx';
import { AlertTriangle, Columns2, FileSpreadsheet, Loader2, Lock, ShoppingCart, X } from 'lucide-react';
import { XemSach } from './XemExcel';
import { gopDotCoc } from '../../../lib/dotCoc';
import api, { loiCua } from '../../../lib/api';
import { tienVN } from '../../../lib/dinhDang';
import { docBaoGiaExcel, dsSheetBaoGia } from '../../../lib/docExcelBaoGia';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { taiTepThe } from './KhoiTep';
import { khoiNhom, tinhDong } from './KhoiChungTu';
import { LOAI_MUA } from './KhoiSanXuat';
import { dsCanMua } from '../../../lib/loaiMua';

const TOI_DA = 200;   // khớp giới hạn PUT dòng hàng
let XL = null;        // thư viện xlsx, nạp lần đầu chọn file

export default function HopNhapExcel({ theId, viecId, taoBaoGia = false, dong, xong }) {   // viecId (253): file gốc gắn vào việc úp báo giá
  const [tep, setTep] = useState(null);
  const [sach, setSach] = useState(null);   // workbook
  const [sheets, setSheets] = useState([]);
  const [sheet, setSheet] = useState('');
  const [kq, setKq] = useState(null);       // kết quả docBaoGiaExcel
  const [thay, setThay] = useState(true);
  const [baoGia, setBaoGia] = useState(taoBaoGia);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [doc, setDoc] = useState(false);
  const [ds, setDs] = useState([]);         // dòng đang xem lại (sửa được)
  const [ck, setCk] = useState(null);       // chiết khấu tổng người sửa; null = tự tính cho khớp tổng file
  const [ghiChu, setGhiChu] = useState('');
  const [daKiem, setDaKiem] = useState(false);
  const [canh, setCanh] = useState(false);   // xem file Excel kế bên để so sánh
  const [ghiCoc, setGhiCoc] = useState(true);   // 258: cọc trong file → đợt thanh toán của thẻ

  const docSheet = (wb, s) => {
    setSheet(s); setLoi(''); setDaKiem(false); setCk(null);
    try { const r = docBaoGiaExcel(XL, wb, s); setKq(r); setDs(r.dong.map((d) => ({ ...d }))); setGhiChu(r.ghi_chu || ''); }
    catch (e) { setKq(null); setDs([]); setLoi(e.message); }
  };
  // sửa SL / đơn giá / CK → bỏ thành tiền khoá theo Excel để tính lại; sửa thành tiền → khoá đúng số đó
  const sua = (i, k, v) => setDs((x) => x.map((d, j) => (j !== i ? d : k === 'thanh_tien'
    ? { ...d, thanh_tien_khoa: v === '' ? null : v }
    : { ...d, [k]: v, ...(['so_luong', 'don_gia', 'chiet_khau'].includes(k) && { thanh_tien_khoa: null }) })));
  const bo = (i) => setDs((x) => x.filter((_, j) => j !== i));
  async function chonTep(f) {
    setLoi(''); setTep(f); setSach(null); setKq(null); setDoc(true);
    try {
      if (!XL) XL = await import('xlsx');
      const wb = XL.read(await f.arrayBuffer(), { type: 'array', cellDates: true });
      const ds = dsSheetBaoGia(XL, wb);
      setSach(wb); setSheets(ds);
      docSheet(wb, (ds.find((x) => x.giong_bao_gia) || ds[0])?.ten);
    } catch { setLoi(`Không đọc được "${f.name}". Chọn file Excel .xlsx hoặc .xls.`); setTep(null); } finally { setDoc(false); }
  }

  const dsDong = ds;
  const canMua = dsCanMua(dsDong);   // 299: xem trước danh sách thu mua — cùng luật loai_mua_ngoai, tính lại khi sửa / bỏ dòng
  const tongDong = dsDong.reduce((a, d) => a + tinhDong(d)[0], 0);
  // QLCV1: chênh lệch với TỔNG CỘNG của file dồn vào chiết khấu tổng (chỉ khi file nhỏ hơn — không có "phụ phí" tổng); người xem lại sửa được
  //   tính trên dòng GỐC của file (kq.tong_dong) — sửa dòng lúc xem lại thì tổng đổi theo, không bị CK tổng bù mất
  const ckTuTinh = kq?.tong_excel != null && kq.tong_excel < kq.tong_dong ? Math.round(kq.tong_dong - kq.tong_excel) : 0;
  const ckTong = ck === null ? ckTuTinh : Math.max(0, Math.round(Number(ck) || 0));
  const thieu = dsDong.some((d) => !String(d.ten || '').trim() || !(Number(d.so_luong) > 0));

  async function nhap() {
    setLoi(''); setDang(true);
    try {
      let cu = [];
      if (!thay) {
        const { data } = await api.get(`/chung-tu/ban-ghi/${theId}/dong`);
        cu = data.dong.map((d) => ({ hang_hoa_id: d.hang_hoa_id || null, ten: d.ten?.trim() || null, mo_ta: d.mo_ta?.trim() || null,
          don_vi: d.don_vi?.trim() || null, so_luong: Number(d.so_luong), don_gia: d.don_gia == null ? null : Number(d.don_gia),
          chiet_khau: Number(d.chiet_khau) || 0, thue: Number(d.thue) || 0, nhom: d.nhom || null, quy_cach: d.quy_cach || null,
          he_so: Number(d.he_so) || 1, tang: !!d.tang, thanh_tien_khoa: d.thanh_tien_khoa == null ? null : Number(d.thanh_tien_khoa),
          gia_von: d.gia_von == null ? null : Number(d.gia_von) }));
      }
      const soHoac = (v) => (v === '' || v == null ? null : Number(v));
      const moi = dsDong.map((d) => ({ ten: String(d.ten).trim(), mo_ta: [d.ma && `Mã ${d.ma}`, d.mo_ta].filter(Boolean).join(' · ').slice(0, 1000) || null,
        don_vi: String(d.don_vi || '').trim() || null, so_luong: Number(d.so_luong), don_gia: soHoac(d.don_gia), chiet_khau: Number(d.chiet_khau) || 0,
        thue: Number(d.thue) || 0, nhom: d.nhom || null, quy_cach: String(d.quy_cach || '').trim() || null, he_so: Number(d.he_so) || 1, tang: !!d.tang,
        thanh_tien_khoa: d.tang ? null : soHoac(d.thanh_tien_khoa) }));
      const ds = [...cu, ...moi];
      if (ds.length > TOI_DA) throw new Error(`Tối đa ${TOI_DA} dòng hàng (đang có ${ds.length}). Chọn "Thay dòng hàng hiện có" hoặc bớt dòng trong file.`);
      await api.put(`/chung-tu/ban-ghi/${theId}/dong`, { ds });
      // file gốc: lỗi tải lên không làm hỏng dòng hàng đã lưu, chỉ báo
      const loiTep = await taiTepThe(theId, tep, { nhom: 'khac', ghi_chu: 'Báo giá Excel gốc', ...(viecId && { viec_id: viecId }) });
      if (baoGia) {
        await api.post(`/chung-tu/ban-ghi/${theId}/bao-gia`, { ghi_chu: ghiChu.trim().slice(0, 2000) || null,
          ...(thay && ckTong > 0 && { chiet_khau: ckTong, chiet_khau_kieu: 'tien' }) });
      }
      // 258: cọc trong file → đợt thanh toán (giữ đợt đã có, trùng tên bỏ qua); lỗi ở bước này không làm hỏng dòng hàng / báo giá đã lưu
      let dot = null;
      if (ghiCoc && kq.coc?.length) {
        try {
          const { data } = await api.get(`/chung-tu/ban-ghi/${theId}`);
          const g = gopDotCoc(data.dot || [], kq.coc);
          if (g.them) await api.put(`/chung-tu/ban-ghi/${theId}/dot`, { ds: g.ds });
          dot = { them: g.them };
        } catch (e) { dot = { loi: e.response ? loiCua(e) : e.message }; }
      }
      xong({ so: moi.length, loiTep, baoGia, dot });
    } catch (e) { setLoi(e.response ? loiCua(e) : e.message); setDang(false); }
  }

  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe="Nhập báo giá từ Excel" rong={canh && sach ? 'max-w-[min(98vw,120rem)]' : 'max-w-6xl'} dong={dong}
        moTa="Đọc file báo giá như QLCV1: nhiều phần I/II/III, quy cách, số lượng theo mét dài, chiết khấu nhóm, hàng tặng, tổng cộng. Thành tiền giữ đúng số trong file."
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={nhap} disabled={dang || !dsDong.length || !daKiem || thieu} className="nut nut-chinh"
            title={!daKiem ? 'Tích "Đã kiểm tra thông tin báo giá" trước' : thieu ? 'Có dòng thiếu tên hoặc số lượng' : undefined}>
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <FileSpreadsheet className="size-4" aria-hidden />}
            Nhập {dsDong.length || ''} dòng</button></>}>
        <div className={canh && sach ? 'grid gap-5 lg:grid-cols-[minmax(0,5fr)_minmax(0,6fr)]' : ''}>
        {canh && sach && (
          // bên trái: sheet đang đọc, dính khi cuộn bảng xem lại bên phải
          <div className="min-w-0 lg:sticky lg:top-0 lg:max-h-[calc(90vh-12rem)] lg:self-start lg:overflow-auto">
            <p className="mb-2 flex items-center gap-1.5 text-[13px] font-semibold text-slate-700"><FileSpreadsheet className="size-4 text-emerald-600" aria-hidden />{tep?.name}</p>
            <XemSach wb={sach} sheet={sheet} doiSheet={(s) => docSheet(sach, s)} />
          </div>)}
        <div className="min-w-0 space-y-4">
          <BaoLoi>{loi}</BaoLoi>
          <label className="block"><span className="nhan-truong">File báo giá (.xlsx, .xls) *</span>
            <input type="file" accept=".xlsx,.xls" disabled={dang} onChange={(e) => e.target.files[0] && chonTep(e.target.files[0])}
              className="block w-full text-[13px] text-slate-600 file:mr-3 file:h-10 file:rounded file:border-0 file:bg-slate-100 file:px-4 file:font-semibold file:text-navy-900 hover:file:bg-slate-200" /></label>
          {doc && <div className="h-24 animate-pulse rounded-lg bg-slate-100" />}
          {sach && <button type="button" onClick={() => setCanh((x) => !x)} aria-pressed={canh}
            className={`inline-flex h-9 items-center gap-1.5 rounded-lg border px-3 text-[13px] font-semibold transition ${canh ? 'border-emerald-300 bg-emerald-50 text-emerald-800' : 'border-slate-200 bg-white text-slate-700 hover:bg-slate-50'}`}>
            <Columns2 className="size-4" aria-hidden />{canh ? 'Ẩn file Excel' : 'Xem file Excel kế bên để so sánh'}</button>}
          {sach && sheets.length > 1 && (
            <label className="block max-w-xs"><span className="nhan-truong">Sheet</span>
              <select value={sheet} onChange={(e) => docSheet(sach, e.target.value)} className="o-nhap !h-9 text-[13px]">
                {sheets.map((s) => <option key={s.ten} value={s.ten}>{s.ten}{s.giong_bao_gia ? ' — giống báo giá' : ''}</option>)}</select></label>)}
          {kq && (
            <>
              <div className="grid gap-x-6 gap-y-1 rounded-xl bg-slate-50 p-3 text-[13px] sm:grid-cols-2">
                {kq.tieu_de && <div className="font-semibold sm:col-span-2">{kq.tieu_de}</div>}
                <div><span className="text-slate-500">Khách: </span>{kq.khach?.ten || '—'}{kq.khach?.sdt && ` · ${kq.khach.sdt}`}</div>
                <div><span className="text-slate-500">Phụ trách: </span>{kq.phu_trach || '—'}</div>
                {kq.khach?.dia_chi && <div className="sm:col-span-2"><span className="text-slate-500">Địa chỉ: </span>{kq.khach.dia_chi}</div>}
              </div>
              {kq.canh_bao?.length > 0 && (
                <ul className="space-y-1 rounded-xl border border-amber-200 bg-amber-50 p-3 text-[12.5px] text-amber-900" aria-label="Cảnh báo khi đọc file">
                  {kq.canh_bao.map((c, i) => <li key={i} className="flex gap-1.5"><AlertTriangle className="mt-0.5 size-3.5 shrink-0" aria-hidden />{c}</li>)}
                </ul>)}
              <div>
                <p className="mb-1 text-[13px] font-semibold text-slate-700">Xem trước: {dsDong.length} dòng · {(kq.nhom || []).length} nhóm</p>
                {!dsDong.length ? <p className="py-6 text-center text-[13px] text-slate-500">Không đọc ra dòng hàng nào trong sheet này.</p> : (
                  <div className="-mx-1 max-h-[50vh] overflow-auto rounded-lg border border-slate-100">
                    <table className="w-full min-w-[900px] text-[12.5px]">
                      <thead className="sticky top-0 z-10 bg-white text-left text-[11px] uppercase text-slate-500">
                        <tr><th className="px-2 py-1.5">Hàng</th><th className="w-40 px-1">Quy cách</th><th className="w-16 px-1">ĐVT</th><th className="w-20 px-1 text-right">SL</th>
                          <th className="w-28 px-1 text-right">Đơn giá</th><th className="w-16 px-1 text-right">CK %</th><th className="w-36 px-1 text-right">Thành tiền</th><th className="w-8" /></tr></thead>
                      {khoiNhom(dsDong).map((k) => (
                        <tbody key={k.dau} className="border-t border-slate-100">
                          {k.nhom && <tr className="bg-slate-50 font-bold"><td colSpan={6} className="px-2 py-1 uppercase">{k.nhom}</td>
                            <td className="so px-2 text-right">{tienVN(dsDong.slice(k.dau, k.cuoi + 1).reduce((a, d) => a + tinhDong(d)[0], 0))}</td><td /></tr>}
                          {dsDong.slice(k.dau, k.cuoi + 1).map((d, j) => {
                            const i = k.dau + j;
                            const nhan = (t) => `${t} dòng ${i + 1}`;
                            return (
                              <tr key={i} className="align-top">
                                <td className="px-1 py-1"><input value={d.ten || ''} onChange={(e) => sua(i, 'ten', e.target.value)} maxLength={300} aria-label={nhan('Tên hàng')}
                                  className={clsx('o-nhap !h-8 px-2 text-[12.5px]', !String(d.ten || '').trim() && '!border-rose-400')} />
                                  {(d.ma || d.mo_ta) && <div className="mt-0.5 px-1 text-[11px] text-slate-500">{[d.ma, d.mo_ta].filter(Boolean).join(' · ')}</div>}</td>
                                <td className="px-1 py-1"><input value={d.quy_cach || ''} onChange={(e) => sua(i, 'quy_cach', e.target.value)} maxLength={200} aria-label={nhan('Quy cách')} className="o-nhap !h-8 px-2 text-[12.5px]" /></td>
                                <td className="px-1 py-1"><input value={d.don_vi || ''} onChange={(e) => sua(i, 'don_vi', e.target.value)} maxLength={30} aria-label={nhan('Đơn vị')} className="o-nhap !h-8 px-2 text-[12.5px]" /></td>
                                <td className="px-1 py-1"><input type="number" min="0" step="any" value={d.so_luong ?? ''} onChange={(e) => sua(i, 'so_luong', e.target.value)} aria-label={nhan('Số lượng')}
                                  className={clsx('o-nhap !h-8 px-2 text-[12.5px] so text-right', !(Number(d.so_luong) > 0) && '!border-rose-400')} />
                                  {Number(d.he_so || 1) !== 1 && <div className="mt-0.5 text-right text-[10.5px] text-slate-500">× {d.he_so}</div>}</td>
                                <td className="px-1 py-1"><input type="number" min="0" step="any" value={d.don_gia ?? ''} onChange={(e) => sua(i, 'don_gia', e.target.value)} aria-label={nhan('Đơn giá')} className="o-nhap !h-8 px-2 text-[12.5px] so text-right" /></td>
                                <td className="px-1 py-1"><input type="number" min="0" max="100" step="any" value={d.chiet_khau || ''} onChange={(e) => sua(i, 'chiet_khau', e.target.value)} aria-label={nhan('Chiết khấu %')} className="o-nhap !h-8 px-2 text-[12.5px] so text-right" /></td>
                                <td className="px-1 py-1">{d.tang ? <div className="px-2 py-1.5 text-right font-semibold text-emerald-700">Tặng</div> : (
                                  <div className="flex items-center gap-1">
                                    <input type="number" min="0" step="1" value={d.thanh_tien_khoa ?? tinhDong(d)[0]} onChange={(e) => sua(i, 'thanh_tien', e.target.value)} aria-label={nhan('Thành tiền')}
                                      className="o-nhap !h-8 px-2 text-[12.5px] so text-right font-semibold" />
                                    {d.thanh_tien_khoa != null && <button type="button" onClick={() => sua(i, 'thanh_tien', '')} className="shrink-0 rounded p-0.5 text-amber-600 hover:bg-amber-50"
                                      title="Thành tiền đang giữ đúng số nhập — bấm để tính lại theo SL × đơn giá" aria-label={nhan('Bỏ khoá thành tiền')}><Lock className="size-3.5" /></button>}
                                  </div>)}</td>
                                <td className="py-1"><button type="button" onClick={() => bo(i)} className="flex size-8 items-center justify-center rounded text-slate-400 hover:bg-rose-50 hover:text-rose-600"
                                  title="Bỏ dòng này" aria-label={nhan('Bỏ')}><X className="size-4" /></button></td>
                              </tr>);
                          })}
                        </tbody>))}
                    </table>
                  </div>)}
              </div>
              <dl className="ml-auto grid max-w-sm grid-cols-2 items-center gap-x-4 gap-y-0.5 text-[13px]">
                <dt className="text-slate-500">Tổng các dòng</dt><dd className="so text-right">{tienVN(tongDong)}</dd>
                {baoGia && thay && <><dt className="text-slate-500"><label htmlFor="ck-tong-excel">Chiết khấu tổng (đ)</label></dt>
                  <dd><input id="ck-tong-excel" type="number" min="0" step="1" value={ck ?? ckTuTinh} onChange={(e) => setCk(e.target.value)}
                    className="o-nhap so !h-8 text-right text-[12.5px]" title="Tự tính cho khớp tổng file; sửa được" /></dd>
                  <dt className="font-semibold">Tổng báo giá (trước thuế)</dt><dd className="so text-right font-bold">{tienVN(tongDong - ckTong)}</dd></>}
                {kq.tong_excel != null && <><dt className="text-slate-500">Tổng cộng trong file</dt><dd className="so text-right font-semibold">{tienVN(kq.tong_excel)}</dd>
                  <dt className="text-slate-500">Chênh lệch</dt>
                  <dd className={clsx('so text-right font-semibold', Math.abs(kq.tong_excel - tongDong) > 1 ? 'text-amber-700' : 'text-emerald-700')}>
                    {Math.abs(kq.tong_excel - tongDong) <= 1 ? 'Khớp' : tienVN(kq.tong_excel - tongDong)}</dd></>}
              </dl>
              {kq.coc?.length > 0 && (
                <div className="rounded-xl border border-sky-200 bg-sky-50/60 p-3 text-[13px]">
                  <label className="flex items-center gap-2 font-semibold text-sky-900">
                    <input type="checkbox" checked={ghiCoc} onChange={(e) => setGhiCoc(e.target.checked)} className="size-4" />
                    Ghi cọc trong file thành đợt thanh toán của thẻ</label>
                  <ul className="mt-1.5 space-y-0.5 pl-6 text-[12.5px] text-slate-700">
                    {kq.coc.map((c, i) => <li key={i} className="flex justify-between gap-3"><span>{c.ten}{c.da_nhan ? <span className="ml-1 text-emerald-700">· đã nhận</span> : c.da_nhan === false ? <span className="ml-1 text-amber-700">· chưa nhận</span> : ''}</span>
                      <span className="so font-semibold">{tienVN(c.so_tien)}</span></li>)}
                  </ul>
                  <p className="mt-1.5 pl-6 text-[11.5px] text-slate-500">Đợt đã có giữ nguyên, trùng tên thì bỏ qua. Tiền đã nhận ghi thật khi lập hoá đơn (Ghi khoản thu vào đợt).</p>
                </div>)}
              {canMua.length > 0 && (
                <div className="rounded-xl border border-violet-200 bg-violet-50/50 p-3 text-[13px]" aria-label="Danh sách thu mua">
                  <p className="flex flex-wrap items-center gap-2 font-semibold text-violet-900"><ShoppingCart className="size-4" aria-hidden />Danh sách thu mua · {canMua.length} món
                    <span className="font-normal text-slate-600">{Object.entries(canMua.reduce((m, d) => ({ ...m, [d.loai]: (m[d.loai] || 0) + 1 }), {}))
                      .map(([k, n]) => `${LOAI_MUA[k]} ${n}`).join(' · ')}</span></p>
                  <ul className="mt-1.5 max-h-48 space-y-0.5 overflow-y-auto pl-6 text-[12.5px] text-slate-700">
                    {canMua.map((d) => (
                      <li key={d.i} className="flex items-baseline gap-2">
                        <span className="w-16 shrink-0 text-[11px] font-semibold text-violet-700">{LOAI_MUA[d.loai]}</span>
                        <span className="min-w-0 flex-1 truncate">{d.ten}{d.quy_cach && <span className="text-slate-500"> · {d.quy_cach}</span>}</span>
                        <span className="so shrink-0">{Number(d.so_luong).toLocaleString('vi-VN')} {d.don_vi}</span></li>))}
                  </ul>
                  <p className="mt-1.5 pl-6 text-[11.5px] text-slate-500">Dự kiến, chưa gửi ai. Sau khi nhập: xem ở tab Thu mua của thẻ; bàn giao xưởng thì tự thành yêu cầu mua; cần mua trước thì bấm Gửi mua sớm ở tab đó.</p>
                </div>)}
              {baoGia && <label className="block"><span className="nhan-truong">Ghi chú báo giá (lấy từ file, sửa được)</span>
                <textarea value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} maxLength={2000} rows={2} className="o-nhap !h-auto py-2 text-[13px]" /></label>}
              <div className="space-y-1.5 text-[13px]">
                <label className="flex items-center gap-2"><input type="checkbox" checked={thay} onChange={(e) => setThay(e.target.checked)} className="size-4" />
                  Thay dòng hàng hiện có (bỏ tích thì thêm vào sau)</label>
                <label className="flex items-center gap-2"><input type="checkbox" checked={baoGia} onChange={(e) => setBaoGia(e.target.checked)} className="size-4" />
                  Tạo báo giá nháp sau khi nhập{ckTong > 0 && thay && ` — chiết khấu tổng ${tienVN(ckTong)}`}</label>
              </div>
              {dsDong.length > 0 && (
                <label className={clsx('flex items-start gap-2 rounded-xl border p-3 text-[13px]', daKiem ? 'border-emerald-200 bg-emerald-50' : 'border-amber-200 bg-amber-50')}>
                  <input type="checkbox" checked={daKiem} onChange={(e) => setDaKiem(e.target.checked)} className="mt-0.5 size-4" />
                  <span><span className="font-semibold">Đã kiểm tra thông tin báo giá</span>
                    <span className="block text-slate-600">Tên hàng, quy cách, số lượng, đơn giá, chiết khấu và tổng tiền đã đúng — bắt buộc trước khi nhập.</span></span>
                </label>)}
            </>)}
        </div>
        </div>
      </HopThoai>
    </div>
  );
}
