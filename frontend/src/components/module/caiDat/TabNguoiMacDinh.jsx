import { useEffect, useState } from 'react';
import { Loader2, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { chuCaiDau } from '../../../lib/dinhDang';
import { BaoLoi, ChuCai, Nhan } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';

/** Tab Người mặc định (120): theo công ty đang chọn. Thẻ vào giai đoạn mà chưa có người phụ trách → giao người đầu danh sách;
 *  những người còn lại (và cả người đầu nếu thẻ đã có phụ trách) được thêm vào "tham gia". Chỉ quản trị HST sửa. */
export function TabNguoiMacDinh({ module, sua }) {
  const { congTy } = useAuth();
  const [buoc, , loiBuoc] = useDs('/cai-dat-module/han', module.id);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [chon, setChon] = useState(null);   // { buoc_id: [nhan_vien_id theo thứ tự] }
  const [loi, setLoi] = useState('');
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => {
    let bo = false;
    setChon(null); setLoi('');
    const ct = congTy.id;
    Promise.all([api.get('/ban-ghi/nguoi', { params: { cong_ty_id: ct } }),
      api.get('/cai-dat-module/nguoi-mac-dinh', { params: { module_id: module.id, cong_ty_id: ct } })])
      .then(([n, d]) => {
        if (bo) return;
        setNguoiDs(n.data);
        const x = {};
        for (const r of d.data) (x[r.buoc_id] ||= []).push(r.nhan_vien_id);
        setChon(x);
      }).catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [congTy.id, module.id]);
  const ten = Object.fromEntries(nguoiDs.map((n) => [n.id, n.ho_ten]));
  const doi = (id, ds) => { setTb(''); setChon((c) => ({ ...c, [id]: ds })); };
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/nguoi-mac-dinh', { module_id: module.id, cong_ty_id: congTy.id,
        ds: Object.entries(chon).filter(([, ds]) => ds.length).map(([buoc_id, nguoi]) => ({ buoc_id, nguoi })) });
      setTb('Đã lưu người mặc định.');
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi || loiBuoc) return <BaoLoi>{loi || loiBuoc}</BaoLoi>;
  if (!buoc || !chon) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Người mặc định theo giai đoạn</h2>
        <p className="text-[13px] text-slate-500">Áp dụng cho {congTy.ten}. Thẻ chuyển vào giai đoạn mà chưa có người phụ trách sẽ giao cho người đầu tiên;
          những người còn lại được thêm vào nhóm tham gia. Thẻ mới tạo không tự giao.</p></div>
      <ul className="divide-y divide-slate-100">
        {buoc.map((b) => {
          const ds = chon[b.id] || [];
          return (
            <li key={b.id} className="flex flex-wrap items-center gap-2 px-5 py-3 text-[13px]">
              <span className="w-full font-semibold sm:w-48 sm:shrink-0">{b.ten}</span>
              <div className="flex min-w-0 flex-1 flex-wrap items-center gap-1.5">
                {!ds.length && !sua && <span className="text-slate-500">Không có</span>}
                {ds.map((id, i) => (
                  <span key={id} className="inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white py-0.5 pl-0.5 pr-2">
                    <ChuCai chu={chuCaiDau(ten[id] || '?')} co="ti" />{ten[id] || 'Người đã rời công ty'}
                    {i === 0 && <Nhan mau="lam">Phụ trách</Nhan>}
                    {sua && <button type="button" onClick={() => doi(b.id, ds.filter((x) => x !== id))} aria-label={`Bỏ ${ten[id] || 'người này'} khỏi ${b.ten}`}
                      className="rounded-full p-0.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700"><X className="size-3.5" aria-hidden /></button>}
                  </span>))}
                {sua && ds.length < 10 && (
                  <select value="" onChange={(e) => doi(b.id, [...ds, e.target.value])} aria-label={`Thêm người mặc định cho ${b.ten}`} className="o-nhap !h-8 !w-auto text-[13px]">
                    <option value="" disabled>{ds.length ? 'Thêm người tham gia…' : 'Chọn người phụ trách…'}</option>
                    {nguoiDs.filter((n) => !ds.includes(n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>)}
              </div>
            </li>);
        })}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex justify-end">
            <button onClick={luu} disabled={dangGui} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu người mặc định</button>
          </div>
        </div>)}
    </div>
  );
}
