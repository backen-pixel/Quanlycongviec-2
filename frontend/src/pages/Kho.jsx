/**
 * Kho (264) — công ty đang chọn: tồn kho (giá trị bình quân chỉ người có thu_mua.xem thấy), đơn mua chờ nhận hàng, sổ kho (in được),
 * danh sách kho. Xuất kho cho thẻ Sản xuất, kiểm kê điều chỉnh. Sổ chỉ ghi thêm — sai thì kiểm kê điều chỉnh.
 */
import { useCallback, useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { Boxes, ClipboardCheck, History, Loader2, PackageMinus, Plus, Printer, Warehouse } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { gioNgayVN, ngayVN } from '../lib/dinhDang';
import { tien, useModules } from '../lib/module';
import { inPhieu } from '../lib/inPhieu';
import { BaoLoi, DauTrang, HopThoai, Nhan } from '../components/HuyHieu';
import HopDonMua, { TT_DON } from '../components/thuMua/HopDonMua';

const TAB = [['ton', 'Tồn kho', Boxes], ['nhan', 'Chờ nhận hàng', ClipboardCheck], ['so', 'Sổ kho', History], ['kho', 'Kho', Warehouse]];
const TH = 'px-3 py-2 text-left text-[12px] font-semibold text-slate-500';
const LOAI = { nhap: ['Nhập', 'xanh'], xuat: ['Xuất', 'lam'], dieu_chinh: ['Điều chỉnh', 'vang'] };
const so = (v) => Number(v || 0).toLocaleString('vi-VN');

function HopXuat({ dsKho, ton, dong, xong }) {
  const { congTy } = useAuth();
  const sx = useModules(congTy?.id)?.find((m) => m.ma === 'san_xuat');
  const [the, setThe] = useState([]);
  const [f, setF] = useState({ kho_id: dsKho[0]?.id || '', ban_ghi_id: '', ghi_chu: '', dong: [{ hang_hoa_id: '', so_luong: '' }] });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { if (sx) api.get('/ban-ghi', { params: { cong_ty_id: congTy.id, module_id: sx.id, chi_mo: '1' } }).then((r) => setThe((r.data.ds || r.data).filter((b) => !b.ket_thuc_luc))).catch(() => {}); }, [sx, congTy]);
  const tonKho = ton.filter((x) => x.kho_id === f.kho_id);
  const doi = (i, k, v) => setF((x) => ({ ...x, dong: x.dong.map((l, j) => (j === i ? { ...l, [k]: v } : l)) }));
  async function gui() {
    setDang(true); setLoi('');
    try {
      await api.post('/thu-mua/xuat', { kho_id: f.kho_id, ban_ghi_id: f.ban_ghi_id || null, ghi_chu: f.ghi_chu || null,
        ds: f.dong.filter((l) => l.hang_hoa_id && Number(l.so_luong) > 0).map((l) => ({ hang_hoa_id: l.hang_hoa_id, so_luong: Number(l.so_luong) })) });
      xong();
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Xuất kho" rong="max-w-2xl" dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={dang || !f.kho_id || !f.dong.some((l) => l.hang_hoa_id && Number(l.so_luong) > 0)} data-huong-dan="xuat-kho" className="nut nut-chinh">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <PackageMinus className="size-4" aria-hidden />}Xuất kho</button></>}>
      <div className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Kho</span>
            <select value={f.kho_id} onChange={(e) => setF({ ...f, kho_id: e.target.value, dong: [{ hang_hoa_id: '', so_luong: '' }] })} className="o-nhap">
              {dsKho.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Cho thẻ Sản xuất</span>
            <select value={f.ban_ghi_id} onChange={(e) => setF({ ...f, ban_ghi_id: e.target.value })} className="o-nhap">
              <option value="">— Không gắn thẻ —</option>{the.map((b) => <option key={b.id} value={b.id}>#{b.so} {b.tieu_de}</option>)}</select>
            <span className="mt-1 block text-[11.5px] text-slate-500">Chỉ hiện thẻ đang làm. Thẻ đã kết thúc không xuất kho được.</span></label>
        </div>
        {f.dong.map((l, i) => {
          const t = tonKho.find((x) => x.hang_hoa_id === l.hang_hoa_id);
          return (
            <div key={i} className="flex flex-wrap items-end gap-2">
              <label className="block min-w-0 flex-1 basis-56"><span className="nhan-truong">Hàng</span>
                <select value={l.hang_hoa_id} onChange={(e) => doi(i, 'hang_hoa_id', e.target.value)} className="o-nhap" aria-label={`Hàng dòng ${i + 1}`}>
                  <option value="">— Chọn hàng còn tồn —</option>{tonKho.filter((x) => x.so_luong > 0).map((x) => <option key={x.hang_hoa_id} value={x.hang_hoa_id}>{x.ten} (còn {so(x.so_luong)} {x.don_vi})</option>)}</select></label>
              <label className="block w-32"><span className="nhan-truong">Số lượng</span>
                <input type="number" min="0" max={t?.so_luong} step="any" value={l.so_luong} onChange={(e) => doi(i, 'so_luong', e.target.value)} className="o-nhap so" aria-label={`Số lượng dòng ${i + 1}`} /></label>
            </div>);
        })}
        <button type="button" onClick={() => setF({ ...f, dong: [...f.dong, { hang_hoa_id: '', so_luong: '' }] })} className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Thêm dòng</button>
        <label className="block"><span className="nhan-truong">Ghi chú</span><input value={f.ghi_chu} onChange={(e) => setF({ ...f, ghi_chu: e.target.value })} maxLength={500} className="o-nhap" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

function HopKiemKe({ x, dong, xong }) {
  const [tt, setTt] = useState(String(x.so_luong));
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  async function gui() {
    setDang(true); setLoi('');
    try { await api.post('/thu-mua/kiem-ke', { kho_id: x.kho_id, hang_hoa_id: x.hang_hoa_id, thuc_te: Number(tt), ly_do: ly.trim() }); xong(); }
    catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Kiểm kê" moTa={<>{x.ten} · {x.kho} · sổ đang ghi <b className="so">{so(x.so_luong)} {x.don_vi}</b></>} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={dang || tt === '' || Number(tt) < 0 || Number(tt) === Number(x.so_luong) || ly.trim().length < 3} data-huong-dan="kiem-ke-kho" className="nut nut-chinh">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Ghi điều chỉnh</button></>}>
      <div className="space-y-3">
        <label className="block"><span className="nhan-truong">Số thực tế đếm được</span>
          <input type="number" min="0" step="any" value={tt} onChange={(e) => setTt(e.target.value)} className="o-nhap so" /></label>
        <label className="block"><span className="nhan-truong">Lý do (vd. hỏng, thất lạc, đếm nhầm)</span>
          <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={480} className="o-nhap" /></label>
        <p className="text-xs text-slate-500">Sổ kho không sửa được — chênh lệch ghi thành một dòng điều chỉnh.</p>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

function HopKho({ dong, xong }) {
  const { congTy } = useAuth();
  const [ten, setTen] = useState('');
  const [dc, setDc] = useState('');
  const [loi, setLoi] = useState('');
  async function gui() { try { await api.post('/thu-mua/kho', { cong_ty_id: congTy.id, ten, dia_chi: dc || null }); xong(); } catch (e) { setLoi(loiCua(e)); } }
  return (
    <HopThoai tieuDe="Thêm kho" dong={dong} chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button onClick={gui} disabled={!ten.trim()} className="nut nut-chinh">Lưu</button></>}>
      <div className="space-y-3">
        <label className="block"><span className="nhan-truong">Tên kho</span><input value={ten} onChange={(e) => setTen(e.target.value)} maxLength={120} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Địa chỉ</span><input value={dc} onChange={(e) => setDc(e.target.value)} maxLength={500} className="o-nhap" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

export default function Kho() {
  const { congTy, coQuyen } = useAuth();
  const [tham, setTham] = useSearchParams();
  const tab = TAB.find(([k]) => k === tham.get('tab'))?.[0] || 'ton';
  const [dsKho, setDsKho] = useState([]);
  const [khoLoc, setKhoLoc] = useState('');
  const [dl, setDl] = useState(null);   // { tab, v } — chỉ vẽ dữ liệu của đúng tab đã tải (đổi tab không vẽ dòng của tab cũ)
  const [ton, setTon] = useState([]);
  const [loi, setLoi] = useState('');
  const [hop, setHop] = useState(null);
  const ct = congTy?.id;
  const ds = dl?.tab === tab ? dl.v : null;
  const tai = useCallback(() => {
    if (!ct) return;
    setLoi('');
    const p = { params: { cong_ty_id: ct, ...(khoLoc && { kho_id: khoLoc }) } };
    api.get('/thu-mua/kho', p).then((r) => setDsKho(r.data)).catch(() => {});
    api.get('/thu-mua/ton', { params: { cong_ty_id: ct } }).then((r) => setTon(r.data)).catch(() => {});
    const duong = { ton: '/thu-mua/ton', nhan: '/thu-mua/don', so: '/thu-mua/so', kho: '/thu-mua/kho' }[tab];
    api.get(duong, p).then((r) => setDl({ tab, v: tab === 'nhan' ? r.data.filter((d) => ['da_gui', 'ncc_xac_nhan', 've_mot_phan'].includes(d.trang_thai)) : r.data }))
      .catch((e) => setLoi(loiCua(e)));
  }, [ct, tab, khoLoc]);
  useEffect(() => { tai(); }, [tai]);
  const khoDung = useMemo(() => dsKho.filter((k) => k.dang_dung), [dsKho]);
  if (!coQuyen('kho.xem')) return <div className="p-8"><BaoLoi>Bạn chưa có quyền xem kho ở {congTy?.ten}.</BaoLoi></div>;
  const xong = () => { setHop(null); tai(); };
  const xemGia = ds?.[0] && 'gia_tri' in ds[0];
  const inSo = () => inPhieu({ tieuDe: 'Sổ kho', congTy: congTy?.ten, dau: [['Kho', dsKho.find((k) => k.id === khoLoc)?.ten || 'Tất cả kho']],
    cot: ['Thời điểm', 'Loại', 'Hàng', 'SL', 'Cho thẻ / đơn mua', 'Người ghi', 'Ghi chú'],
    dong: (ds || []).map((r) => [gioNgayVN(r.luc), LOAI[r.loai][0], r.hang, Number(r.so_luong), r.the || r.don_mua || '', r.nguoi || '', r.ghi_chu || '']) });
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Thu mua – Kho', 'Kho']} tieuDe="Kho" phu={<span className="text-[13px] text-slate-500">{congTy?.ten}</span>}>
        {coQuyen('kho.nhap_xuat') && khoDung.length > 0 && <button onClick={() => setHop({ xuat: true })} className="nut nut-chinh"><PackageMinus className="size-4" aria-hidden />Xuất kho</button>}
        {tab === 'kho' && coQuyen('kho.kiem_ke') && <button onClick={() => setHop({ kho: true })} data-huong-dan="them-kho" className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm kho</button>}
        {tab === 'so' && <button onClick={inSo} disabled={!ds?.length} className="nut nut-phu"><Printer className="size-4" aria-hidden />In sổ</button>}
      </DauTrang>
      <div className="mb-4 flex flex-wrap items-center gap-2 border-b border-slate-200">
        <div className="flex gap-1 overflow-x-auto overflow-y-hidden max-md:flex-wrap" role="tablist" aria-label="Mục kho">
          {TAB.map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTham({ tab: k })}
              className={clsx('-mb-px flex shrink-0 items-center gap-1.5 border-b-2 px-3 py-3 text-sm font-semibold', tab === k ? 'border-accent-600 text-accent-600' : 'border-transparent text-slate-500 hover:text-navy-900')}>
              <Icon className="size-4" aria-hidden />{t}</button>))}
        </div>
        {(tab === 'ton' || tab === 'so') && dsKho.length > 1 && <select value={khoLoc} onChange={(e) => setKhoLoc(e.target.value)} className="o-nhap mb-1 ml-auto !h-9 !w-auto text-[13px]" aria-label="Lọc kho">
          <option value="">Tất cả kho</option>{dsKho.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {!dsKho.length && tab !== 'kho' && ds && <p className="mb-3 rounded-lg bg-amber-50 px-4 py-3 text-[13px] text-amber-800">Công ty chưa có kho — sang tab Kho để thêm (cần quyền kiểm kê / quản lý kho).</p>}
      {!ds ? <div className="h-48 animate-pulse rounded-xl bg-slate-100" /> : (
        <div className="the overflow-x-auto">
          {tab === 'ton' && (
            <table className="bang-dinh w-full min-w-[640px] text-[13px]">
              <thead className="bg-slate-50"><tr><th className={TH}>Mã</th><th className={TH}>Hàng</th><th className={TH}>Kho</th><th className={clsx(TH, 'text-right')}>Tồn</th>
                {xemGia && <><th className={clsx(TH, 'text-right')}>Giá BQ</th><th className={clsx(TH, 'text-right')}>Giá trị</th></>}<th className={TH} /></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {ds.map((x) => (
                  <tr key={`${x.kho_id}-${x.hang_hoa_id}`}>
                    <td className="so px-3 py-2 text-slate-500">{x.ma}</td><td className="px-3 py-2 font-medium">{x.ten}</td><td className="px-3 py-2">{x.kho}</td>
                    <td className={clsx('so px-3 py-2 text-right font-semibold', x.so_luong < 0 && 'text-rose-600')}>{so(x.so_luong)} {x.don_vi}</td>
                    {xemGia && <><td className="so px-3 py-2 text-right">{tien(x.don_gia_bq)}</td><td className="so px-3 py-2 text-right">{tien(x.gia_tri)}</td></>}
                    <td className="px-3 py-2 text-right">{coQuyen('kho.kiem_ke') && <button onClick={() => setHop({ kiemKe: x })} className="text-[12px] font-semibold text-accent-700 hover:underline">Kiểm kê</button>}</td>
                  </tr>))}
                {!ds.length && <tr><td colSpan={7} className="px-4 py-8 text-center text-slate-500">Kho trống — hàng vào kho khi nhận hàng đơn mua.</td></tr>}
              </tbody>
            </table>)}
          {tab === 'nhan' && (
            <table className="bang-dinh w-full min-w-[600px] text-[13px]">
              <thead className="bg-slate-50"><tr><th className={TH}>Đơn mua</th><th className={TH}>Nhà cung cấp</th><th className={TH}>Trạng thái</th><th className={TH}>Hẹn giao</th><th className={TH}>Kho</th></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {ds.map((d) => (
                  <tr key={d.id} onClick={() => setHop({ don: d.id })} className="cursor-pointer hover:bg-slate-50">
                    <td className="so px-3 py-2 font-semibold text-accent-700">{d.ma}</td><td className="px-3 py-2">{d.ncc || '—'}</td>
                    <td className="px-3 py-2"><Nhan mau={TT_DON[d.trang_thai][1]}>{TT_DON[d.trang_thai][0]}</Nhan></td>
                    <td className="so px-3 py-2">{d.ngay_hen_giao ? ngayVN(d.ngay_hen_giao) : '—'}</td><td className="px-3 py-2">{d.kho || '—'}</td>
                  </tr>))}
                {!ds.length && <tr><td colSpan={5} className="px-4 py-8 text-center text-slate-500">Không có đơn mua nào chờ nhận hàng.</td></tr>}
              </tbody>
            </table>)}
          {tab === 'so' && (
            <table className="bang-dinh w-full min-w-[760px] text-[13px]">
              <thead className="bg-slate-50"><tr><th className={TH}>Thời điểm</th><th className={TH}>Loại</th><th className={TH}>Hàng</th><th className={clsx(TH, 'text-right')}>SL</th><th className={TH}>Cho thẻ / đơn mua</th><th className={TH}>Người ghi</th><th className={TH}>Ghi chú</th></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {ds.map((r) => (
                  <tr key={r.id}>
                    <td className="so px-3 py-2 text-slate-500">{gioNgayVN(r.luc)}</td><td className="px-3 py-2"><Nhan mau={LOAI[r.loai][1]}>{LOAI[r.loai][0]}</Nhan></td>
                    <td className="px-3 py-2">{r.hang}</td><td className="so px-3 py-2 text-right">{r.loai === 'xuat' ? '−' : r.so_luong > 0 && r.loai === 'dieu_chinh' ? '+' : ''}{so(Math.abs(r.so_luong))} {r.don_vi}</td>
                    <td className="px-3 py-2">{r.the || r.don_mua || ''}</td><td className="px-3 py-2 text-slate-600">{r.nguoi}</td><td className="px-3 py-2 text-slate-600">{r.ghi_chu}</td>
                  </tr>))}
                {!ds.length && <tr><td colSpan={7} className="px-4 py-8 text-center text-slate-500">Sổ kho chưa có dòng nào.</td></tr>}
              </tbody>
            </table>)}
          {tab === 'kho' && (
            <ul className="divide-y divide-slate-100 text-[13px]">
              {ds.map((k) => <li key={k.id} className={clsx('flex items-center gap-3 px-4 py-3', !k.dang_dung && 'text-slate-400')}><Warehouse className="size-4 text-slate-400" aria-hidden />
                <span className="font-medium">{k.ten}</span><span className="text-slate-500">{k.dia_chi}</span></li>)}
              {!ds.length && <li className="px-4 py-8 text-center text-slate-500">Chưa có kho.</li>}
            </ul>)}
        </div>)}
      {hop?.xuat && <HopXuat dsKho={khoDung} ton={ton} dong={() => setHop(null)} xong={xong} />}
      {hop?.kiemKe && <HopKiemKe x={hop.kiemKe} dong={() => setHop(null)} xong={xong} />}
      {hop?.kho && <HopKho dong={() => setHop(null)} xong={xong} />}
      {hop?.don && <HopDonMua id={hop.don} dong={() => setHop(null)} xong={xong} />}
    </div>
  );
}
