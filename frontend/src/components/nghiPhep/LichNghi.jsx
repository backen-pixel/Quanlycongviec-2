import { useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { CalendarDays, CalendarPlus, ChevronLeft, ChevronRight } from 'lucide-react';
import api from '../../lib/api';
import { homNay, ngayVN } from '../../lib/dinhDang';
import { DAU_TUAN, ngayCua, oThang } from '../../lib/lich';
import { LOAI_NGHI, THU, TRANG_THAI_DON } from '../../lib/thue';
import { Nhan } from '../HuyHieu';

// Màu chip theo loại nghỉ; đơn chờ duyệt viền đứt.
const MAU = {
  phep_nam: 'bg-accent-600 text-white border-accent-600', viec_rieng: 'bg-emerald-600 text-white border-emerald-600',
  khong_luong: 'bg-slate-600 text-white border-slate-600', om_dau: 'bg-amber-500 text-white border-amber-500', thai_san: 'bg-amber-500 text-white border-amber-500',
};
const CHO = 'border-dashed bg-white !text-slate-700';
const VANG = 'border-slate-200 bg-slate-100 text-slate-600';
const NUA = { sang: '½ sáng', chieu: '½ chiều' };
const TOI_DA = 3;

/** Lịch tháng các đơn nghỉ (chờ duyệt + đã duyệt) mà người xem được phép thấy, kèm ngày lễ. */
export default function LichNghi({ congTyId, ds, toiId, le, congNgay, napNam, onXinNghi }) {
  const [thang, setThang] = useState(() => { const d = new Date(); return { nam: d.getFullYear(), thang: d.getMonth() + 1 }; });
  const [chon, setChon] = useState(homNay());
  useEffect(() => { napNam(thang.nam); }, [thang.nam, napNam]);
  const doi = (n) => setThang(({ nam, thang: t }) => { const d = new Date(nam, t - 1 + n, 1); return { nam: d.getFullYear(), thang: d.getMonth() + 1 }; });
  const veHomNay = () => { const d = new Date(); setThang({ nam: d.getFullYear(), thang: d.getMonth() + 1 }); setChon(homNay()); };

  const o = oThang(thang.nam, thang.thang);
  const tuLuoi = o[0].ngay; const denLuoi = o[o.length - 1].ngay;
  // đồng nghiệp vắng (đã duyệt) — chỉ tên + ngày; đơn mình được xem đầy đủ thì không lặp lại
  const [vang, setVang] = useState([]);
  useEffect(() => {
    api.get('/nghi-phep/vang', { params: { cong_ty_id: congTyId, tu: tuLuoi, den: denLuoi } }).then((r) => setVang(r.data)).catch(() => setVang([]));
  }, [congTyId, tuLuoi, denLuoi, ds]);
  const conHieuLuc = useMemo(() => ds.filter((d) => d.trang_thai === 'cho_duyet' || d.trang_thai === 'da_duyet'), [ds]);
  // chỉ hiện đơn ở ngày có công: đơn kéo qua Chủ nhật / lễ không bị tính ngày đó
  const donNgay = (ngay) => {
    if (congNgay(ngay) === 0) return [];
    const day = conHieuLuc.filter((d) => d.tu_ngay <= ngay && d.den_ngay >= ngay);
    const co = new Set(day.map((d) => d.nhan_vien_id));
    return [...day, ...vang.filter((v) => v.tu_ngay <= ngay && v.den_ngay >= ngay && !co.has(v.nhan_vien_id))
      .map((v) => ({ ...v, id: `v-${v.nhan_vien_id}-${v.tu_ngay}`, chiVang: true, nhan_vien: { ho_ten: v.ho_ten } }))];
  };
  const ten = (d) => (d.nhan_vien_id === toiId ? 'Tôi' : d.nhan_vien?.ho_ten);
  const dsChon = donNgay(chon);
  const dChon = ngayCua(chon);

  return (
    <section className="the min-w-0 overflow-hidden">
      <div className="flex flex-wrap items-center gap-2 border-b border-slate-200 px-4 py-3">
        <button onClick={() => doi(-1)} className="rounded border border-slate-200 p-1.5 text-slate-500 hover:bg-slate-50" aria-label="Tháng trước"><ChevronLeft className="size-4" /></button>
        <h2 className="so min-w-[130px] text-center font-semibold">Tháng {thang.thang}, {thang.nam}</h2>
        <button onClick={() => doi(1)} className="rounded border border-slate-200 p-1.5 text-slate-500 hover:bg-slate-50" aria-label="Tháng sau"><ChevronRight className="size-4" /></button>
        <button onClick={veHomNay} className="nut nut-phu !h-8 !px-3"><CalendarDays className="size-4" aria-hidden />Hôm nay</button>
        <div className="ml-auto hidden flex-wrap items-center gap-3 text-[11.5px] text-slate-600 lg:flex">
          {['phep_nam', 'viec_rieng', 'khong_luong', 'om_dau'].map((k) => <span key={k} className="flex items-center gap-1"><span className={clsx('size-2.5 rounded-sm', MAU[k].split(' ')[0])} />{k === 'om_dau' ? 'Ốm đau / thai sản' : LOAI_NGHI[k].ten}</span>)}
          <span className="flex items-center gap-1"><span className="size-2.5 rounded-sm border border-dashed border-slate-500" />Chờ duyệt</span>
          <span className="flex items-center gap-1"><span className="size-2.5 rounded-sm bg-slate-200" />Đồng nghiệp vắng</span>
          <span className="flex items-center gap-1"><span className="size-2.5 rounded-sm bg-orange-100 ring-1 ring-orange-300" />Ngày lễ</span>
        </div>
      </div>

      <div className="grid grid-cols-7 border-b border-slate-100 bg-slate-50 text-center text-[11px] font-semibold uppercase tracking-wide text-slate-500">
        {DAU_TUAN.map((t) => <div key={t} className={clsx('py-2', t === 'CN' && 'text-rose-500')}>{t}</div>)}
      </div>
      <div className="grid grid-cols-7">
        {o.map((c) => {
          const dsN = c.trongThang ? donNgay(c.ngay) : [];
          const nghi = congNgay(c.ngay) === 0;
          return (
            <div key={c.ngay} role="button" tabIndex={0} aria-pressed={c.ngay === chon}
              aria-label={`${ngayVN(c.ngay)}${le[c.ngay] ? ` — ${le[c.ngay]}` : ''}, ${dsN.length} đơn nghỉ`}
              onClick={() => { if (!c.trongThang) setThang({ nam: ngayCua(c.ngay).getFullYear(), thang: ngayCua(c.ngay).getMonth() + 1 }); setChon(c.ngay); }}
              onDoubleClick={() => onXinNghi(c.ngay)}
              onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); setChon(c.ngay); } }}
              className={clsx('flex min-h-[64px] cursor-pointer select-none flex-col border-b border-r border-slate-100 p-1 sm:min-h-[104px] sm:p-1.5',
                nghi ? 'bg-slate-50/70' : 'bg-white', !c.trongThang && 'opacity-40',
                c.ngay === chon ? 'relative z-[1] ring-2 ring-inset ring-accent-600' : 'hover:bg-accent-50/30')}>
              <span className={clsx('so inline-flex size-6 items-center justify-center rounded-full text-[12px] font-semibold',
                c.ngay === homNay() ? 'bg-accent-600 text-white' : c.thu === 0 || le[c.ngay] ? 'text-rose-500' : nghi ? 'text-slate-400' : 'text-slate-800')}>{c.so}</span>
              {le[c.ngay] && c.trongThang && <>
                <span className="mt-1 size-1.5 rounded-full bg-orange-500 sm:hidden" aria-hidden />
                <div className="mt-1 hidden truncate rounded bg-orange-100 px-1.5 py-0.5 text-[10.5px] font-medium text-orange-800 sm:block" title={le[c.ngay]}>{le[c.ngay]}</div></>}
              {/* màn hẹp: chấm + số đơn; chi tiết ở khung ngày đang chọn */}
              {dsN.length > 0 && <span className="mt-1 flex items-center gap-1 text-[10.5px] font-semibold text-slate-600 sm:hidden"><span className="size-1.5 rounded-full bg-accent-600" />{dsN.length}</span>}
              <div className="mt-1 hidden min-w-0 space-y-0.5 sm:block">
                {dsN.slice(0, TOI_DA).map((d) => (
                  <div key={d.id} title={d.chiVang ? `${d.ho_ten} — vắng` : `${d.nhan_vien?.ho_ten} — ${LOAI_NGHI[d.loai].ten} (${TRANG_THAI_DON[d.trang_thai][0]})`}
                    className={clsx('truncate rounded border px-1.5 py-0.5 text-[10.5px] font-medium', d.chiVang ? VANG : MAU[d.loai], d.trang_thai === 'cho_duyet' && CHO)}>
                    {ten(d)}{d.nua_ngay ? ` · ${NUA[d.nua_ngay]}` : d.chiVang ? ' · vắng' : ''}
                  </div>
                ))}
                {dsN.length > TOI_DA && <div className="px-1.5 text-[10.5px] font-medium text-slate-500">+{dsN.length - TOI_DA} người</div>}
              </div>
            </div>
          );
        })}
      </div>

      <div className="border-t border-slate-200 p-4">
        <div className="mb-2 flex flex-wrap items-center gap-2">
          <h3 className="font-semibold">{THU[dChon.getDay()]}, {ngayVN(chon)}</h3>
          {le[chon] ? <Nhan mau="vang">{le[chon]}</Nhan> : congNgay(chon) === 0 ? <Nhan>Ngày nghỉ theo lịch</Nhan> : congNgay(chon) === 0.5 ? <Nhan>Làm nửa ngày</Nhan> : null}
          <button onClick={() => onXinNghi(chon)} className="nut nut-phu ml-auto !h-8 !px-3"><CalendarPlus className="size-4" aria-hidden />Xin nghỉ ngày này</button>
        </div>
        {!dsChon.length ? <p className="text-[13px] text-slate-500">Không có ai nghỉ trong ngày này.</p> : (
          <ul className="space-y-1.5">{dsChon.map((d) => (
            <li key={d.id} className="flex flex-wrap items-center gap-2 text-[13px]">
              <span className="font-medium">{ten(d)}</span>
              {d.chiVang ? <Nhan>Vắng</Nhan> : <><Nhan mau={LOAI_NGHI[d.loai].mau}>{LOAI_NGHI[d.loai].ten}</Nhan>
                <Nhan mau={TRANG_THAI_DON[d.trang_thai][1]} tron>{TRANG_THAI_DON[d.trang_thai][0]}</Nhan></>}
              <span className="so text-slate-500">{ngayVN(d.tu_ngay)}{d.den_ngay !== d.tu_ngay && ` → ${ngayVN(d.den_ngay)}`}{d.nua_ngay && ` (${NUA[d.nua_ngay]})`}</span>
            </li>))}</ul>
        )}
        <p className="mt-3 text-[11.5px] text-slate-500">Bấm một ngày để xem ai nghỉ; bấm đúp hoặc "Xin nghỉ ngày này" để điền vào đơn xin nghỉ.</p>
      </div>
    </section>
  );
}
