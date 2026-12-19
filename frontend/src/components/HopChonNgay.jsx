/** Hộp chọn một ngày rồi làm tiếp — thay kéo thả trên máy cảm ứng (kéo thả HTML không chạy bằng ngón tay).
 *  Dùng ở Hạn sắp tới (ngày xưởng xong) và Kế hoạch sản xuất. chon(ngay) gọi đúng hàm mà thả thẻ đang gọi; phu: nút thêm ở chân. */
import { useState } from 'react';
import { HopThoai } from './HuyHieu';
import ONgay from './ONgay';

export default function HopChonNgay({ tieuDe, moTa, ngay, min, max, dong, chon, phu }) {
  const [moi, setMoi] = useState(ngay || '');
  return (
    <HopThoai tieuDe={tieuDe} moTa={moTa} dong={dong}
      chan={<>{phu}<button type="button" onClick={dong} className="nut nut-phu">Huỷ</button>
        <button type="button" disabled={!moi || moi === ngay} onClick={() => chon(moi)} className="nut nut-chinh">Tiếp</button></>}>
      <label className="block"><span className="nhan-truong">Ngày mới</span>
        <ONgay value={moi} min={min} max={max} onChange={(e) => setMoi(e.target.value)} className="o-nhap" aria-label="Ngày mới" /></label>
    </HopThoai>
  );
}
