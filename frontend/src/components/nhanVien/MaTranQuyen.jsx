import { useCallback, useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { CalendarDays, ChevronDown, ChevronsDownUp, ChevronsUpDown, IdCard, KeyRound, Lock, Network, RotateCcw, ShieldCheck } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { PHAM_VI } from '../../lib/dinhDang';
import { ICON_MODULE } from '../../lib/phanHe';

const PV_BAN_GHI = { ca_nhan: 'Mình phụ trách', tham_gia: 'Mình tham gia + nhóm mình' };
// biểu tượng + màu cho từng nhóm quyền (nhóm module lấy biểu tượng module)
const NHOM = [[/hồ sơ/i, IdCard, 'bg-accent-600'], [/tài khoản/i, KeyRound, 'bg-violet-500'], [/cơ cấu/i, Network, 'bg-teal-500'],
  [/nghỉ|lương/i, CalendarDays, 'bg-amber-500']];
const MAU_MODULE = { marketing: 'bg-pink-500', crm: 'bg-sky-500', san_xuat: 'bg-orange-500', ldvc: 'bg-emerald-500' };
function bieuTuongNhom(ten, ds) {
  const m = ds.find((q) => q.module)?.module;
  if (m) return [ICON_MODULE[m] || ShieldCheck, MAU_MODULE[m] || 'bg-slate-500'];
  const k = NHOM.find(([re]) => re.test(ten));
  return k ? [k[1], k[2]] : [ShieldCheck, 'bg-slate-500'];
}
const nhayCam = (ma) => ma === 'nhan_vien.xem_rieng_tu' || ma === 'nhan_vien.an_danh' || ma.endsWith('.xem_nhay_cam');
const tenPv = (q, pv) => (q.module && PV_BAN_GHI[pv]) || PHAM_VI.find(([m]) => m === pv)?.[1];

/** Bỏ các dòng trùng với vai trò (không cần lưu). `rieng`: { mã quyền: phạm vi | null = bớt }. */
export function gonQuyenRieng(rieng, goc) {
  return Object.fromEntries(Object.entries(rieng || {}).filter(([k, v]) => (v ?? null) !== (goc[k] ?? null)));
}

/** Quyền gốc của một vai trò theo dữ liệu GET /phan-quyen (quản trị = toàn quyền công ty). */
export const gocTu = (d, vt) => (vt === 'quan_tri' ? Object.fromEntries((d?.quyen || []).map((q) => [q.ma, 'cong_ty'])) : d?.vai_tro.find((v) => v.ma === vt)?.quyen || {});

/**
 * Tải danh mục quyền + quyền của từng vai trò trong HST (dùng chung cho bảng và cho việc gọn dữ liệu trước khi lưu).
 * `tai()` tải lại (trả dữ liệu mới, ném lỗi nếu hỏng); `d.version` = phiên bản ma trận HST để gửi kèm lệnh ghi (K7b).
 */
export function useDanhMucQuyen(hst) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const tai = useCallback(() => api.get('/phan-quyen', { params: { he_sinh_thai_id: hst } }).then((r) => { setD(r.data); return r.data; }), [hst]);
  useEffect(() => { if (hst) tai().catch((e) => setLoi(loiCua(e))); }, [hst, tai]);
  return { d, loi, tai, gocCua: (vt) => gocTu(d, vt) };
}

function CongTac({ bat, doi, khoa, nhan }) {
  return (
    <button type="button" role="switch" aria-checked={bat} aria-label={nhan} disabled={khoa} onClick={doi}
      className={clsx('cham-rong relative h-5 w-9 shrink-0 rounded-full transition-colors disabled:cursor-not-allowed disabled:opacity-60', bat ? 'bg-accent-600' : 'bg-slate-200')}>
      <span className={clsx('absolute top-0.5 size-4 rounded-full shadow transition-all', bat ? 'left-[18px] bg-white' : 'left-0.5 bg-slate-400')} />
    </button>
  );
}

/**
 * Ma trận quyền của MỘT người: bật / tắt từng quyền và đổi phạm vi so với vai trò.
 * Chỉ quản lý HST sửa được (DB cũng chặn); người khác xem để biết vai trò cho làm gì.
 */
export default function MaTranQuyen({ dm, vaiTro, rieng = {}, onDoi, suaDuoc }) {
  const { d, loi, gocCua } = dm;
  const goc = useMemo(() => gocCua(vaiTro), [d, vaiTro]); // eslint-disable-line react-hooks/exhaustive-deps
  const nhom = useMemo(() => {
    const m = {};
    for (const q of d?.quyen || []) (m[q.nhom] ||= []).push(q);
    return Object.entries(m);
  }, [d]);
  const [mo, setMo] = useState(() => new Set());

  if (loi) return <p role="alert" className="text-[13px] text-red-700">{loi}</p>;
  if (!d) return <div className="h-40 animate-pulse rounded-lg bg-slate-100" />;
  if (vaiTro === 'quan_tri') {
    return <p className="rounded-lg bg-slate-50 p-3 text-[13px] text-slate-600">Vai trò <b>Quản lý công ty</b> luôn có toàn quyền trong công ty — không thêm / bớt riêng.</p>;
  }

  const thucTe = (k) => (k in rieng ? rieng[k] : goc[k] ?? null);
  const dat = (k, v) => {
    const s = { ...rieng };
    if ((v ?? null) === (goc[k] ?? null)) delete s[k]; else s[k] = v;
    onDoi(s);
  };
  const doiList = Object.entries(gonQuyenRieng(rieng, goc));
  const soDoi = doiList.length;
  const dem = { them: 0, bot: 0, doi: 0 };
  for (const [k, v] of doiList) dem[!goc[k] ? 'them' : !v ? 'bot' : 'doi'] += 1;
  const tenVaiTro = d.vai_tro.find((v) => v.ma === vaiTro)?.ten || 'đã chọn';
  const moTatCa = mo.size >= nhom.length;
  const datCaNhom = (ds, bat) => {
    const s = { ...rieng };
    for (const q of ds) {
      const g = goc[q.ma] ?? null;
      const v = bat ? (thucTe(q.ma) || g || (q.ap_pham_vi ? 'ca_nhan' : 'cong_ty')) : null;
      if ((v ?? null) === g) delete s[q.ma]; else s[q.ma] = v;
    }
    onDoi(s);
  };

  return (
    <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white">
      {/* đầu: nói bằng lời thường người này đang có quyền theo đâu */}
      <div className="flex flex-wrap items-start gap-3 bg-gradient-to-r from-accent-50 to-violet-50/60 px-4 py-3.5">
        <span className="flex size-10 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-accent-600 to-cham-500 text-white shadow-sm"><ShieldCheck className="size-5" aria-hidden /></span>
        <div className="min-w-0 flex-1">
          <div className="text-[14px] font-semibold text-navy-900">Quyền của người này</div>
          <p className="text-[12.5px] text-slate-600">
            {soDoi ? <>Theo vai trò <b>{tenVaiTro}</b>, kèm <b>{soDoi} điều chỉnh riêng</b>.</> : <>Đang dùng đúng quyền của vai trò <b>{tenVaiTro}</b>.</>}
            {suaDuoc && ' Mở từng nhóm và bật / tắt để thêm hoặc bớt riêng.'}
          </p>
          {soDoi > 0 && (
            <div className="mt-2 flex flex-wrap gap-1.5 text-[11.5px] font-semibold">
              {dem.them > 0 && <span className="rounded-full bg-emerald-100 px-2 py-0.5 text-emerald-800">+ {dem.them} thêm</span>}
              {dem.bot > 0 && <span className="rounded-full bg-rose-100 px-2 py-0.5 text-rose-700">− {dem.bot} bớt</span>}
              {dem.doi > 0 && <span className="rounded-full bg-accent-100 px-2 py-0.5 text-accent-700">↔ {dem.doi} đổi phạm vi</span>}
            </div>
          )}
        </div>
        <div className="flex items-center gap-1">
          {soDoi > 0 && suaDuoc && <button type="button" onClick={() => onDoi({})} className="flex items-center gap-1 rounded-lg px-2.5 py-1.5 text-[12px] font-semibold text-accent-700 hover:bg-white/70">
            <RotateCcw className="size-3.5" aria-hidden />Về đúng vai trò</button>}
          <button type="button" onClick={() => setMo(moTatCa ? new Set() : new Set(nhom.map(([t]) => t)))} title={moTatCa ? 'Thu gọn tất cả' : 'Mở tất cả'}
            aria-label={moTatCa ? 'Thu gọn tất cả nhóm' : 'Mở tất cả nhóm'} className="rounded-lg p-1.5 text-slate-500 hover:bg-white/70">
            {moTatCa ? <ChevronsDownUp className="size-4" /> : <ChevronsUpDown className="size-4" />}</button>
        </div>
      </div>
      {!suaDuoc && <p className="flex items-center gap-2 border-t border-slate-100 bg-slate-50 px-4 py-2 text-[12px] text-slate-500"><Lock className="size-3.5" aria-hidden />Chỉ quản lý hệ sinh thái thêm / bớt quyền riêng — bạn đang xem quyền theo vai trò.</p>}

      <div className="divide-y divide-slate-100 border-t border-slate-100">
        {nhom.map(([ten, ds]) => {
          const doiTrongNhom = ds.filter((q) => q.ma in rieng && (rieng[q.ma] ?? null) !== (goc[q.ma] ?? null)).length;
          const bat = ds.filter((q) => thucTe(q.ma)).length;
          const dangMo = mo.has(ten);
          const [Icon, mau] = bieuTuongNhom(ten, ds);
          return (
            <section key={ten}>
              <button type="button" onClick={() => { const s = new Set(mo); if (s.has(ten)) s.delete(ten); else s.add(ten); setMo(s); }}
                aria-expanded={dangMo} className="flex w-full items-center gap-3 px-4 py-3 text-left transition-colors hover:bg-slate-50">
                <span className={clsx('flex size-8 shrink-0 items-center justify-center rounded-lg text-white', mau)}><Icon className="size-4" aria-hidden /></span>
                <span className="min-w-0 flex-1">
                  <span className="block truncate text-[13.5px] font-semibold text-navy-900">{ten}</span>
                  <span className="block text-[11.5px] text-slate-500">{bat ? `${bat} trên ${ds.length} quyền đang bật` : 'Chưa có quyền nào'}</span>
                </span>
                {doiTrongNhom > 0 && <span className="rounded-full bg-amber-100 px-2 py-0.5 text-[11px] font-bold text-amber-800">{doiTrongNhom} riêng</span>}
                <span className="hidden h-1.5 w-16 overflow-hidden rounded-full bg-slate-100 sm:block" aria-hidden>
                  <span className={clsx('block h-full rounded-full', mau)} style={{ width: `${(bat / ds.length) * 100}%` }} /></span>
                <ChevronDown className={clsx('size-4 shrink-0 text-slate-400 transition-transform', dangMo && 'rotate-180')} aria-hidden />
              </button>
              {dangMo && (
                <div className="bg-slate-50/60 px-4 pb-4 pt-1">
                  {suaDuoc && (
                    <div className="mb-2 flex justify-end gap-3 text-[12px] font-semibold">
                      <button type="button" onClick={() => datCaNhom(ds, true)} className="text-accent-700 hover:underline">Bật cả nhóm</button>
                      <button type="button" onClick={() => datCaNhom(ds, false)} className="text-slate-500 hover:underline">Tắt cả nhóm</button>
                    </div>
                  )}
                  <ul className="grid gap-2 lg:grid-cols-2">
                    {ds.map((q) => {
                      const g = goc[q.ma] ?? null; const v = thucTe(q.ma);
                      const loai = v === g ? null : !g ? 'them' : !v ? 'bot' : 'doi';
                      return (
                        <li key={q.ma} className={clsx('flex gap-3 rounded-xl border bg-white p-3 transition-colors',
                          loai === 'them' ? 'border-emerald-300 ring-1 ring-emerald-100' : loai === 'bot' ? 'border-rose-300 ring-1 ring-rose-100'
                            : loai === 'doi' ? 'border-accent-600/40 ring-1 ring-accent-100' : 'border-slate-200')}>
                          <div className="pt-0.5"><CongTac bat={!!v} khoa={!suaDuoc} nhan={q.ten}
                            doi={() => dat(q.ma, v ? null : g || (q.ap_pham_vi ? 'ca_nhan' : 'cong_ty'))} /></div>
                          <div className="min-w-0 flex-1">
                            <div className={clsx('flex items-center gap-1.5 text-[13px] font-semibold', v ? 'text-navy-900' : 'text-slate-500', loai === 'bot' && 'line-through')}>
                              {q.ten}{nhayCam(q.ma) && <Lock className="size-3.5 shrink-0 text-amber-600" aria-label="Dữ liệu nhạy cảm" />}</div>
                            {q.mo_ta && <p className="mt-0.5 line-clamp-2 text-[12px] leading-snug text-slate-500">{q.mo_ta}</p>}
                            <div className="mt-2 flex flex-wrap items-center gap-2">
                              {loai === 'them' && <span className="rounded-full bg-emerald-100 px-2 py-0.5 text-[11px] font-semibold text-emerald-800">+ Thêm riêng</span>}
                              {loai === 'bot' && <span className="rounded-full bg-rose-100 px-2 py-0.5 text-[11px] font-semibold text-rose-700">− Bớt riêng</span>}
                              {loai === 'doi' && <span className="rounded-full bg-accent-100 px-2 py-0.5 text-[11px] font-semibold text-accent-700">↔ Đổi phạm vi</span>}
                              {/* đúng theo vai trò thì khỏi nhắc lại; khác thì cho biết vai trò gốc là gì */}
                              {loai && <span className="text-[11px] text-slate-400">Vai trò: {g ? tenPv(q, g) : 'không có'}</span>}
                              {v && q.ap_pham_vi && (
                                <label className="flex items-center gap-1.5 whitespace-nowrap text-[11.5px] text-slate-500">Phạm vi
                                  <select value={v} onChange={(e) => dat(q.ma, e.target.value)} disabled={!suaDuoc} aria-label={`Phạm vi: ${q.ten}`}
                                    className="h-7 rounded-lg border border-slate-200 bg-white pl-2 pr-6 text-[12px] font-medium text-navy-900 hover:border-slate-300 disabled:bg-slate-50">
                                    {PHAM_VI.map(([m]) => <option key={m} value={m}>{tenPv(q, m)}</option>)}
                                  </select></label>
                              )}
                              {v && !q.ap_pham_vi && !loai && <span className="text-[11px] text-slate-400">Áp dụng toàn công ty</span>}
                              {!v && !loai && <span className="text-[11px] text-slate-400">Vai trò không có quyền này</span>}
                            </div>
                          </div>
                        </li>
                      );
                    })}
                  </ul>
                </div>
              )}
            </section>
          );
        })}
      </div>
    </div>
  );
}
