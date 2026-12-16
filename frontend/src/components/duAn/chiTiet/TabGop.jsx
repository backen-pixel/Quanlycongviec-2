/**
 * Ba tab gộp của trang dự án (docs/29 — 10 tab còn 6): mỗi tab gộp xếp các phần cũ theo chiều dọc, có tiêu đề, không đổi phần nào.
 *   Công việc = Công việc + Phát sinh · Vật tư – Tiền = Vật tư + Kho của đơn (610) + Tiền (Tiền chỉ khi xem được deal; số theo quyền xem tiền như cũ)
 *   Hồ sơ = Sổ quyết định – rủi ro (chỉ người xem deal) + Nhật ký + Thành viên + Tài liệu.
 */
import { TabCongViec, TabPhatSinh } from './TabCongViec';
import { TabTien, TabVatTu } from './TabErp';
import { TabNhatKy, TabTaiLieu, TabThanhVien } from './TabKhac';
import TabSo from './TabSo';
import KhoDon from './KhoDon';

function Phan({ tieuDe, children }) {
  return <section aria-label={tieuDe} className="space-y-3"><h2 className="text-lg font-semibold text-navy-900">{tieuDe}</h2>{children}</section>;
}

export function TabViec({ d }) {
  return <div className="space-y-8"><Phan tieuDe="Công việc"><TabCongViec d={d} /></Phan><Phan tieuDe="Phát sinh"><TabPhatSinh d={d} /></Phan></div>;
}

export function TabVatTuTien({ d }) {
  return (
    <div className="space-y-8">
      <Phan tieuDe="Vật tư – Mua hàng"><TabVatTu d={d} /></Phan>
      <Phan tieuDe="Kho của đơn này"><KhoDon d={d} /></Phan>
      {d.deal.xem && <Phan tieuDe="Tiền"><TabTien d={d} /></Phan>}
    </div>
  );
}

export function TabHoSo({ d }) {
  return (
    <div className="space-y-8">
      {d.deal.xem && <Phan tieuDe="Quyết định – Rủi ro"><TabSo d={d} /></Phan>}
      <Phan tieuDe="Nhật ký"><TabNhatKy d={d} /></Phan>
      <Phan tieuDe="Thành viên"><TabThanhVien d={d} /></Phan>
      <Phan tieuDe="Tài liệu"><TabTaiLieu d={d} /></Phan>
    </div>
  );
}
