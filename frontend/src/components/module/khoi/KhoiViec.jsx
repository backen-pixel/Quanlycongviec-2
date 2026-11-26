/** Khối Việc của thẻ (061) — hiện khi module bật "viec". Việc: tên, ghi chú, người làm, hạn, ưu tiên, xong/chưa (ai xong, lúc nào — 215),
 *  checklist con, cờ chặn chuyển giai đoạn (180). Xem theo giai đoạn / theo hạn / theo người; mỗi nhóm có tiến độ và "Xong hết". */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { AlertTriangle, CheckCheck, ChevronDown, CopyPlus, Flag, ListChecks, Loader2, Plus, Settings2, Trash2, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { homNay, ngayCuaLuc, ngayVN } from '../../../lib/dinhDang';
import ONgay from '../../ONgay';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { TabViecMau } from '../caiDat/TabViecMau';

// giống TIEU_DE_KHOI trong ../Khoi (bản vẽ 02)
const tieuDe = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';
const UU_TIEN = [['thap', 'Thấp'], ['thuong', 'Thường'], ['cao', 'Cao']];
const KIEU = [['giai_doan', 'Giai đoạn'], ['han', 'Theo hạn'], ['nguoi', 'Theo người']];
const KY_HAN = [['qua', 'Quá hạn'], ['nay', 'Hôm nay'], ['tuan', 'Tuần này'], ['sau', 'Sau tuần này'], ['khong', 'Chưa có hạn'], ['xong', 'Đã xong']];
const phanTram = (xong, tong) => (tong ? Math.round((xong / tong) * 100) : 0);

/** Gom việc thành nhóm [{ khoa, ten, ds, hienTai? }] theo kiểu xem. Việc trong nhóm giữ thứ tự máy chủ trả (chưa xong trước, hạn gần trước). */
function chiaNhom(ds, kieu, giaiDoan, buocId) {
  if (kieu === 'han') {
    const nay = homNay();
    const c = new Date(`${nay}T00:00:00Z`);
    c.setUTCDate(c.getUTCDate() + ((7 - c.getUTCDay()) % 7));   // Chủ nhật của tuần này
    const cuoiTuan = c.toISOString().slice(0, 10);
    const ky = (v) => (v.xong ? 'xong' : !v.han ? 'khong' : v.han < nay ? 'qua' : v.han === nay ? 'nay' : v.han <= cuoiTuan ? 'tuan' : 'sau');
    return KY_HAN.map(([khoa, ten]) => ({ khoa, ten, ds: ds.filter((v) => ky(v) === khoa) })).filter((n) => n.ds.length);
  }
  const nhom = new Map();
  const them = (khoa, ten, v, khac) => { if (!nhom.has(khoa)) nhom.set(khoa, { khoa, ten, ds: [], ...khac }); nhom.get(khoa).ds.push(v); };
  if (kieu === 'nguoi') {
    ds.forEach((v) => them(v.nguoi_lam_id || '', v.nguoi_lam || 'Chưa giao', v));
    return [...nhom.values()].sort((a, b) => !a.khoa - !b.khoa || a.ten.localeCompare(b.ten, 'vi'));
  }
  // theo giai đoạn: tên lấy ở pipeline thẻ đang đi trước, pipeline khác sau; việc không mã vào giai đoạn hiện tại
  const ht = giaiDoan.find((b) => b.id === buocId);
  const thu = [...giaiDoan.filter((b) => b.pipeline_id === ht?.pipeline_id), ...giaiDoan.filter((b) => b.pipeline_id !== ht?.pipeline_id)];
  ds.forEach((v) => {
    const b = !v.ma_chuan || v.ma_chuan === ht?.ma_chuan ? ht : thu.find((x) => x.ma_chuan === v.ma_chuan);
    them(b ? b.ma_chuan || b.id : '', b?.ten || 'Giai đoạn khác', v, { hienTai: !!b && b === ht, viTri: b ? thu.indexOf(b) : thu.length });
  });
  return [...nhom.values()].sort((a, b) => a.viTri - b.viTri);
}

function ThanhTienDo({ xong, tong, nhan, lop }) {
  const pt = phanTram(xong, tong);
  return (
    <div className={clsx('h-1.5 overflow-hidden rounded-full bg-slate-100', lop)} role="progressbar" aria-valuenow={pt} aria-valuemin={0} aria-valuemax={100} aria-label={nhan}>
      <div className="h-full rounded-full bg-accent-600" style={{ width: `${pt}%` }} />
    </div>
  );
}

// mo / doiMo do KhoiViec giữ: việc đổi hạn / người làm / xong là nhảy sang nhóm khác (remount) — không được tự gập lại
function Viec({ v, duocSua, nguoiDs, toiId, luu, xoa, mo, doiMo }) {
  const [muc, setMuc] = useState('');
  const quaHan = !v.xong && v.han && v.han < homNay();
  const xongMuc = v.checklist.filter((m) => m.xong).length;
  const datCl = (cl) => luu(v, { checklist: cl });
  return (
    <li className="py-2">
      <div className="flex items-start gap-2">
        <input type="checkbox" checked={v.xong} disabled={!duocSua} onChange={(e) => luu(v, { xong: e.target.checked })}
          className="mt-0.5 size-4 shrink-0 accent-accent-600" aria-label={`Đánh dấu xong: ${v.tieu_de}`} />
        <button onClick={doiMo} className="min-w-0 flex-1 text-left" aria-expanded={mo}>
          <span className="flex items-center gap-2">
            <span className={clsx('min-w-0 flex-1 truncate text-[13px] font-medium', v.xong && 'text-slate-500 line-through')}>{v.tieu_de}</span>
            <ChevronDown className={clsx('size-4 shrink-0 text-slate-400 transition', mo && 'rotate-180')} aria-hidden />
          </span>
          <span className="mt-1 flex flex-wrap items-center gap-x-2 gap-y-1 text-xs text-slate-500 empty:hidden">
            {v.uu_tien === 'cao' && !v.xong && <Nhan mau="do"><Flag className="size-3" aria-hidden />Ưu tiên cao</Nhan>}
            {v.chan_chuyen && !v.xong && <span title="Phải xong việc này mới chuyển tiếp / chốt được thẻ"><Nhan mau="vang">Chặn</Nhan></span>}
            {v.cho_giai_doan && !v.xong && <span title="Việc của giai đoạn sau: tới giai đoạn đó mới tính hạn và báo người làm"><Nhan mau="xam">Chờ giai đoạn</Nhan></span>}
            {toiId && v.nguoi_lam_id === toiId && <Nhan mau="lam">Giao cho bạn</Nhan>}
            {v.xong ? <span>Xong {ngayCuaLuc(v.xong_luc)}{v.nguoi_xong && ` · ${v.nguoi_xong}`}</span> : (<>
              {v.han && <span className={clsx(quaHan && 'font-semibold text-rose-600')}>{quaHan ? 'Quá hạn' : 'Hạn'} {ngayVN(v.han)}</span>}
              {v.nguoi_lam && v.nguoi_lam_id !== toiId && <span className="max-w-[160px] truncate">{v.nguoi_lam}</span>}
            </>)}
            {v.checklist.length > 0 && <span className="so">Checklist {xongMuc}/{v.checklist.length}</span>}
          </span>
          {!mo && v.mo_ta && <span className="mt-1 block truncate text-xs text-slate-500">{v.mo_ta}</span>}
        </button>
      </div>
      {mo && (
        <div className="ml-6 mt-2 space-y-2 rounded-lg bg-slate-50 p-3">
          <fieldset disabled={!duocSua} className="grid gap-2 sm:grid-cols-3">
            <label className="block sm:col-span-3"><span className="nhan-truong">Tên việc *</span>
              <input defaultValue={v.tieu_de} key={v.tieu_de} maxLength={300} className="o-nhap !h-9 text-[13px]"
                onBlur={(e) => e.target.value.trim() && e.target.value.trim() !== v.tieu_de && luu(v, { tieu_de: e.target.value })} /></label>
            <label className="block sm:col-span-3"><span className="nhan-truong">Ghi chú</span>
              <textarea defaultValue={v.mo_ta || ''} key={v.mo_ta || ''} maxLength={2000} rows={2} className="o-nhap !h-auto py-2 text-[13px]"
                onBlur={(e) => e.target.value.trim() !== (v.mo_ta || '') && luu(v, { mo_ta: e.target.value.trim() || null })} /></label>
            <label className="block"><span className="nhan-truong">Người làm</span>
              <select value={v.nguoi_lam_id || ''} onChange={(e) => luu(v, { nguoi_lam_id: e.target.value || null })} className="o-nhap !h-9 text-[13px]">
                <option value="">— Chưa giao —</option>
                {v.nguoi_lam_id && !nguoiDs.some((n) => n.id === v.nguoi_lam_id) && <option value={v.nguoi_lam_id}>{v.nguoi_lam}</option>}
                {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
            <label className="block"><span className="nhan-truong">Hạn</span>
              <ONgay value={v.han || ''} onChange={(e) => (e.target.value || null) !== v.han && luu(v, { han: e.target.value || null })} className="o-nhap !h-9 text-[13px]" /></label>
            <label className="block"><span className="nhan-truong">Ưu tiên</span>
              <select value={v.uu_tien || 'thuong'} onChange={(e) => luu(v, { uu_tien: e.target.value })} className="o-nhap !h-9 text-[13px]">
                {UU_TIEN.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
            <label className="flex items-center gap-2 text-[13px] sm:col-span-3">
              <input type="checkbox" checked={!!v.chan_chuyen} onChange={(e) => luu(v, { chan_chuyen: e.target.checked })} className="size-4 accent-accent-600" />
              Chặn chuyển giai đoạn <span className="text-slate-500">— chưa xong thì thẻ không chuyển tiếp / chốt được</span></label>
          </fieldset>
          <div>
            <span className="nhan-truong">Checklist</span>
            <ul className="space-y-1">
              {v.checklist.map((m, i) => (
                <li key={i} className="flex items-center gap-2 text-[13px]">
                  <input type="checkbox" checked={m.xong} disabled={!duocSua} className="size-4 accent-accent-600" aria-label={m.ten}
                    onChange={(e) => datCl(v.checklist.map((x, j) => (j === i ? { ...x, xong: e.target.checked } : x)))} />
                  <span className={clsx('flex-1', m.xong && 'text-slate-400 line-through')}>{m.ten}</span>
                  {duocSua && <button onClick={() => datCl(v.checklist.filter((_, j) => j !== i))} className="rounded p-1 text-slate-400 hover:text-rose-600" aria-label={`Bỏ mục ${m.ten}`} title="Bỏ mục"><X className="size-3.5" /></button>}
                </li>
              ))}
            </ul>
            {duocSua && v.checklist.length < 50 && (
              <form onSubmit={(e) => { e.preventDefault(); if (muc.trim()) { datCl([...v.checklist, { ten: muc.trim(), xong: false }]); setMuc(''); } }} className="mt-1 flex gap-2">
                <input value={muc} onChange={(e) => setMuc(e.target.value)} maxLength={300} placeholder="Thêm mục…" aria-label="Thêm mục checklist" className="o-nhap !h-8 flex-1 text-[13px]" />
                <button disabled={!muc.trim()} className="nut nut-phu !h-8 !px-2.5" aria-label="Thêm mục" title="Thêm mục"><Plus className="size-4" /></button>
              </form>
            )}
          </div>
          {duocSua && <button onClick={() => xoa(v)} className="flex items-center gap-1 text-[12px] font-semibold text-rose-600 hover:underline"><Trash2 className="size-3.5" aria-hidden />Xoá việc</button>}
        </div>
      )}
    </li>
  );
}

export default function KhoiViec({ id, duocSua, nguoiDs, doiNguoi, giaiDoan = [], buocId, moduleId, congTyId, khuVucId }) {
  const { toi, laQuanTriHst } = useAuth();
  const toiId = toi?.nhan_vien?.id;
  const [boMo, setBoMo] = useState(false);   // hộp Bộ nhiệm vụ (235)
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [moi, setMoi] = useState('');
  const [dang, setDang] = useState(false);
  const [xoa, setXoa] = useState(null);
  const [thieu, setThieu] = useState(0);   // việc mẫu (140, 235) của bộ hiện tại còn thiếu
  const [kieu, setKieu] = useState('giai_doan');
  const [moNhom, setMoNhom] = useState({});   // `${kieu}:${khoa}` → người dùng đã tự mở / đóng nhóm
  const [moViec, setMoViec] = useState({});   // id việc → đang mở chi tiết
  const [xongHet, setXongHet] = useState(null);   // { ten, ds: việc chưa xong của nhóm }

  const [dsBo, setDsBo] = useState([]);   // bộ mẫu của module (236)
  const [daGan, setDaGan] = useState([]); // id bộ đã gắn vào thẻ
  const tai = () => Promise.all([api.get(`/ban-ghi/${id}/viec`).then((r) => setDs(r.data)).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); }),
    api.get(`/ban-ghi/${id}/viec-mau-thieu`).then((r) => setThieu(r.data.thieu)).catch(() => setThieu(0)),
    api.get(`/ban-ghi/${id}/viec-bo`).then((r) => setDaGan(r.data)).catch(() => setDaGan([])),
    moduleId && api.get('/cai-dat-module/viec-bo', { params: { module_id: moduleId } }).then((r) => setDsBo(r.data)).catch(() => setDsBo([]))]);
  useEffect(() => { setDs(null); setLoi(''); setThieu(0); setMoNhom({}); setMoViec({}); tai(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps

  async function goi(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  // giao người làm → người đó vào "người tham gia" của thẻ: báo thẻ tải lại
  const luu = async (v, body) => { if (await goi(() => api.patch(`/ban-ghi/${id}/viec/${v.id}`, body)) && body.nguoi_lam_id) doiNguoi?.(); };
  // tích xong lần lượt; hỏng giữa chừng vẫn tải lại để thấy việc nào đã xong
  const lamXongHet = (dsViec) => goi(async () => {
    try { for (const v of dsViec) await api.patch(`/ban-ghi/${id}/viec/${v.id}`, { xong: true }); } catch (e) { await tai(); throw e; }
  });
  const nhomHt = giaiDoan.find((b) => b.id === buocId)?.nhom;
  const loaiHt = nhomHt === 'lead' ? 'lead' : nhomHt === 'deal' || nhomHt === 'khach' ? 'deal' : 'chung';
  const boDung = dsBo.filter((x) => daGan.includes(x.id));
  // 237: chỉ bộ cùng chỗ hoặc rộng hơn chỗ của thẻ (dùng chung / công ty / khu vực)
  const hopCho = (x) => !x.cong_ty_id || (x.cong_ty_id === congTyId && (!x.khu_vuc_id || x.khu_vuc_id === khuVucId));
  const boChua = dsBo.filter((x) => x.loai === loaiHt && hopCho(x) && !daGan.includes(x.id));
  const xong = ds?.filter((v) => v.xong).length || 0;
  const quaHan = ds?.filter((v) => !v.xong && v.han && v.han < homNay()).length || 0;
  const nhom = ds?.length ? chiaNhom(ds, kieu, giaiDoan, buocId) : [];

  return (
    <div className="the space-y-4 p-5">
      <div className="flex items-center gap-2">
        <h3 className={clsx(tieuDe, 'min-w-0 flex-1')}><ListChecks className="size-3.5" aria-hidden />Việc{ds?.length ? ` (${xong}/${ds.length})` : ''}
          {dang && <Loader2 className="size-3.5 animate-spin text-accent-600" aria-hidden />}</h3>
        {moduleId && (
          <button onClick={() => setBoMo(true)} className="nut nut-phu !h-9 shrink-0 !px-2.5 text-[13px]" title="Bộ nhiệm vụ Lead / Deal — việc tự có khi thẻ vào pipeline">
            <Settings2 className="size-4" aria-hidden /><span className="max-sm:sr-only">Bộ nhiệm vụ</span></button>)}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="text-center text-[13px] text-slate-500">Chưa có việc nào.{duocSua && ' Thêm việc cần làm cho thẻ này ở dưới.'}</p>
      ) : (<>
        <div>
          <div className="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 text-xs text-slate-500">
            <span><b className="so text-[13px] text-slate-900">{phanTram(xong, ds.length)}%</b> hoàn thành</span>
            {quaHan > 0
              ? <span className="flex items-center gap-1 font-semibold text-rose-600"><AlertTriangle className="size-3.5" aria-hidden />{quaHan} việc quá hạn</span>
              : <span>Không có việc quá hạn</span>}
          </div>
          <ThanhTienDo xong={xong} tong={ds.length} nhan="Tiến độ việc của thẻ" lop="mt-1.5" />
        </div>
        <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="group" aria-label="Kiểu xem việc">
          {KIEU.map(([k, t]) => (
            <button key={k} onClick={() => setKieu(k)} aria-pressed={kieu === k}
              className={clsx('h-9 shrink-0 whitespace-nowrap rounded-lg px-3 text-[13px] font-semibold transition', kieu === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>{t}</button>))}
        </div>
        <div className="space-y-2">
          {nhom.map((n) => {
            const con = n.ds.filter((v) => !v.xong);
            const khoa = `${kieu}:${n.khoa}`;
            // mặc định: đóng nhóm đã xong hết, trừ giai đoạn đang đứng và nhóm có việc đang mở chi tiết (vừa tích xong việc đang sửa thì không bị giấu)
            const mo = moNhom[khoa] ?? (n.hienTai || con.length > 0 || n.ds.some((v) => moViec[v.id]));
            return (
              <section key={khoa} className="rounded-lg border border-slate-200">
                <div className="flex items-center gap-2 px-3 py-1.5">
                  <button onClick={() => setMoNhom((x) => ({ ...x, [khoa]: !mo }))} aria-expanded={mo} className="flex min-h-9 min-w-0 flex-1 items-center gap-2 text-left">
                    <ChevronDown className={clsx('size-4 shrink-0 text-slate-500 transition', !mo && '-rotate-90')} aria-hidden />
                    <span className={clsx('min-w-0 truncate text-[13px] font-semibold', n.khoa === 'qua' && kieu === 'han' && 'text-rose-600')}>{n.ten}</span>
                    {n.hienTai && <Nhan mau="lam">Đang ở</Nhan>}
                    <span className="so shrink-0 text-xs text-slate-500">{n.ds.length - con.length}/{n.ds.length}</span>
                  </button>
                  <ThanhTienDo xong={n.ds.length - con.length} tong={n.ds.length} nhan={`Tiến độ nhóm ${n.ten}`} lop="w-14 shrink-0 max-sm:hidden" />
                  {duocSua && con.length > 0 && (
                    <button onClick={() => setXongHet({ ten: n.ten, ds: con })} disabled={dang} title={`Đánh dấu xong hết nhóm ${n.ten}`} className="nut nut-phu !h-9 shrink-0 !px-2.5 text-xs">
                      <CheckCheck className="size-4" aria-hidden /><span className="max-sm:sr-only">Xong hết</span></button>
                  )}
                </div>
                {mo && (
                  <ul className="divide-y divide-slate-100 border-t border-slate-100 px-3">
                    {n.ds.map((v) => <Viec key={v.id} v={v} duocSua={duocSua && !dang} nguoiDs={nguoiDs} toiId={toiId} luu={luu} xoa={setXoa}
                      mo={!!moViec[v.id]} doiMo={() => setMoViec((x) => ({ ...x, [v.id]: !x[v.id] }))} />)}
                  </ul>
                )}
              </section>
            );
          })}
        </div>
      </>)}
      {(boDung.length > 0 || (duocSua && boChua.length > 0)) && (
        <div className="flex flex-wrap items-center gap-2 text-xs text-slate-500">
          {boDung.length > 0 && <span className="min-w-0 flex-1">Bộ mẫu đang dùng: <b className="font-semibold text-slate-700">{boDung.map((x) => x.ten).join(', ')}</b></span>}
          {duocSua && boChua.length > 0 && (
            <label className="relative ml-auto"><span className="sr-only">Gắn thêm bộ mẫu</span>
              <select value="" disabled={dang} onChange={(e) => e.target.value && goi(() => api.post(`/ban-ghi/${id}/viec-bo`, { bo_id: e.target.value })).then((ok) => ok && doiNguoi?.())}
                className="o-nhap !h-9 text-[13px]">
                <option value="">+ Gắn thêm bộ mẫu…</option>
                {boChua.map((x) => <option key={x.id} value={x.id}>{x.ten}{x.mac_dinh ? ' (tự động)' : ''}</option>)}</select></label>)}
        </div>)}
      {duocSua && thieu > 0 && (
        <button onClick={() => goi(() => api.post(`/ban-ghi/${id}/viec-mau-thieu`)).then((ok) => ok && doiNguoi?.())} disabled={dang} className="nut nut-phu !h-9 w-full text-[13px]">
          <CopyPlus className="size-4" aria-hidden />Bù việc còn thiếu ({thieu}) theo bộ nhiệm vụ</button>
      )}
      {duocSua && (
        <form onSubmit={async (e) => { e.preventDefault(); if (moi.trim() && await goi(() => api.post(`/ban-ghi/${id}/viec`, { tieu_de: moi }))) setMoi(''); }} className="flex gap-2">
          <input value={moi} onChange={(e) => setMoi(e.target.value)} maxLength={300} placeholder="Thêm việc, vd: Đo đạc tại nhà" aria-label="Tên việc mới" className="o-nhap !h-9 flex-1 text-[13px]" />
          <button disabled={dang || !moi.trim()} className="nut nut-phu !h-9 text-[13px]"><Plus className="size-4" aria-hidden />Thêm</button>
        </form>
      )}
      {xoa && (
        <HopThoai tieuDe="Xoá việc?" moTa={xoa.tieu_de} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { if (await goi(() => api.delete(`/ban-ghi/${id}/viec/${xoa.id}`))) setXoa(null); }} disabled={dang} className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Việc và checklist của nó bị xoá, không khôi phục được.</p>
        </HopThoai>
      )}
      {boMo && (
        <HopThoai tieuDe="Bộ nhiệm vụ" rong="max-w-3xl" dong={() => { setBoMo(false); tai(); }}
          moTa={laQuanTriHst() ? 'Sửa ở đây áp cho mọi thẻ của module từ nay; thẻ đang có bấm "Bù việc còn thiếu".' : 'Chỉ quản trị hệ sinh thái sửa được bộ nhiệm vụ.'}
          chan={<button onClick={() => { setBoMo(false); tai(); }} className="nut nut-chinh">Xong</button>}>
          <TabViecMau module={{ id: moduleId }} sua={laQuanTriHst()} choDau={{ cong_ty_id: congTyId, khu_vuc_id: khuVucId }}
            boDau={['deal', 'khach'].includes(giaiDoan.find((b) => b.id === buocId)?.nhom) ? 'deal' : 'lead'} />
        </HopThoai>
      )}
      {xongHet && (
        <HopThoai tieuDe={`Đánh dấu xong ${xongHet.ds.length} việc?`} moTa={`Nhóm: ${xongHet.ten}`} dong={() => setXongHet(null)}
          chan={<><button onClick={() => setXongHet(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { await lamXongHet(xongHet.ds); setXongHet(null); }} disabled={dang} className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <CheckCheck className="size-4" aria-hidden />}Đánh dấu xong hết</button></>}>
          <ul className="list-disc space-y-1 pl-5 text-[13px] text-slate-700">
            {xongHet.ds.map((v) => <li key={v.id}>{v.tieu_de}</li>)}
          </ul>
          <p className="mt-3 text-[13px] text-slate-500">Các việc này được ghi là do bạn làm xong hôm nay. Muốn bỏ thì bỏ tích từng việc.</p>
        </HopThoai>
      )}
    </div>
  );
}
