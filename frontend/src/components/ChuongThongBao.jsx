import { useCallback, useEffect, useRef, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import { Bell, Check, ShieldCheck, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { gioNgayVN } from '../lib/dinhDang';
import { DeNghiHanCho, taiDeNghiCho } from './module/DeNghiHan';
import { useHoiLyDo } from './module/HopLyDo';
import NhacXuong, { useNhacXuong } from './NhacXuong';

const luc = gioNgayVN;

/**
 * Chuông: việc chờ tôi duyệt (quy trình) + thông báo của tôi. Tự tải lại khi có thông báo realtime ("thong-bao-moi")
 * và mỗi 2 phút (phòng mất kết nối realtime). Bấm thông báo → mở đúng bản ghi.
 */
export default function ChuongThongBao() {
  const { coQuyen } = useAuth();
  const [mo, setMo] = useState(false);
  const [tb, setTb] = useState({ chua_doc: 0, du_lieu: null });
  const [cho, setCho] = useState([]);
  const [deNghi, setDeNghi] = useState([]);   // 415: đề nghị đổi hạn chờ tôi duyệt
  const [loi, setLoi] = useState('');
  const [hoiLyDo, hopLyDo] = useHoiLyDo();   // lý do gõ tay trong hộp thoại chung (thay window.prompt)
  const ref = useRef(null);
  const di = useNavigate();
  const xuong = useNhacXuong();   // C-37: quản đốc — thẻ xưởng chờ tiếp nhận / quá hạn

  const tai = useCallback(() => Promise.all([
    api.get('/luong/thong-bao').then((r) => setTb(r.data)),
    api.get('/luong/cho-duyet').then((r) => setCho(r.data)),
    taiDeNghiCho().then(setDeNghi).catch(() => {}),   // DB chưa áp 415 thì bỏ qua
  ]).catch(() => {}), []);
  useEffect(() => {
    tai();
    const f = () => tai();
    window.addEventListener('thong-bao-moi', f);
    const t = setInterval(tai, 120000);
    return () => { window.removeEventListener('thong-bao-moi', f); clearInterval(t); };
  }, [tai]);
  useEffect(() => {
    if (!mo) return undefined;
    const f = (e) => { if (!ref.current?.contains(e.target)) setMo(false); };
    const g = (e) => e.key === 'Escape' && setMo(false);
    document.addEventListener('mousedown', f); window.addEventListener('keydown', g);
    return () => { document.removeEventListener('mousedown', f); window.removeEventListener('keydown', g); };
  }, [mo]);

  const so = (tb.chua_doc || 0) + cho.length + deNghi.length + xuong.ds.length;
  async function duyet(r, dongY) {
    const ly = dongY ? undefined : await hoiLyDo(`Từ chối "${r.tieu_de}"`, true, { moTa: 'Lý do gửi kèm kết quả cho người yêu cầu.', nut: 'Từ chối' });
    if (!dongY && !ly) return;
    setLoi('');
    try { await api.post(`/luong/cho-duyet/${r.id}`, { dong_y: dongY, ly_do: ly }); await tai(); } catch (e) { setLoi(loiCua(e)); }
  }
  async function moTb(x) {
    if (!x.da_doc_luc) api.post('/luong/thong-bao/da-doc', { id: x.id }).then(tai).catch(() => {});
    setMo(false);
    // 542: tin ô phiếu phát sinh → mở thẳng tab Phát sinh của thẻ (chỗ có ô), không dừng ở tab Công việc
    const tabPs = /^(Phát sinh cần bạn xử lý|Phát sinh chưa xem|Bạn có việc mới: (Lấy ý khách|Thu tiền phát sinh|Làm phần phát sinh|Bỏ phần đã bớt|Xử lý sự cố|Xếp lịch lắp cho phát sinh|Gia hạn theo phát sinh|Báo khách sự cố))/.test(x.noi_dung || '');
    if (x.ban_ghi_id && x.module_ma) di(`/modules/${x.module_ma}?record=${x.ban_ghi_id}${tabPs ? '&card_tab=phat_sinh' : ''}`);
  }

  return (
    <div ref={ref} className="relative">
      <button data-huong-dan="chuong-thong-bao" onClick={() => { setMo(!mo); if (!mo) { tai(); xuong.tai(); } }} aria-expanded={mo}
        aria-label={so ? `Thông báo — ${so} mục mới` : 'Thông báo'} className="relative rounded p-2 text-slate-600 hover:bg-slate-100">
        <Bell className="size-5" />
        {so > 0 && <span className="so absolute right-0.5 top-0.5 flex h-4 min-w-4 items-center justify-center rounded-full bg-rose-600 px-1 text-[10px] font-bold text-white">{so > 99 ? '99+' : so}</span>}
      </button>
      {/* < 640 px: tấm ngang màn dưới thanh đầu, không neo theo nút (neo phải thì tràn trái ở 375 px) */}
      {mo && (
        <div className="absolute right-0 top-full z-30 mt-1 w-[22rem] max-w-[calc(100vw-1rem)] overflow-hidden rounded-xl max-sm:fixed max-sm:inset-x-2 max-sm:top-16 max-sm:w-auto max-sm:max-h-[calc(100dvh-5rem)] max-sm:overflow-y-auto border border-slate-200 bg-white shadow-[0_12px_32px_-8px_rgba(15,23,42,.25)]">
          {cho.length > 0 && (
            <section className="border-b border-slate-200">
              <h3 className="flex items-center gap-1.5 bg-violet-50 px-4 py-2 text-[12px] font-bold uppercase tracking-wide text-violet-800">
                <ShieldCheck className="size-3.5" aria-hidden />Chờ bạn duyệt ({cho.length})</h3>
              <ul className="max-h-60 divide-y divide-slate-100 overflow-y-auto">
                {cho.map((r) => (
                  <li key={r.id} className="px-4 py-2.5 text-[13px]">
                    <Link to={`/modules/${r.module_ma}?record=${r.ban_ghi_id}`} onClick={() => setMo(false)} className="block hover:text-accent-700">
                      <span className="block truncate font-semibold">{r.module} #{r.so} · {r.tieu_de}</span>
                      <span className="block text-xs text-slate-500">{r.cong_ty} · {r.phu_trach || 'chưa giao'} · {luc(r.tao_luc)}</span>
                    </Link>
                    <div className="mt-1.5 flex gap-2">
                      <button onClick={() => duyet(r, true)} className="nut nut-chinh !h-7 !px-2.5 text-[12px]"><Check className="size-3.5" aria-hidden />Đồng ý</button>
                      <button onClick={() => duyet(r, false)} className="nut nut-huy !h-7 !px-2.5 text-[12px]"><X className="size-3.5" aria-hidden />Từ chối</button>
                    </div>
                  </li>
                ))}
              </ul>
            </section>
          )}
          <DeNghiHanCho ds={deNghi} tai={tai} dong={() => setMo(false)} />
          <NhacXuong ds={xuong.ds} dong={() => setMo(false)} />
          {hopLyDo}
          <div className="flex items-center justify-between px-4 py-2.5">
            <span className="font-semibold">Thông báo</span>
            {tb.chua_doc > 0 && <button onClick={() => api.post('/luong/thong-bao/da-doc', {}).then(tai)} className="text-[12px] font-semibold text-accent-600 hover:underline">Đánh dấu đã đọc</button>}
          </div>
          {loi && <p role="alert" className="px-4 pb-2 text-[12.5px] text-red-700">{loi}</p>}
          {!tb.du_lieu && <p className="px-4 pb-4 text-center text-[13px] text-slate-500">Đang tải…</p>}
          {tb.du_lieu?.length === 0 && <p className="px-4 pb-5 text-center text-[13px] text-slate-500">Chưa có thông báo</p>}
          <ul className="max-h-80 divide-y divide-slate-100 overflow-y-auto border-t border-slate-100">
            {tb.du_lieu?.map((x) => (
              <li key={x.id}>
                <button onClick={() => moTb(x)} className={clsx('flex w-full gap-2.5 px-4 py-2.5 text-left text-[13px] hover:bg-slate-50', !x.da_doc_luc && 'bg-accent-50/50')}>
                  <span className={clsx('mt-1.5 size-2 shrink-0 rounded-full', x.da_doc_luc ? 'bg-transparent' : 'bg-accent-600')} aria-hidden />
                  <span className="min-w-0"><span className={clsx('block', !x.da_doc_luc && 'font-semibold')}>{x.noi_dung}</span>
                    <span className="text-xs text-slate-500">{luc(x.tao_luc)}</span></span>
                </button>
              </li>
            ))}
          </ul>
          {coQuyen('nhat_ky.xem') && <Link to="/audit-log" onClick={() => setMo(false)} className="block border-t border-slate-200 px-4 py-2.5 text-center text-[13px] font-semibold text-accent-600">Xem nhật ký hoạt động</Link>}
        </div>
      )}
    </div>
  );
}
