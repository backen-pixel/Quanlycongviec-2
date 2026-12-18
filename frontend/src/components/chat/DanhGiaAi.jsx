import { useState } from 'react';
import { Loader2, ThumbsDown, ThumbsUp } from 'lucide-react';
import api, { loiCua } from '../../lib/api';

/**
 * Khen / chê một câu trả lời của trợ lý (644, docs/modules/ai-phan-hoi.md). Gửi câu hỏi của chính người dùng + lý do (nếu có)
 * để quản trị công ty xem và sửa trợ lý; không gửi câu trả lời. `daGui` = 'khen' | 'che' khi đã gửi (cha giữ, lưu theo phiên).
 */
export default function DanhGiaAi({ congTyId, cauHoi, congCu, daGui, khiGui }) {
  const [mo, setMo] = useState(false);
  const [lyDo, setLyDo] = useState('');
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');

  async function gui(loai) {
    setDang(true); setLoi('');
    try {
      await api.post('/ai/phan-hoi', { cong_ty_id: congTyId, loai, cau_hoi: cauHoi, cong_cu: congCu || [], ...(loai === 'che' && lyDo.trim() && { ly_do: lyDo.trim() }) });
      khiGui(loai);
    } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }

  if (daGui) return <p role="status" className="text-[12px] text-slate-600">{daGui === 'khen' ? 'Đã ghi nhận: hữu ích.' : 'Đã ghi nhận: chưa đúng. Quản trị sẽ xem lại.'}</p>;
  return (
    <div className="-mb-1">
      {!mo ? (
        <div className="-ml-2 flex items-center">
          <button type="button" onClick={() => gui('khen')} disabled={dang} aria-label="Câu trả lời hữu ích" title="Câu trả lời hữu ích"
            className="flex size-10 items-center justify-center rounded-full text-slate-500 hover:bg-white hover:text-accent-700 disabled:opacity-40"><ThumbsUp className="size-4" aria-hidden /></button>
          <button type="button" onClick={() => setMo(true)} disabled={dang} aria-label="Câu trả lời chưa đúng" title="Câu trả lời chưa đúng"
            className="flex size-10 items-center justify-center rounded-full text-slate-500 hover:bg-white hover:text-rose-700 disabled:opacity-40"><ThumbsDown className="size-4" aria-hidden /></button>
        </div>
      ) : (
        <form onSubmit={(e) => { e.preventDefault(); gui('che'); }} className="mt-1 space-y-1.5 rounded-xl bg-white p-2">
          <label className="block text-[12px] font-semibold text-slate-700">Sai ở đâu? (không bắt buộc)
            <input value={lyDo} onChange={(e) => setLyDo(e.target.value)} maxLength={300} autoFocus
              className="mt-1 h-10 w-full rounded-lg border border-slate-200 px-2.5 text-[13px] font-normal focus:outline-none focus:ring-2 focus:ring-accent-600/30" /></label>
          <p className="text-[11.5px] text-slate-600">Câu hỏi của bạn và lý do sẽ gửi cho quản trị công ty để sửa trợ lý.</p>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setMo(false)} disabled={dang} className="nut nut-phu !h-9">Thôi</button>
            <button disabled={dang} className="nut nut-chinh !h-9">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Gửi</button>
          </div>
        </form>
      )}
      {loi && <p role="alert" className="text-[12px] text-rose-700">{loi}</p>}
    </div>
  );
}
