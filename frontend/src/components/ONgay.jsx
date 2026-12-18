import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { CalendarDays } from 'lucide-react';

// ISO 'yyyy-mm-dd' ↔ hiển thị 'dd/mm/yyyy' (thang: 'yyyy-mm' ↔ 'mm/yyyy')
const raHienThi = (v, thang) => {
  if (!v) return '';
  const [y, m, d] = v.split('-');
  return thang ? `${m}/${y}` : `${d}/${m}/${y}`;
};
function raIso(s, thang) {
  const m = thang ? /^(\d{1,2})\/(\d{4})$/.exec(s) : /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(s);
  if (!m) return null;
  const [d, t, y] = thang ? [1, +m[1], +m[2]] : [+m[1], +m[2], +m[3]];
  const x = new Date(y, t - 1, d);
  if (y < 1900 || x.getFullYear() !== y || x.getMonth() !== t - 1 || x.getDate() !== d) return null; // 31/02 → không hợp lệ
  const iso = `${y}-${String(t).padStart(2, '0')}`;
  return thang ? iso : `${iso}-${String(d).padStart(2, '0')}`;
}
// tự chèn dấu "/" khi gõ số: 17112026 → 17/11/2026
function chen(s, thang) {
  const so = s.replace(/\D/g, '').slice(0, thang ? 6 : 8);
  if (thang) return so.length > 2 ? `${so.slice(0, 2)}/${so.slice(2)}` : so;
  if (so.length > 4) return `${so.slice(0, 2)}/${so.slice(2, 4)}/${so.slice(4)}`;
  return so.length > 2 ? `${so.slice(0, 2)}/${so.slice(2)}` : so;
}

/**
 * Ô nhập ngày LUÔN hiện dd/mm/yyyy (hoặc mm/yyyy với `thang`) — ô <input type="date"> của trình duyệt theo ngôn ngữ máy
 * nên hay ra mm/dd/yyyy. Giá trị vào / ra vẫn ISO ('yyyy-mm-dd' / 'yyyy-mm'), onChange nhận { target: { value } }
 * như ô gốc để thay thế trực tiếp. Nút lịch mở bộ chọn ngày gốc của trình duyệt.
 */
export default function ONgay({ value, onChange, thang = false, min, max, required, disabled, className, id, 'aria-label': nhan }) {
  const [chu, setChu] = useState(raHienThi(value, thang));
  const goc = useRef(null);
  useEffect(() => { setChu(raHienThi(value, thang)); }, [value, thang]);
  const bao = (v) => onChange?.({ target: { value: v, name: id } });
  const ngoai = (iso) => (min && iso < min) || (max && iso > max);
  // G10: ngày gõ sai / ngoài khoảng → câu báo tiếng Việt của chính ô này khi gửi form (trước đây ô lịch ẩn báo bằng tiếng Anh của trình duyệt,
  // hoặc ngày ngoài khoảng bị bỏ qua lặng lẽ và form gửi ngày cũ)
  const o = useRef(null);
  const isoGo = raIso(chu, thang);
  const loiGo = !chu ? '' : !isoGo ? `Ngày không hợp lệ — nhập dạng ${thang ? 'mm/yyyy' : 'dd/mm/yyyy'}`
    : min && isoGo < min ? `Chọn ngày từ ${raHienThi(min, thang)} trở đi` : max && isoGo > max ? `Chọn ngày không sau ${raHienThi(max, thang)}` : '';
  useEffect(() => { o.current?.setCustomValidity(loiGo); }, [loiGo]);

  return (
    <div className="relative">
      <input ref={o} id={id} type="text" inputMode="numeric" value={chu} disabled={disabled} required={required} aria-label={nhan}
        placeholder={thang ? 'mm/yyyy' : 'dd/mm/yyyy'} maxLength={thang ? 7 : 10}
        onChange={(e) => {
          const s = chen(e.target.value, thang); setChu(s);
          const iso = raIso(s, thang);
          if (iso && !ngoai(iso)) bao(iso);
          else if (!s) bao('');
        }}
        onBlur={() => { if (chu && !raIso(chu, thang)) setChu(raHienThi(value, thang)); }}
        className={clsx(className, 'so pr-9', chu && !raIso(chu, thang) && '!border-amber-400')} />
      <button type="button" disabled={disabled} tabIndex={-1} aria-label="Mở lịch chọn ngày"
        onClick={() => { try { goc.current?.showPicker(); } catch { goc.current?.focus(); } }}
        className="cham-rong absolute right-1.5 top-1/2 -translate-y-1/2 rounded p-1 text-slate-400 hover:bg-slate-100 hover:text-slate-600 disabled:opacity-40">
        <CalendarDays className="size-4" aria-hidden /></button>
      {/* bộ chọn gốc chỉ để mở lịch, không hiện chữ; form="" tách khỏi form bao ngoài để trình duyệt không tự kiểm min / max (câu báo tiếng Anh) */}
      <input ref={goc} form="" type={thang ? 'month' : 'date'} value={value || ''} min={min} max={max} tabIndex={-1} aria-hidden
        onChange={(e) => bao(e.target.value)} className="pointer-events-none absolute bottom-0 right-0 size-0 opacity-0" />
    </div>
  );
}
