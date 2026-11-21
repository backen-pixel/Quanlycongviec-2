/**
 * Khách hàng của module (CRM dùng trước, docs/14 #4): danh sách doi_tac (tìm, lọc HopLoc, trùng SĐT) và chi tiết một khách
 * kèm các thẻ Lead / Deal / Khách, hội thoại, sửa thông tin, gộp khách trùng SĐT. API: /khach-hang (070, 071).
 */
import { useEffect, useState } from 'react';
import { Link, Navigate, useNavigate, useParams } from 'react-router-dom';
import { Loader2, Merge, MessagesSquare, Plus, Save, Search, UserRound, Users } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useModules, TEN_PIPELINE } from '../lib/module';
import { gioNgayVN, ngayCuaLuc } from '../lib/dinhDang';
import { BaoLoi, DauTrang, HopThoai, Nhan } from '../components/HuyHieu';
import HopLoc from '../components/HopLoc';
import PhanTrang from '../components/PhanTrang';
import { NGUON } from '../components/module/KhoiKhach';
import { kenhCua } from '../components/mxh/kenh';

const tenNguon = (ma) => NGUON[ma] || ma || 'Chưa rõ';
const ThongBao = ({ children }) => (children ? <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{children}</p> : null);
const O_KHACH = [['ten', 'Tên khách *', 'text', 200], ['sdt', 'Số điện thoại', 'tel', 30], ['email', 'Email', 'email', 200], ['dia_chi', 'Địa chỉ', 'text', 500]];

/** Module theo :ma + kiểm quyền xem; trả [module, chặn] — chặn là phần tử hiện thay trang khi chưa sẵn sàng / không quyền. */
function useModuleTrang() {
  const { ma } = useParams();
  const { congTy, coQuyen } = useAuth();
  const ds = useModules(congTy?.id);
  const m = ds?.find((x) => x.ma === ma);
  if (ds && !m) return [null, <Navigate to="/dashboard" replace />];
  if (!m) return [null, <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>];
  if (!coQuyen(`${ma}.xem`)) return [null, <div className="p-8"><BaoLoi>Cần quyền xem module {m.ten} để xem khách hàng.</BaoLoi></div>];
  return [m, null];
}

/** Ô nhập thông tin khách (dùng chung cho thêm và sửa). */
function OKhach({ gt, doi, khoa }) {
  return (
    <fieldset disabled={khoa} className="grid gap-3 sm:grid-cols-2">
      {O_KHACH.map(([f, nhan, kieu, max]) => (
        <label key={f} className="block"><span className="nhan-truong">{nhan}</span>
          <input type={kieu} value={gt[f] || ''} maxLength={max} onChange={(e) => doi({ ...gt, [f]: e.target.value })} className="o-nhap disabled:bg-slate-50" /></label>
      ))}
      <label className="block sm:col-span-2"><span className="nhan-truong">Ghi chú về khách</span>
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

      <div className="the mb-4 flex flex-wrap items-start gap-3 p-4">
        <label className="relative min-w-[220px] flex-1">
          <span className="sr-only">Tìm khách</span>
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm theo tên, số điện thoại, email…" className="o-nhap !h-9 !bg-slate-50 pl-9" />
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
          <ul className="divide-y divide-slate-100">
            {kq.ds.map((k) => (
              <li key={k.id}>
                <Link to={k.id} className="flex flex-wrap items-center gap-x-4 gap-y-1 px-4 py-3 hover:bg-slate-50 sm:flex-nowrap">
                  <span className="flex min-w-0 flex-1 basis-full items-center gap-2 sm:basis-auto">
                    <UserRound className="size-4 shrink-0 text-slate-400" aria-hidden />
                    <span className="truncate font-semibold">{k.ten}</span>
                    {k.so_trung > 0 && <Nhan mau="vang">Trùng SĐT</Nhan>}
                  </span>
                  <span className="so w-32 text-[13px] text-slate-600">{k.sdt || '—'}</span>
                  <span className="w-24 text-[13px] text-slate-500">{tenNguon(k.nguon)}</span>
                  <span className="so w-16 text-[13px] text-slate-500">{k.so_the} thẻ</span>
                  <span className="so hidden w-24 text-right text-xs text-slate-500 md:block" title="Cập nhật">{ngayCuaLuc(k.cap_nhat_luc)}</span>
                </Link>
              </li>))}
          </ul>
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
    <div className="p-4 md:p-8"><BaoLoi>{loi}</BaoLoi>
      {!loi && <p className="py-10 text-center text-[13px] text-slate-500">Không tìm thấy khách, hoặc bạn không có quyền xem. <Link to=".." relative="path" className="font-semibold text-accent-700 hover:underline">Về danh sách khách</Link></p>}</div>);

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
      </DauTrang>
      <div className="mb-4 space-y-2"><ThongBao>{tb}</ThongBao><BaoLoi>{loi}</BaoLoi></div>

      <div className="grid gap-6 xl:grid-cols-[1fr_380px]">
        <div className="space-y-6">
          <section className="the space-y-4 p-5">
            <div className="flex items-center justify-between gap-2"><h2 className="text-lg font-semibold">Thông tin khách</h2>
              <span className="text-xs text-slate-500">Tạo {ngayCuaLuc(k.tao_luc)}</span></div>
            <OKhach gt={gt} doi={setGt} khoa={!d.duoc_sua} />
            {d.duoc_sua ? (
              <div className="flex justify-end">
                <button onClick={luu} disabled={dang || !doi.length || !(gt.ten || '').trim()} className="nut nut-chinh">
                  {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu thông tin</button>
              </div>
            ) : <p className="text-[13px] text-slate-500">Chỉ xem: cần quyền sửa một thẻ của khách này để sửa thông tin.</p>}
          </section>

          <section className="the">
            <h2 className="border-b border-slate-200 px-5 py-4 text-lg font-semibold">Thẻ của khách <span className="so text-slate-500">({d.the.length})</span></h2>
            {!d.the.length ? <p className="py-8 text-center text-[13px] text-slate-500">Khách chưa có thẻ nào bạn xem được. Gắn khách từ khối “Khách hàng” trong thẻ.</p> : (
              <ul className="divide-y divide-slate-100">
                {d.the.map((b) => (
                  <li key={b.id}>
                    <Link to={`/modules/${b.module_ma}?record=${b.id}`} className="flex flex-wrap items-center gap-x-3 gap-y-1 px-5 py-3 hover:bg-slate-50">
                      <Nhan mau={b.loai === 'thang' ? 'xanh' : b.loai === 'huy' ? 'do' : 'lam'}>{b.nhom ? TEN_PIPELINE[b.nhom] : b.module_ten}</Nhan>
                      <span className="min-w-0 flex-1 truncate font-semibold"><span className="so text-slate-500">#{b.so}</span> {b.tieu_de}</span>
                      <span className="text-[13px] text-slate-600">{b.buoc}</span>
                      <span className="w-full text-xs text-slate-500 sm:w-auto">{b.phu_trach || 'Chưa giao'} · {ngayCuaLuc(b.tao_luc)}</span>
                    </Link>
                  </li>))}
              </ul>
            )}
            {d.an_the > 0 && <p className="border-t border-slate-100 px-5 py-2.5 text-xs text-slate-500">Còn {d.an_the} thẻ bạn không có quyền xem.</p>}
          </section>

          <section className="the">
            <h2 className="flex items-center gap-2 border-b border-slate-200 px-5 py-4 text-lg font-semibold"><MessagesSquare className="size-5 text-slate-400" aria-hidden />Hội thoại</h2>
            {!d.hoi_thoai.length ? <p className="py-8 text-center text-[13px] text-slate-500">Chưa có hội thoại Facebook / Zalo nào bạn xem được.</p> : (
              <ul className="divide-y divide-slate-100">
                {d.hoi_thoai.map((h) => {
                  const { Icon, ten } = kenhCua(h.kenh);
                  const toi = h.ban_ghi_id && h.module_ma ? `/modules/${h.module_ma}?record=${h.ban_ghi_id}` : `/modules/marketing/social?channel=${h.kenh}&conversation=${h.id}`;
                  return (
                    <li key={h.id}>
                      <Link to={toi} className="flex flex-wrap items-center gap-x-3 gap-y-1 px-5 py-3 hover:bg-slate-50">
                        <Icon className="size-4 shrink-0 text-slate-400" aria-hidden />
                        <span className="min-w-0 flex-1 truncate font-semibold" title={`${ten} · ${h.trang}`}>{h.trang}</span>
                        <span className="so text-[13px] text-slate-500">{h.so_tin} tin</span>
                        <span className="so text-xs text-slate-500">{h.tin_cuoi_luc ? `Tin cuối ${gioNgayVN(h.tin_cuoi_luc)}` : ''}</span>
                        <span className="text-xs font-semibold text-accent-700">{h.ban_ghi_id ? 'Mở thẻ' : 'Mở hộp thư'}</span>
                      </Link>
                    </li>);
                })}
              </ul>
            )}
          </section>
        </div>

        <aside className="space-y-6">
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
