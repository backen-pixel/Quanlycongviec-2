/**
 * 563: điền quy cách của một dòng hàng theo mẫu của nhóm hàng (docs/modules/quy-cach-san-pham.md L2–L6).
 * Áp dụng → ghép chữ quy cách, tính hệ số (m² / m dài) nếu đủ số đo; chữ vẫn sửa tay được trên dòng.
 */
import { useState } from 'react';
import { Ruler } from 'lucide-react';
import { ghepQuyCach, lamSachGt, thieuBatBuoc, tinhHeSo } from '../../../lib/quyCach';
import { HopThoai } from '../../HuyHieu';
import CacTruongQc from '../../hangHoa/CacTruongQc';

/** Nút mở hộp + cảnh báo thiếu trường bắt buộc dưới ô quy cách. dsNhom: nhóm có mẫu [{id, ten, quy_cach_mau}]. */
export default function OQuyCach({ d, i, dsNhom, nhomHang, sua, ap }) {
  const [mo, setMo] = useState(false);
  const mauDong = dsNhom.find((n) => n.id === d.quy_cach_ct?.nhom_id)?.quy_cach_mau;
  const thieu = mauDong ? thieuBatBuoc(mauDong, d.quy_cach_ct.gt) : [];
  if (!dsNhom.length) return null;
  return (
    <>
      {thieu.length > 0 && <p className="mx-1.5 mb-0.5 text-[10.5px] font-medium text-amber-700">Thiếu: {thieu.join(', ')}</p>}
      {sua && <button type="button" onClick={() => setMo(true)} className="mx-1 mb-1 flex items-center gap-1 rounded px-0.5 text-[10.5px] text-accent-600 hover:underline"
        aria-label={`Điền quy cách dòng ${i + 1} theo mẫu`}><Ruler className="size-3" aria-hidden />Theo mẫu</button>}
      {mo && <HopDien d={d} dsNhom={dsNhom} nhomHang={nhomHang} dong={() => setMo(false)} ap={(x) => { ap(x); setMo(false); }} />}
    </>
  );
}

function HopDien({ d, dsNhom, nhomHang, dong, ap }) {
  const [nhomId, setNhomId] = useState(d.quy_cach_ct?.nhom_id || (dsNhom.some((n) => n.id === nhomHang) ? nhomHang : dsNhom[0].id));
  const [gt, setGt] = useState(d.quy_cach_ct?.gt || {});
  const mau = dsNhom.find((n) => n.id === nhomId)?.quy_cach_mau;
  const sach = lamSachGt(mau, gt);
  const chu = ghepQuyCach(mau, sach);
  const heSo = tinhHeSo(mau, sach);
  const thieu = thieuBatBuoc(mau, sach);
  const heSoCu = Number(d.he_so) || 1;

  return (
    <HopThoai tieuDe={`Quy cách: ${d.ten || 'dòng hàng'}`} rong="max-w-xl" dong={dong}
      chan={<><button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="button" onClick={() => ap({ quy_cach: chu || null, quy_cach_ct: Object.keys(sach).length ? { nhom_id: nhomId, gt: sach } : null, ...(heSo != null && { he_so: heSo }) })}
          className="nut nut-chinh">Áp dụng</button></>}>
      <div className="space-y-4 text-[13px]">
        <label className="block"><span className="nhan-truong">Mẫu theo nhóm hàng</span>
          <select value={nhomId} onChange={(e) => setNhomId(e.target.value)} className="o-nhap">
            {dsNhom.map((n) => <option key={n.id} value={n.id}>{n.ten}</option>)}</select></label>
        <CacTruongQc mau={mau} gt={gt} doi={setGt} tien="dong-" />
        <div className="rounded bg-slate-50 px-3 py-2 text-slate-600">
          <p>Chữ quy cách: <span className="font-medium text-slate-900">{chu || '—'}</span></p>
          {heSo != null && <p>Hệ số: <span className="so font-medium text-slate-900">{heSo.toLocaleString('vi-VN')}</span>
            {heSo !== heSoCu && <span className="text-amber-700"> (đang là {heSoCu.toLocaleString('vi-VN')}, sẽ tính lại{d.thanh_tien_khoa != null && d.thanh_tien_khoa !== '' ? '; thành tiền đang khoá sẽ bỏ khoá' : ''})</span>}</p>}
          {thieu.length > 0 && <p className="text-amber-700">Còn thiếu: {thieu.join(', ')}. Vẫn lưu được; nên điền đủ trước khi chốt đơn.</p>}
        </div>
      </div>
    </HopThoai>
  );
}
