/**
 * Kế toán (561, docs/35 Lô 1; bản vẽ Stitch KT1, KT2, KT6 ở docs/33) — công ty đang chọn, CHỈ ĐỌC:
 * Việc cần làm · Phải thu theo tuổi nợ · Lãi gộp dự án. Mỗi deal chỉ hiện khi mình có "Xem giá trị tiền" của deal (hàm SQL lọc),
 * nên trang không cho ai thấy thêm gì so với Công nợ / Tiền dự án. Các tab còn lại của bản vẽ (phải trả, sổ quỹ, đối soát…) là lô sau.
 */
import { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ClipboardList, PieChart, Wallet } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { BaoLoi, DauTrang } from '../components/HuyHieu';
import TabViec from '../components/keToan/TabViec';
import TabPhaiThu from '../components/keToan/TabPhaiThu';
import TabLaiGop from '../components/keToan/TabLaiGop';

const TAB = [['viec', 'Việc cần làm', ClipboardList], ['phai_thu', 'Phải thu', Wallet], ['lai_gop', 'Lãi gộp dự án', PieChart]];

export default function KeToan() {
  const { congTy, coQuyen } = useAuth();
  const [tham, setTham] = useSearchParams();
  const tab = TAB.find(([k]) => k === tham.get('tab'))?.[0] || 'viec';
  const ct = congTy?.id;
  const [phaiThu, setPhaiThu] = useState(null);   // dùng chung cho Việc cần làm và Phải thu
  const [loi, setLoi] = useState('');
  useEffect(() => {
    if (!ct) return;
    setPhaiThu(null); setLoi('');
    api.get('/chung-tu/phai-thu', { params: { cong_ty_id: ct } }).then((r) => setPhaiThu(r.data)).catch((e) => { setPhaiThu([]); setLoi(loiCua(e)); });
  }, [ct]);
  if (!coQuyen('crm.xem_nhay_cam')) return <div className="p-8"><BaoLoi>Bạn chưa có quyền xem giá trị tiền ở {congTy?.ten}.</BaoLoi></div>;
  const quaHan = (phaiThu || []).filter((x) => x.han_qua_cu).length;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Kế toán']} tieuDe="Kế toán" phu={<span className="text-[13px] text-slate-500">Việc tiền cần xử lý của {congTy?.ten}</span>} />
      <div className="mb-6 flex gap-1 overflow-x-auto overflow-y-hidden border-b border-slate-200 max-md:flex-wrap" role="tablist" aria-label="Mục kế toán">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTham({ tab: k })} data-huong-dan={`ke-toan-${k}`}
            className={clsx('-mb-px flex shrink-0 items-center gap-1.5 border-b-2 px-3 py-3 text-sm font-semibold', tab === k ? 'border-accent-600 text-accent-600' : 'border-transparent text-slate-500 hover:text-navy-900')}>
            <Icon className="size-4" aria-hidden />{t}
            {k === 'viec' && quaHan > 0 && <span className="so rounded-full bg-rose-50 px-1.5 text-[11px] text-rose-700">{quaHan}</span>}</button>))}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {tab === 'viec' && <TabViec congTyId={ct} phaiThu={phaiThu} />}
      {tab === 'phai_thu' && <TabPhaiThu phaiThu={phaiThu} />}
      {tab === 'lai_gop' && <TabLaiGop congTyId={ct} />}
    </div>
  );
}
