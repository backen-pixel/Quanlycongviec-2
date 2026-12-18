import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { CalendarDays, Clock, Download, Loader2, Lock, Plus, Save, Trash2 } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { ngayVN } from '../lib/dinhDang';
import { THU } from '../lib/thue';
import { BaoLoi, DauTrang } from '../components/HuyHieu';
import ONgay from '../components/ONgay';

// Giờ 24h gõ HH:MM (ô <input type="time"> của trình duyệt hiện AM/PM theo máy); chỉ báo ra khi đủ giờ hợp lệ
function OGio24({ value, onChange, ...rest }) {
  const [chu, setChu] = useState((value || '').slice(0, 5));
  useEffect(() => { setChu((value || '').slice(0, 5)); }, [value]);
  return <input {...rest} type="text" inputMode="numeric" maxLength={5} placeholder="HH:MM" value={chu} pattern="([01]\d|2[0-3]):[0-5]\d" title="Giờ dạng 24h, ví dụ 17:00"
    onChange={(e) => { const so = e.target.value.replace(/\D/g, '').slice(0, 4); const c = so.length > 2 ? `${so.slice(0, 2)}:${so.slice(2)}` : so; setChu(c); if (/^([01]\d|2[0-3]):[0-5]\d$/.test(c)) onChange(c); }} />;
}

const gioCua = (l) => { const [a, b] = [l.gio_vao, l.gio_ra].map((t) => { const [h, m] = t.split(':').map(Number); return h * 60 + m; }); return Math.max(0, (b - a - l.nghi_trua_phut) / 60); };

/** Công chuẩn từng tháng = tổng công theo lịch (ngày lễ vẫn hưởng lương) — cùng công thức DB dùng cho bảng lương. */
function congChuan(nam, congNgay) {
  return Array.from({ length: 12 }, (_, t) => {
    let s = 0; for (let d = new Date(nam, t, 1); d.getMonth() === t; d.setDate(d.getDate() + 1)) s += congNgay[d.getDay()];
    return s;
  });
}

export default function LichLamViec() {
  const { congTy, coQuyen } = useAuth();
  const sua = coQuyen('to_chuc.sua');
  const [nam, setNam] = useState(new Date().getFullYear());
  const [du, setDu] = useState(null);
  const [lich, setLich] = useState(null);
  const [moi, setMoi] = useState({ ngay: '', ten: '' });
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);

  const tai = useCallback(() => {
    if (!congTy) return;
    api.get('/lich', { params: { cong_ty_id: congTy.id, nam } }).then((r) => { setDu(r.data); setLich({ ...r.data.lich, gio_vao: r.data.lich.gio_vao.slice(0, 5), gio_ra: r.data.lich.gio_ra.slice(0, 5) }); })
      .catch((e) => setLoi(loiCua(e)));
  }, [congTy, nam]);
  useEffect(() => { tai(); }, [tai]);

  async function goi(fn, thongBao) {
    setLoi(''); setTb(''); setDang(true);
    try { await fn(); if (thongBao) setTb(thongBao); tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  if (!du || !lich) return <div className="p-8">{loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-64 animate-pulse rounded-lg bg-slate-100" />}</div>;
  const gioNgay = gioCua(lich);
  const congTuan = lich.cong_ngay.reduce((a, b) => a + b, 0);
  const gioTuan = gioNgay * congTuan;
  const cc = congChuan(nam, lich.cong_ngay);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Lịch làm việc & Ngày lễ']} tieuDe="Lịch làm việc & Ngày lễ" />
      <div className="mb-4 space-y-2"><BaoLoi>{loi}</BaoLoi>
        {tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}</div>
      {!sua && <p className="mb-4 flex items-center gap-2 rounded bg-slate-50 px-3 py-2 text-[13px] text-slate-600"><Lock className="size-4" aria-hidden />Cần quyền "Sửa cơ cấu tổ chức" để thay đổi — đang xem.</p>}

      <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
        <section className="the min-w-0 p-4 sm:p-6">
          <h2 className="mb-4 flex items-center gap-2 text-lg font-semibold"><Clock className="size-5 text-accent-600" aria-hidden />Thời gian làm việc
            {du.lich.mac_dinh && <span className="text-[12px] font-normal text-slate-500">(đang dùng mặc định)</span>}</h2>
          <fieldset disabled={!sua} className="space-y-5">
            <div><div className="nhan-truong">Công mỗi ngày trong tuần</div>
              <div className="grid grid-cols-7 gap-1.5">{[1, 2, 3, 4, 5, 6, 0].map((i) => (
                <label key={i} className="block text-center"><span className="mb-1 block text-[12px] font-semibold text-slate-600">{THU[i]}</span>
                  <select value={lich.cong_ngay[i]} onChange={(e) => setLich({ ...lich, cong_ngay: lich.cong_ngay.map((v, j) => (j === i ? Number(e.target.value) : v)) })}
                    aria-label={`Công ${THU[i]}`} className={clsx('o-nhap !h-9 !px-1 text-center text-[13px]', lich.cong_ngay[i] === 0 && 'bg-slate-50 text-slate-400')}>
                    <option value={1}>1</option><option value={0.5}>½</option><option value={0}>Nghỉ</option></select></label>))}</div></div>
            <div className="grid grid-cols-3 gap-3">
              <label className="block"><span className="nhan-truong">Giờ vào</span><OGio24 value={lich.gio_vao} onChange={(v) => setLich({ ...lich, gio_vao: v })} className="o-nhap" /></label>
              <label className="block"><span className="nhan-truong">Giờ ra</span><OGio24 value={lich.gio_ra} onChange={(v) => setLich({ ...lich, gio_ra: v })} className="o-nhap" /></label>
              <label className="block"><span className="nhan-truong">Nghỉ trưa (phút)</span><input type="number" min="0" max="240" value={lich.nghi_trua_phut} onChange={(e) => setLich({ ...lich, nghi_trua_phut: Number(e.target.value) })} className="o-nhap" /></label>
            </div>
          </fieldset>
          <div className={clsx('mt-4 rounded-lg p-3 text-[13px]', gioTuan > 48 || gioNgay > 10 ? 'bg-[#fef2f2] text-[#991b1b]' : 'bg-slate-50 text-slate-600')}>
            <b className="so">{gioNgay.toLocaleString('vi-VN')}</b> giờ/ngày · <b className="so">{congTuan.toLocaleString('vi-VN')}</b> công/tuần · <b className="so">{gioTuan.toLocaleString('vi-VN')}</b> giờ/tuần
            {gioTuan > 48 && ' — vượt 48 giờ/tuần (Điều 105 BLLĐ)'}{gioNgay > 10 && ' — vượt 10 giờ/ngày'}
          </div>
          {sua && <div className="mt-4 flex justify-end"><button disabled={dang} onClick={() => goi(() => api.put('/lich', { cong_ty_id: congTy.id, ...lich }), 'Đã lưu lịch làm việc')} className="nut nut-chinh">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu lịch</button></div>}

          <h3 className="mb-2 mt-6 font-semibold">Công chuẩn năm {nam}</h3>
          <div className="grid grid-cols-4 gap-2 sm:grid-cols-6">{cc.map((c, t) => (
            <div key={t} className="rounded border border-slate-200 p-2 text-center"><div className="text-[11px] text-slate-500">Th {t + 1}</div><div className="so font-semibold">{c}</div></div>))}</div>
        </section>

        <section className="the min-w-0 p-4 sm:p-6">
          <div className="mb-4 flex flex-wrap items-center gap-3">
            <h2 className="flex flex-1 items-center gap-2 text-lg font-semibold"><CalendarDays className="size-5 text-accent-600" aria-hidden />Ngày lễ (hưởng nguyên lương)</h2>
            <select value={nam} onChange={(e) => setNam(Number(e.target.value))} className="o-nhap !h-9 !w-28" aria-label="Năm">
              {[-1, 0, 1].map((d) => new Date().getFullYear() + d).map((n) => <option key={n} value={n}>{n}</option>)}</select>
          </div>
          {!du.ngay_le.length && <p className="mb-3 text-[13px] text-slate-500">Chưa có ngày lễ năm {nam}.</p>}
          <ul className="mb-4 divide-y divide-slate-100 rounded-lg border border-slate-200">
            {du.ngay_le.map((l) => (
              <li key={l.ngay} className="flex items-center gap-3 px-4 py-2.5 text-[13px]">
                <span className="so w-24 font-semibold">{ngayVN(l.ngay)}</span><span className="w-8 text-slate-500">{THU[new Date(`${l.ngay}T00:00`).getDay()]}</span>
                <span className="flex-1">{l.ten}</span>
                {sua && <button onClick={() => window.confirm(`Xoá ngày lễ ${ngayVN(l.ngay)}?`) && goi(() => api.delete('/lich/ngay-le', { params: { cong_ty_id: congTy.id, ngay: l.ngay } }))}
                  className="cham-rong relative rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá ${l.ten}`}><Trash2 className="size-4" /></button>}
              </li>
            ))}
          </ul>
          {sua && <>
            <form data-huong-dan="them-ngay-le" onSubmit={(e) => { e.preventDefault(); goi(() => api.post('/lich/ngay-le', { cong_ty_id: congTy.id, ...moi }), 'Đã thêm ngày lễ').then((ok) => ok && setMoi({ ngay: '', ten: '' })); }}
              className="flex flex-wrap gap-2">
              <ONgay required value={moi.ngay} min={`${nam}-01-01`} max={`${nam}-12-31`} onChange={(e) => setMoi({ ...moi, ngay: e.target.value })} className="o-nhap !w-40" aria-label="Ngày" />
              <input required value={moi.ten} onChange={(e) => setMoi({ ...moi, ten: e.target.value })} placeholder="Tên (vd: Nghỉ bù Quốc khánh)" className="o-nhap min-w-0 flex-1" aria-label="Tên ngày lễ" />
              <button className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm</button>
            </form>
            {du.co_mau && <button onClick={() => goi(() => api.post('/lich/ngay-le/nap-mau', { cong_ty_id: congTy.id, nam }), `Đã nạp ngày lễ mẫu năm ${nam}`)} className="nut nut-phu mt-3">
              <Download className="size-4" aria-hidden />Nạp ngày lễ quốc gia {nam}</button>}
          </>}
        </section>
      </div>
    </div>
  );
}
