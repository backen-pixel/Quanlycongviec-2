import { useEffect, useState } from 'react';
import { Loader2, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { chuCaiDau } from '../../../lib/dinhDang';
import { BaoLoi, ChuCai } from '../../HuyHieu';
import { Cho, DaLuu } from './TabCaiDat';

/** Tab Thành viên dự án (293) — chỉ Sản xuất, theo công ty (xưởng) đang chọn. CRM bàn giao Sản xuất cho xưởng này thì đội dưới đây
 *  vào thẻ Sản xuất (dự án) với vai tham gia; ở hộp Kế hoạch SX, CRM bỏ bớt được. Chỉ quản trị HST sửa. */
export function TabThanhVienSx({ sua }) {
  const { congTy } = useAuth();
  const [nguoiDs, setNguoiDs] = useState([]);
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => {
    let bo = false;
    setDs(null); setLoi('');
    Promise.all([api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }), api.get('/cai-dat-module/sx-thanh-vien', { params: { cong_ty_id: congTy.id } })])
      .then(([n, d]) => { if (!bo) { setNguoiDs(n.data); setDs(d.data); } })
      .catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [congTy.id]);
  const ten = Object.fromEntries(nguoiDs.map((n) => [n.id, n.ho_ten]));
  const doi = (x) => { setTb(''); setDs(x); };
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/sx-thanh-vien', { cong_ty_id: congTy.id, ds });
      setTb('Đã lưu thành viên dự án.');
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Thành viên dự án</h2>
        <p className="text-[13px] text-slate-500">Đội của {congTy.ten}. Khi bán hàng lập Kế hoạch SX và bàn giao cho xưởng này,
          những người dưới đây được thêm vào dự án (thẻ Sản xuất) và nhận thông báo. Bán hàng bỏ bớt được, không thêm người ngoài đội.</p></div>
      <div className="flex flex-wrap items-center gap-1.5 px-5 py-4 text-[13px]">
        {!ds.length && !sua && <span className="text-slate-500">Chưa có ai</span>}
        {ds.map((id) => (
          <span key={id} className="inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white py-0.5 pl-0.5 pr-2">
            <ChuCai chu={chuCaiDau(ten[id] || '?')} co="ti" />{ten[id] || 'Người đã rời công ty'}
            {sua && <button type="button" onClick={() => doi(ds.filter((x) => x !== id))} aria-label={`Bỏ ${ten[id] || 'người này'}`}
              className="rounded-full p-0.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"><X className="size-3.5" aria-hidden /></button>}
          </span>))}
        {sua && ds.length < 30 && (
          <select value="" onChange={(e) => doi([...ds, e.target.value])} aria-label="Thêm thành viên dự án" className="o-nhap !h-8 !w-auto text-[13px]">
            <option value="" disabled>Thêm người…</option>
            {nguoiDs.filter((n) => !ds.includes(n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>)}
      </div>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex justify-end">
            <button onClick={luu} disabled={dangGui} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu thành viên</button>
          </div>
        </div>)}
    </div>
  );
}
