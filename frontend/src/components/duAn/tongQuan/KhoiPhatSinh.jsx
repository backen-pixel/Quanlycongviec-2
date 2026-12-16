/**
 * Tổng quan dự án — khối Phát sinh và sự cố (docs/23 B5; phần phat_sinh của tong_quan_erp, 288). Chỉ đọc, chỉ đếm — không có số tiền.
 * Ba số bấm sang trang Phát sinh dự án (cùng bộ việc nên khớp số): đang mở · quá hạn · có phí (việc thuộc loại có phí, chưa xong). Dưới là theo loại.
 */
import { useNavigate } from 'react-router-dom';
import { TriangleAlert } from 'lucide-react';
import { Nhan } from '../../HuyHieu';
import { KhungKhoi, OSo } from './khoiGop';
import useTongQuanErp, { phanCua } from './useTongQuanErp';

const TRANG = '/projects/changes';

export default function KhoiPhatSinh({ congTyId }) {
  const d = phanCua(useTongQuanErp(congTyId), 'phat_sinh');
  const di = useNavigate();
  const sang = () => di(TRANG);
  return (
    <KhungKhoi icon={TriangleAlert} tieuDe="Phát sinh và sự cố" to={TRANG} d={d}>
      {(v) => (
        <>
          <div className="grid grid-cols-3 gap-2">
            <OSo nhan="Đang mở" so={v.mo} onClick={sang} />
            <OSo nhan="Quá hạn" so={v.qua_han} mau={v.qua_han > 0 ? 'text-red-700' : undefined} onClick={sang} />
            <OSo nhan="Có phí" so={v.co_phi} phu="chưa xong" mau={v.co_phi > 0 ? 'text-amber-700' : undefined} onClick={sang} />
          </div>
          {v.loai.length > 0 && (
            <ul className="mt-3 flex flex-wrap gap-1.5 border-t border-slate-100 pt-3" aria-label="Theo loại">
              {v.loai.map((l) => (
                <li key={l.ten}>
                  <Nhan mau={l.qua_han > 0 ? 'do' : 'xam'}>{l.ten} <span className="so">{l.mo}</span>{l.qua_han > 0 && <> · quá hạn <span className="so">{l.qua_han}</span></>}{l.co_phi && ' · có phí'}</Nhan>
                </li>))}
            </ul>)}
        </>)}
    </KhungKhoi>
  );
}
