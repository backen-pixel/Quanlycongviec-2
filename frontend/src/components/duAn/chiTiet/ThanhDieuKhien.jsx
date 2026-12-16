/**
 * Thanh nút điều khiển nhanh đầu trang dự án (bản vẽ Stitch design/stitch-erp/chi-tiet-du-an-trung-tam-dieu-khien.png, docs/36 D2 · D4).
 * Nhóm theo phần tham gia đơn (D4, pkmax-bit chốt 16/12) — mỗi phần một TAB, chỉ hiện nút của tab đang chọn (bản vẽ Stitch 16/12 "Trung tâm điều khiển");
 * tab Sản xuất / Lắp đặt có chấm đỏ khi lệnh chưa nhận hoặc quá hạn. Mỗi nút dùng lại hành động ĐÃ CÓ — không quyền mới, máy chủ vẫn tự kiểm;
 * nút mở ngăn thẻ thì đi thẳng tới chỗ cần (tab / bấm sẵn nút, NganThe.jsx):
 *   Bán hàng: Giao việc · Gia hạn deal · Kế hoạch SX & VC/LĐ (cả đổi ngày lắp, đổi xưởng trước tiếp nhận) · Chuyển cột, đổi người giữ (ngăn thẻ deal)
 *     · Nhắn khách (tab Hội thoại) · Ghi đã báo khách · Ghi phát sinh.
 *   Sản xuất (thẻ đang mở đầu tiên): Nhắc · Đề nghị đổi hạn · Đề nghị xếp lại lệnh · Yêu cầu vật tư (bật sẵn ô nhập — P11).
 *   Lắp đặt (thẻ đang mở đầu tiên): Nhắc · Đề nghị đổi hạn · Nghiệm thu (tab Công việc) · Báo sự cố (tab Phát sinh) · Lịch lắp tuần.
 *   Mua hàng – Kho: vật tư của đơn (tab Vật tư) · trang Mua hàng · Kho chờ nhận hàng.
 *   Tiền: Báo giá – hoá đơn – khoản thu (ngăn thẻ deal, khối Chứng từ) · Tiền, đợt thanh toán (tab Vật tư – Tiền).
 *   Khác: Tạm dừng / Mở lại lệnh (505) · Bình luận · Ghi vào sổ (tab Hồ sơ).
 * Nút nào người xem không dùng được thì không hiện. Nhiều thẻ Sản xuất / Lắp đặt: chuỗi thẻ bên trái có nút từng thẻ.
 */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { BookOpen, CalendarClock, CalendarRange, ClipboardCheck, Coins, Factory, FilePlus2, ListPlus, MessageSquare, MessageSquareShare,
  MessagesSquare, Package, PackagePlus, ReceiptText, ShoppingCart, TriangleAlert, Warehouse, Workflow } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { NutNhac } from '../HopNhac';
import { NutDeNghiHan, NutXepLenh } from '../../module/DeNghiHan';
import TamDungLenh from '../../module/khoi/TamDungLenh';

const NUT = 'inline-flex h-9 items-center gap-1.5 rounded-lg px-3 text-[13px] font-semibold transition';
const MAU = { don: 'bg-slate-100 text-navy-900 hover:bg-slate-200', tien: 'bg-accent-50 text-accent-700 hover:bg-accent-600/15' };

function Nhom({ ten, children }) {
  return <div role="group" aria-label={ten} className="flex flex-wrap items-center gap-2">{children}</div>;
}

export default function ThanhDieuKhien({ d, sua, setHop, moThe, mo }) {
  const dl = d.deal;
  const dangMo = (ma) => d.the.find((x) => x.module_ma === ma && !x.ket_thuc_luc);
  const sx = dangMo('san_xuat');
  const ld = dangMo('ldvc');
  const ten = (x) => `${x.module} #${x.so}`;
  const canh = (x) => x && (!x.tiep_nhan_luc ? 'chờ nhận' : x.qua_han ? 'trễ' : null);   // chấm đỏ trên tab: chưa nhận lệnh / quá hạn
  const nut = (mau, Icon, chu, bam, p = {}) => (
    <button type="button" onClick={bam} className={clsx(NUT, MAU[mau])} {...p}><Icon className="size-4" aria-hidden />{chu}</button>);
  const lien = (Icon, chu, to, title) => <Link to={to} title={title} className={clsx(NUT, MAU.don)}><Icon className="size-4" aria-hidden />{chu}</Link>;
  // [mã, tên tab, chấm đỏ, nút] — phần không có (chưa có thẻ, không xem tiền) thì không có tab
  const PHAN = [
    ['ban_hang', 'Bán hàng', null, <>
      {sua && nut('don', ListPlus, 'Giao việc', () => setHop('viec'))}
      {sua && nut('don', CalendarClock, dl.han_chot ? 'Gia hạn deal' : 'Đặt hạn deal', () => setHop('han'), { title: dl.han_chot && `Hạn hiện tại ${ngayVN(dl.han_chot)}` })}
      {dl.ke_hoach && nut('don', Factory, 'Kế hoạch SX & VC/LĐ', () => setHop('ke_hoach'), { title: 'Bàn giao xưởng, đổi ngày lắp / lấy hàng, chọn đội lắp, đổi xưởng khi xưởng chưa tiếp nhận' })}
      {dl.mo_duoc && nut('don', Workflow, 'Chuyển cột, đổi người giữ', () => moThe(dl), { title: 'Mở thẻ deal: thanh giai đoạn ở đầu thẻ, người phụ trách cạnh tiêu đề' })}
      {dl.mo_duoc && nut('don', MessagesSquare, 'Nhắn khách', () => moThe({ ...dl, tab: 'hoi_thoai' }), { title: 'Hội thoại Zalo / Messenger của khách — người bấm gửi, AI chỉ soạn nháp. Khách chưa nối kênh thì thẻ mở ở tab đầu; SĐT khách ở cột Thông tin' })}
      {dl.mo_duoc && sua && nut('don', MessageSquareShare, 'Ghi đã báo khách', () => moThe({ ...dl, bam: 'ghi-da-bao-khach', toi: 'ghi-da-bao-khach' }))}
      {dl.mo_duoc && nut('don', FilePlus2, 'Ghi phát sinh', () => moThe({ ...dl, tab: 'phat_sinh' }))}
    </>],
    sx && ['san_xuat', `Sản xuất #${sx.so}`, canh(sx), <>
      <NutNhac id={sx.id} ten={ten(sx)} /><NutDeNghiHan id={sx.id} ten={ten(sx)} cu={sx.han_chot} /><NutXepLenh id={sx.id} ten={ten(sx)} />
      {sx.mo_duoc && nut('don', PackagePlus, 'Yêu cầu vật tư', () => moThe({ ...sx, bam: 'yeu-cau-vat-tu', toi: 'khoi-vat-tu' }), { title: `Mở ${ten(sx)}, bật sẵn ô yêu cầu vật tư` })}
    </>],
    ld && ['lap_dat', `Lắp đặt #${ld.so}`, canh(ld), <>
      <NutNhac id={ld.id} ten={ten(ld)} /><NutDeNghiHan id={ld.id} ten={ten(ld)} cu={ld.han_chot} />
      {ld.mo_duoc && nut('don', ClipboardCheck, 'Nghiệm thu', () => moThe({ ...ld, tab: 'cong_viec' }), { title: `Mở ${ten(ld)} ở tab Công việc` })}
      {ld.mo_duoc && nut('don', TriangleAlert, 'Báo sự cố', () => moThe({ ...ld, tab: 'phat_sinh' }), { title: `Mở ${ten(ld)} ở tab Phát sinh — chọn loại Sự cố` })}
      {lien(CalendarRange, 'Lịch lắp tuần', '/modules/ldvc/schedule', 'Xem các đội bận ngày nào')}
    </>],
    ['mua_hang', 'Mua hàng – Kho', null, <>
      {nut('don', Package, 'Vật tư của đơn', () => mo('vat_tu'))}
      {lien(ShoppingCart, 'Mua hàng', '/purchasing?tab=yeu_cau', 'Yêu cầu chờ mua, đơn mua, nhà cung cấp')}
      {lien(Warehouse, 'Kho chờ nhận', '/inventory?tab=nhan', 'Hàng đang về, nhận vào kho')}
    </>],
    dl.xem && ['tien', 'Tiền', null, <>
      {dl.mo_duoc && nut('tien', ReceiptText, 'Báo giá, hoá đơn, khoản thu', () => moThe(dl), { title: 'Mở thẻ CRM — khối Chứng từ ở cột Thông tin' })}
      {nut('tien', Coins, 'Tiền, đợt thanh toán', () => mo('vat_tu'))}
    </>],
    ['khac', 'Khác', null, <>
      {/* TamDungLenh tự ẩn khi không được sửa và lệnh không dừng */}
      <span className="[&>div]:!mt-0"><TamDungLenh deal={dl.id} duocSua={!!dl.ke_hoach} /></span>
      {dl.mo_duoc && nut('don', MessageSquare, 'Bình luận', () => moThe({ ...dl, tab: 'binh_luan' }))}
      {dl.xem && nut('don', BookOpen, 'Ghi vào sổ', () => mo('ho_so'))}
    </>],
  ].filter(Boolean);
  const [chon, setChon] = useState('ban_hang');
  const hien = PHAN.find(([m]) => m === chon) || PHAN[0];
  return (
    <section aria-label="Trung tâm điều khiển" className="the mb-4 p-3 sm:p-4" data-huong-dan="dieu-khien-nhanh">
      <div className="mb-3 flex flex-wrap items-center gap-1 border-b border-slate-100 pb-3" role="tablist" aria-label="Phần của đơn">
        {PHAN.map(([m, t, c]) => (
          <button key={m} type="button" role="tab" aria-selected={hien[0] === m} onClick={() => setChon(m)}
            className={clsx('inline-flex items-center gap-1.5 rounded-lg px-3 py-1.5 text-[13px] font-semibold transition',
              hien[0] === m ? 'bg-navy-900 text-white' : 'text-slate-600 hover:bg-slate-100')}>
            {t}{c && <span className="flex items-center gap-1 text-[11px] font-semibold text-rose-500"><span className="size-1.5 rounded-full bg-rose-500" aria-hidden />{c}</span>}
          </button>))}
        <span className="ml-auto hidden text-[11px] font-semibold uppercase tracking-wide text-slate-400 sm:block">Trung tâm điều khiển</span>
      </div>
      <Nhom ten={hien[1]}>{hien[3]}</Nhom>
    </section>
  );
}
