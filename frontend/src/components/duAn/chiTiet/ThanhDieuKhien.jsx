/**
 * Thanh nút điều khiển nhanh đầu trang dự án (bản vẽ Stitch design/stitch-erp/chi-tiet-du-an-trung-tam-dieu-khien.png, docs/36 D2).
 * Bốn nhóm, mỗi nút dùng lại hành động ĐÃ CÓ — không quyền mới, máy chủ vẫn tự kiểm:
 *   Đơn: Giao việc · Gia hạn deal · Kế hoạch SX & VC/LĐ (hộp thoại của nút Thao tác) · Ghi phát sinh (mở ngăn thẻ CRM ở tab Phát sinh).
 *   Xưởng & lắp: Nhắc / Đề nghị đổi hạn / Đề nghị xếp lại lệnh / Yêu cầu vật tư (mở thẻ, bật sẵn ô nhập — docs/36 P11) trên thẻ Sản xuất
 *   đang mở đầu tiên (nhiều thẻ: chuỗi thẻ bên trái có nút từng thẻ).
 *   Tiền: Báo giá – hoá đơn – khoản thu ở ngăn thẻ CRM (khối Chứng từ) · Tiền, đợt thanh toán (tab Vật tư – Tiền).
 *   Khác: Tạm dừng / Mở lại lệnh (505) · Ghi vào sổ (tab Hồ sơ).
 * Nút nào người xem không dùng được thì không hiện.
 */
import clsx from 'clsx';
import { BookOpen, CalendarClock, Coins, Factory, FilePlus2, ListPlus, PackagePlus, ReceiptText } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { NutNhac } from '../HopNhac';
import { NutDeNghiHan, NutXepLenh } from '../../module/DeNghiHan';
import TamDungLenh from '../../module/khoi/TamDungLenh';

const NUT = 'inline-flex h-9 items-center gap-1.5 rounded-lg px-3 text-[13px] font-semibold transition';
const MAU = { don: 'bg-slate-100 text-navy-900 hover:bg-slate-200', tien: 'bg-accent-50 text-accent-700 hover:bg-accent-600/15' };

function Nhom({ ten, children }) {
  return (
    <div role="group" aria-label={ten} className="flex flex-wrap items-center gap-2 border-slate-200 [&:not(:first-child)]:md:border-l [&:not(:first-child)]:md:pl-3">
      {children}
    </div>);
}

export default function ThanhDieuKhien({ d, sua, setHop, moThe, mo }) {
  const dl = d.deal;
  const sx = d.the.find((x) => x.module_ma === 'san_xuat' && !x.ket_thuc_luc);
  const ten = sx && `${sx.module} #${sx.so}`;
  const nut = (mau, Icon, chu, bam, p = {}) => (
    <button type="button" onClick={bam} className={clsx(NUT, MAU[mau])} {...p}><Icon className="size-4" aria-hidden />{chu}</button>);
  return (
    <section aria-label="Điều khiển nhanh" className="the mb-4 flex flex-wrap items-center gap-x-3 gap-y-2 p-3" data-huong-dan="dieu-khien-nhanh">
      <Nhom ten="Đơn">
        {sua && nut('don', ListPlus, 'Giao việc', () => setHop('viec'))}
        {sua && nut('don', CalendarClock, dl.han_chot ? 'Gia hạn deal' : 'Đặt hạn deal', () => setHop('han'), { title: dl.han_chot && `Hạn hiện tại ${ngayVN(dl.han_chot)}` })}
        {dl.ke_hoach && nut('don', Factory, 'Kế hoạch SX & VC/LĐ', () => setHop('ke_hoach'))}
        {dl.mo_duoc && nut('don', FilePlus2, 'Ghi phát sinh', () => moThe({ ...dl, tab: 'phat_sinh' }))}
      </Nhom>
      {sx && (
        <Nhom ten="Xưởng và lắp">
          <span className="text-xs font-semibold text-slate-500">{ten}:</span>
          <NutNhac id={sx.id} ten={ten} /><NutDeNghiHan id={sx.id} ten={ten} cu={sx.han_chot} /><NutXepLenh id={sx.id} ten={ten} />
          {sx.mo_duoc && nut('don', PackagePlus, 'Yêu cầu vật tư', () => moThe({ ...sx, bam: 'yeu-cau-vat-tu', toi: 'khoi-vat-tu' }), { title: `Mở ${ten}, bật sẵn ô yêu cầu vật tư` })}
        </Nhom>)}
      {dl.xem && (
        <Nhom ten="Tiền">
          {dl.mo_duoc && nut('tien', ReceiptText, 'Báo giá, hoá đơn, khoản thu', () => moThe(dl), { title: 'Mở thẻ CRM — khối Chứng từ ở cột Thông tin' })}
          {nut('tien', Coins, 'Tiền, đợt thanh toán', () => mo('vat_tu'))}
        </Nhom>)}
      <Nhom ten="Khác">
        {/* TamDungLenh tự ẩn khi không được sửa và lệnh không dừng */}
        <span className="[&>div]:!mt-0"><TamDungLenh deal={dl.id} duocSua={!!dl.ke_hoach} /></span>
        {dl.xem && nut('don', BookOpen, 'Ghi vào sổ', () => mo('ho_so'))}
      </Nhom>
    </section>
  );
}
