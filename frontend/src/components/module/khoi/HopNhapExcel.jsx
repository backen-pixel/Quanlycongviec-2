/**
 * Nhập báo giá từ Excel (QLCV1 ExcelQuotationImport + quotationExcelParser, 250): đọc .xlsx / .xls ngay trong trình duyệt bằng
 * lib/docExcelBaoGia — nhiều bảng con có tiêu đề lặp lại, quy cách Cao/Ngang/Sâu, SL ở cột Dài, nhóm I/II/III, CK nhóm / CK tiền,
 * hàng tặng, khách / phụ trách đầu file, cọc, ghi chú, tổng cộng. Xem trước theo nhóm rồi ghi vào dòng hàng của thẻ
 * (thành tiền khoá đúng số Excel; giữ hoặc thay dòng cũ). File gốc lưu thành tệp của thẻ (tab Tài liệu).
 * Tạo báo giá nháp: tổng file nhỏ hơn tổng các dòng thì phần chênh thành chiết khấu tổng (như QLCV1), ghi chú file chép vào báo giá.
 * Thư viện xlsx nạp động khi chọn file (không làm nặng trang).
 */
import { useState } from 'react';
import clsx from 'clsx';
import { AlertTriangle, FileSpreadsheet, Loader2, Lock } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { tienVN } from '../../../lib/dinhDang';
import { docBaoGiaExcel, dsSheetBaoGia } from '../../../lib/docExcelBaoGia';
import { BaoLoi, HopThoai } from '../../HuyHieu';
import { taiTepThe } from './KhoiTep';
import { khoiNhom, tinhDong } from './KhoiChungTu';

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

  const docSheet = (wb, s) => {
    setSheet(s); setLoi('');
    try { setKq(docBaoGiaExcel(XL, wb, s)); } catch (e) { setKq(null); setLoi(e.message); }
  };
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

  const dsDong = kq?.dong || [];
  const tongDong = dsDong.reduce((a, d) => a + tinhDong(d)[0], 0);
  // QLCV1: chênh lệch với TỔNG CỘNG của file dồn vào chiết khấu tổng (chỉ khi file nhỏ hơn — không có "phụ phí" tổng)
  const ckTong = kq?.tong_excel != null && kq.tong_excel < tongDong ? Math.round(tongDong - kq.tong_excel) : 0;

  async function nhap() {
    setLoi(''); setDang(true);
    try {
      let cu = [];
      if (!thay) {
        const { data } = await api.get(`/chung-tu/ban-ghi/${theId}/dong`);
        cu = data.dong.map((d) => ({ hang_hoa_id: d.hang_hoa_id || null, ten: d.ten?.trim() || null, mo_ta: d.mo_ta?.trim() || null,
          don_vi: d.don_vi?.trim() || null, so_luong: Number(d.so_luong), don_gia: d.don_gia == null ? null : Number(d.don_gia),
          chiet_khau: Number(d.chiet_khau) || 0, thue: Number(d.thue) || 0, nhom: d.nhom || null, quy_cach: d.quy_cach || null,
          he_so: Number(d.he_so) || 1, tang: !!d.tang, thanh_tien_khoa: d.thanh_tien_khoa == null ? null : Number(d.thanh_tien_khoa) }));
      }
      const moi = dsDong.map((d) => ({ ten: d.ten, mo_ta: [d.ma && `Mã ${d.ma}`, d.mo_ta].filter(Boolean).join(' · ').slice(0, 1000) || null,
        don_vi: d.don_vi || null, so_luong: d.so_luong, don_gia: d.don_gia, chiet_khau: d.chiet_khau || 0, thue: d.thue || 0,
        nhom: d.nhom || null, quy_cach: d.quy_cach || null, he_so: d.he_so || 1, tang: !!d.tang, thanh_tien_khoa: d.thanh_tien_khoa ?? null }));
      const ds = [...cu, ...moi];
      if (ds.length > TOI_DA) throw new Error(`Tối đa ${TOI_DA} dòng hàng (đang có ${ds.length}). Chọn "Thay dòng hàng hiện có" hoặc bớt dòng trong file.`);
      await api.put(`/chung-tu/ban-ghi/${theId}/dong`, { ds });
      // file gốc: lỗi tải lên không làm hỏng dòng hàng đã lưu, chỉ báo
      const loiTep = await taiTepThe(theId, tep, { nhom: 'khac', ghi_chu: 'Báo giá Excel gốc', ...(viecId && { viec_id: viecId }) });
      if (baoGia) {
        await api.post(`/chung-tu/ban-ghi/${theId}/bao-gia`, { ghi_chu: kq.ghi_chu?.slice(0, 2000) || null,
          ...(thay && ckTong > 0 && { chiet_khau: ckTong, chiet_khau_kieu: 'tien' }) });
      }
      xong({ so: moi.length, loiTep, baoGia });
    } catch (e) { setLoi(e.response ? loiCua(e) : e.message); setDang(false); }
  }

  return (
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe="Nhập báo giá từ Excel" rong="max-w-4xl" dong={dong}
        moTa="Đọc file báo giá như QLCV1: nhiều phần I/II/III, quy cách, số lượng theo mét dài, chiết khấu nhóm, hàng tặng, tổng cộng. Thành tiền giữ đúng số trong file."
        chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
          <button type="button" onClick={nhap} disabled={dang || !dsDong.length} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <FileSpreadsheet className="size-4" aria-hidden />}
            Nhập {dsDong.length || ''} dòng</button></>}>
        <div className="space-y-4">
          <BaoLoi>{loi}</BaoLoi>
          <label className="block"><span className="nhan-truong">File báo giá (.xlsx, .xls) *</span>
            <input type="file" accept=".xlsx,.xls" disabled={dang} onChange={(e) => e.target.files[0] && chonTep(e.target.files[0])}
              className="block w-full text-[13px] text-slate-600 file:mr-3 file:h-10 file:rounded file:border-0 file:bg-slate-100 file:px-4 file:font-semibold file:text-navy-900 hover:file:bg-slate-200" /></label>
          {doc && <div className="h-24 animate-pulse rounded-lg bg-slate-100" />}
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
                  <div className="-mx-1 max-h-[46vh] overflow-auto rounded-lg border border-slate-100">
                    <table className="w-full min-w-[640px] text-[12.5px]">
                      <thead className="sticky top-0 bg-white text-left text-[11px] uppercase text-slate-500">
                        <tr><th className="px-2 py-1.5">Hàng</th><th className="px-1">Quy cách</th><th className="px-1">ĐVT</th><th className="px-1 text-right">SL</th>
                          <th className="px-1 text-right">Đơn giá</th><th className="px-1 text-right">CK %</th><th className="px-2 text-right">Thành tiền</th></tr></thead>
                      {khoiNhom(dsDong).map((k) => (
                        <tbody key={k.dau} className="border-t border-slate-100">
                          {k.nhom && <tr className="bg-slate-50 font-bold"><td colSpan={6} className="px-2 py-1 uppercase">{k.nhom}</td>
                            <td className="so px-2 text-right">{tienVN(dsDong.slice(k.dau, k.cuoi + 1).reduce((a, d) => a + tinhDong(d)[0], 0))}</td></tr>}
                          {dsDong.slice(k.dau, k.cuoi + 1).map((d, j) => (
                            <tr key={j} className="align-top">
                              <td className="px-2 py-1">{d.ten}{d.ma && <span className="ml-1 font-mono text-[11px] text-slate-400">{d.ma}</span>}
                                {d.mo_ta && <div className="text-[11px] text-slate-500">{d.mo_ta}</div>}</td>
                              <td className="px-1 py-1 text-[11.5px] text-slate-600">{d.quy_cach}</td><td className="px-1 py-1">{d.don_vi}</td>
                              <td className="so px-1 py-1 text-right">{d.so_luong}{d.he_so !== 1 && <div className="text-[10.5px] text-slate-500">× {d.he_so}</div>}</td>
                              <td className="so px-1 py-1 text-right">{tienVN(d.don_gia)}</td><td className="so px-1 py-1 text-right">{d.chiet_khau || ''}</td>
                              <td className="so px-2 py-1 text-right font-semibold">{d.tang ? <span className="text-emerald-700">Tặng</span> : tienVN(tinhDong(d)[0])}
                                {d.thanh_tien_khoa != null && !d.tang && <Lock className="ml-1 inline size-3 text-amber-600" aria-label="giữ đúng số Excel" />}</td>
                            </tr>))}
                        </tbody>))}
                    </table>
                  </div>)}
              </div>
              <dl className="ml-auto grid max-w-sm grid-cols-2 gap-x-4 text-[13px]">
                <dt className="text-slate-500">Tổng các dòng</dt><dd className="so text-right">{tienVN(tongDong)}</dd>
                {kq.tong_excel != null && <><dt className="text-slate-500">Tổng cộng trong file</dt><dd className="so text-right font-semibold">{tienVN(kq.tong_excel)}</dd>
                  <dt className="text-slate-500">Chênh lệch</dt>
                  <dd className={clsx('so text-right font-semibold', Math.abs(kq.tong_excel - tongDong) > 1 ? 'text-amber-700' : 'text-emerald-700')}>
                    {Math.abs(kq.tong_excel - tongDong) <= 1 ? 'Khớp' : tienVN(kq.tong_excel - tongDong)}</dd></>}
              </dl>
              {kq.coc?.length > 0 && <p className="text-[12.5px] text-slate-600"><span className="font-semibold">Cọc trong file: </span>
                {kq.coc.map((c) => `${c.ten}: ${tienVN(c.so_tien)}${c.da_nhan ? ' (đã nhận)' : c.da_nhan === false ? ' (chưa nhận)' : ''}`).join(' · ')} — nhập đợt thanh toán ở khối Báo giá · Đơn · Hoá đơn.</p>}
              {kq.ghi_chu && <p className="whitespace-pre-wrap text-[12.5px] text-slate-600"><span className="font-semibold">Ghi chú trong file: </span>{kq.ghi_chu}</p>}
              <div className="space-y-1.5 text-[13px]">
                <label className="flex items-center gap-2"><input type="checkbox" checked={thay} onChange={(e) => setThay(e.target.checked)} className="size-4" />
                  Thay dòng hàng hiện có (bỏ tích thì thêm vào sau)</label>
                <label className="flex items-center gap-2"><input type="checkbox" checked={baoGia} onChange={(e) => setBaoGia(e.target.checked)} className="size-4" />
                  Tạo báo giá nháp sau khi nhập{ckTong > 0 && thay && ` — chiết khấu tổng ${tienVN(ckTong)} cho khớp tổng file`}</label>
              </div>
            </>)}
        </div>
      </HopThoai>
    </div>
  );
}
