/**
 * 645 (docs/modules/don-qua-crm-xuong.md): thẻ đơn ở CRM của công ty sản xuất (công ty khác bàn giao sang).
 * Nút "Lệnh sản xuất" đưa đơn từ CRM xuống xưởng: sinh thẻ Sản xuất, nối với dự án của bên đặt. Thẻ CRM thường: không hiện gì.
 */
import { useCallback, useEffect, useState } from 'react';
import { Factory, Loader2 } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { ngayVN } from '../../../lib/dinhDang';
import { BaoLoi } from '../../HuyHieu';

export default function NutLenhSanXuat({ the, xong }) {
  const [don, setDon] = useState(null);   // { cong_ty_dat, ngay_lap, co_lenh } | null
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const tai = useCallback(() => api.get(`/hanh-trinh/${the.id}/don`).then((r) => setDon(r.data)).catch(() => setDon(null)), [the.id]);
  useEffect(() => { tai(); }, [tai]);
  if (!don) return null;
  async function tao() {
    setDang(true); setLoi('');
    try { await api.post(`/hanh-trinh/${the.id}/san-xuat`, {}); await tai(); xong(); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  return (
    <div className="mb-3 rounded-xl border border-slate-200 p-3">
      <p className="text-[13px]">Đơn của <b>{don.cong_ty_dat}</b>{don.ngay_lap && <> — bên đặt hẹn lắp <span className="so">{ngayVN(don.ngay_lap)}</span></>}</p>
      {don.co_lenh || don.da_huy   // 647: thẻ đơn đã huỷ (xưởng từ chối) / đã xoá → không còn nút
        ? <p className="mt-1 text-[12.5px] text-slate-500">{don.co_lenh ? 'Đã có lệnh sản xuất.' : 'Đơn đã huỷ — không tạo lệnh sản xuất từ thẻ này.'}</p>
        : (<>
          <p className="mt-1 text-xs text-slate-500">Ghi giá xong thì bấm để đưa đơn xuống xưởng. Bên đặt được báo.</p>
          <button type="button" onClick={tao} disabled={dang} className="nut nut-chinh mt-2">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Factory className="size-4" aria-hidden />}Lệnh sản xuất</button>
        </>)}
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
