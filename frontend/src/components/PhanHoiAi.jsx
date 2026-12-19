import { useEffect, useState } from 'react';
import { ThumbsDown, ThumbsUp } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { gioNgayVN } from '../lib/dinhDang';
import { BaoLoi } from './HuyHieu';

const NHAN = { che: 'Chưa đúng', khong_thay_nut: 'Không thấy nút' };

/**
 * Phản hồi về trợ lý AI trong 30 ngày (644, docs/modules/ai-phan-hoi.md): số khen / chê, các câu cần xem lại, lượt lỗi.
 * Người có quyền Sửa cơ cấu tổ chức thấy cả công ty; người khác chỉ thấy phản hồi của mình (máy chủ lọc bằng RLS).
 */
export default function PhanHoiAi({ congTyId }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    let con = true;
    setD(null); setLoi('');
    api.get('/ai/phan-hoi', { params: { cong_ty_id: congTyId } }).then((r) => con && setD(r.data)).catch((e) => con && setLoi(loiCua(e)));
    return () => { con = false; };
  }, [congTyId]);

  const trong = d && !d.dem.khen && !d.can_xem.length && !d.luot_loi.length;
  return (
    <div className="mt-5 border-t border-slate-100 pt-4">
      <h3 className="text-[13px] font-semibold">Phản hồi về trợ lý{d ? ` · ${d.so_ngay} ngày qua` : ''}</h3>
      {loi && <BaoLoi>{loi}</BaoLoi>}
      {!d && !loi && <div className="mt-2 h-16 animate-pulse rounded-lg bg-slate-100" />}
      {trong && <p className="py-6 text-center text-[13px] text-slate-500">Chưa có phản hồi nào. Người dùng bấm nút hữu ích / chưa đúng dưới câu trả lời của trợ lý thì hiện ở đây.</p>}
      {d && !trong && (
        <>
          <p className="so mt-1.5 flex flex-wrap items-center gap-x-3 gap-y-1 text-[12.5px] text-slate-600">
            <span className="flex items-center gap-1"><ThumbsUp className="size-4" aria-hidden />{d.dem.khen} hữu ích</span>
            <span className="flex items-center gap-1"><ThumbsDown className="size-4" aria-hidden />{d.dem.che} chưa đúng</span>
            <span>{d.dem.khong_thay_nut} lần không thấy nút</span>
            {d.da_cat && <span>(chỉ đếm 500 phản hồi mới nhất)</span>}
          </p>
          {d.can_xem.length > 0 && (
            <ul className="mt-2 divide-y divide-slate-100 text-[12.5px]">{d.can_xem.map((r) => (
              <li key={r.id} className="py-2">
                <div className="flex justify-between gap-3"><span className="font-semibold">{NHAN[r.loai]}</span><span className="so shrink-0 text-slate-500">{gioNgayVN(r.luc)}</span></div>
                <p className="mt-0.5 break-words">{r.cau_hoi}</p>
                {r.ly_do && <p className="mt-0.5 break-words text-slate-600">Lý do: {r.ly_do}</p>}
                {r.cong_cu?.length > 0 && <p className="mt-0.5 break-words text-slate-500">Công cụ: {r.cong_cu.join(', ')}</p>}
              </li>))}</ul>
          )}
          {d.luot_loi.length > 0 && (
            <>
              <h4 className="mt-3 text-[12.5px] font-semibold">Lượt lỗi gần đây</h4>
              <ul className="mt-1 divide-y divide-slate-100 text-[12.5px]">{d.luot_loi.map((r) => (
                <li key={r.id} className="py-2">
                  <div className="flex justify-between gap-3"><span className="break-words text-rose-700">{r.loi}</span><span className="so shrink-0 text-slate-500">{gioNgayVN(r.luc)}</span></div>
                  {r.cau_hoi && <p className="mt-0.5 break-words">{r.cau_hoi}</p>}
                </li>))}</ul>
            </>
          )}
        </>
      )}
    </div>
  );
}
