import { useEffect, useState } from 'react';
import api from './api';

// Tình trạng AI theo công ty — hỏi máy chủ một lần mỗi phiên trang (không gọi mô hình, chỉ kiểm khoá + công tắc + hạn mức).
const boNho = new Map();
export function useTinhTrangAi(congTyId) {
  const [tt, setTt] = useState(() => boNho.get(congTyId)?.kq || null);
  useEffect(() => {
    if (!congTyId) return undefined;
    let con = true;
    if (!boNho.has(congTyId)) {
      const hua = api.get('/ai/tinh-trang', { params: { cong_ty_id: congTyId } }).then((r) => r.data)
        .catch(() => ({ san_sang: false, ly_do: 'Không kiểm được trạng thái AI' }));
      boNho.set(congTyId, { hua });
      hua.then((kq) => { boNho.get(congTyId).kq = kq; if (!kq.san_sang) setTimeout(() => boNho.delete(congTyId), 60000); });
    }
    boNho.get(congTyId).hua.then((kq) => con && setTt(kq));
    return () => { con = false; };
  }, [congTyId]);
  return tt;
}

/**
 * Chiếu sáng nút có data-huong-dan="nut" sau khi trang mới vẽ xong (chờ tối đa 4 giây).
 * Trả false nếu không thấy — thường do người dùng chưa có quyền nên nút không hiện.
 */
export async function chieuSang(nut) {
  const sel = `[data-huong-dan="${CSS.escape(nut)}"]`;
  for (let i = 0; i < 27; i += 1) {
    const el = document.querySelector(sel);
    if (el && el.getClientRects().length) {
      el.scrollIntoView({ block: 'center', behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
      el.classList.remove('chieu-sang');
      void el.offsetWidth; // chạy lại hiệu ứng nếu bấm lần nữa
      el.classList.add('chieu-sang');
      setTimeout(() => el.classList.remove('chieu-sang'), 4500);
      return true;
    }
    await new Promise((r) => { setTimeout(r, 150); });
  }
  return false;
}
