import { useState } from 'react';
import { Check, Copy } from 'lucide-react';

/** Nút chép một chuỗi vào bộ nhớ tạm, đổi thành "Đã chép" 1,5 giây. */
export default function NutChep({ chu }) {
  const [da, setDa] = useState(false);
  return (
    <button type="button" onClick={async () => { try { await navigator.clipboard.writeText(chu); setDa(true); setTimeout(() => setDa(false), 1500); } catch { /* trình duyệt chặn */ } }}
      className="nut nut-phu !h-9 shrink-0" aria-label="Chép">{da ? <Check className="size-4 text-emerald-600" aria-hidden /> : <Copy className="size-4" aria-hidden />}{da ? 'Đã chép' : 'Chép'}</button>
  );
}
