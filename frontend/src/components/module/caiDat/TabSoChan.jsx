/** Tab Số chặn (072): số điện thoại không tự tạo lead khi khách nhắn Facebook / Zalo. Toàn hệ sinh thái, chỉ quản trị HST xem / sửa. */
import { useEffect, useState } from 'react';
import { Loader2, PhoneOff, Plus, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { gioNgayVN } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';

export function TabSoChan({ hst, sua }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [sdt, setSdt] = useState('');
  const [ghiChu, setGhiChu] = useState('');
  const [dang, setDang] = useState('');
  const [lan, setLan] = useState(0);
  useEffect(() => {
    if (!sua) return;
    api.get('/khach-hang/sdt-chan', { params: { he_sinh_thai_id: hst } }).then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [hst, sua, lan]);
  if (!sua) return <BaoLoi>Cần quyền quản trị hệ sinh thái để xem danh sách số điện thoại chặn.</BaoLoi>;

  async function them(e) {
    e.preventDefault();
    setDang('them'); setLoi(''); setTb('');
    try {
      await api.post('/khach-hang/sdt-chan', { he_sinh_thai_id: hst, sdt: sdt.trim(), ghi_chu: ghiChu.trim() || null });
      setTb(`Đã chặn ${sdt.trim()}.`); setSdt(''); setGhiChu(''); setLan((x) => x + 1);
    } catch (err) { setLoi(loiCua(err)); } finally { setDang(''); }
  }
  async function bo(x) {
    setDang(x.id); setLoi(''); setTb('');
    try { await api.delete(`/khach-hang/sdt-chan/${x.id}`); setTb(`Đã bỏ chặn ${x.sdt}.`); setLan((n) => n + 1); }
    catch (err) { setLoi(loiCua(err)); } finally { setDang(''); }
  }

  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Số điện thoại chặn</h2>
        <p className="text-[13px] text-slate-500">Khách nhắn Facebook / Zalo có số này (so 9 số cuối) thì không tự tạo lead: tin vẫn vào Hộp thư, Tiến trình ghi “SĐT bị chặn”.
          Thẻ đã có giữ nguyên; nhân viên vẫn tạo thẻ tay được.</p></div>
      <form onSubmit={them} className="flex flex-wrap items-end gap-2 border-b border-slate-100 px-5 py-4">
        <label className="block w-44"><span className="nhan-truong">Số điện thoại *</span>
          <input type="tel" value={sdt} onChange={(e) => setSdt(e.target.value)} maxLength={30} className="o-nhap !h-9" /></label>
        <label className="block min-w-[180px] flex-1"><span className="nhan-truong">Ghi chú</span>
          <input value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} maxLength={300} placeholder="Ví dụ: đối thủ hỏi giá" className="o-nhap !h-9" /></label>
        <button disabled={sdt.replace(/\D/g, '').length < 9 || !!dang} className="nut nut-chinh !h-9">
          {dang === 'them' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Plus className="size-4" aria-hidden />}Chặn số</button>
      </form>
      <div className="space-y-2 px-5 pt-3 empty:hidden">
        {tb && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
        <BaoLoi>{loi}</BaoLoi>
      </div>
      {!ds ? <div className="m-5 h-24 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="py-10 text-center text-[13px] text-slate-500">Chưa chặn số nào. Nhập số ở trên để chặn tự tạo lead.</p>
      ) : (
        <ul className="divide-y divide-slate-100">
          {ds.map((x) => (
            <li key={x.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 px-5 py-2.5 text-[13px]">
              <PhoneOff className="size-4 text-slate-400" aria-hidden />
              <span className="so w-32 font-semibold">{x.sdt}</span>
              <span className="min-w-0 flex-1 truncate text-slate-600">{x.ghi_chu || '—'}</span>
              <span className="so text-xs text-slate-500">{x.nguoi?.ho_ten ? `${x.nguoi.ho_ten} · ` : ''}{gioNgayVN(x.tao_luc)}</span>
              <button onClick={() => bo(x)} disabled={!!dang} className="rounded p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600" aria-label={`Bỏ chặn ${x.sdt}`} title="Bỏ chặn">
                {dang === x.id ? <Loader2 className="size-4 animate-spin" /> : <X className="size-4" />}</button>
            </li>))}
        </ul>
      )}
    </div>
  );
}
