/**
 * Khách hàng của module (CRM dùng trước, docs/14 #4): danh sách doi_tac (tìm, lọc HopLoc, trùng SĐT) và chi tiết một khách
 * kèm các thẻ Lead / Deal / Khách, hội thoại, sửa thông tin, gộp khách trùng SĐT. API: /khach-hang (070, 071).
 * 190–192: MST + tên công ty khách; cột "Còn nợ" và khối chứng từ / công nợ (chỉ người được xem tiền — SQL lọc từng thẻ); nút tạo thẻ cho khách.
 */
import { useEffect, useState } from 'react';
import { Link, Navigate, useNavigate, useParams } from 'react-router-dom';
import { FileText, Layers, Loader2, Merge, MessagesSquare, Plus, Save, Search, Users } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useModules, TEN_PIPELINE } from '../lib/module';
import { chuCaiDau, gioNgayVN, ngayCuaLuc, ngayVN, tienVN } from '../lib/dinhDang';
import { BaoLoi, ChuCai, DauTrang, HopThoai, Nhan, TheSo } from '../components/HuyHieu';
import { Khoi } from '../components/module/Khoi';
import HopLoc from '../components/HopLoc';
import PhanTrang from '../components/PhanTrang';
import { NGUON } from '../components/module/KhoiKhach';
import { kenhCua } from '../components/mxh/kenh';
import { TEN_LOAI, TrangThai } from '../components/module/khoi/KhoiChungTu';

const tenNguon = (ma) => NGUON[ma] || ma || 'Chưa rõ';
const ThongBao = ({ children }) => (children ? <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{children}</p> : null);
const O_KHACH = [['ten', 'Tên khách *', 'text', 200], ['sdt', 'Số điện thoại', 'tel', 30], ['email', 'Email', 'email', 200], ['dia_chi', 'Địa chỉ', 'text', 500],
  ['ten_cong_ty', 'Tên công ty (xuất hoá đơn)', 'text', 200], ['ma_so_thue', 'Mã số thuế', 'text', 14]];

/** Module theo :ma + kiểm quyền xem; trả [module, chặn] — chặn là phần tử hiện thay trang khi chưa sẵn sàng / không quyền. */
function useModuleTrang() {
  const { ma } = useParams();
  const { congTy, coQuyen } = useAuth();
  const ds = useModules(congTy?.id);
  const m = ds?.find((x) => x.ma === ma);
  if (ds && !m) return [null, <Navigate to="/dashboard" replace />];
  if (!m) return [null, <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>];
  if (!coQuyen(`${ma}.xem`)) return [null, <div className="p-8"><BaoLoi>Cần quyền xem mục {m.ten} để xem khách hàng.</BaoLoi></div>];
  return [m, null];
}

/** Ô nhập thông tin khách (dùng chung cho thêm và sửa). */
function OKhach({ gt, doi, khoa, motCot }) {
  return (
    <fieldset disabled={khoa} className={motCot ? 'grid gap-3' : 'grid gap-3 sm:grid-cols-2'}>
      {O_KHACH.map(([f, nhan, kieu, max]) => (
        <label key={f} className="block"><span className="nhan-truong">{nhan}</span>
          <input type={kieu} value={gt[f] || ''} maxLength={max} onChange={(e) => doi({ ...gt, [f]: e.target.value })} className="o-nhap disabled:bg-slate-50" /></label>
      ))}
      <label className={motCot ? 'block' : 'block sm:col-span-2'}><span className="nhan-truong">Ghi chú về khách</span>
        <textarea rows={3} value={gt.ghi_chu || ''} maxLength={2000} onChange={(e) => doi({ ...gt, ghi_chu: e.target.value })} className="o-nhap !h-auto py-2 disabled:bg-slate-50" /></label>
    </fieldset>
  );
}

function HopThemKhach({ congTyId, dong, xong }) {
  const [gt, setGt] = useState({ ten: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  async function luu() {
    setDang(true); setLoi('');
    const du = Object.fromEntries(Object.entries(gt).map(([k, v]) => [k, v.trim() || null]).filter(([, v]) => v));
    try { const r = await api.post('/khach-hang', { cong_ty_id: congTyId, ...du }); xong(r.data.id); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Thêm khách" moTa="Khách thêm tay có nguồn “Nhập tay”." dong={dong} rong="max-w-xl"
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dang || !gt.ten.trim()} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Plus className="size-4" aria-hidden />}Thêm khách</button></>}>
      <div className="space-y-3"><OKhach gt={gt} doi={setGt} /><BaoLoi>{loi}</BaoLoi></div>
    </HopThoai>
  );
}

const LOC_TRONG = { nguon: '', the: '', trung: '' };

export default function KhachHang() {
  const [module, chan] = useModuleTrang();
  const { congTy } = useAuth();
  const di = useNavigate();
  const [tim, setTim] = useState('');
  const [timTre, setTimTre] = useState('');
  const [loc, setLoc] = useState(LOC_TRONG);
  const [trang, setTrang] = useState(1);
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [moThem, setMoThem] = useState(false);
  useEffect(() => { const h = setTimeout(() => { setTimTre(tim.trim()); setTrang(1); }, 300); return () => clearTimeout(h); }, [tim]);
  useEffect(() => {
    if (!module || !congTy) return;
    let bo = false;
    setLoi('');
    const params = { cong_ty_id: congTy.id, trang, ...(timTre && { tim: timTre }), ...Object.fromEntries(Object.entries(loc).filter(([, v]) => v)) };
    api.get('/khach-hang', { params }).then((r) => { if (!bo) setKq(r.data); }).catch((e) => { if (!bo) { setKq({ tong: 0, ds: [], co: 50 }); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [module, congTy, timTre, loc, trang]);
  if (chan) return chan;
  const datLoc = (k, v) => { setLoc({ ...loc, [k]: v }); setTrang(1); };
  const chip = [
    loc.nguon && { khoa: 'nguon', nhan: `Nguồn: ${tenNguon(loc.nguon)}`, bo: () => datLoc('nguon', '') },
    loc.the && { khoa: 'the', nhan: loc.the === 'co' ? 'Có thẻ' : 'Chưa có thẻ', bo: () => datLoc('the', '') },
    loc.trung && { khoa: 'trung', nhan: 'Trùng SĐT', bo: () => datLoc('trung', '') },
  ].filter(Boolean);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Khách hàng']} tieuDe="Khách hàng"
        phu={kq && <span className="so text-[13px] font-medium text-slate-500">{kq.tong} khách</span>}>
        <button onClick={() => setMoThem(true)} className="nut nut-chinh"><Plus className="size-4" aria-hidden />Thêm khách</button>
      </DauTrang>

      <div className="mb-6 flex flex-wrap items-start gap-3">
        <label className="relative min-w-[220px] flex-1 sm:max-w-md">
          <span className="sr-only">Tìm khách</span>
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm theo tên, số điện thoại, email…" className="o-nhap pl-9" />
        </label>
        <HopLoc khoa="khach-hang" tieuDe="Bộ lọc khách" onXoa={() => { setLoc(LOC_TRONG); setTrang(1); }} chip={chip}>
          <label className="block"><span className="nhan-truong">Nguồn</span>
            <select value={loc.nguon} onChange={(e) => datLoc('nguon', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option>
              {(kq?.cac_nguon || []).map((n) => <option key={n} value={n}>{tenNguon(n)}</option>)}
            </select></label>
          <label className="block"><span className="nhan-truong">Thẻ CRM</span>
            <select value={loc.the} onChange={(e) => datLoc('the', e.target.value)} className="o-nhap !h-9">
              <option value="">Tất cả</option><option value="co">Có thẻ</option><option value="chua">Chưa có thẻ</option>
            </select></label>
          <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" checked={!!loc.trung} onChange={(e) => datLoc('trung', e.target.checked ? '1' : '')} />
            Chỉ khách trùng số điện thoại</label>
        </HopLoc>
      </div>

      <BaoLoi>{loi}</BaoLoi>
      <div className="the overflow-hidden">
        {!kq ? <div className="m-4 h-48 animate-pulse rounded-lg bg-slate-100" /> : !kq.ds.length ? (
          <p className="py-10 text-center text-[13px] text-slate-500">
            {timTre || chip.length ? 'Không có khách khớp tìm kiếm / bộ lọc. Thử bỏ bớt bộ lọc.' : 'Chưa có khách nào bạn xem được. Khách từ Facebook / Zalo tự vào đây; bấm “Thêm khách” để nhập tay.'}</p>
        ) : (
          // bản vẽ 07: bảng, cột tên rộng nhất có avatar; cả dòng bấm được, tên là liên kết cho bàn phím.
          // Điện thoại: danh sách thẻ (docs/05 mục 11) — bảng 640px cuộn ngang thì chỉ thấy cột tên, che mất SĐT.
          <>
          <ul className="divide-y divide-slate-100 md:hidden">
            {kq.ds.map((k) => (
              <li key={k.id}><Link to={k.id} className="flex items-start gap-3 px-4 py-3 active:bg-slate-50">
                <ChuCai chu={chuCaiDau(k.ten)} />
                <span className="min-w-0 flex-1">
                  <span className="flex items-center gap-2"><span className="truncate text-sm font-semibold">{k.ten}</span>
                    {k.so_trung > 0 && <Nhan mau="vang">Trùng SĐT</Nhan>}</span>
                  <span className="so mt-0.5 block text-[13px] text-slate-700">{k.sdt || '—'}</span>
                  <span className="mt-1 flex flex-wrap items-center gap-x-2 gap-y-1 text-[12px] text-slate-500">
                    <Nhan mau={k.so_the ? 'lam' : 'xam'}>{k.so_the} thẻ</Nhan>{tenNguon(k.nguon)}
                    {kq.xem_tien && k.con_no != null && <span className={`so ${Number(k.con_no) > 0 ? 'font-semibold text-rose-600' : ''}`}>Nợ {tienVN(k.con_no)}</span>}
                    <span className="so ml-auto">{ngayCuaLuc(k.cap_nhat_luc)}</span></span>
                </span></Link></li>))}
          </ul>
          <div className="overflow-x-auto max-md:hidden">
            <table className="w-full min-w-[640px] text-[13px]">
              <thead><tr className="border-b border-slate-200 text-left [&>th]:nhan-nho [&>th]:px-4 [&>th]:py-3.5">
                <th>Khách</th><th>Số điện thoại</th><th>Nguồn</th><th>Số thẻ</th>{kq.xem_tien && <th className="text-right">Còn nợ</th>}<th className="text-right">Cập nhật</th></tr></thead>
              <tbody className="divide-y divide-slate-100">
                {kq.ds.map((k) => (
                  <tr key={k.id} onClick={() => di(k.id)} className="cursor-pointer hover:bg-slate-50">
                    <td className="px-4 py-3"><span className="flex min-w-0 items-center gap-3">
                      <ChuCai chu={chuCaiDau(k.ten)} />
                      <Link to={k.id} onClick={(e) => e.stopPropagation()} className="truncate text-sm font-semibold hover:text-accent-700 hover:underline">{k.ten}</Link>
                      {k.so_trung > 0 && <Nhan mau="vang">Trùng SĐT</Nhan>}</span></td>
                    <td className="so whitespace-nowrap px-4 py-3 text-slate-700">{k.sdt || '—'}</td>
                    <td className="px-4 py-3 text-slate-600">{tenNguon(k.nguon)}</td>
                    <td className="px-4 py-3"><Nhan mau={k.so_the ? 'lam' : 'xam'}>{k.so_the} thẻ</Nhan></td>
                    {kq.xem_tien && <td className={`so whitespace-nowrap px-4 py-3 text-right ${Number(k.con_no) > 0 ? 'font-semibold text-rose-600' : 'text-slate-500'}`}>
                      {k.con_no == null ? '—' : tienVN(k.con_no)}</td>}
                    <td className="so whitespace-nowrap px-4 py-3 text-right text-xs text-slate-500">{ngayCuaLuc(k.cap_nhat_luc)}</td>
                  </tr>))}
              </tbody>
            </table>
          </div>
          </>
        )}
        {kq?.tong > 0 && <PhanTrang trang={trang} tong={kq.tong} soDong={kq.co} doiTrang={setTrang} nhan="khách" />}
      </div>
      {moThem && <HopThemKhach congTyId={congTy.id} dong={() => setMoThem(false)} xong={(id) => di(id)} />}
    </div>
  );
}

/** Chi tiết một khách: thông tin (sửa nếu được), thẻ, hội thoại, khách trùng SĐT + gộp. */
export function ChiTietKhach() {
  const [module, chan] = useModuleTrang();
  const { id } = useParams();
  const [d, setD] = useState(undefined);   // undefined = đang tải, null = không thấy
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [lan, setLan] = useState(0);
  const [gt, setGt] = useState(null);
  const [dang, setDang] = useState(false);
  const [chon, setChon] = useState([]);
  const [hoiGop, setHoiGop] = useState(false);
  const [ct, setCt] = useState(null);   // chứng từ + công nợ (192); null = đang tải / lỗi / không quyền tiền → không hiện khối
  const { coQuyen } = useAuth();
  const di = useNavigate();
  useEffect(() => {
    let bo = false;
    setCt(null);
    api.get(`/khach-hang/${id}/chung-tu`).then((r) => { if (!bo) setCt(r.data?.xem_tien ? r.data : null); }).catch(() => {});
    return () => { bo = true; };
  }, [id, lan]);
  useEffect(() => {
    let bo = false;
    setLoi('');
    api.get(`/khach-hang/${id}`).then((r) => { if (!bo) { setD(r.data); setGt(r.data.khach); setChon([]); } })
      .catch((e) => { if (!bo) { setD(null); setLoi(e.response?.status === 404 ? '' : loiCua(e)); } });
    return () => { bo = true; };
  }, [id, lan]);
  useEffect(() => setTb(''), [id]);
  if (chan) return chan;
  if (d === undefined) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!d) return (
    <div className="p-4 md:p-8"><BaoLoi thuLai={() => setLan((x) => x + 1)}>{loi}</BaoLoi>
      <p className="py-10 text-center text-[13px] text-slate-500">{!loi && 'Không tìm thấy khách, hoặc bạn không có quyền xem. '}<Link to=".." relative="path" className="font-semibold text-accent-700 hover:underline">Về danh sách khách</Link></p></div>);

  const k = d.khach;
  const doi = O_KHACH.map(([f]) => f).concat('ghi_chu').filter((f) => (gt[f] || '').trim() !== (k[f] || ''));
  async function luu() {
    setDang(true); setLoi(''); setTb('');
    try {
      await api.patch(`/khach-hang/${id}`, Object.fromEntries(doi.map((f) => [f, (gt[f] || '').trim() || null])));
      setTb('Đã lưu thông tin khách.'); setLan((x) => x + 1);
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  async function gop() {
    setDang(true); setLoi(''); setTb('');
    try {
      const r = await api.post(`/khach-hang/${id}/gop`, { bo: chon });
      setTb(`Đã gộp ${r.data.khach} khách: chuyển ${r.data.the} thẻ, ${r.data.hoi_thoai} hội thoại sang khách này.`);
      setHoiGop(false); setLan((x) => x + 1);
    } catch (e) { setLoi(loiCua(e)); setHoiGop(false); } finally { setDang(false); }
  }
  const dsGop = d.trung.filter((x) => chon.includes(x.id));

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Khách hàng', k.ten]} tieuDe={k.ten}
        phu={<span className="flex flex-wrap gap-1.5"><Nhan mau="lam">{tenNguon(k.nguon)}</Nhan>
          {k.kenh.map((c) => <Nhan key={c.kenh + c.ten_hien_thi} mau="xam">{tenNguon(c.kenh)}{c.ten_hien_thi && `: ${c.ten_hien_thi}`}</Nhan>)}</span>}>
        <Link to=".." relative="path" className="nut nut-phu"><Users className="size-4" aria-hidden /><span className="max-sm:sr-only">Danh sách khách</span></Link>
        {coQuyen(`${module.ma}.tao`) && <button onClick={() => di(`/modules/${module.ma}`, { state: { taoChoKhach: { id: k.id, ten: k.ten } } })} className="nut nut-chinh">
          <Plus className="size-4" aria-hidden />Tạo thẻ cho khách này</button>}
      </DauTrang>
      <div className="mb-4 space-y-2"><ThongBao>{tb}</ThongBao><BaoLoi>{loi}</BaoLoi></div>

      {/* bản vẽ 07b: hàng số liệu, cột trái thẻ + chứng từ / công nợ (chỉ người xem được tiền) + hội thoại, cột phải thông tin liên hệ */}
      <div className="mb-6 grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-3">
        <TheSo nhan="Số thẻ" so={d.the.length + (d.an_the || 0)} icon={Layers} tong="lam" phu={d.an_the > 0 ? `${d.an_the} thẻ bạn không xem được` : null} phuMau="text-slate-500" />
        <TheSo nhan="Hội thoại" so={d.hoi_thoai.length} icon={MessagesSquare} tong="tim" />
        <TheSo nhan="Khách trùng SĐT" so={d.trung.length} icon={Merge} tong={d.trung.length ? 'vang' : 'xanh'} />
      </div>

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-[minmax(0,1fr)_380px]">
        <div className="space-y-6">
          <Khoi tieuDe="Các thẻ của khách" phai={<Nhan mau="lam">{d.the.length} thẻ</Nhan>}
            chan={d.an_the > 0 && <span className="text-xs">Còn {d.an_the} thẻ bạn không có quyền xem.</span>}>
            {!d.the.length ? <p className="py-8 text-center text-[13px] text-slate-500">Khách chưa có thẻ nào bạn xem được. Gắn khách từ khối “Khách hàng” trong thẻ.</p> : (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[560px] text-[13px]">
                  <thead><tr className="bg-slate-50 text-left [&>th]:nhan-nho [&>th]:px-3 [&>th]:py-3">
                    <th className="rounded-l-lg">Thẻ</th><th>Pipeline</th><th>Giai đoạn</th><th>Phụ trách</th><th className="rounded-r-lg text-right">Ngày tạo</th></tr></thead>
                  <tbody className="divide-y divide-slate-100">
                    {d.the.map((b) => (
                      <tr key={b.id} className="hover:bg-slate-50">
                        <td className="max-w-[260px] px-3 py-3"><Link to={`/modules/${b.module_ma}?record=${b.id}`} className="block truncate font-semibold hover:text-accent-700 hover:underline">
                          <span className="so font-normal text-slate-500">#{b.so}</span> {b.tieu_de}</Link></td>
                        <td className="px-3 py-3"><Nhan mau={b.loai === 'thang' ? 'xanh' : b.loai === 'huy' ? 'do' : 'lam'}>{b.nhom ? TEN_PIPELINE[b.nhom] : b.module_ten}</Nhan></td>
                        <td className="px-3 py-3 text-slate-700">{b.buoc}</td>
                        <td className="px-3 py-3 text-slate-600">{b.phu_trach || 'Chưa giao'}</td>
                        <td className="so whitespace-nowrap px-3 py-3 text-right text-xs text-slate-500">{ngayCuaLuc(b.tao_luc)}</td>
                      </tr>))}
                  </tbody>
                </table>
              </div>
            )}
          </Khoi>

          {ct && (
            <Khoi tieuDe="Báo giá · Đơn · Hoá đơn" phai={<FileText className="size-4 text-slate-400" aria-hidden />}
              chan={<span className="text-xs">Chỉ chứng từ của thẻ bạn được xem giá trị tiền{ct.an_the > 0 ? ` — còn ${ct.an_the} thẻ có chứng từ bạn không xem được` : ''}.</span>}>
              <dl className="mb-4 grid grid-cols-3 gap-3 text-[13px]">
                <div className="rounded-lg bg-slate-50 px-3 py-2"><dt className="text-slate-500">Tổng hoá đơn</dt><dd className="so text-base font-bold">{tienVN(ct.tong_hoa_don)}</dd></div>
                <div className="rounded-lg bg-slate-50 px-3 py-2"><dt className="text-slate-500">Đã thu</dt><dd className="so text-base font-bold text-emerald-700">{tienVN(ct.da_thu)}</dd></div>
                <div className="rounded-lg bg-slate-50 px-3 py-2"><dt className="text-slate-500">Còn nợ</dt>
                  <dd className={`so text-base font-bold ${Number(ct.con_no) > 0 ? 'text-rose-600' : ''}`}>{tienVN(ct.con_no)}</dd></div>
              </dl>
              {!ct.chung_tu.length ? <p className="py-4 text-center text-[13px] text-slate-500">Khách chưa có báo giá, đơn hay hoá đơn nào bạn xem được. Lập từ khối “Báo giá · Đơn · Hoá đơn” trong thẻ.</p> : (
                <div className="overflow-x-auto">
                  <table className="w-full min-w-[560px] text-[13px]">
                    <thead><tr className="bg-slate-50 text-left [&>th]:nhan-nho [&>th]:px-3 [&>th]:py-3">
                      <th className="rounded-l-lg">Số</th><th>Loại</th><th>Ngày</th><th>Trạng thái</th><th className="text-right">Tổng tiền</th><th className="rounded-r-lg text-right">Còn nợ</th></tr></thead>
                    <tbody className="divide-y divide-slate-100">
                      {ct.chung_tu.map((x) => (
                        <tr key={x.id} className="hover:bg-slate-50">
                          <td className="px-3 py-3"><Link to={`/modules/crm/docs/${x.id}`} className="so whitespace-nowrap font-semibold text-accent-700 hover:underline">{x.ma}</Link>
                            <Link to={`/modules/${x.module}?record=${x.ban_ghi_id}`} className="so block text-xs text-slate-500 hover:underline">Thẻ #{x.the_so}</Link></td>
                          <td className="px-3 py-3">{TEN_LOAI[x.loai]}</td>
                          <td className="so whitespace-nowrap px-3 py-3">{ngayVN(x.ngay)}</td>
                          <td className="whitespace-nowrap px-3 py-3"><TrangThai ma={x.trang_thai} hetHan={x.het_han} /></td>
                          <td className="so whitespace-nowrap px-3 py-3 text-right font-semibold">{tienVN(x.tong_tien)}</td>
                          <td className="so whitespace-nowrap px-3 py-3 text-right">{x.con_no == null ? '—' : tienVN(x.con_no)}</td>
                        </tr>))}
                    </tbody>
                  </table>
                </div>)}
            </Khoi>)}

          <Khoi tieuDe="Hội thoại" phu={d.hoi_thoai.length ? `${d.hoi_thoai.length} hội thoại` : null}>
            {!d.hoi_thoai.length ? <p className="py-8 text-center text-[13px] text-slate-500">Chưa có hội thoại Facebook / Zalo nào bạn xem được.</p> : (
              <ul className="space-y-2.5">
                {d.hoi_thoai.map((h) => {
                  const { Icon, ten } = kenhCua(h.kenh);
                  const toi = h.ban_ghi_id && h.module_ma ? `/modules/${h.module_ma}?record=${h.ban_ghi_id}` : `/modules/marketing/social?channel=${h.kenh}&conversation=${h.id}`;
                  return (
                    <li key={h.id}>
                      <Link to={toi} className="flex flex-wrap items-center gap-x-3 gap-y-1 rounded-lg bg-slate-50 px-4 py-3 text-[13px] hover:bg-slate-100">
                        <span className="flex size-9 shrink-0 items-center justify-center rounded-lg bg-accent-50 text-accent-700"><Icon className="size-4" aria-hidden /></span>
                        <span className="min-w-0 flex-1"><span className="block truncate font-semibold" title={`${ten} · ${h.trang}`}>{h.trang}</span>
                          <span className="so text-xs text-slate-500">{h.so_tin} tin{h.tin_cuoi_luc ? ` · tin cuối ${gioNgayVN(h.tin_cuoi_luc)}` : ''}</span></span>
                        <span className="text-xs font-semibold text-accent-700">{h.ban_ghi_id ? 'Mở thẻ' : 'Mở hộp thư'}</span>
                      </Link>
                    </li>);
                })}
              </ul>
            )}
          </Khoi>
        </div>

        <aside className="space-y-6">
          <Khoi tieuDe="Thông tin liên hệ" phu={`Tạo ${ngayCuaLuc(k.tao_luc)}`}>
            <div className="space-y-4">
              <OKhach gt={gt} doi={setGt} khoa={!d.duoc_sua} motCot />
              {d.duoc_sua ? (
                <div className="flex justify-end">
                  <button onClick={luu} disabled={dang || !doi.length || !(gt.ten || '').trim()} className="nut nut-chinh">
                    {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu thông tin</button>
                </div>
              ) : <p className="text-[13px] text-slate-500">Chỉ xem: cần quyền sửa một thẻ của khách này để sửa thông tin.</p>}
            </div>
          </Khoi>

          <section className="the p-5">
            <h2 className="mb-1 flex items-center gap-2 font-semibold"><Merge className="size-4 text-slate-400" aria-hidden />Khách trùng SĐT</h2>
            {!d.trung.length ? <p className="text-[13px] text-slate-500">Không có khách nào khác cùng số điện thoại{k.sdt ? '' : ' (khách chưa có số)'}.</p> : (<>
              <p className="mb-3 text-[13px] text-slate-500">Chọn khách muốn gộp vào <b>{k.ten}</b>. Muốn giữ khách khác thì mở khách đó rồi gộp từ đó.</p>
              <ul className="mb-3 space-y-1.5">
                {d.trung.map((x) => (
                  <li key={x.id} className="flex items-center gap-2 rounded-lg bg-slate-50 px-3 py-2 text-[13px]">
                    {d.duoc_sua && <input type="checkbox" checked={chon.includes(x.id)} aria-label={`Chọn gộp ${x.ten}`}
                      onChange={(e) => setChon(e.target.checked ? [...chon, x.id] : chon.filter((c) => c !== x.id))} />}
                    <Link to={`../${x.id}`} relative="path" className="min-w-0 flex-1 truncate font-semibold text-accent-700 hover:underline">{x.ten}</Link>
                    <span className="so text-xs text-slate-500">{x.so_the} thẻ · {tenNguon(x.nguon)}</span>
                  </li>))}
              </ul>
              {d.duoc_sua && <button onClick={() => setHoiGop(true)} disabled={!chon.length} className="nut nut-huy w-full"><Merge className="size-4" aria-hidden />Gộp vào khách này</button>}
            </>)}
          </section>
        </aside>
      </div>

      {hoiGop && (
        <HopThoai tieuDe="Gộp khách" moTa="Không hoàn tác được." dong={() => !dang && setHoiGop(false)}
          chan={<><button onClick={() => setHoiGop(false)} disabled={dang} className="nut nut-phu">Huỷ</button>
            <button onClick={gop} disabled={dang} className="nut nut-huy">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Merge className="size-4" aria-hidden />}Gộp {dsGop.length} khách</button></>}>
          <div className="space-y-3 text-[13px]">
            <p>Mọi thẻ, hội thoại, định danh Facebook / Zalo của các khách dưới đây sẽ chuyển sang <b>{k.ten}</b>, rồi các khách này bị <b>xoá</b>:</p>
            <ul className="list-disc space-y-1 pl-5">{dsGop.map((x) => <li key={x.id}>{x.ten} — {x.so_the} thẻ</li>)}</ul>
            <p className="text-slate-500">Ô còn trống của {k.ten} (email, địa chỉ) lấy từ khách bị gộp; ghi chú được nối lại. Thẻ của người khác mà bạn không sửa được thì không gộp được — nhờ quản lý.</p>
          </div>
        </HopThoai>
      )}
    </div>
  );
}
