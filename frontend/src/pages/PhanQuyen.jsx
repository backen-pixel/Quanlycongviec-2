import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import clsx from 'clsx';
import { CheckCircle2, Copy, Lock, Pencil, Search, ShieldAlert, ShieldPlus, Trash2, Users, Info } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { cauLoiGhi } from '../lib/cuaGhi';
import { versionMaTran } from '../lib/chonVersion';
import { gopBanNhap } from '../lib/gopBanNhap';
import { guiGhi, hopLeLyDo, lenhLuuMaTran, lenhTaoVaiTro, lenhXoaVaiTro } from '../lib/lenhGhi';
import { useCuaGhi } from '../lib/useCuaGhi';
import { BaoLoi, DauTrang, HopThoai } from '../components/HuyHieu';
import DaiGop from '../components/phanQuyen/DaiGop';
import DaiLech, { useLech } from '../components/phanQuyen/DaiLech';
import HopLyDo, { OLyDo } from '../components/phanQuyen/HopLyDo';
import { PHAM_VI, tenPhamVi } from '../lib/dinhDang';
import { PHAN_HE, phanHeQuyen, phanHeVaiTro } from '../lib/phanHeQuyen';

const TEN_PH = Object.fromEntries(PHAN_HE);
// chip lọc theo phân hệ (vai trò / ma trận quyền): chỉ hiện phân hệ có mục
function ChipPhanHe({ dem, chon, doi, nhan }) {
  const ds = [['', 'Tất cả', Object.values(dem).reduce((a, n) => a + n, 0)], ...PHAN_HE.filter(([k]) => dem[k]).map(([k, t]) => [k, t, dem[k]])];
  return (
    <div className="-mx-1 flex flex-wrap gap-1.5 px-1" role="group" aria-label={nhan}>
      {ds.map(([k, t, n]) => (
        <button key={k} type="button" onClick={() => doi(k)} aria-pressed={chon === k}
          className={clsx('min-h-8 shrink-0 whitespace-nowrap rounded-full border px-3 text-xs font-semibold transition',
            chon === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>
          {t} <span className="so font-normal">{n}</span></button>))}
    </div>
  );
}

// Quyền trên bản ghi module: "cá nhân" = mình phụ trách, "tham gia" = mình có tên trên bản ghi.
const PHAM_VI_BAN_GHI = { ca_nhan: 'Mình phụ trách', tham_gia: 'Mình tham gia + nhóm mình quản lý' };

/** Quyền gốc của một vai trò trong dữ liệu GET /phan-quyen (quản trị = toàn quyền công ty). */
const gocVaiTro = (d, v) => (v.ma === 'quan_tri' ? Object.fromEntries(d.quyen.map((x) => [x.ma, 'cong_ty'])) : v.quyen);
const hienGiaTri = (v) => (v ? tenPhamVi(v) : 'Không cấp');

const chuCai = (t) => t.split(/\s+/).filter(Boolean).slice(0, 2).map((w) => w[0]).join('').toUpperCase();
const CHAM = ['bg-red-600', 'bg-accent-600', 'bg-emerald-600', 'bg-navy-900', 'bg-amber-500', 'bg-violet-600', 'bg-slate-400'];

function CongTac({ bat, doi, khoa, nhan }) {
  return (
    <button type="button" role="switch" aria-checked={bat} aria-label={nhan} disabled={khoa} onClick={doi}
      className={clsx('cham-rong relative h-5 w-9 shrink-0 rounded-full transition-colors disabled:cursor-not-allowed disabled:opacity-60', bat ? 'bg-accent-600' : 'bg-slate-200')}>
      <span className={clsx('absolute top-0.5 size-4 rounded-full shadow transition-all', bat ? 'left-[18px] bg-white' : 'left-0.5 bg-slate-400')} />
    </button>
  );
}

// K7b: tạo vai trò qua cửa ghi chuẩn — request_id (giữ khi bấm lại vì mạng), version ma trận, ly_do (K4); 409 → dải "tải lại", giữ ô đã gõ
function TaoVaiTro({ hst, version, taiLai, ghi, dsVaiTro, chepTu, phanHe, dong, xong }) {
  const goc = dsVaiTro.find((v) => v.ma === chepTu);
  const [f, setF] = useState({ ma: '', ten: '', mo_ta: '', chep_tu: chepTu || '', phan_he: goc ? phanHeVaiTro(goc) : phanHe || 'chung' });
  const [lyDo, setLyDo] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  // Nhân bản có HAI cửa ghi: cửa 1 tạo vai, cửa 2 chép quyền. 409 ở cửa 2 thì vai ĐÃ được tạo (backend chưa báo) — bấm "Tạo" lần nữa sẽ ra "trùng mã".
  // Nên sau "Tải lại", mã vừa gõ đã nằm trong danh sách thì chặn tạo lại và mời mở vai đó để đặt quyền (mã vốn có sẵn từ trước cũng bị chặn: đằng nào cũng "trùng").
  // Gốc rễ ở backend (nên trả da_tao_vai_tro khi cửa 2 lỗi) — ngoài phạm vi giao diện, ghi ở T-k13-lat1-than.md mục 5.
  const [daCo, setDaCo] = useState(false);
  const lech = useLech(async () => { const moi = await taiLai(); setDaCo(!!f.ma && !!moi?.vai_tro?.some((v) => v.ma === f.ma)); });
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  async function luu() {
    setDang(true); setLoi(''); lech.xoa();
    try { await guiGhi(ghi, api, lenhTaoVaiTro, { hst, form: f, lyDo, version }); xong(f.ma); } catch (e) { if (!lech.bat(e)) setLoi(cauLoiGhi(e, loiCua)); setDang(false); }
  }
  return (
    <HopThoai tieuDe={chepTu ? 'Nhân bản quyền' : 'Tạo nhóm vai trò mới'} moTa="Vai trò mới chỉ thuộc hệ sinh thái này." dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={luu} disabled={dang || daCo || version == null || !f.ten.trim() || !f.ma || !hopLeLyDo(lyDo)} className="nut nut-chinh">{dang ? 'Đang gửi…' : 'Tạo vai trò'}</button></>}>
      <div className="space-y-4">
        <label className="block"><span className="nhan-truong">Tên vai trò *</span><input autoFocus value={f.ten} onChange={doi('ten')} placeholder="Kế toán trưởng" className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Mã (không dấu) *</span><input value={f.ma} onChange={(e) => { setDaCo(false); setF({ ...f, ma: e.target.value.toLowerCase().replace(/[^a-z0-9_]/g, '_') }); }} placeholder="ke_toan_truong" className="o-nhap font-mono" /></label>
        <label className="block"><span className="nhan-truong">Mô tả</span><input value={f.mo_ta} onChange={doi('mo_ta')} className="o-nhap" /></label>
        <label className="block"><span className="nhan-truong">Phân hệ</span>
          <select value={f.phan_he} onChange={doi('phan_he')} className="o-nhap">{PHAN_HE.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
          <span className="mt-1 block text-xs text-slate-500">Chỉ để xếp nhóm vai trò trên trang này — quyền vẫn theo ma trận.</span></label>
        <label className="block"><span className="nhan-truong">Chép quyền từ</span>
          <select value={f.chep_tu} onChange={doi('chep_tu')} className="o-nhap"><option value="">— Không, bắt đầu trống —</option>{dsVaiTro.map((v) => <option key={v.ma} value={v.ma}>{v.ten}</option>)}</select></label>
        <OLyDo value={lyDo} onChange={setLyDo} />
        <DaiLech lech={lech} />
        {daCo && (
          <div role="alert" className="flex flex-wrap items-center gap-3 rounded border border-amber-300 bg-amber-50 px-4 py-2.5 text-[13px] text-amber-900">
            <span className="min-w-0 flex-1">Vai trò <b className="font-mono">{f.ma}</b> đã có trong danh sách{f.chep_tu ? ' — có thể lần bấm vừa rồi đã tạo nó nhưng chưa chép được quyền' : ''}. Đừng tạo lại: mở vai trò này, kiểm ma trận và bấm lưu.</span>
            <button type="button" onClick={() => xong(f.ma)} className="nut nut-phu !h-8">Mở vai trò này</button>
          </div>
        )}
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

export default function PhanQuyen() {
  const { congTy, laQuanTriHst, taiVaiTro } = useAuth();
  const hst = congTy?.he_sinh_thai_id;
  const [d, setD] = useState(null);
  const [chon, setChon] = useState('nhan_su');
  const [nhap, setNhap] = useState(null); // { mã quyền: phạm vi } đang sửa
  const [q, setQ] = useState('');
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [hop, setHop] = useState(null);
  const [ph, setPh] = useState('');     // 276: lọc vai trò theo phân hệ ('' = tất cả, có tiêu đề nhóm)
  const [phQ, setPhQ] = useState('');   // lọc ma trận quyền theo phân hệ
  const sua = laQuanTriHst();
  const ghi = useCuaGhi();
  const giu = useRef(false);     // true: lần đặt `d` kế tiếp là tải lại sau 409 → `nhap` đã được gộp sẵn, effect không đặt lại
  const maNhap = useRef('');     // vai trò mà `nhap` đang là bản nháp của
  const veGanNhat = useRef(null); // { ma, goc, nhap } của lần vẽ gần nhất: taiLai cần bản gốc CŨ để biết ô nào người dùng đã sửa
  const [gop, setGop] = useState(null); // kết quả gộp sau 409: { ma, xungDot, nguoiKhacDoi }

  const tai = useCallback(() => api.get('/phan-quyen', { params: { he_sinh_thai_id: hst } }).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e))), [hst]);
  useEffect(() => { if (hst) tai(); }, [tai, hst]);
  const vt = d?.vai_tro.find((v) => v.ma === chon) || d?.vai_tro[0];
  const gocCua = useCallback((v) => gocVaiTro(d, v), [d]);
  useEffect(() => {
    if (!vt) return;
    const giuNhap = giu.current && maNhap.current === vt.ma;   // vai trò đang sửa còn đó → giữ bản nháp (đã gộp trong taiLai)
    giu.current = false;
    if (giuNhap) return;
    maNhap.current = vt.ma; setNhap({ ...gocCua(vt) }); setGop(null);
  }, [vt, gocCua]);
  // Tải lại sau 409. Backend THAY CẢ BỘ quyền của vai, nên không được gửi nguyên bản nháp cũ với version mới (sẽ xoá thay đổi của người kia):
  // gộp "ô tôi đã sửa" lên bản mới của máy chủ; ô trùng thì giữ của máy chủ và hỏi lại (DaiGop). `dongHop`: đóng hộp lý do để thấy ma trận đã gộp.
  const taiLai = useCallback(async (dongHop = true) => {
    const r = await api.get('/phan-quyen', { params: { he_sinh_thai_id: hst } });
    const moi = r.data; const cu = veGanNhat.current;
    const vtMoi = cu && moi.vai_tro.find((v) => v.ma === cu.ma);
    if (vtMoi) {
      const g = gopBanNhap(cu.goc, cu.nhap, gocVaiTro(moi, vtMoi));
      giu.current = true; setNhap(g.nhap); setGop({ ma: cu.ma, xungDot: g.xungDot, nguoiKhacDoi: g.nguoiKhacDoi });
    } else setGop(null);   // vai trò đang sửa đã bị xoá → effect đặt lại theo vai trò khác
    setD(moi);
    if (dongHop) setHop(null);
    return moi;
  }, [hst]);

  const nhom = useMemo(() => {
    const m = {};
    for (const x of d?.quyen || []) if (!phQ || phanHeQuyen(x) === phQ) (m[x.nhom] ||= []).push(x);
    return Object.entries(m);
  }, [d, phQ]);
  const demQ = useMemo(() => { const m = {}; for (const x of d?.quyen || []) m[phanHeQuyen(x)] = (m[phanHeQuyen(x)] || 0) + 1; return m; }, [d]);
  if (loi) return <div className="p-8"><BaoLoi>{loi}</BaoLoi></div>;
  if (!d || !vt || !nhap) return <div className="m-8 h-96 animate-pulse rounded-lg bg-slate-100" />;

  const goc = gocCua(vt);
  veGanNhat.current = { ma: vt.ma, goc, nhap };
  const gopHienTai = gop?.ma === vt.ma ? gop : null;
  const tenQuyenMa = (k) => d.quyen.find((x) => x.ma === k)?.ten || k;
  const chonCuaToi = (k) => {   // xung đột: người dùng chọn giữ giá trị CỦA MÌNH
    const x = gop.xungDot.find((y) => y.khoa === k);
    const s = { ...nhap }; if (x.toi === undefined) delete s[k]; else s[k] = x.toi;
    setNhap(s); setGop({ ...gop, xungDot: gop.xungDot.filter((y) => y.khoa !== k) });
  };
  const soDoi = [...new Set([...Object.keys(goc), ...Object.keys(nhap)])].filter((x) => goc[x] !== nhap[x]).length;
  const khoa = !sua || vt.ma === 'quan_tri';
  const tongNguoi = d.vai_tro.reduce((a, v) => a + v.so_nguoi, 0);
  const dat = (m, pv) => { const s = { ...nhap }; if (pv) s[m] = pv; else delete s[m]; setNhap(s); };
  const luu = () => setHop({ luuMaTran: true });   // K4: đổi ma trận phải ghi lý do → mở hộp hỏi lý do, gửi ở guiMaTran
  async function guiMaTran(lyDo) {
    setTb('');
    await guiGhi(ghi, api, lenhLuuMaTran, { hst, ma: vt.ma, quyen: nhap, lyDo, version: versionMaTran(d) });
    setHop(null); setTb(`Đã lưu ma trận quyền của "${vt.ten}"`); await tai(); taiVaiTro();
  }
  async function guiXoa(v, lyDo) {
    await guiGhi(ghi, api, lenhXoaVaiTro, { hst, ma: v.ma, lyDo, version: versionMaTran(d) });
    setHop(null); setChon('nhan_su'); await tai(); taiVaiTro();
  }
  async function doiPhanHe(v, phanHe) {
    setTb('');
    try { await api.put(`/phan-quyen/${hst}/${v.ma}/phan-he`, { phan_he: phanHe }); await tai(); } catch (e) { setTb(loiCua(e)); }
  }
  // vai trò khớp ô tìm, xếp theo phân hệ (thứ tự PHAN_HE); chip chọn một phân hệ thì chỉ hiện nhóm đó
  const timThay = d.vai_tro.filter((v) => !q || `${v.ten} ${v.ma}`.toLowerCase().includes(q.toLowerCase()));
  const demVt = {}; for (const v of timThay) demVt[phanHeVaiTro(v)] = (demVt[phanHeVaiTro(v)] || 0) + 1;
  const nhomVt = PHAN_HE.filter(([k]) => demVt[k] && (!ph || ph === k)).map(([k, t]) => [k, t, timThay.filter((v) => phanHeVaiTro(v) === k)]);
  const chonPh = (k) => { setPh(k); setPhQ(k === 'chung' ? '' : k); };   // chọn phân hệ vai trò → ma trận lọc theo cùng phân hệ

  const xoa = (v) => setHop({ xoaVt: v });

  return (
    <div className="p-4 pb-28 md:p-8 md:pb-28">
      <DauTrang duong={['Hệ thống', 'Phân quyền']} tieuDe="Phân quyền & Vai trò">
        {sua && <>
          <button onClick={() => setHop({ chep: vt.ma })} className="nut nut-phu"><Copy className="size-4" aria-hidden />Nhân bản quyền</button>
          <button onClick={() => setHop({})} data-huong-dan="tao-vai-tro" className="nut nut-phu"><ShieldPlus className="size-4" aria-hidden />Tạo nhóm vai trò mới</button>
          <button onClick={luu} disabled={!soDoi || d.version == null} title={d.version == null ? 'Chưa đọc được phiên bản ma trận — tải lại trang' : undefined} className="nut nut-nhan"><CheckCircle2 className="size-4" aria-hidden />Lưu ma trận phân quyền</button>
        </>}
      </DauTrang>
      {!sua && <p className="mb-4 flex items-center gap-2 rounded border border-slate-200 bg-slate-50 px-4 py-2.5 text-[13px] text-slate-600"><Lock className="size-4" aria-hidden />Chỉ quản trị hệ sinh thái mới sửa được ma trận quyền — bạn đang xem ở chế độ chỉ đọc.</p>}
      {tb && <p role="status" className="mb-4 rounded border border-blue-200 bg-accent-50 px-4 py-2.5 text-[13px] text-navy-800">{tb}</p>}

      <div className="grid gap-6 xl:grid-cols-[360px_1fr]">
        <aside className="space-y-3">
          <div className="the flex items-center gap-3 p-4">
            <span className="flex size-10 items-center justify-center rounded bg-accent-50 text-accent-700"><Users className="size-5" aria-hidden /></span>
            <div><div className="font-semibold">{d.vai_tro.length} nhóm vai trò</div><div className="text-xs text-slate-500">{tongNguoi} người đang được gán</div></div>
          </div>
          <label className="relative block"><span className="sr-only">Tìm vai trò</span>
            <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
            <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Tìm nhóm vai trò hoặc mã quyền" className="o-nhap !h-10 pl-9" /></label>
          <ChipPhanHe dem={demVt} chon={ph} doi={chonPh} nhan="Lọc vai trò theo phân hệ" />
          {nhomVt.map(([k, t, ds]) => (<section key={k} className="space-y-3" aria-label={`Vai trò phân hệ ${t}`}>
          {!ph && <h3 className="nhan-nho flex items-center gap-2 pt-1 !text-slate-500">{t}<span className="so font-normal">{ds.length}</span><span className="h-px flex-1 bg-slate-200" /></h3>}
          {ds.map((v) => { const i = d.vai_tro.indexOf(v); return (
            <button key={v.ma} onClick={() => setChon(v.ma)} aria-pressed={vt.ma === v.ma}
              className={clsx('the block w-full p-4 text-left transition-shadow', vt.ma === v.ma ? '!border-accent-600 ring-2 ring-accent-600/20' : 'hover:!border-slate-300')}>
              <div className="flex items-start gap-3">
                <span className={clsx('flex size-9 shrink-0 items-center justify-center rounded-lg text-[13px] font-bold text-white', CHAM[i % CHAM.length])} aria-hidden>{chuCai(v.ten)}</span>
                <div className="min-w-0 flex-1">
                  <div className={clsx('font-semibold', vt.ma === v.ma && 'text-accent-700')}>{v.ten}</div>
                  <div className="text-[13px] text-slate-500">{v.mo_ta || '—'}</div>
                  <div className="mt-2 flex items-center justify-between text-xs">
                    <span className="flex items-center gap-1 rounded bg-accent-50 px-2 py-0.5 font-semibold text-navy-800"><Users className="size-3" aria-hidden />{v.so_nguoi} thành viên</span>
                    <span className="font-semibold uppercase text-slate-500">{v.ma === 'quan_tri' ? 'Toàn quyền' : v.he_thong ? 'Mặc định' : 'Tự tạo'}</span>
                  </div>
                </div>
                {sua && !v.he_thong && <span role="button" tabIndex={0} onClick={(e) => { e.stopPropagation(); xoa(v); }} onKeyDown={(e) => e.key === 'Enter' && xoa(v)} className="cham-rong relative rounded p-1 text-slate-400 hover:bg-red-50 hover:text-red-600" aria-label={`Xoá ${v.ten}`}><Trash2 className="size-4" /></span>}
              </div>
            </button>
          ); })}
          </section>))}
          {!nhomVt.length && <p className="py-4 text-center text-[13px] text-slate-500">Không có vai trò nào khớp.</p>}
          <p className="flex gap-2 rounded bg-accent-50 p-3 text-[13px] text-navy-800"><Info className="size-4 shrink-0" aria-hidden />Vai trò mặc định không xoá được; vai trò Quản trị luôn có toàn quyền để công ty không mất người quản trị.</p>
        </aside>

        <section className="min-w-0 space-y-4">
          <div className="the flex flex-wrap items-start justify-between gap-4 p-5">
            <div className="flex items-start gap-3">
              <span className={clsx('flex size-12 shrink-0 items-center justify-center rounded-xl text-base font-bold text-white shadow-[0_8px_18px_-8px_rgba(15,23,42,.5)]', CHAM[d.vai_tro.indexOf(vt) % CHAM.length])} aria-hidden>{chuCai(vt.ten)}</span>
              <div>
                <div className="nhan-nho !text-accent-600">Cấu hình vai trò · <span className="normal-case">{vt.ten}</span></div>
                <h2 className="mt-1 text-xl font-bold tracking-[-0.02em]">Thiết lập quyền: {vt.ten}</h2>
                <label className="mt-2 flex items-center gap-2 text-[13px] text-slate-600">Phân hệ
                  {sua ? <select value={phanHeVaiTro(vt)} onChange={(e) => doiPhanHe(vt, e.target.value)} className="o-nhap !h-8 !w-auto !px-2 text-[13px]" aria-label={`Phân hệ của ${vt.ten}`}>
                    {PHAN_HE.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
                    : <b className="font-semibold">{TEN_PH[phanHeVaiTro(vt)]}</b>}</label>
              </div>
            </div>
            <p className="max-w-sm rounded bg-slate-50 p-3 text-xs text-slate-600"><b>Phạm vi = cấp quản lý</b>, hẹp → rộng: bản thân (Nhân viên) ·
              nhóm mình quản lý trực tiếp (Quản lý nhóm) · khu vực mình trong phòng ban (Quản lý khu vực) · cả phòng ban (Quản lý phòng ban) ·
              toàn công ty (Quản lý công ty). Quản trị hệ sinh thái thấy mọi công ty. Xét theo vị trí hiện tại của người được xem.</p>
          </div>

          <DaiGop gop={gopHienTai} ten={tenQuyenMa} hien={hienGiaTri} chonCuaToi={chonCuaToi} />

          <div className="the overflow-clip">
            <div className="flex flex-wrap items-center gap-3 border-b border-slate-200 bg-accent-50 px-5 py-3">
              <span className="nhan-nho !text-navy-800">Ma trận phân quyền chi tiết</span>
              <span className="so rounded bg-white px-2 py-0.5 text-xs">{Object.keys(nhap).length} quyền đã chọn / {d.quyen.length} khả dụng</span>
              <span className="ml-auto flex items-center gap-3 text-xs text-slate-600"><span className="flex items-center gap-1"><span className="size-2 rounded-full bg-accent-600" />Quyền được cấp</span><span className="flex items-center gap-1"><span className="size-2 rounded-full bg-slate-300" />Bị hạn chế</span></span>
            </div>
            <div className="border-b border-slate-200 bg-white px-5 py-3"><ChipPhanHe dem={demQ} chon={phQ} doi={setPhQ} nhan="Lọc ma trận quyền theo phân hệ" /></div>
            {nhom.map(([ten, ds]) => (
              <div key={ten} className="border-b border-slate-200 last:border-b-0">
                {/* đầu nhóm dính khi cuộn: ma trận dài vẫn biết đang ở phân hệ nào */}
                <div className="sticky top-0 z-[2] flex items-center gap-3 border-b border-slate-100 bg-white/90 px-5 py-3 backdrop-blur">
                  <h3 className="min-w-0 flex-1 truncate font-semibold">Phân hệ: {ten}</h3>
                  <span className="hidden h-1.5 w-20 overflow-hidden rounded-full bg-slate-100 sm:block" aria-hidden>
                    <span className="block h-full rounded-full bg-accent-600 transition-[width]" style={{ width: `${(ds.filter((x) => nhap[x.ma]).length / ds.length) * 100}%` }} /></span>
                  <span className="so shrink-0 text-xs font-semibold text-navy-800">{ds.filter((x) => nhap[x.ma]).length} / {ds.length} kích hoạt</span></div>
                <div className="grid gap-3 p-5 2xl:grid-cols-2">
                  {ds.map((x) => (
                    <div key={x.ma} className={clsx('flex flex-wrap items-center justify-between gap-x-4 gap-y-2 rounded-lg border-l-[3px] p-4 transition-colors sm:flex-nowrap',
                      nhap[x.ma] ? 'border-accent-600 bg-white ring-1 ring-slate-200' : 'border-transparent bg-slate-50 [&_.ten-quyen]:text-slate-500')}>
                      <div className="min-w-0"><div className="ten-quyen flex items-center gap-2 font-semibold">{x.ten}{(x.ma === 'nhan_vien.xem_rieng_tu' || x.ma.endsWith('.xem_nhay_cam')) && <Lock className="size-3.5 text-red-500" aria-label="Dữ liệu nhạy cảm" />}
                        {gopHienTai?.xungDot.some((y) => y.khoa === x.ma) ? <span className="rounded bg-amber-100 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800">Trùng với người khác</span>
                          : gopHienTai?.nguoiKhacDoi.includes(x.ma) && <span className="rounded bg-amber-100 px-1.5 py-0.5 text-[11px] font-semibold text-amber-800">Người khác vừa đổi</span>}</div>
                        <div className="text-[13px] text-slate-500">{x.mo_ta}</div></div>
                      {x.ap_pham_vi
                        ? <select value={nhap[x.ma] || ''} onChange={(e) => dat(x.ma, e.target.value)} disabled={khoa} aria-label={`Phạm vi: ${x.ten}`}
                            className={clsx('o-nhap !h-9 !w-44 shrink-0 text-[13px]', nhap[x.ma] ? 'font-semibold text-accent-700' : 'text-slate-400')}>
                            <option value="">Không cấp</option>{PHAM_VI.map(([m, t]) => <option key={m} value={m}>{(x.module && PHAM_VI_BAN_GHI[m]) || t}</option>)}
                          </select>
                        : <CongTac bat={!!nhap[x.ma]} doi={() => dat(x.ma, nhap[x.ma] ? null : 'cong_ty')} khoa={khoa} nhan={x.ten} />}
                    </div>
                  ))}
                </div>
              </div>
            ))}
          </div>

          {nhap['nhan_vien.xem_rieng_tu'] && (
            <div className="rounded-lg border border-[#fecaca] bg-[#fef2f2] p-5 text-[13px] text-[#991b1b]">
              <div className="mb-1 flex items-center gap-2 font-semibold"><ShieldAlert className="size-5" aria-hidden />Cảnh báo An toàn thông tin & Dữ liệu cá nhân nhạy cảm</div>
              Vai trò <b>{vt.ten}</b> đang có quyền <i>"Xem lương & thông tin riêng"</i> (lương, CCCD, số tài khoản). Theo Nghị định 13/2023/NĐ-CP, mỗi lần xem đều được ghi vào nhật ký kiểm toán và không sửa được.
            </div>
          )}
        </section>
      </div>

      {sua && soDoi > 0 && (
        <div className="fixed inset-x-0 bottom-0 z-30 border-t border-slate-200 bg-white px-4 py-3 max-md:bottom-16 max-md:pr-16 shadow-[0_-4px_6px_-1px_rgba(15,23,42,.06)] lg:left-[260px]">
          <div className="mx-auto flex max-w-5xl flex-wrap items-center justify-between gap-3">
            <span className="flex items-center gap-2 text-[13px]"><span className="size-2 rounded-full bg-accent-600" />Đã phát hiện <b>{soDoi} thay đổi chưa lưu</b> đối với nhóm "{vt.ten}".</span>
            <span className="flex gap-2"><button onClick={() => { setNhap({ ...goc }); setGop(null); }} className="nut nut-phu">Huỷ thay đổi</button><button onClick={luu} disabled={d.version == null} className="nut nut-nhan"><Pencil className="size-4" aria-hidden />Lưu thiết lập quyền hạn</button></span>
          </div>
        </div>
      )}
      {hop?.luuMaTran && <HopLyDo tieuDe="Lưu ma trận phân quyền" moTa={`Vai trò "${vt.ten}": ${soDoi} thay đổi. Lý do được ghi vào lịch sử phiên bản.`} nhanNut="Xác nhận lưu" dong={() => setHop(null)} gui={guiMaTran} taiLai={taiLai} />}
      {hop?.xoaVt && <HopLyDo tieuDe={`Xoá vai trò "${hop.xoaVt.ten}"`} moTa="Không hoàn tác được." nhanNut="Xoá vai trò" nguy dong={() => setHop(null)} gui={(ly) => guiXoa(hop.xoaVt, ly)} taiLai={taiLai} />}
      {hop && !hop.luuMaTran && !hop.xoaVt && <TaoVaiTro hst={hst} version={versionMaTran(d)} taiLai={() => taiLai(false)} ghi={ghi} dsVaiTro={d.vai_tro} chepTu={hop.chep} phanHe={ph || undefined} dong={() => setHop(null)} xong={async (ma) => { setHop(null); await tai(); taiVaiTro(); setChon(ma); }} />}
    </div>
  );
}
