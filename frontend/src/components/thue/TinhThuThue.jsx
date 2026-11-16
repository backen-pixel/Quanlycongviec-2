import { useState } from 'react';
import { Calculator, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { ngayVN, tienVN } from '../../lib/dinhDang';
import { CACH_TINH } from '../../lib/thue';
import { BaoLoi } from '../HuyHieu';

/** Tính thử thuế TNCN một tháng — DB tính theo biểu có hiệu lực, web chỉ hiện. */
export default function TinhThuThue({ soNpt = 0, cach = 'luy_tien' }) {
  const [f, setF] = useState({ thu_nhap: '', so_npt: soNpt, cach });
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const doi = (k) => (e) => { setF({ ...f, [k]: e.target.value }); setKq(null); };
  async function tinh(e) {
    e.preventDefault(); setDang(true); setLoi('');
    try { setKq((await api.post('/thue/tinh', f)).data); } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }
  return (
    <form onSubmit={tinh} className="rounded-xl border border-slate-200 p-4">
      <div className="mb-3 flex items-center gap-2 font-semibold"><Calculator className="size-4 text-accent-600" aria-hidden />Tính thử thuế một tháng</div>
      <div className="grid gap-3 sm:grid-cols-[1fr_120px]">
        <label className="block"><span className="nhan-truong">Thu nhập chịu thuế (đã trừ bảo hiểm bắt buộc, khoản miễn thuế)</span>
          <input type="number" min="0" step="100000" required value={f.thu_nhap} onChange={doi('thu_nhap')} placeholder="25000000" className="o-nhap so text-right" /></label>
        <label className="block"><span className="nhan-truong">Người phụ thuộc</span>
          <input type="number" min="0" max="50" value={f.so_npt} onChange={doi('so_npt')} disabled={f.cach !== 'luy_tien'} className="o-nhap so text-right" /></label>
        <label className="block sm:col-span-2"><span className="nhan-truong">Cách tính</span>
          <select value={f.cach} onChange={doi('cach')} className="o-nhap">{Object.entries(CACH_TINH).map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
      </div>
      <div className="mt-3 flex justify-end"><button disabled={dang} className="nut nut-phu">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Tính</button></div>
      <div className="mt-3"><BaoLoi>{loi}</BaoLoi></div>
      {kq && (
        <div className="mt-3 space-y-2 text-[13px]">
          {kq.cach === 'luy_tien' && <>
            <div className="flex justify-between"><span className="text-slate-500">Giảm trừ gia cảnh</span><span className="so">{tienVN(kq.giam_tru)}</span></div>
            <div className="flex justify-between"><span className="text-slate-500">Thu nhập tính thuế</span><span className="so">{tienVN(kq.thu_nhap_tinh_thue)}</span></div>
            {kq.bac.map((b) => (
              <div key={b.bac} className="flex justify-between pl-3 text-slate-600">
                <span>Bậc {b.bac} · {b.thue_suat}% × {tienVN(b.tien)}</span><span className="so">{tienVN(b.thue)}</span></div>
            ))}
          </>}
          <div className="flex justify-between border-t border-slate-200 pt-2 text-[15px] font-bold"><span>Thuế phải nộp</span><span className="so text-accent-700">{tienVN(kq.thue)}</span></div>
          <p className="text-[11.5px] text-slate-500">Theo biểu áp dụng từ {ngayVN(kq.ap_dung_tu)} — {kq.can_cu}. Số ước tính, không thay tờ khai.</p>
        </div>
      )}
    </form>
  );
}
