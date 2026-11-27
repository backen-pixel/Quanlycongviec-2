/**
 * Một chứng từ bán hàng (086): tờ in (In / Lưu PDF bằng trình duyệt), đổi trạng thái, chuyển tiếp báo giá → đơn → hoá đơn,
 * ghi / xoá khoản thu của hoá đơn. Thanh công cụ và khung thu tiền không in (print:hidden). Quyền do hàm SQL quyết.
 * 191: hộp thoại khi chuyển (hạn, ghi chú, điều khoản), xoá báo giá nháp, tờ in có MST khách, diễn giải dòng, chiết khấu tổng,
 * điều khoản, số tiền bằng chữ.
 */
import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { ArrowLeft, ArrowRight, Loader2, Printer, Trash2, XCircle } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { homNay, ngayVN, tienVN } from '../lib/dinhDang';
import { BaoLoi } from '../components/HuyHieu';
import ONgay from '../components/ONgay';
import { HINH_THUC, HopChungTu, khoiNhom, TT, TT_THEO_LOAI, TrangThai } from '../components/module/khoi/KhoiChungTu';
import { tienBangChu } from '../lib/tienChu';

const TEN_IN = { bao_gia: 'BÁO GIÁ', don_hang: 'ĐƠN HÀNG', hoa_don: 'HOÁ ĐƠN BÁN HÀNG' };
const soVN = (v) => Number(v).toLocaleString('vi-VN');

function ThuTien({ c, xong }) {
  const conNo = Number(c.tong_tien) - Number(c.da_thu);
  const [f, setF] = useState({ so_tien: conNo || '', ngay: homNay(), hinh_thuc: 'chuyen_khoan', dot_id: '', ghi_chu: '' });
  const [dot, setDot] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get(`/chung-tu/ban-ghi/${c.ban_ghi_id}`).then((r) => setDot(r.data.dot)).catch(() => setDot([])); }, [c.ban_ghi_id, c.da_thu]);
  useEffect(() => setF((x) => ({ ...x, so_tien: conNo || '' })), [conNo]);
  async function lam(fn) {
    setLoi(''); setDang(true);
    try { await fn(); xong(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  const duoc = c.quyen.chot && c.trang_thai !== 'huy';
  return (
    <section className="the mx-auto mt-6 max-w-4xl space-y-4 p-5 sm:p-6 print:hidden">
      <div className="flex flex-wrap items-baseline justify-between gap-2"><h2 className="text-lg font-semibold">Khoản thu</h2>
        <span className="so text-xs text-slate-500">Đã thu {tienVN(c.da_thu)} · còn nợ <b className={conNo > 0 ? 'text-rose-600' : 'text-emerald-700'}>{tienVN(conNo)}</b></span></div>
      <BaoLoi>{loi}</BaoLoi>
      {!c.thu.length ? <p className="text-[13px] text-slate-500">Chưa thu khoản nào.</p> : (
        <ul className="divide-y divide-slate-100 text-[13px]">{c.thu.map((k) => (
          <li key={k.id} className="flex items-center gap-3 py-1.5">
            <span className="w-24">{ngayVN(k.ngay)}</span><span className="so w-32 text-right font-semibold">{tienVN(k.so_tien)}</span>
            <span className="text-slate-500">{HINH_THUC[k.hinh_thuc]}{k.ghi_chu && ` · ${k.ghi_chu}`}</span>
            {c.quyen.chot && <button onClick={() => window.confirm(`Xoá khoản thu ${tienVN(k.so_tien)}?`) && lam(() => api.delete(`/chung-tu/thu/${k.id}`))}
              className="ml-auto rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá khoản thu ${tienVN(k.so_tien)}`}><Trash2 className="size-4" /></button>}
          </li>))}</ul>)}
      {duoc && conNo > 0 && (
        <form onSubmit={(e) => { e.preventDefault(); lam(() => api.post(`/chung-tu/${c.id}/thu`, { so_tien: Number(f.so_tien), ngay: f.ngay, hinh_thuc: f.hinh_thuc,
          dot_id: f.dot_id || null, ghi_chu: f.ghi_chu.trim() || null }).then(() => setF((x) => ({ ...x, dot_id: '', ghi_chu: '' })))); }} className="grid gap-2 rounded-lg bg-slate-50 p-3 sm:grid-cols-6">
          <label className="block sm:col-span-2"><span className="nhan-truong">Số tiền (còn nợ {tienVN(conNo)})</span>
            <input type="number" min="1" max={conNo} required value={f.so_tien} onChange={(e) => setF({ ...f, so_tien: e.target.value })} className="o-nhap so !h-9" /></label>
          <label className="block"><span className="nhan-truong">Ngày</span>
            <ONgay value={f.ngay} onChange={(e) => setF({ ...f, ngay: e.target.value })} className="o-nhap !h-9" /></label>
          <label className="block"><span className="nhan-truong">Hình thức</span>
            <select value={f.hinh_thuc} onChange={(e) => setF({ ...f, hinh_thuc: e.target.value })} className="o-nhap !h-9">
              {Object.entries(HINH_THUC).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
          <label className="block sm:col-span-2"><span className="nhan-truong">Đợt thanh toán</span>
            <select value={f.dot_id} onChange={(e) => setF({ ...f, dot_id: e.target.value })} className="o-nhap !h-9">
              <option value="">— Không theo đợt —</option>{dot.map((d) => <option key={d.id} value={d.id}>{d.ten} ({tienVN(d.so_tien)})</option>)}</select></label>
          <label className="block sm:col-span-5"><span className="nhan-truong">Ghi chú</span>
            <input value={f.ghi_chu} maxLength={1000} onChange={(e) => setF({ ...f, ghi_chu: e.target.value })} className="o-nhap !h-9" /></label>
          <button disabled={dang} className="nut nut-chinh !h-9 self-end">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Ghi khoản thu</button>
        </form>)}
    </section>
  );
}

export default function ChungTuChiTiet() {
  const { id } = useParams();
  const dieuHuong = useNavigate();
  const [c, setC] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [hop, setHop] = useState(false);
  const tai = useCallback(() => api.get(`/chung-tu/${id}`).then((r) => setC(r.data)).catch((e) => setLoi(loiCua(e))), [id]);
  useEffect(() => { setC(null); setLoi(''); tai(); }, [tai]);
  async function lam(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  if (!c) return <div className="p-4 md:p-8"><BaoLoi>{loi}</BaoLoi>{!loi && <div className="h-96 animate-pulse rounded-xl bg-slate-100" />}</div>;

  const duocDoi = c.loai === 'bao_gia' ? c.quyen.sua : c.quyen.chot;
  const conTiep = c.tiep?.find((x) => x.trang_thai !== 'huy');
  const ct = c.cong_ty || {};
  const conNo = Number(c.tong_tien) - Number(c.da_thu);
  const coQc = c.dong.some((d) => d.quy_cach);
  const mi = ct.mau_in || {};   // 251: mẫu in của công ty   // cột Quy cách chỉ in khi có dòng ghi quy cách

  return (
    <div className="p-4 md:p-8 print:p-0">
      <div className="mx-auto mb-4 flex max-w-4xl flex-wrap items-center gap-2 print:hidden">
        <Link to={`/modules/${c.the.module}?record=${c.the.id}`} className="nut nut-phu"><ArrowLeft className="size-4" aria-hidden />Thẻ #{c.the.so}</Link>
        <TrangThai ma={c.trang_thai} hetHan={c.het_han} />
        {dang && <Loader2 className="size-4 animate-spin text-accent-600" aria-hidden />}
        <div className="ml-auto flex flex-wrap gap-2">
          {duocDoi && c.loai !== 'hoa_don' && (
            <label className="flex items-center gap-1.5 text-[13px]"><span className="text-slate-500">Trạng thái</span>
              <select value={c.trang_thai} disabled={dang} onChange={(e) => lam(() => api.patch(`/chung-tu/${c.id}`, { trang_thai: e.target.value }))} className="o-nhap !h-9 !w-auto">
                {TT_THEO_LOAI[c.loai].map((k) => <option key={k} value={k}>{TT[k][0]}</option>)}</select></label>)}
          {c.loai === 'hoa_don' && c.quyen.chot && c.trang_thai !== 'huy' && !c.thu.length && (
            <button onClick={() => window.confirm('Huỷ hoá đơn này?') && lam(() => api.patch(`/chung-tu/${c.id}`, { trang_thai: 'huy' }))} className="nut nut-huy">
              <XCircle className="size-4" aria-hidden />Huỷ hoá đơn</button>)}
          {c.loai !== 'hoa_don' && c.quyen.chot && !conTiep && !['tu_choi', 'huy'].includes(c.trang_thai) && (
            <button disabled={dang} onClick={() => setHop(true)} className="nut nut-chinh">
              <ArrowRight className="size-4" aria-hidden />{c.loai === 'bao_gia' ? 'Lập đơn hàng' : 'Lập hoá đơn'}</button>)}
          {c.xoa_duoc && (
            <button disabled={dang} onClick={() => window.confirm(`Xoá báo giá nháp ${c.ma}? Không khôi phục được.`)
              && api.delete(`/chung-tu/${c.id}`).then(() => dieuHuong(`/modules/${c.the.module}?record=${c.the.id}`)).catch((e) => setLoi(loiCua(e)))} className="nut nut-huy">
              <Trash2 className="size-4" aria-hidden />Xoá báo giá nháp</button>)}
          <button onClick={() => window.print()} className="nut nut-phu"><Printer className="size-4" aria-hidden />In / Lưu PDF</button>
        </div>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {hop && <HopChungTu den={c.loai === 'bao_gia' ? 'don_hang' : 'hoa_don'} goc={c.ma} dong={() => setHop(false)} gui={async (body) => {
        const r = await api.post(`/chung-tu/${c.id}/chuyen`, body); setHop(false); dieuHuong(`/modules/crm/docs/${r.data}`);
      }} />}
      {(c.goc || conTiep) && (
        <p className="mx-auto mb-3 max-w-4xl text-[13px] text-slate-500 print:hidden">
          {c.goc && <>Lập từ <Link to={`/modules/crm/docs/${c.goc.id}`} className="font-mono font-semibold text-accent-700 hover:underline">{c.goc.ma}</Link>. </>}
          {conTiep && <>Đã chuyển thành <Link to={`/modules/crm/docs/${conTiep.id}`} className="font-mono font-semibold text-accent-700 hover:underline">{conTiep.ma}</Link>.</>}
        </p>)}

      {/* Tờ in */}
      <article className="the mx-auto max-w-4xl bg-white p-6 text-[13px] text-slate-800 md:p-10 print:max-w-none print:border-0 print:p-0 print:shadow-none">
        <header className="flex flex-wrap justify-between gap-4 border-b border-slate-300 pb-4">
          <div className="flex min-w-0 gap-3">
            {mi.logo && <img src={mi.logo} alt="" className="h-16 w-auto max-w-[140px] shrink-0 object-contain" />}
            <div className="min-w-0"><div className="text-base font-bold uppercase text-navy-900">{ct.ten}</div>
              {ct.dia_chi && <div>{ct.dia_chi}</div>}
              <div className="text-slate-600">{[ct.so_dien_thoai && `ĐT: ${ct.so_dien_thoai}`, mi.hotline && `Hotline: ${mi.hotline}`, ct.email, mi.website, ct.ma_so_thue && `MST: ${ct.ma_so_thue}`].filter(Boolean).join(' · ')}</div></div></div>
          <div className="text-right"><h1 className="text-2xl font-bold tracking-wide text-navy-900">{mi[`tieu_de_${c.loai}`] || TEN_IN[c.loai]}</h1>
            <div className="font-mono font-semibold">Số: {c.ma}</div><div>Ngày: {ngayVN(c.ngay)}</div>
            {c.han && <div>{c.loai === 'bao_gia' ? 'Hiệu lực đến' : 'Hạn thanh toán'}: {ngayVN(c.han)}</div>}</div>
        </header>
        <section className="grid gap-1 py-4 sm:grid-cols-2">
          <div><span className="text-slate-500">Khách hàng: </span><b>{c.khach?.ten || '—'}</b></div>
          <div><span className="text-slate-500">Điện thoại: </span>{c.khach?.sdt || '—'}</div>
          {c.khach?.ten_cong_ty && <div><span className="text-slate-500">Đơn vị: </span>{c.khach.ten_cong_ty}</div>}
          {c.khach?.ma_so_thue && <div><span className="text-slate-500">Mã số thuế: </span>{c.khach.ma_so_thue}</div>}
          <div className="sm:col-span-2"><span className="text-slate-500">Địa chỉ: </span>{c.khach?.dia_chi || '—'}</div>
          <div className="sm:col-span-2"><span className="text-slate-500">Nội dung: </span>{c.the.tieu_de}{c.the.phu_trach && <span className="text-slate-500"> · Phụ trách: {c.the.phu_trach}</span>}</div>
        </section>
        {c.loai === 'bao_gia' && mi.loi_chao && <p className="mb-3 whitespace-pre-wrap">{mi.loi_chao}</p>}
        <div className="overflow-x-auto">
          <table className="w-full min-w-[640px] border-collapse text-[12.5px]">
            <thead><tr className="border-y border-slate-300 bg-slate-50 text-left text-[11px] uppercase text-slate-600">
              <th className="px-2 py-2">#</th><th className="px-2">Hàng hoá / dịch vụ</th>{coQc && <th className="px-2">Quy cách</th>}<th className="px-2">ĐVT</th><th className="px-2 text-right">SL</th>
              <th className="px-2 text-right">Đơn giá</th><th className="px-2 text-right">CK</th><th className="px-2 text-right">Thuế</th><th className="px-2 text-right">Thành tiền</th></tr></thead>
            {/* 250: dòng liền nhau cùng nhóm hạng mục in chung một khối, có tổng nhóm; hàng tặng ghi "Tặng" */}
            {khoiNhom(c.dong).map((k) => (
              <tbody key={k.dau}>
                {k.nhom && <tr className="border-b border-slate-200 bg-slate-50 font-bold">
                  <td colSpan={coQc ? 8 : 7} className="px-2 py-1.5 uppercase">{k.nhom}</td>
                  <td className="so px-2 text-right">{soVN(c.dong.slice(k.dau, k.cuoi + 1).reduce((a, d) => a + Number(d.thanh_tien), 0))}</td></tr>}
                {c.dong.slice(k.dau, k.cuoi + 1).map((d, j) => (
                  <tr key={j} className="border-b border-slate-200 align-top">
                    <td className="px-2 py-1.5">{k.dau + j + 1}</td><td className="px-2 py-1.5">{d.ten}{d.ma && <span className="ml-1 font-mono text-[11px] text-slate-400">{d.ma}</span>}
                      {d.mo_ta && <div className="whitespace-pre-wrap text-[11.5px] text-slate-500">{d.mo_ta}</div>}</td>
                    {coQc && <td className="px-2 py-1.5 text-[11.5px]">{d.quy_cach}</td>}
                    <td className="px-2 py-1.5">{d.don_vi}</td>
                    <td className="so px-2 py-1.5 text-right">{soVN(d.so_luong)}{Number(d.he_so) !== 1 && <div className="text-[10.5px] text-slate-500">× {soVN(d.he_so)}</div>}</td>
                    <td className="so px-2 py-1.5 text-right">{d.tang ? '' : soVN(d.don_gia)}</td>
                    <td className="so px-2 py-1.5 text-right">{Number(d.chiet_khau) && !d.tang ? `${soVN(d.chiet_khau)}%` : ''}</td><td className="so px-2 py-1.5 text-right">{Number(d.thue) ? `${soVN(d.thue)}%` : ''}</td>
                    <td className="so px-2 py-1.5 text-right">{d.tang ? <i>Tặng</i> : soVN(d.thanh_tien)}</td></tr>))}
              </tbody>))}
          </table>
        </div>
        <dl className="ml-auto mt-3 grid max-w-xs grid-cols-2 gap-x-4 gap-y-0.5">
          <dt className="text-slate-500">Cộng tiền hàng</dt><dd className="so text-right">{tienVN(c.tong_truoc_thue)}</dd>
          {Number(c.tien_chiet_khau) > 0 && <><dt className="text-slate-500">Chiết khấu{c.chiet_khau_kieu === 'phan_tram' && ` ${soVN(c.chiet_khau)}%`}</dt>
            <dd className="so text-right">−{tienVN(c.tien_chiet_khau)}</dd></>}
          <dt className="text-slate-500">Thuế</dt><dd className="so text-right">{tienVN(c.tien_thue)}</dd>
          <dt className="font-bold">Tổng cộng</dt><dd className="so text-right text-base font-bold text-navy-900">{tienVN(c.tong_tien)}</dd>
          {c.loai === 'hoa_don' && <><dt className="text-slate-500">Đã thu</dt><dd className="so text-right">{tienVN(c.da_thu)}</dd>
            <dt className="font-semibold">Còn phải thu</dt><dd className="so text-right font-semibold">{tienVN(conNo)}</dd></>}
        </dl>
        <p className="mt-3 text-right italic"><span className="text-slate-500">Bằng chữ: </span>{tienBangChu(c.tong_tien)}.</p>
        {c.dieu_khoan && <p className="mt-4 whitespace-pre-wrap"><span className="text-slate-500">Điều khoản thanh toán: </span>{c.dieu_khoan}</p>}
        {c.ghi_chu && <p className="mt-2 whitespace-pre-wrap"><span className="text-slate-500">Ghi chú: </span>{c.ghi_chu}</p>}
        {mi.bao_hanh && <p className="mt-2 whitespace-pre-wrap"><span className="text-slate-500">Bảo hành: </span>{mi.bao_hanh}</p>}
        {mi.ngan_hang && <p className="mt-2 whitespace-pre-wrap"><span className="text-slate-500">Thông tin chuyển khoản: </span>{mi.ngan_hang}</p>}
        <footer className="mt-10 grid grid-cols-2 text-center text-[12.5px]">
          <div><b>{mi.ky_trai || 'Khách hàng'}</b><div className="text-slate-500">(Ký, ghi rõ họ tên)</div></div>
          <div><b>{mi.ky_phai || 'Người lập'}</b><div className="text-slate-500">(Ký, ghi rõ họ tên)</div><div className="mt-14">{c.nguoi_tao_ten}</div></div>
        </footer>
        {c.loai === 'hoa_don' && <p className="mt-6 text-center text-[11px] text-slate-400">Chứng từ nội bộ — không thay hoá đơn điện tử theo quy định thuế.</p>}
      </article>

      {c.loai === 'hoa_don' && <ThuTien c={c} xong={tai} />}
    </div>
  );
}
