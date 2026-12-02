/**
 * Ngưỡng tự nhắc của một module (410): quá hạn bao nhiêu ngày thì báo quản lý của người phụ trách (cùng công ty chủ thẻ);
 * Sản xuất / Lắp đặt: bàn giao bao nhiêu giờ chưa tiếp nhận thì nhắc phụ trách thẻ và PM. Quản trị HST sửa, người khác chỉ xem.
 */
import { useEffect, useState } from 'react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi } from '../HuyHieu';

export default function NguongNhac({ module, sua }) {
  const [da, setDa] = useState(null);   // ngưỡng đang lưu: { ngay, gio }
  const [o, setO] = useState({ ngay: '', gio: '' });
  const [ban, setBan] = useState(false);
  const [loi, setLoi] = useState('');
  const coTiepNhan = module.ma === 'san_xuat' || module.ma === 'ldvc';

  useEffect(() => {
    let bo = false;
    api.get('/theo-doi-module/nguong-nhac', { params: { module_id: module.id } })
      .then((r) => { if (bo) return; const x = { ngay: r.data.leo_thang_ngay, gio: r.data.tiep_nhan_gio }; setDa(x); setO({ ngay: String(x.ngay), gio: String(x.gio) }); })
      .catch(() => {});   // CSDL chưa có 410: ẩn dòng ngưỡng, không chặn màn
    return () => { bo = true; };
  }, [module.id]);

  if (!da) return null;
  if (!sua) return (
    <p className="mb-4 text-[13px] text-slate-500">
      Quá hạn <span className="so font-semibold">{da.ngay}</span> ngày thì tự báo quản lý của người phụ trách
      {coTiepNhan && <>; bàn giao <span className="so font-semibold">{da.gio}</span> giờ chưa tiếp nhận thì tự nhắc</>}.
    </p>
  );

  async function luu(e) {
    e.preventDefault(); setBan(true); setLoi('');
    const moi = { ngay: Number(o.ngay), gio: Number(o.gio) };
    try {
      await api.put('/theo-doi-module/nguong-nhac', { module_id: module.id, leo_thang_ngay: moi.ngay, tiep_nhan_gio: moi.gio });
      setDa(moi);
    } catch (x) { setLoi(loiCua(x)); } finally { setBan(false); }
  }
  const doi = Number(o.ngay) !== da.ngay || Number(o.gio) !== da.gio;
  return (
    <form onSubmit={luu} className="mb-4 flex flex-wrap items-center gap-2 text-[13px] text-slate-600">
      <label htmlFor="leo-thang">Báo quản lý khi quá hạn</label>
      <input id="leo-thang" type="number" min={1} max={60} required value={o.ngay} onChange={(e) => setO({ ...o, ngay: e.target.value })}
        className="o-nhap so !h-9 !w-20 text-[13px]" />
      <span>ngày</span>
      {coTiepNhan && <>
        <label htmlFor="tiep-nhan" className="ml-2">· Nhắc tiếp nhận sau</label>
        <input id="tiep-nhan" type="number" min={1} max={720} required value={o.gio} onChange={(e) => setO({ ...o, gio: e.target.value })}
          className="o-nhap so !h-9 !w-20 text-[13px]" />
        <span>giờ</span>
      </>}
      <button disabled={ban || !doi} className="nut nut-phu !h-9">Lưu</button>
      {loi && <BaoLoi>{loi}</BaoLoi>}
    </form>
  );
}
