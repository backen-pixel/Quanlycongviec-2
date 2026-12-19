/**
 * Mua hàng (264) — công ty đang chọn: yêu cầu vật tư chờ mua (từ thẻ Sản xuất) → chọn → lập đơn mua; danh sách đơn mua; nhà cung cấp.
 * Cần quyền thu_mua.xem; nút lập / gửi theo thu_mua.tao / thu_mua.duyet (hàm SQL kiểm lại).
 */
import { useCallback, useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ClipboardList, FileText, Loader2, Plus, Truck } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { ngayVN } from '../lib/dinhDang';
import { tien } from '../lib/module';
import { BaoLoi, DauTrang, HopThoai, Nhan } from '../components/HuyHieu';
import HopDonMua, { TT_DON } from '../components/thuMua/HopDonMua';
import { LOAI_MUA } from '../components/module/khoi/KhoiSanXuat';

const TAB = [['yeu_cau', 'Yêu cầu chờ mua', ClipboardList], ['don', 'Đơn mua', FileText], ['ncc', 'Nhà cung cấp', Truck]];
const TH = 'px-3 py-2 text-left text-[12px] font-semibold text-slate-500';

function HopNcc({ ncc, dong, xong }) {
  const { congTy } = useAuth();
  const [f, setF] = useState({ ten: '', sdt: '', email: '', ma_so_thue: '', dia_chi: '', ghi_chu: '', ...ncc, dang_dung: ncc?.dang_dung ?? true });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  async function luu() {
    setDang(true); setLoi('');
    const body = { cong_ty_id: congTy.id, ten: f.ten, sdt: f.sdt || '', email: f.email || null, ma_so_thue: f.ma_so_thue || '', dia_chi: f.dia_chi || null, ghi_chu: f.ghi_chu || null,
      ...(ncc && { dang_dung: f.dang_dung }) };
    try { await (ncc ? api.patch(`/thu-mua/ncc/${ncc.id}`, body) : api.post('/thu-mua/ncc', body)); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  const o = (k, nhan, p = {}) => <label className="block"><span className="nhan-truong">{nhan}</span><input value={f[k] || ''} onChange={(e) => setF({ ...f, [k]: e.target.value })} className="o-nhap" {...p} /></label>;
  return (
    <HopThoai tieuDe={ncc ? 'Sửa nhà cung cấp' : 'Thêm nhà cung cấp'} dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button onClick={luu} disabled={!f.ten.trim() || dang} className="nut nut-chinh">
        {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button></>}>
      <div className="grid gap-3 sm:grid-cols-2">
        {o('ten', 'Tên nhà cung cấp *', { maxLength: 200 })}{o('sdt', 'Số điện thoại', { inputMode: 'tel', maxLength: 16 })}
        {o('email', 'Email', { maxLength: 200 })}{o('ma_so_thue', 'Mã số thuế', { maxLength: 14 })}
        <div className="sm:col-span-2">{o('dia_chi', 'Địa chỉ', { maxLength: 500 })}</div>
        <div className="sm:col-span-2">{o('ghi_chu', 'Ghi chú', { maxLength: 2000 })}</div>
        {ncc && <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" checked={f.dang_dung} onChange={(e) => setF({ ...f, dang_dung: e.target.checked })} className="size-4 accent-accent-600" />Đang giao dịch</label>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
    </HopThoai>
  );
}

export default function MuaHang() {
  const { congTy, coQuyen } = useAuth();
  const [tham, setTham] = useSearchParams();
  const tab = TAB.find(([k]) => k === tham.get('tab'))?.[0] || 'yeu_cau';
  const [dl, setDl] = useState(null);   // { tab, v } — chỉ vẽ dữ liệu của đúng tab đã tải (đổi tab không vẽ dòng của tab cũ)
  const [loi, setLoi] = useState('');
  const [chon, setChon] = useState([]);
  const [hop, setHop] = useState(null);   // { id } | { yeuCau } đơn mua · { ncc } nhà cung cấp
  const ct = congTy?.id;
  const ds = dl?.tab === tab ? dl.v : null;
  const tai = useCallback(() => {
    if (!ct) return;
    setLoi('');
    const duong = { yeu_cau: '/thu-mua/yeu-cau-cho', don: '/thu-mua/don', ncc: '/thu-mua/ncc' }[tab];
    api.get(duong, { params: { cong_ty_id: ct } }).then((r) => setDl({ tab, v: r.data })).catch((e) => setLoi(loiCua(e)));
  }, [ct, tab]);
  useEffect(() => { setChon([]); tai(); }, [tai]);
  if (!coQuyen('thu_mua.xem')) return <div className="p-8"><BaoLoi>Bạn chưa có quyền xem thu mua ở {congTy?.ten}.</BaoLoi></div>;
  const xong = () => { setHop(null); setChon([]); tai(); };
  const chonDs = (ds || []).filter((y) => chon.includes(y.id));
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Thu mua – Kho', 'Mua hàng']} tieuDe="Mua hàng" phu={<span className="text-[13px] text-slate-500">{congTy?.ten}</span>}>
        {tab === 'don' && coQuyen('thu_mua.tao') && <button onClick={() => setHop({ yeuCau: [] })} className="nut nut-chinh"><Plus className="size-4" aria-hidden />Đơn mua mới</button>}
        {tab === 'ncc' && coQuyen('thu_mua.tao') && <button onClick={() => setHop({ ncc: null })} className="nut nut-chinh"><Plus className="size-4" aria-hidden />Thêm nhà cung cấp</button>}
      </DauTrang>
      <div className="mb-4 flex gap-1 overflow-x-auto overflow-y-hidden border-b border-slate-200 max-md:flex-wrap" role="tablist" aria-label="Mục mua hàng">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTham({ tab: k })}
            className={clsx('-mb-px flex shrink-0 items-center gap-1.5 border-b-2 px-3 py-3 text-sm font-semibold', tab === k ? 'border-accent-600 text-accent-600' : 'border-transparent text-slate-500 hover:text-navy-900')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {!ds ? <div className="h-48 animate-pulse rounded-xl bg-slate-100" /> : (
        <div className="the overflow-x-auto">
          {tab === 'yeu_cau' && (<>
            {coQuyen('thu_mua.tao') && <div className="flex items-center justify-between gap-2 border-b border-slate-100 px-4 py-3 text-[13px]">
              <span className="text-slate-500">Chọn yêu cầu (cùng nhà cung cấp) rồi lập đơn mua.</span>
              <button onClick={() => setHop({ yeuCau: chonDs })} disabled={!chonDs.length} data-huong-dan="lap-don-mua" className="nut nut-chinh !h-9 text-[13px]">
                <FileText className="size-4" aria-hidden />Lập đơn mua{chonDs.length ? ` (${chonDs.length})` : ''}</button></div>}
            <table className="bang-dinh-2 w-full min-w-[720px] text-[13px]">
              <thead className="bg-slate-50"><tr><th className="w-10 px-3" /><th className={TH}>Vật tư</th><th className={clsx(TH, 'text-right')}>SL</th><th className={TH}>Cần ngày</th><th className={TH}>Cho thẻ</th><th className={TH}>Người yêu cầu</th></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {ds.map((y) => (
                  <tr key={y.id} className={chon.includes(y.id) ? 'bg-accent-50/50' : ''}>
                    <td className="px-3"><input type="checkbox" disabled={y.trong_nhap || !coQuyen('thu_mua.tao')} checked={chon.includes(y.id)} aria-label={`Chọn ${y.ten}`}
                      onChange={(e) => setChon((c) => (e.target.checked ? [...c, y.id] : c.filter((x) => x !== y.id)))} className="size-4 accent-accent-600" /></td>
                    <td className="px-3 py-2 font-medium">{y.ten}{y.trong_nhap && <span className="ml-2"><Nhan mau="xam">trong đơn nháp</Nhan></span>}
                      {y.loai_mua && <span className="ml-2"><Nhan mau="lam">{LOAI_MUA[y.loai_mua] || y.loai_mua}</Nhan></span>}
                      {y.ghi_chu && <span className="block text-[12px] font-normal text-slate-500">{y.ghi_chu}</span>}</td>
                    <td className="so px-3 py-2 text-right">{Number(y.so_luong).toLocaleString('vi-VN')} {y.don_vi}</td>
                    <td className="so px-3 py-2">{y.can_ngay ? ngayVN(y.can_ngay) : <span className="text-slate-400">{y.ngay_lap ? `lắp ${ngayVN(y.ngay_lap)}` : '—'}</span>}</td>
                    <td className="px-3 py-2"><Link to={`/modules/san_xuat?record=${y.the_id}`} className="text-accent-700 hover:underline">#{y.the_so} {y.the}</Link></td>
                    <td className="px-3 py-2 text-slate-600">{y.nguoi_tao}</td>
                  </tr>))}
                {!ds.length && <tr><td colSpan={6} className="px-4 py-8 text-center text-slate-500">Không có yêu cầu vật tư nào đang chờ mua.</td></tr>}
              </tbody>
            </table></>)}
          {tab === 'don' && (
            <table className="bang-dinh w-full min-w-[720px] text-[13px]">
              <thead className="bg-slate-50"><tr><th className={TH}>Số</th><th className={TH}>Nhà cung cấp</th><th className={TH}>Trạng thái</th><th className={TH}>Ngày</th><th className={TH}>Hẹn giao</th><th className={clsx(TH, 'text-right')}>Tổng</th></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {ds.map((d) => (
                  <tr key={d.id} onClick={() => setHop({ id: d.id })} className="cursor-pointer hover:bg-slate-50">
                    <td className="so px-3 py-2 font-semibold text-accent-700">{d.ma}</td><td className="px-3 py-2">{d.ncc || '—'}</td>
                    <td className="px-3 py-2"><Nhan mau={TT_DON[d.trang_thai][1]}>{TT_DON[d.trang_thai][0]}</Nhan></td>
                    <td className="so px-3 py-2">{ngayVN(d.ngay)}</td><td className="so px-3 py-2">{d.ngay_hen_giao ? ngayVN(d.ngay_hen_giao) : '—'}</td>
                    <td className="so px-3 py-2 text-right">{tien(d.tong)}</td>
                  </tr>))}
                {!ds.length && <tr><td colSpan={6} className="px-4 py-8 text-center text-slate-500">Chưa có đơn mua.</td></tr>}
              </tbody>
            </table>)}
          {tab === 'ncc' && (
            <table className="bang-dinh w-full min-w-[640px] text-[13px]">
              <thead className="bg-slate-50"><tr><th className={TH}>Tên</th><th className={TH}>SĐT</th><th className={TH}>MST</th><th className={TH}>Địa chỉ</th><th className={TH} /></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {ds.map((n) => (
                  <tr key={n.id} onClick={() => coQuyen('thu_mua.tao') && setHop({ ncc: n })} className={clsx(coQuyen('thu_mua.tao') && 'cursor-pointer hover:bg-slate-50', !n.dang_dung && 'text-slate-400')}>
                    <td className="px-3 py-2 font-medium">{n.ten}</td><td className="so px-3 py-2">{n.sdt}</td><td className="so px-3 py-2">{n.ma_so_thue}</td>
                    <td className="px-3 py-2">{n.dia_chi}</td><td className="px-3 py-2">{!n.dang_dung && <Nhan mau="xam">Ngừng</Nhan>}</td>
                  </tr>))}
                {!ds.length && <tr><td colSpan={5} className="px-4 py-8 text-center text-slate-500">Chưa có nhà cung cấp.</td></tr>}
              </tbody>
            </table>)}
        </div>)}
      {hop && 'ncc' in hop && <HopNcc ncc={hop.ncc} dong={() => setHop(null)} xong={xong} />}
      {hop && !('ncc' in hop) && <HopDonMua id={hop.id} yeuCau={hop.yeuCau} dong={() => setHop(null)} xong={xong} />}
    </div>
  );
}
