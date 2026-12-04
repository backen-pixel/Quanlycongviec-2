/**
 * C-37 (thử vai xưởng lỗ 31, 36): chuông của quản đốc có tin về thẻ của xưởng mình, kể cả khi thẻ đang do người khác phụ trách
 * (tin của hệ thống đi về người phụ trách, nên quản đốc có thể không nhận được tin nào).
 * Chỉ người có quyền "Xếp kế hoạch sản xuất" ở công ty đang chọn. Đếm từ danh sách thẻ Sản xuất đang mở (lib/manXuong nhacXuong),
 * tải lại cùng nhịp chuông (thông báo realtime + 2 phút). Không đánh dấu đã đọc: dòng tự hết khi thẻ được tiếp nhận / dời hạn.
 */
import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Factory } from 'lucide-react';
import api from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { nhacXuong } from '../lib/manXuong';
import { useModules } from '../lib/module';

export function useNhacXuong() {
  const { congTy, coQuyen } = useAuth();
  const sx = (useModules(congTy?.id) || []).find((m) => m.ma === 'san_xuat');
  const bat = !!sx && coQuyen('san_xuat.ke_hoach');
  const [ds, setDs] = useState([]);
  const tai = useCallback(() => {
    if (!bat) { setDs([]); return; }
    api.get('/ban-ghi', { params: { cong_ty_id: congTy.id, module_id: sx.id, chi_mo: '1' } })
      .then((r) => setDs(nhacXuong(r.data.ds ?? r.data, homNay()))).catch(() => {});   // chi_mo=1 trả { ds, so_an }
  }, [bat, congTy?.id, sx?.id]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    tai();
    window.addEventListener('thong-bao-moi', tai);
    const t = setInterval(tai, 120000);
    return () => { window.removeEventListener('thong-bao-moi', tai); clearInterval(t); };
  }, [tai]);
  return { ds, tai };
}

export default function NhacXuong({ ds, dong }) {
  if (!ds.length) return null;
  return (
    <section className="border-b border-slate-200">
      <h3 className="flex items-center gap-1.5 bg-amber-50 px-4 py-2 text-[12px] font-bold uppercase tracking-wide text-amber-800">
        <Factory className="size-3.5" aria-hidden />Xưởng cần xử lý ({ds.length})</h3>
      <ul className="max-h-60 divide-y divide-slate-100 overflow-y-auto">
        {ds.slice(0, 20).map((b) => (
          <li key={b.id}>
            <Link to={`/modules/san_xuat?record=${b.id}`} onClick={dong} className="block px-4 py-2.5 text-[13px] hover:bg-slate-50">
              <span className="block truncate font-semibold">#{b.so} · {b.tieu_de}</span>
              <span className={b.ly_do === 'tre' ? 'text-xs text-rose-700' : 'text-xs text-amber-700'}>
                {b.ly_do === 'tre' ? `Quá hạn từ ${ngayVN(b.han_chot)}` : 'Chưa tiếp nhận lệnh'}{b.phu_trach ? ` · ${b.phu_trach}` : ' · chưa giao'}</span>
            </Link>
          </li>))}
      </ul>
    </section>
  );
}
