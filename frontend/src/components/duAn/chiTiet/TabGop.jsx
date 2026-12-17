/**
 * Ba tab gộp của trang dự án (docs/29 — 10 tab còn 6): mỗi tab gộp xếp các phần cũ theo chiều dọc, có tiêu đề, không đổi phần nào.
 *   Công việc = Công việc + Phát sinh · Vật tư = bảng chung + Kho của đơn (610); Tiền tách tab riêng (D5 17/12) (Tiền chỉ khi xem được deal; số theo quyền xem tiền như cũ)
 *   Hồ sơ = Sổ quyết định – rủi ro (chỉ người xem deal) + Nhật ký + Thành viên + Tài liệu.
 */
import { TabCongViec, TabPhatSinh } from './TabCongViec';
import { TabTien, TabVatTu } from './TabErp';
import { TabNhatKy, TabTaiLieu, TabThanhVien } from './TabKhac';
import TabSo from './TabSo';
import KhoDon from './KhoDon';
import VatTuDon from './VatTuDon';
import HoaDonDon from './HoaDonDon';
import XacNhanThu from './XacNhanThu';

function Phan({ tieuDe, children }) {
  return <section aria-label={tieuDe} className="space-y-3"><h2 className="text-lg font-semibold text-navy-900">{tieuDe}</h2>{children}</section>;
}

export function TabViec({ d, moThe, lamMoi, giaoViec }) {
  return <div className="space-y-8"><Phan tieuDe="Công việc"><TabCongViec d={d} moThe={moThe} lamMoi={lamMoi} giaoViec={giaoViec} /></Phan><Phan tieuDe="Phát sinh"><TabPhatSinh d={d} /></Phan></div>;
}

// D5 (17/12): tách Vật tư và Tiền. Vật tư = bảng chung có về / cần / trễ (609) + kho của đơn (610) + chi tiết theo thẻ (mã đơn mua, ghi chú, đã huỷ).
export function TabVatTuDon({ d, moThe }) {
  return (
    <div className="space-y-8">
      <Phan tieuDe="Vật tư của đơn"><VatTuDon d={d} moThe={moThe} /></Phan>
      <Phan tieuDe="Kho của đơn này"><KhoDon d={d} /></Phan>
      <details className="group">
        <summary className="cursor-pointer text-[13px] font-semibold text-accent-700 hover:underline">Chi tiết theo thẻ (mã đơn mua, ghi chú, yêu cầu đã huỷ)</summary>
        <div className="mt-3"><TabVatTu d={d} /></div>
      </details>
    </div>
  );
}

// Tab Tiền: trang chỉ hiện tab này khi xem được deal; số theo quyền xem tiền như cũ (286).
export function TabTienDon({ d, moThe }) {
  return <div className="space-y-6"><HoaDonDon d={d} moThe={moThe} /><XacNhanThu d={d} /><TabTien d={d} /></div>;
}

export function TabHoSo({ d }) {
  return (
    <div className="space-y-8">
      {d.deal.xem && <Phan tieuDe="Quyết định – Rủi ro"><TabSo d={d} /></Phan>}
      <Phan tieuDe="Nhật ký"><TabNhatKy d={d} /></Phan>
      <Phan tieuDe="Người trong đơn"><TabThanhVien d={d} /></Phan>
      <Phan tieuDe="Tài liệu"><TabTaiLieu d={d} /></Phan>
    </div>
  );
}
