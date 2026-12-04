/**
 * Deal không người giữ (487, bai-hoc.md 5.1 #10, ca 3): deal / khách đang chạy của công ty đang chọn mà chưa giao phụ trách, hoặc phụ trách
 * đã nghỉ việc / rời công ty — kèm số đề nghị đổi hạn đang chờ. Bấm tên mở thẻ → Thao tác → Đổi phụ trách. Chỉ quản trị hệ sinh thái (SQL chặn).
 */
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '../lib/auth';
import api, { loiCua } from '../lib/api';
import { gioNgayVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang } from '../components/HuyHieu';

const LY_DO = { chua_giao: 'Chưa giao ai', nghi_viec: 'Phụ trách đã nghỉ việc', roi_cong_ty: 'Phụ trách không còn ở công ty' };

export default function DealKhongNguoiGiu() {
  const { congTy } = useAuth();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    if (!congTy) return;
    setDs(null); setLoi('');
    api.get('/ban-ghi/khong-nguoi-giu', { params: { cong_ty_id: congTy.id } }).then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [congTy]);

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Deal không người giữ']} tieuDe="Deal không người giữ"
        phu={<span className="text-[13px] text-slate-500">Deal / khách đang chạy chưa có người phụ trách, hoặc người phụ trách đã nghỉ. Mở thẻ → Đổi phụ trách.</span>} />
      <BaoLoi>{loi}</BaoLoi>
      <div className="the overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-[13px]">
            <thead className="border-b border-slate-200 bg-slate-50/80"><tr>
              {['Thẻ', 'Giai đoạn', 'Phụ trách', 'Vì sao', 'Đề nghị chờ', 'Cập nhật'].map((c) => <th key={c} className="nhan-nho px-4 py-3">{c}</th>)}</tr></thead>
            <tbody className="divide-y divide-slate-200">
              {!ds && <tr><td colSpan={6} className="p-4"><div className="h-32 animate-pulse rounded bg-slate-100" /></td></tr>}
              {ds?.length === 0 && !loi && <tr><td colSpan={6} className="px-4 py-8 text-center text-slate-500">Mọi deal đang chạy đều có người giữ.</td></tr>}
              {ds?.map((x) => (
                <tr key={x.id} className="hover:bg-slate-50">
                  <td className="px-4 py-3"><Link to={`/modules/crm?record=${x.id}`} className="font-semibold text-accent-700 hover:underline">#{x.so} {x.tieu_de}</Link></td>
                  <td className="px-4 py-3">{x.buoc}</td>
                  <td className="px-4 py-3">{x.phu_trach || '—'}</td>
                  <td className="px-4 py-3 text-amber-700">{LY_DO[x.ly_do] || x.ly_do}</td>
                  <td className="so px-4 py-3">{x.de_nghi_cho || '—'}</td>
                  <td className="so px-4 py-3 text-slate-500">{gioNgayVN(x.cap_nhat_luc)}</td>
                </tr>))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
