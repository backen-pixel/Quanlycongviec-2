/**
 * Danh mục hàng hoá của CRM (065) — nền cho báo giá đợt 2. Hàng dùng chung cả hệ sinh thái + hàng riêng công ty đang chọn.
 * Ghi: hàng chung → quản trị HST; hàng riêng → quyền hang_hoa.quan_ly. Không xoá, chỉ tắt "đang dùng". API: /hang-hoa.
 */
import { useEffect, useMemo, useState } from 'react';
import { Download, FileDown, FileSpreadsheet, Loader2, Pencil, Plus, Ruler, Search, Upload } from 'lucide-react';
import api, { loiCua, taiFile } from '../lib/api';
import { useAuth } from '../lib/auth';
import { docCsv } from '../lib/csv';
import { tienVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang, HopThoai, Nhan } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import PhanTrang from '../components/PhanTrang';
import HopMauQuyCach from '../components/hangHoa/HopMauQuyCach';
import CacTruongQc from '../components/hangHoa/CacTruongQc';
import { ghepQuyCach, lamSachGt } from '../lib/quyCach';

const LOC_TRONG = { nhom: '', pham_vi: '', trang_thai: 'dung' };
const NHAN_PV = { chung: 'Dùng chung', rieng: 'Riêng công ty' };
const NHAN_TT = { dung: 'Đang dùng', ngung: 'Ngừng dùng' };

export default function HangHoa() {
  const { congTy, coQuyen, laQuanTriHst } = useAuth();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [bao, setBao] = useState('');
  const [tuKhoa, setTuKhoa] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const [trang, setTrang] = useState(1);
  const [soDong, setSoDong] = useState(20);
  const [sua, setSua] = useState(null);       // {} = thêm mới, hàng = sửa
  const [moNhap, setMoNhap] = useState(false);
  const [moMau, setMoMau] = useState(false);   // 563: hộp Mẫu quy cách
  const [lanTai, setLanTai] = useState(0);

  const hst = congTy?.he_sinh_thai_id;
  const thamSo = { he_sinh_thai_id: hst, cong_ty_id: congTy?.id };
  const ghiChung = laQuanTriHst();
  const ghiRieng = ghiChung || coQuyen('hang_hoa.quan_ly');

  useEffect(() => {
    if (!congTy) return;
    setLoi('');
    api.get('/hang-hoa', { params: thamSo }).then(({ data }) => setDs(data)).catch((e) => setLoi(loiCua(e)));
  }, [congTy?.id, lanTai]); // eslint-disable-line react-hooks/exhaustive-deps

  const dsNhom = useMemo(() => [...new Set((ds || []).map((h) => h.nhom?.ten).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'vi')), [ds]);
  const loc_ = useMemo(() => {
    const q = tuKhoa.trim().toLowerCase();
    return (ds || []).filter((h) => (!q || h.ma.toLowerCase().includes(q) || h.ten.toLowerCase().includes(q))
      && (!loc.nhom || h.nhom?.ten === loc.nhom)
      && (!loc.pham_vi || (loc.pham_vi === 'rieng') === !!h.cong_ty_id)
      && (!loc.trang_thai || (loc.trang_thai === 'dung') === h.dang_dung));
  }, [ds, tuKhoa, loc]);
  useEffect(() => setTrang(1), [tuKhoa, loc]);
  const hien = loc_.slice((trang - 1) * soDong, trang * soDong);

  const datLoc = (k, v) => setLoc((l) => ({ ...l, [k]: v }));
  const chip = [
    loc.nhom && { khoa: 'nhom', nhan: `Nhóm: ${loc.nhom}`, bo: () => datLoc('nhom', '') },
    loc.pham_vi && { khoa: 'pham_vi', nhan: NHAN_PV[loc.pham_vi], bo: () => datLoc('pham_vi', '') },
    loc.trang_thai && { khoa: 'trang_thai', nhan: NHAN_TT[loc.trang_thai], bo: () => datLoc('trang_thai', '') },
  ].filter(Boolean);
  const xong = (cau) => { setBao(cau); setSua(null); setLanTai((x) => x + 1); };

  if (!coQuyen('crm.xem')) return <div className="p-8"><BaoLoi>Cần quyền xem CRM để xem danh mục hàng hoá.</BaoLoi></div>;

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Hàng hoá']} tieuDe="Hàng hoá"
        phu={<Nhan mau={ghiRieng ? 'lam' : 'xam'}>{ghiRieng ? congTy?.ten : 'Chỉ xem'}</Nhan>}>
        {ghiRieng && <button onClick={() => { setBao(''); setMoMau(true); }} className="nut nut-phu"><Ruler className="size-4" aria-hidden /><span className="max-sm:sr-only">Mẫu quy cách</span></button>}
        {ghiRieng && <button onClick={() => setMoNhap(true)} className="nut nut-phu"><FileSpreadsheet className="size-4" aria-hidden /><span className="max-sm:sr-only">Nhập Excel/CSV</span></button>}
        <button onClick={() => taiFile('/hang-hoa/csv', thamSo, 'hang-hoa.csv').catch((e) => setLoi(loiCua(e)))} className="nut nut-phu">
          <Download className="size-4" aria-hidden /><span className="max-sm:sr-only">Xuất CSV</span></button>
        {ghiRieng && <button onClick={() => { setBao(''); setSua({}); }} className="nut nut-chinh"><Plus className="size-4" aria-hidden /> Thêm hàng</button>}
      </DauTrang>

      {bao && <p role="status" className="mb-4 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{bao}</p>}

      <div className="mb-6 flex flex-wrap items-start gap-3">
        <label className="relative min-w-[220px] flex-1 sm:max-w-md">
          <span className="sr-only">Tìm hàng</span>
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tuKhoa} onChange={(e) => setTuKhoa(e.target.value)} placeholder="Tìm theo mã hoặc tên hàng…" className="o-nhap pl-9" />
        </label>
        <HopLoc khoa="hang-hoa" onXoa={() => setLoc({ nhom: '', pham_vi: '', trang_thai: '' })} chip={chip}>
          <label className="block"><span className="nhan-truong">Nhóm hàng</span>
            <select value={loc.nhom} onChange={(e) => datLoc('nhom', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option>{dsNhom.map((n) => <option key={n}>{n}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Phạm vi</span>
            <select value={loc.pham_vi} onChange={(e) => datLoc('pham_vi', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option>{Object.entries(NHAN_PV).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Trạng thái</span>
            <select value={loc.trang_thai} onChange={(e) => datLoc('trang_thai', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option>{Object.entries(NHAN_TT).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
        </HopLoc>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      {!loi && (
        <div className="the min-w-0 overflow-hidden">
          {ds && !loc_.length ? (
            <p className="py-10 text-center text-[13px] text-slate-500">
              {ds.length ? 'Không có hàng nào khớp tìm kiếm / bộ lọc. Xoá bớt bộ lọc để xem thêm.'
                : ghiRieng ? 'Chưa có hàng hoá nào. Bấm "Thêm hàng" hoặc nhập từ Excel/CSV.' : 'Chưa có hàng hoá nào. Người quản lý hàng hoá của công ty sẽ thêm.'}
            </p>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[720px] text-left text-[13px]">
                <thead className="border-b border-slate-200 whitespace-nowrap [&_th]:nhan-nho">
                  <tr>
                    <th className="sticky left-0 bg-white px-4 py-3.5">Mã</th><th className="px-4 py-3">Tên hàng</th><th className="px-4 py-3">Nhóm</th>
                    <th className="px-4 py-3">Đơn vị</th><th className="px-4 py-3 text-right">Giá bán</th><th className="px-4 py-3">Phạm vi</th>
                    <th className="px-4 py-3">Trạng thái</th><th className="w-12 px-4 py-3"><span className="sr-only">Sửa</span></th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {!ds && [...Array(6)].map((_, i) => <tr key={i}><td colSpan={8} className="px-4 py-3"><div className="h-6 animate-pulse rounded bg-slate-100" /></td></tr>)}
                  {hien.map((h) => {
                    const duocSua = h.cong_ty_id ? ghiRieng : ghiChung;
                    return (
                      <tr key={h.id} className={h.dang_dung ? 'hover:bg-slate-50' : 'text-slate-500 hover:bg-slate-50'}>
                        <td className="sticky left-0 whitespace-nowrap bg-white px-4 py-4 font-semibold text-navy-800">{h.ma}</td>
                        <td className="px-4 py-4"><span className="block text-sm font-semibold">{h.ten}</span>
                          {(h.quy_cach || Number(h.thue) > 0) && <span className="mt-0.5 block text-xs text-slate-600">{[h.quy_cach, Number(h.thue) > 0 && `VAT ${Number(h.thue)}%`].filter(Boolean).join(' · ')}</span>}
                          {h.mo_ta && <span className="mt-0.5 line-clamp-2 block max-w-[28rem] text-xs text-slate-500">{h.mo_ta}</span>}</td>
                        <td className="px-4 py-3">{h.nhom?.ten || '—'}</td>
                        <td className="px-4 py-3">{h.don_vi}</td>
                        <td className={`so whitespace-nowrap px-4 py-3 text-right font-semibold ${h.dang_dung ? 'text-emerald-700' : ''}`}>{tienVN(h.gia_ban)}
                          {h.gia_von != null && <span className="block text-[11.5px] font-normal text-slate-500" title="Giá vốn">Vốn {tienVN(h.gia_von)}</span>}</td>
                        <td className="px-4 py-3"><Nhan mau={h.cong_ty_id ? 'lam' : 'xam'}>{h.cong_ty_id ? 'Riêng' : 'Chung'}</Nhan></td>
                        <td className="px-4 py-3"><Nhan mau={h.dang_dung ? 'xanh' : 'xam'}>{h.dang_dung ? 'Đang dùng' : 'Ngừng'}</Nhan></td>
                        <td className="px-2 py-1">{duocSua && (
                          <button onClick={() => { setBao(''); setSua(h); }} className="flex size-10 items-center justify-center rounded text-slate-500 hover:bg-slate-100 hover:text-accent-600"
                            aria-label={`Sửa ${h.ma}`} title="Sửa"><Pencil className="size-4" aria-hidden /></button>)}</td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
          {loc_.length > 0 && <div className="border-t border-slate-200 px-4 py-3">
            <PhanTrang trang={trang} tong={loc_.length} soDong={soDong} doiTrang={setTrang} doiSoDong={(n) => { setSoDong(n); setTrang(1); }} nhan="mặt hàng" /></div>}
        </div>
      )}

      {sua && <SuaHang hang={sua} hst={hst} congTy={congTy} ghiChung={ghiChung} ghiRieng={ghiRieng} dsNhom={dsNhom} ds={ds} dong={() => setSua(null)}
        xong={() => xong(sua.id ? `Đã lưu ${sua.ma}.` : 'Đã thêm hàng.')} />}
      {moMau && <HopMauQuyCach hst={hst} congTy={congTy} ghiChung={ghiChung} ghiRieng={ghiRieng} dong={() => setMoMau(false)}
        xong={(cau) => { setMoMau(false); xong(cau); }} />}
      {moNhap && <NhapHang hst={hst} congTy={congTy} ghiChung={ghiChung} dong={() => setMoNhap(false)}
        xong={(n) => { setMoNhap(false); xong(`Đã nhập ${n} dòng hàng.`); }} />}
    </div>
  );
}

function ChonPhamVi({ value, onChange, ghiChung, congTy }) {
  if (!ghiChung) return null;
  return (
    <label className="block"><span className="nhan-truong">Phạm vi *</span>
      <select value={value} onChange={(e) => onChange(e.target.value)} className="o-nhap">
        <option value="rieng">Riêng công ty {congTy.ten}</option>
        <option value="chung">Dùng chung cả hệ sinh thái</option>
      </select></label>
  );
}

function SuaHang({ hang, hst, congTy, ghiChung, dsNhom, ds, dong, xong }) {
  const moi = !hang.id;
  const [f, setF] = useState({ ma: hang.ma || '', ten: hang.ten || '', nhom: hang.nhom?.ten || '', don_vi: hang.don_vi || 'cái',
    gia_ban: hang.gia_ban ?? '', mo_ta: hang.mo_ta || '', dang_dung: hang.dang_dung ?? true, thue: hang.thue ?? 0, quy_cach: hang.quy_cach || '', gia_von: hang.gia_von ?? '' });
  const [phamVi, setPhamVi] = useState(moi ? 'rieng' : hang.cong_ty_id ? 'rieng' : 'chung');
  const coVon = moi || 'gia_von' in hang;   // 602: máy chủ chỉ trả khoá gia_von cho người có quyền xem giá vốn
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const dat = (k) => (e) => setF((x) => ({ ...x, [k]: e.target.type === 'checkbox' ? e.target.checked : e.target.value }));
  // 563: nhóm có mẫu → ô theo mẫu (giá trị mặc định); hàng cũ chỉ có chữ thì mở ở "gõ tự do" để không mất chữ.
  // shortcut: mẫu lấy từ nhóm của các hàng đã tải — nhóm có mẫu mà chưa có hàng nào thì form vẫn là ô chữ.
  const mau = ds?.find((h) => h.nhom?.quy_cach_mau && h.nhom.ten.toLowerCase() === f.nhom.trim().toLowerCase())?.nhom.quy_cach_mau;
  const [gt, setGt] = useState(hang.quy_cach_ct || {});
  const [tuDo, setTuDo] = useState(!hang.quy_cach_ct && !!hang.quy_cach);
  const theoMau = mau && !tuDo;

  async function luu(e) {
    e.preventDefault();
    const ctId = phamVi === 'chung' ? null : congTy.id;
    // Thêm: RPC nhập theo mã sẽ ghi đè hàng cũ cùng mã — chặn ở đây, ghi đè chỉ dành cho nhập file
    if (moi && ds?.some((h) => h.cong_ty_id === ctId && h.ma.toLowerCase() === f.ma.trim().toLowerCase())) return setLoi(`Mã ${f.ma.trim()} đã có trong phạm vi này. Sửa hàng đó thay vì thêm mới.`);
    setDangGui(true); setLoi('');
    const qc = !mau ? {} : theoMau ? { quy_cach: ghepQuyCach(mau, lamSachGt(mau, gt)), quy_cach_ct: lamSachGt(mau, gt) } : { quy_cach_ct: {} };
    // 602: chỉ gửi giá vốn khi máy chủ đã trả khoá gia_von (có quyền xem) hoặc là hàng mới — không gửi thì luu_hang_hoa giữ nguyên giá vốn (258)
    const { gia_von: gv, ...f2 } = f;
    const dongHang = { ...f2, ...qc, gia_ban: f.gia_ban === '' ? 0 : Number(f.gia_ban), thue: Number(f.thue) || 0,
      ...(coVon && { gia_von: gv === '' ? null : Number(gv) }), ...(moi ? {} : { id: hang.id }) };
    try {
      await api.put('/hang-hoa', { he_sinh_thai_id: hst, cong_ty_id: ctId, ds: [dongHang] });
      xong();
    } catch (er) { setLoi(loiCua(er)); setDangGui(false); }
  }

  return (
    <HopThoai tieuDe={moi ? 'Thêm hàng' : `Sửa ${hang.ma}`} moTa={moi ? undefined : (hang.cong_ty_id ? `Riêng công ty ${congTy.ten}` : 'Dùng chung cả hệ sinh thái')} dong={dong}
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="submit" form="form-hang" disabled={dangGui} className="nut nut-chinh">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />} {moi ? 'Thêm hàng' : 'Lưu hàng'}</button></>}>
      <form id="form-hang" onSubmit={luu} className="space-y-4">
        {moi && <ChonPhamVi value={phamVi} onChange={setPhamVi} ghiChung={ghiChung} congTy={congTy} />}
        <div className="grid gap-4 sm:grid-cols-[10rem_1fr]">
          <label className="block"><span className="nhan-truong">Mã *</span>
            <input value={f.ma} onChange={dat('ma')} required maxLength={50} pattern="[A-Za-z0-9._\/\-]+" title="Chữ không dấu, số và . _ / -" className="o-nhap font-mono" /></label>
          <label className="block"><span className="nhan-truong">Tên hàng *</span><input value={f.ten} onChange={dat('ten')} required maxLength={255} className="o-nhap" /></label>
        </div>
        <div className="grid gap-4 sm:grid-cols-3">
          <label className="block"><span className="nhan-truong">Nhóm</span>
            <input value={f.nhom} onChange={dat('nhom')} list="ds-nhom-hang" maxLength={100} className="o-nhap" />
            <datalist id="ds-nhom-hang">{dsNhom.map((n) => <option key={n} value={n} />)}</datalist></label>
          <label className="block"><span className="nhan-truong">Đơn vị</span><input value={f.don_vi} onChange={dat('don_vi')} maxLength={30} className="o-nhap" /></label>
          <label className="block"><span className="nhan-truong">Giá bán (đ)</span>
            <input type="number" min="0" step="1" value={f.gia_ban} onChange={dat('gia_ban')} className="o-nhap so text-right" /></label>
        </div>
        {/* 252: VAT mặc định + quy cách — chọn hàng vào dòng báo giá thì tự điền */}
        <div className="grid gap-4 sm:grid-cols-[8rem_10rem_1fr]">
          <label className="block"><span className="nhan-truong">VAT mặc định (%)</span>
            <input type="number" min="0" max="100" step="any" value={f.thue} onChange={dat('thue')} className="o-nhap so text-right" /></label>
          {coVon && <label className="block"><span className="nhan-truong">Giá vốn (đ)</span>
            <input type="number" min="0" step="1" value={f.gia_von} onChange={dat('gia_von')} placeholder="Không bắt buộc" className="o-nhap so text-right"
              title="Giá vốn / đơn vị — tính lãi gộp trên dòng hàng, không in lên báo giá" /></label>}
          {!theoMau && <label className="block"><span className="nhan-truong">Quy cách / kích thước</span>
            <input value={f.quy_cach} onChange={dat('quy_cach')} maxLength={200} placeholder="Ngang 1000 × Cao 810 × Sâu 560" className="o-nhap" /></label>}
        </div>
        {mau && <div className="space-y-2 rounded-lg border border-slate-200 p-3">
          <div className="flex items-center justify-between gap-2 text-[13px]"><span className="font-semibold">Quy cách mặc định theo mẫu nhóm</span>
            <button type="button" onClick={() => setTuDo((x) => !x)} className="font-semibold text-accent-600">{tuDo ? 'Điền theo mẫu' : 'Gõ tự do'}</button></div>
          {theoMau && <><CacTruongQc mau={mau} gt={gt} doi={setGt} tien="hang-" />
            <p className="text-xs text-slate-500">Chữ quy cách: {ghepQuyCach(mau, lamSachGt(mau, gt)) || '—'}</p></>}
        </div>}
        <label className="block"><span className="nhan-truong">Mô tả</span><textarea value={f.mo_ta} onChange={dat('mo_ta')} rows={2} maxLength={2000} className="o-nhap !h-auto py-2" /></label>
        {!moi && <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" checked={f.dang_dung} onChange={dat('dang_dung')} className="size-4 accent-accent-600" /> Đang dùng (bỏ chọn để ngừng bán, hàng vẫn giữ lại)</label>}
        <p className="text-xs text-slate-500">Nhóm gõ tên mới sẽ được tạo. Ghi giá bằng số nguyên, không dấu chấm.</p>
        <BaoLoi>{loi}</BaoLoi>
      </form>
    </HopThoai>
  );
}

// tiêu đề cột CSV chấp nhận có dấu / không dấu, cùng mẫu với file xuất
const bo = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase().replace(/[^a-z]/g, '');
const COT = { ma: 'ma', mahang: 'ma', ten: 'ten', tenhang: 'ten', tensanpham: 'ten', nhom: 'nhom', nhomhang: 'nhom', donvi: 'don_vi', dvt: 'don_vi',
  giaban: 'gia_ban', gia: 'gia_ban', dongia: 'gia_ban', giavon: 'gia_von', mota: 'mo_ta', dangdung: 'dang_dung',
  vat: 'thue', thue: 'thue', thuevat: 'thue', quycach: 'quy_cach', kichthuoc: 'quy_cach' };   // 252: VAT, quy cách
const MAU = '﻿Mã,Tên hàng,Nhóm,Đơn vị,Giá bán,VAT %,Quy cách,Mô tả,Đang dùng\r\nTB-01,Tủ bếp trên MDF,Tủ bếp,m,2500000,8,Ngang 1000 × Cao 810,Cánh MDF chống ẩm,Có\r\n';

/** CSV (hoặc sheet Excel đổi sang CSV, file xuất từ trang này) → dòng gửi API. Giá "2.500.000" → 2500000.
 *  Dòng tiêu đề = dòng đầu (trong 20 dòng) có cả cột Mã và Tên hàng — file Excel thường có tên công ty / tiêu đề phía trên. */
export function csvThanhHang(text) {
  const hang = docCsv(text);
  const iDau = hang.slice(0, 20).findIndex((r) => { const k = r.map((t) => COT[bo(t || '')]); return k.includes('ma') && k.includes('ten'); });
  if (iDau < 0) return [];
  const [dau, ...than] = hang.slice(iDau);
  const khoa = dau.map((t) => COT[bo(t || '')] || null);
  return than.map((h) => {
    const o = {};
    khoa.forEach((k, i) => { if (k) o[k] = (h[i] || '').trim().replace(/^'(?=[=+\-@])/, ''); });
    const d = { ma: o.ma || '', ten: o.ten || '' };
    if (o.nhom) d.nhom = o.nhom;
    if (o.don_vi) d.don_vi = o.don_vi;
    if (o.gia_ban) d.gia_ban = Number(o.gia_ban.replace(/\D/g, '')) || 0;
    if (o.gia_von) d.gia_von = Number(o.gia_von.replace(/\D/g, '')) || 0;   // 258
    if (o.mo_ta) d.mo_ta = o.mo_ta;
    if (o.thue) d.thue = Math.min(100, Number(o.thue.replace('%', '').replace(',', '.')) || 0) * (/^0[.,]\d+$/.test(o.thue.trim()) ? 100 : 1);
    if (o.quy_cach) d.quy_cach = o.quy_cach.slice(0, 200);
    if (o.dang_dung) d.dang_dung = !/^(khong|0|ngung|no|false)/.test(bo(o.dang_dung));
    return d;
  }).filter((d) => d.ma || d.ten);   // bỏ dòng trống cuối sheet
}
let XL = null;   // xlsx nạp khi chọn file Excel

function NhapHang({ hst, congTy, ghiChung, dong, xong }) {
  const [dsDong, setDsDong] = useState(null);
  const [phamVi, setPhamVi] = useState('rieng');
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);

  async function chonFile(e) {
    setLoi(''); setDsDong(null);
    const file = e.target.files?.[0];
    if (!file) return;
    let text;
    if (/\.xlsx?$/i.test(file.name)) {   // 252: nhập thẳng file Excel — sheet đầu, đổi sang CSV rồi đọc như CSV
      try {
        if (!XL) XL = await import('xlsx');
        const wb = XL.read(await file.arrayBuffer(), { type: 'array' });
        text = XL.utils.sheet_to_csv(wb.Sheets[wb.SheetNames[0]], { blankrows: false });
      } catch { return setLoi(`Không đọc được "${file.name}".`); }
    } else text = await file.text();
    const ds = csvThanhHang(text);
    if (!ds.length || ds.every((d) => !d.ma)) return setLoi('Không đọc được — dòng đầu cần cột "Mã" và "Tên hàng" (xem file mẫu).');
    if (ds.length > 2000) return setLoi(`File có ${ds.length} dòng, mỗi lần tối đa 2000. Chia nhỏ file rồi nhập lại.`);
    setDsDong(ds);
  }
  async function nhap() {
    setDangGui(true); setLoi('');
    try {
      const { data } = await api.put('/hang-hoa', { he_sinh_thai_id: hst, cong_ty_id: phamVi === 'chung' ? null : congTy.id, ds: dsDong });
      xong(data.so_dong);
    } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }
  function taiMau() {
    const url = URL.createObjectURL(new Blob([MAU], { type: 'text/csv' }));
    Object.assign(document.createElement('a'), { href: url, download: 'mau-nhap-hang-hoa.csv' }).click();
    URL.revokeObjectURL(url);
  }

  return (
    <HopThoai tieuDe="Nhập hàng hoá từ Excel / CSV" moTa="Mã đã có thì cập nhật, mã mới thì thêm. Một dòng lỗi thì cả lô không ghi." dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        {dsDong && <button onClick={nhap} disabled={dangGui} className="nut nut-chinh">{dangGui ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Upload className="size-4" aria-hidden />} Nhập {dsDong.length} dòng</button>}</>}>
      <div className="space-y-4 text-[13px]">
        <p className="text-slate-600">Chọn thẳng file Excel (.xlsx — sheet đầu tiên) hoặc CSV UTF-8. Cột bắt buộc: Mã, Tên hàng. Cột tuỳ chọn: Nhóm, Đơn vị, Giá bán, VAT %, Quy cách, Mô tả, Đang dùng (Có / Không). Dòng tiêu đề không cần ở dòng 1. File xuất từ trang này nhập lại được.</p>
        <button onClick={taiMau} className="flex items-center gap-1.5 font-semibold text-accent-600"><FileDown className="size-4" aria-hidden /> Tải file mẫu</button>
        <ChonPhamVi value={phamVi} onChange={setPhamVi} ghiChung={ghiChung} congTy={congTy} />
        <input type="file" accept=".xlsx,.xls,.csv,text/csv" onChange={chonFile} className="block w-full rounded border border-dashed border-slate-300 p-4" aria-label="Chọn file Excel hoặc CSV" />
        <BaoLoi>{loi}</BaoLoi>
        {dsDong && (
          <div className="max-h-48 overflow-auto rounded border border-slate-200">
            <table className="w-full text-left text-xs">
              <thead className="bg-slate-100"><tr>{['Mã', 'Tên hàng', 'Nhóm', 'Giá bán'].map((c) => <th key={c} className="px-2 py-1.5">{c}</th>)}</tr></thead>
              <tbody>{dsDong.slice(0, 20).map((r, i) => <tr key={i} className="border-t border-slate-100"><td className="px-2 py-1 font-mono">{r.ma}</td><td className="px-2 py-1">{r.ten}</td><td className="px-2 py-1">{r.nhom}</td><td className="so px-2 py-1 text-right">{r.gia_ban != null ? tienVN(r.gia_ban) : ''}</td></tr>)}</tbody>
            </table>
            {dsDong.length > 20 && <p className="px-2 py-1 text-slate-500">… và {dsDong.length - 20} dòng nữa</p>}
          </div>
        )}
      </div>
    </HopThoai>
  );
}
