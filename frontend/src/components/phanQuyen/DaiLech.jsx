import { useState } from 'react';
import { AlertTriangle, Loader2, RefreshCw } from 'lucide-react';
import { loiCua } from '../../lib/api';
import { loaiLoiGhi } from '../../lib/cuaGhi';

/**
 * K13 / K7b: lệch phiên bản (409 LECH_PHIEN_BAN).
 * `taiLai()` tải dữ liệu máy chủ (version mới) và gộp phần người dùng đã sửa lên bản mới (KHÔNG đè ô người khác vừa đổi); ném lỗi nếu tải thất bại.
 * `bat(e)` trả true nếu `e` là lỗi lệch phiên bản (đã bật dải cảnh báo) — nơi gọi thôi hiện lỗi thường.
 */
export function useLech(taiLai) {
  const [t, setT] = useState(''); // '' | 'lech' (chờ tải lại) | 'da_tai' (đã tải, chờ lưu lại)
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const bat = (e) => { if (loaiLoiGhi(e) !== 'lech') return false; setT('lech'); setLoi(''); return true; };
  async function tai() {
    setDang(true); setLoi('');
    try { await taiLai(); setT('da_tai'); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  return { t, dang, loi, bat, tai, xoa: () => setT('') };
}

/** Dải cảnh báo vàng: hiện khi `lech.t` khác rỗng. Bản nháp của người dùng được giữ nguyên. */
export default function DaiLech({ lech }) {
  if (!lech.t) return null;
  const daTai = lech.t === 'da_tai';
  return (
    <div role="alert" className="flex flex-wrap items-center gap-3 rounded border border-amber-300 bg-amber-50 px-4 py-2.5 text-[13px] text-amber-900">
      <AlertTriangle className="size-4 shrink-0" aria-hidden />
      <span className="min-w-0 flex-1">
        {daTai
          ? <><b>Đã tải bản mới.</b> Thay đổi của bạn chưa lưu — chỉ những ô bạn đã sửa được giữ lại, ô còn lại lấy theo bản mới. Xem lại rồi bấm lưu lần nữa.</>
          : <>Vừa có người khác đổi dữ liệu này, tải lại để lấy bản mới. Những ô bạn đã sửa sẽ được giữ lại, ô còn lại lấy theo bản mới.</>}
        {lech.loi && <span className="mt-1 block text-red-700">{lech.loi}</span>}
      </span>
      {!daTai && <button type="button" onClick={lech.tai} disabled={lech.dang} className="nut nut-phu !h-8">
        {lech.dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <RefreshCw className="size-4" aria-hidden />}Tải lại</button>}
    </div>
  );
}
