/**
 * Tự động theo từng Trang / OA (033): trả lời tin đầu, giao lead cho người ít việc nhất trong vai trò, báo lead mới, tìm SĐT trong tin.
 * Chạy ngay khi tin về (DB, ghi_tin_khach). Sửa: quyền "Quản lý kết nối kênh".
 */
import { useEffect, useState } from 'react';
import { Loader2, Save } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { useAuth } from '../../lib/auth';
import { BaoLoi } from '../HuyHieu';
import { kenhCua } from './kenh';

function MotKetNoi({ k, duocSua, dsVaiTro, xong }) {
  const td = k.tu_dong || {};
  const [f, setF] = useState({
    tra_loi: Boolean(td.tra_loi_tin_dau?.bat), noi_dung: td.tra_loi_tin_dau?.noi_dung || 'Cảm ơn anh/chị đã nhắn tin. Nhân viên sẽ phản hồi trong ít phút ạ.',
    giao: Boolean(td.giao_nguoi?.bat), vai_tro: td.giao_nguoi?.vai_tro || 'nhan_vien',
    bao: Boolean(td.bao_lead_moi), sdt: Boolean(td.tim_sdt),
  });
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const bat = (x) => (e) => setF({ ...f, [x]: e.target.checked });

  async function luu() {
    setDang(true); setLoi(''); setTb('');
    try {
      await api.put(`/ket-noi/${k.id}/tu-dong`, { tu_dong: {
        tra_loi_tin_dau: { bat: f.tra_loi, noi_dung: f.noi_dung.trim() }, giao_nguoi: { bat: f.giao, vai_tro: f.vai_tro },
        bao_lead_moi: f.bao, tim_sdt: f.sdt } });
      setTb('Đã lưu tự động'); xong();
    } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }

  const dong = 'flex items-start gap-3 rounded-lg bg-slate-50 p-3 text-[13px]';
  const kc = kenhCua(k.kenh);
  return (
    <section className="the p-5">
      <h3 className="mb-3 flex items-center gap-2 font-semibold"><kc.Icon className="size-4 text-accent-600" aria-hidden />{k.ten}</h3>
      <fieldset disabled={!duocSua || dang} className="space-y-2">
        <label className={dong}><input type="checkbox" checked={f.tra_loi} onChange={bat('tra_loi')} className="mt-0.5 size-4" />
          <span className="min-w-0 flex-1"><b className="font-semibold">Tự trả lời tin đầu</b>
            <span className="block text-xs text-slate-500">Gửi ngay khi khách nhắn {kc.donVi} lần đầu (tin còn trong khung trả lời).</span>
            {f.tra_loi && <textarea rows={2} value={f.noi_dung} onChange={(e) => setF({ ...f, noi_dung: e.target.value })} maxLength={1000} aria-label="Nội dung trả lời tự động" className="o-nhap mt-2 !h-auto py-2" />}</span></label>
        <label className={dong}><input type="checkbox" checked={f.giao} onChange={bat('giao')} className="mt-0.5 size-4" />
          <span className="min-w-0 flex-1"><b className="font-semibold">Tự giao người phụ trách</b>
            <span className="block text-xs text-slate-500">Lead mới giao cho người đang ít thẻ mở nhất trong vai trò.</span>
            {f.giao && <select value={f.vai_tro} onChange={(e) => setF({ ...f, vai_tro: e.target.value })} aria-label="Vai trò nhận lead" className="o-nhap mt-2 !h-9 text-[13px]">
              {dsVaiTro.map((v) => <option key={v.ma} value={v.ma}>{v.ten}</option>)}</select>}</span></label>
        <label className={dong}><input type="checkbox" checked={f.bao} onChange={bat('bao')} className="mt-0.5 size-4" />
          <span><b className="font-semibold">Báo lead mới</b><span className="block text-xs text-slate-500">Báo người được giao; chưa giao ai thì báo quản lý đơn vị.</span></span></label>
        <label className={dong}><input type="checkbox" checked={f.sdt} onChange={bat('sdt')} className="mt-0.5 size-4" />
          <span><b className="font-semibold">Tìm SĐT trong tin nhắn</b><span className="block text-xs text-slate-500">Khách gõ số điện thoại thì tự điền vào hồ sơ khách (nếu chưa có).</span></span></label>
      </fieldset>
      <div className="mt-3 space-y-2"><BaoLoi>{loi}</BaoLoi>{tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}</div>
      {duocSua && <div className="mt-3 flex justify-end"><button onClick={luu} disabled={dang} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu tự động</button></div>}
    </section>
  );
}

export default function TuDong({ congTyId, kenh, duocSua }) {
  const { dsVaiTro } = useAuth();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const tai = () => api.get('/ket-noi', { params: { cong_ty_id: congTyId } }).then((r) => setDs(r.data.filter((k) => k.kenh === kenh && k.trang_thai !== 'da_go')))
    .catch((e) => { setDs(false); setLoi(loiCua(e)); });
  useEffect(() => { tai(); }, [congTyId, kenh]); // eslint-disable-line react-hooks/exhaustive-deps

  if (!duocSua) return <p className="the p-6 text-[13px] text-slate-600">Cần quyền "Quản lý kết nối kênh" để xem và sửa tự động.</p>;
  return (
    <div className="space-y-4">
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-40 animate-pulse rounded-2xl bg-slate-100" /> : ds && (!ds.length
        ? <p className="the p-6 text-center text-[13px] text-slate-500">Chưa nối {kenhCua(kenh).donVi} nào. Nối ở mục "Cài đặt" trước.</p>
        : <div className="grid gap-4 xl:grid-cols-2">{ds.map((k) => <MotKetNoi key={k.id} k={k} duocSua={duocSua} dsVaiTro={dsVaiTro} xong={tai} />)}</div>)}
    </div>
  );
}
