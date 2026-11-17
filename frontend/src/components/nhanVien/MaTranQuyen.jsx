import { useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { Lock, RotateCcw } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { PHAM_VI } from '../../lib/dinhDang';

const PV_BAN_GHI = { ca_nhan: 'Mình phụ trách', tham_gia: 'Mình tham gia + nhóm mình' };

/** Bỏ các dòng trùng với vai trò (không cần lưu). `rieng`: { mã quyền: phạm vi | null = bớt }. */
export function gonQuyenRieng(rieng, goc) {
  return Object.fromEntries(Object.entries(rieng || {}).filter(([k, v]) => (v ?? null) !== (goc[k] ?? null)));
}

/** Tải danh mục quyền + quyền của từng vai trò trong HST (dùng chung cho bảng và cho việc gọn dữ liệu trước khi lưu). */
export function useDanhMucQuyen(hst) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    if (!hst) return;
    api.get('/phan-quyen', { params: { he_sinh_thai_id: hst } }).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [hst]);
  return { d, loi, gocCua: (vt) => (vt === 'quan_tri' ? Object.fromEntries((d?.quyen || []).map((q) => [q.ma, 'cong_ty'])) : d?.vai_tro.find((v) => v.ma === vt)?.quyen || {}) };
}

function CongTac({ bat, doi, khoa, nhan }) {
  return (
    <button type="button" role="switch" aria-checked={bat} aria-label={nhan} disabled={khoa} onClick={doi}
      className={clsx('relative h-5 w-9 shrink-0 rounded-full transition-colors disabled:cursor-not-allowed disabled:opacity-60', bat ? 'bg-accent-600' : 'bg-slate-200')}>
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
  const soDoi = Object.keys(gonQuyenRieng(rieng, goc)).length;

  return (
    <div className="rounded-xl border border-slate-200">
      <div className="flex flex-wrap items-center gap-3 border-b border-slate-200 bg-slate-50 px-4 py-2.5 text-[12px]">
        <span className="font-semibold text-navy-900">Quyền chi tiết</span>
        <span className="text-slate-500">mặc định theo vai trò; bật / tắt để thêm hoặc bớt riêng cho người này</span>
        <span className="ml-auto flex items-center gap-3">
          <span className="flex items-center gap-1"><span className="size-2 rounded-full bg-emerald-500" />Thêm</span>
          <span className="flex items-center gap-1"><span className="size-2 rounded-full bg-rose-500" />Bớt</span>
          <span className="flex items-center gap-1"><span className="size-2 rounded-full bg-accent-600" />Đổi phạm vi</span>
          {soDoi > 0 && suaDuoc && <button type="button" onClick={() => onDoi({})} className="flex items-center gap-1 font-semibold text-accent-600 hover:underline">
            <RotateCcw className="size-3.5" aria-hidden />Về đúng vai trò ({soDoi})</button>}
        </span>
      </div>
      {!suaDuoc && <p className="flex items-center gap-2 border-b border-slate-100 px-4 py-2 text-[12px] text-slate-500"><Lock className="size-3.5" aria-hidden />Chỉ quản lý hệ sinh thái thêm / bớt quyền riêng — bạn đang xem quyền theo vai trò.</p>}
      <div className="divide-y divide-slate-100">
        {nhom.map(([ten, ds]) => {
          const doiTrongNhom = ds.filter((q) => q.ma in rieng && (rieng[q.ma] ?? null) !== (goc[q.ma] ?? null)).length;
          const dangMo = mo.has(ten) || doiTrongNhom > 0;
          return (
            <section key={ten}>
              <button type="button" onClick={() => { const s = new Set(mo); if (s.has(ten)) s.delete(ten); else s.add(ten); setMo(s); }}
                aria-expanded={dangMo} className="flex w-full items-center gap-2 px-4 py-2.5 text-left text-[13px] font-semibold hover:bg-slate-50">
                <span className="flex-1">{ten}</span>
                <span className="so text-[12px] font-normal text-slate-500">{ds.filter((q) => thucTe(q.ma)).length} / {ds.length} bật</span>
                {doiTrongNhom > 0 && <span className="rounded-full bg-amber-100 px-2 text-[11px] font-bold text-amber-800">{doiTrongNhom} riêng</span>}
                <span className={clsx('text-slate-400 transition-transform', dangMo && 'rotate-90')} aria-hidden>›</span>
              </button>
              {dangMo && (
                <ul className="grid gap-2 px-4 pb-3 lg:grid-cols-2">
                  {ds.map((q) => {
                    const g = goc[q.ma] ?? null; const v = thucTe(q.ma);
                    const loai = v === g ? null : !g ? 'them' : !v ? 'bot' : 'doi';
                    return (
                      <li key={q.ma} className={clsx('flex flex-wrap items-center gap-x-3 gap-y-1 rounded-lg border-l-[3px] px-3 py-2',
                        loai === 'them' ? 'border-emerald-500 bg-emerald-50/60' : loai === 'bot' ? 'border-rose-500 bg-rose-50/60' : loai === 'doi' ? 'border-accent-600 bg-accent-50/60' : 'border-transparent bg-slate-50')}>
                        <div className="min-w-0 flex-1">
                          <div className={clsx('text-[13px] font-medium', !v && 'text-slate-500', loai === 'bot' && 'line-through')}>{q.ten}</div>
                          <div className="text-[11px] text-slate-400">Vai trò: {g ? (q.module && PV_BAN_GHI[g]) || PHAM_VI.find(([m]) => m === g)?.[1] : 'không có'}</div>
                        </div>
                        {v && q.ap_pham_vi && (
                          <select value={v} onChange={(e) => dat(q.ma, e.target.value)} disabled={!suaDuoc} aria-label={`Phạm vi: ${q.ten}`}
                            className="o-nhap !h-8 !w-40 text-[12px]">
                            {PHAM_VI.map(([m, t]) => <option key={m} value={m}>{(q.module && PV_BAN_GHI[m]) || t}</option>)}
                          </select>
                        )}
                        <CongTac bat={!!v} khoa={!suaDuoc} nhan={q.ten}
                          doi={() => dat(q.ma, v ? null : g || (q.ap_pham_vi ? 'ca_nhan' : 'cong_ty'))} />
                      </li>
                    );
                  })}
                </ul>
              )}
            </section>
          );
        })}
      </div>
    </div>
  );
}
