/**
 * 490 (bai-hoc 5.1 #2): bàn giao Sản xuất khi đợt thanh toán đã tới hạn mà chưa thu đủ (thường là Cọc) — KHÔNG chặn:
 * khung đỏ + ô lý do bắt buộc; người xem tiền của công ty được báo, dòng thời gian deal có ghi. Không hiện số tiền.
 * useCoc(id): GET /hanh-trinh/:id/coc → null | 'đợt "…" (hạn …) chưa thu đủ'. Máy chủ vẫn tự kiểm (lỗi "Chưa thu cọc: …" → tuCoc).
 */
import { useEffect, useState } from 'react';
import { AlertTriangle } from 'lucide-react';
import api from '../../../lib/api';

export const LOI_COC = 'Chưa thu cọc: ';
// câu lỗi máy chủ → phần "đợt … chưa thu đủ"; không phải lỗi cọc → null
export const tuCoc = (loi) => (loi?.startsWith(LOI_COC) ? loi.slice(LOI_COC.length).split(' — ')[0] : null);

export function useCoc(id, bat = true) {
  const [coc, setCoc] = useState(null);
  const [don, setDon] = useState(null);   // 645: đơn đang chờ ở CRM của xưởng (câu chữ)
  useEffect(() => {
    if (!bat) return;
    api.get(`/hanh-trinh/${id}/coc`).then((r) => { setCoc(r.data.coc); setDon(r.data.don || null); }).catch(() => setCoc(null));
  }, [id, bat]);
  return [coc, setCoc, don];
}

export default function KhungCoc({ coc, ly, doiLy }) {
  if (!coc) return null;
  return (
    <div className="rounded-xl border-2 border-rose-400 bg-rose-50 px-3 py-2" data-huong-dan="ly-do-coc">
      <p className="flex items-start gap-1.5 text-[13px] font-semibold text-rose-700"><AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />
        Chưa thu cọc: {coc}. Vẫn bàn giao được — ghi lý do, người xem tiền của công ty được báo.</p>
      <textarea rows={2} value={ly} onChange={(e) => doiLy(e.target.value)} maxLength={500} className="o-nhap mt-1.5 !h-auto py-2"
        aria-label="Lý do bàn giao khi chưa thu cọc" placeholder="vd. Khách hẹn chuyển khoản sáng mai, đã gửi ảnh uỷ nhiệm chi" />
    </div>
  );
}
