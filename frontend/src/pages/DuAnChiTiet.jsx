/**
 * Chi tiết dự án (285, docs/22 P2; làm gọn theo docs/29) — /projects/:deal: một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt, gom về một trang.
 * Đầu trang: tên, khách; MỘT nút Thao tác (Giao việc, Gia hạn deal, Kế hoạch SX & VC/LĐ, Làm mới); góc phải để chuông thông báo theo dự án.
 * Dải Tình trạng trả lời ngay: đang ở đâu, việc tiếp theo, ai đang giữ, có trễ không (cùng luật dự báo với danh sách — lib/duAnChiTiet.js).
 * Ba ô CRM · Sản xuất · Lắp đặt (TheNho của khối Hành trình — bấm mở thẻ khi xem được; Nhắc phụ trách thẻ SX / LĐ, 404).
 * 6 tab (lưu trên ?tab=; mã tab cũ tự chuyển sang tab gộp): Tổng quan · Điều khiển (bảng điều khiển một dự án, 450) · Công việc (+ Phát sinh) ·
 * Tiến độ · Vật tư – Tiền · Hồ sơ (Sổ quyết định – rủi ro, Nhật ký, Thành viên, Tài liệu).
 * Quyền do hàm SQL quyết: thẻ mình không xem được chỉ có tóm tắt, không việc / tệp / nhật ký / vật tư. Tiền chỉ theo quyền xem tiền của deal.
 */
import { Fragment, useCallback, useEffect, useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, ChevronRight, FolderOpen, Gauge, LayoutDashboard, ListChecks, Milestone, Package } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import { TheNho } from '../components/module/khoi/KhoiHanhTrinh';
import { khoiCua } from '../components/duAn/chiTiet/chung';
import TabTongQuan from '../components/duAn/chiTiet/TabTongQuan';
import TabDieuKhien from '../components/duAn/chiTiet/TabDieuKhien';
import TabTienDo from '../components/duAn/chiTiet/TabTienDo';
import { TabHoSo, TabVatTuTien, TabViec } from '../components/duAn/chiTiet/TabGop';
import ThaoTacDuAn from '../components/duAn/chiTiet/ThaoTacDuAn';
import TinhTrang from '../components/duAn/chiTiet/TinhTrang';
import { NutNhac } from '../components/duAn/HopNhac';
import ChuongDuAn from '../components/duAn/ChuongDuAn';

const TAB = [
  ['tong_quan', 'Tổng quan', LayoutDashboard, TabTongQuan],
  ['dieu_khien', 'Điều khiển', Gauge, TabDieuKhien],
  ['cong_viec', 'Công việc', ListChecks, TabViec],
  ['tien_do', 'Tiến độ', Milestone, TabTienDo],
  ['vat_tu', (d) => (d.deal.xem ? 'Vật tư – Tiền' : 'Vật tư'), Package, TabVatTuTien],
  ['ho_so', 'Hồ sơ', FolderOpen, TabHoSo],
];
// đường cũ (?tab=…) trước khi gộp tab
const TAB_CU = { phat_sinh: 'cong_viec', tien: 'vat_tu', tai_lieu: 'ho_so', thanh_vien: 'ho_so', nhat_ky: 'ho_so', so: 'ho_so' };

export default function DuAnChiTiet() {
  const { deal } = useParams();
  const [tham, setTham] = useSearchParams();
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const tai = useCallback(() => api.get(`/du-an/${deal}`).then((r) => { setD(r.data); setLoi(''); }).catch((e) => setLoi(loiCua(e))), [deal]);
  useEffect(() => { setD(null); setTb(''); tai(); }, [tai]);

  const ve = <Link to="/projects" className="nut nut-phu"><ArrowLeft className="size-4" aria-hidden /><span className="max-sm:sr-only">Mọi dự án</span></Link>;
  if (!d) {
    return (
      <div className="p-4 md:p-8">
        <DauTrang duong={['Dự án', 'Chi tiết dự án']} tieuDe="Chi tiết dự án">{ve}</DauTrang>
        {loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      </div>);
  }

  const dl = d.deal;
  const xin = TAB_CU[tham.get('tab')] || tham.get('tab');
  const tabHien = TAB.some(([k]) => k === xin) ? xin : 'tong_quan';
  const [, , , Than] = TAB.find(([k]) => k === tabHien);
  const mo = (k) => { setTham(k === 'tong_quan' ? {} : { tab: k }, { replace: true }); window.scrollTo({ top: 0, behavior: 'smooth' }); };
  const ten = (t) => (typeof t === 'function' ? t(d) : t);
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Tổng quan dự án', `#${dl.so}`]} tieuDe={dl.tieu_de}
        phu={<span className="flex flex-wrap items-center gap-2 text-[13px] font-normal tracking-normal">
          {dl.khach && <span className="text-slate-600">{dl.khach}</span>}
          {!dl.xem && <Nhan>Chỉ xem tóm tắt deal</Nhan>}</span>}>
        {ve}
        <ThaoTacDuAn deal={dl} lamMoi={() => tai()} xong={(m) => { setTb(m); tai(); }} />
        {/* Chỗ đặt nút chuông thông báo theo dự án (phiên thông báo 440–444) — luôn là nút cuối, góc phải đầu trang. */}
        <ChuongDuAn deal={deal} the={[dl.id, ...d.the.map((x) => x.id)]} />
      </DauTrang>
      {tb && <p role="status" className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      {loi && <div className="mb-3"><BaoLoi>{loi}</BaoLoi></div>}

      <TinhTrang d={d} />

      {/* Ba ô CRM → Sản xuất → Lắp đặt: cột đang đứng, hạn, người phụ trách, đơn vị; bấm mở thẻ khi xem được */}
      <ol className="mb-5 flex flex-col gap-2 md:flex-row md:items-stretch">
        {khoiCua(d).map((k, i) => (
          <Fragment key={k.ma}>
            {i > 0 && <li aria-hidden className="flex justify-center text-slate-300 md:items-center"><ChevronRight className="size-4 rotate-90 md:rotate-0" /></li>}
            <li className={clsx('min-w-0 flex-1 rounded-xl p-2', k.the.some((x) => x.qua_han) ? 'bg-rose-50/60' : 'bg-slate-100/70')}>
              <div className="mb-1.5 flex items-center gap-1.5 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><k.Icon className="size-3.5" aria-hidden />{k.ten}</div>
              <div className="space-y-1.5">
                {k.the.map((x) => (k.ma === 'crm' ? <TheNho key={x.id} x={x} /> : (
                  <div key={x.id}><TheNho x={x} />{!x.ket_thuc_luc && x.phu_trach && <div className="mt-1 px-1"><NutNhac nho id={x.id} ten={`#${x.so} ${x.tieu_de}`} /></div>}</div>)))}
                {!k.the.length && <p className="px-1 py-2 text-[13px] text-slate-500">Chưa bàn giao</p>}
              </div>
            </li>
          </Fragment>))}
      </ol>

      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Phần của dự án">
        {TAB.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tabHien === k} onClick={() => setTham(k === 'tong_quan' ? {} : { tab: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3.5 py-2 text-[13px] font-semibold transition',
              tabHien === k ? 'bg-navy-900 text-white shadow-sm' : 'text-slate-600 hover:bg-white hover:text-slate-900')}>
            <Icon className="size-4" aria-hidden />{ten(t)}</button>))}
      </div>
      <div role="tabpanel" aria-label={ten(TAB.find(([k]) => k === tabHien)[1])}><Than d={d} mo={mo} /></div>
    </div>
  );
}
