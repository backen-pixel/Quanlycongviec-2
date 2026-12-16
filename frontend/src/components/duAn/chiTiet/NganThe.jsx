/**
 * Ngăn chi tiết thẻ mở NGAY trên trang dự án (docs/36 D2): dùng lại nguyên ChiTietBanGhi của mục CRM / Sản xuất / Lắp đặt — đủ mọi nút
 * (chuyển cột, tiếp nhận, việc, phát sinh, vật tư, chứng từ, tài liệu, thành viên, bình luận…) mà không rời trang. Quyền vẫn do máy chủ quyết.
 * x = tóm tắt thẻ của chi_tiet_du_an (id, cong_ty_id, module_ma). Cần định nghĩa module của CÔNG TY của thẻ (thẻ xưởng thuộc công ty xưởng):
 * không tải được (không là thành viên công ty đó) → báo, không mở.
 * x.bam = data-huong-dan của một nút trong thẻ (vd. 'yeu-cau-vat-tu'): mở thẻ xong thì bấm sẵn nút đó rồi cuộn tới khối x.toi (data-huong-dan
 * của khối chứa nút, vd. 'khoi-vat-tu') — đưa đúng chỗ cần làm.
 */
import { useEffect, useState } from 'react';
import api from '../../../lib/api';
import { useModules } from '../../../lib/module';
import { HopThoai } from '../../HuyHieu';
import ChiTietBanGhi from '../../module/ChiTietBanGhi';

export default function NganThe({ x, dong, daDoi }) {
  const dsModule = useModules(x.cong_ty_id);
  const module = dsModule?.find((m) => m.ma === x.module_ma);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [khuVucDs, setKhuVucDs] = useState([]);
  useEffect(() => {
    if (!x.bam) return undefined;
    const hien = (ma) => [...document.querySelectorAll(`[role="dialog"] [data-huong-dan="${ma}"]`)].find((e) => e.getClientRects().length);
    let lan = 0; let moRong = false; const cuon = [];   // thẻ tải dần: dò nút mỗi 300 ms, tối đa ~6 giây; không có (không quyền / thẻ đã đóng) thì thôi
    const t = setInterval(() => {
      const n = hien(x.bam) || document.querySelector(`[role="dialog"] [data-huong-dan="${x.bam}"]`);
      const an = n && !n.getClientRects().length;   // nút nằm trong cột Thông tin đang thu gọn → mở rộng cột trước
      if (an && !moRong) { moRong = true; document.querySelector('[role="dialog"] [aria-label="Mở rộng cột thông tin"]')?.click(); }   // nút bật / tắt: chỉ bấm một lần
      if (n && !an) {
        // nút biến mất khi ô bật lên, cột Thông tin dựng lại khi mở rộng → mỗi lần cuộn tìm lại khối x.toi đang hiện; thẻ còn nạp thêm khối phía trên → cuộn vài lần
        clearInterval(t); n.click();
        [100, 700, 1500, 2500].forEach((ms) => cuon.push(setTimeout(() => hien(x.toi || x.bam)?.scrollIntoView({ block: 'start' }), ms)));
      } else if (++lan > 20) clearInterval(t);
    }, 300);
    return () => { clearInterval(t); cuon.forEach(clearTimeout); };
  }, [x.id, x.bam, x.toi]);
  useEffect(() => {
    api.get('/ban-ghi/nguoi', { params: { cong_ty_id: x.cong_ty_id } }).then((r) => setNguoiDs(r.data)).catch(() => {});
    api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: x.cong_ty_id } }).then((r) => setKhuVucDs(r.data)).catch(() => {});
  }, [x.cong_ty_id]);
  if (dsModule && !module) {
    return (
      <HopThoai tieuDe="Chưa mở được thẻ" dong={dong}>
        <p className="text-[13px] text-slate-600">Bạn chưa có quyền ở {x.cong_ty || 'công ty của thẻ này'} nên chưa mở được thẻ {x.module} #{x.so} tại đây.</p>
      </HopThoai>);
  }
  if (!module) return <div className="fixed inset-0 z-40 bg-navy-900/20" aria-busy="true" />;
  return <ChiTietBanGhi key={`${x.id}:${x.tab || ''}:${x.viec || ''}:${x.bam || ''}`} id={x.id} module={module} nguoiDs={nguoiDs} khuVucDs={khuVucDs} dong={dong} daDoi={daDoi} tabDau={x.tab} viecDau={x.viec} />;
}
