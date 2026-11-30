/**
 * Chi tiết dự án (285, docs/22 P2) — /du-an/:deal: một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt, gom về một trang.
 * Đầu trang: tên, khách, nhãn chặng, ba ô CRM · Sản xuất · Lắp đặt (TheNho của khối Hành trình — bấm mở thẻ khi xem được).
 * Tab lưu trên ?tab=. Chỉ đọc: mọi thao tác (chuyển cột, thêm việc, tải tệp) làm trong thẻ; riêng Kế hoạch SX & VC/LĐ mở hộp sẵn có.
 * Quyền do hàm SQL chi_tiet_du_an quyết: thẻ mình không xem được chỉ có tóm tắt, không việc / tệp / nhật ký. Không có tiền.
 */
import { Fragment, useCallback, useEffect, useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, ChevronRight, Factory, FolderOpen, History, LayoutDashboard, ListChecks, Milestone, RefreshCw, Users, Wrench } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import HopKeHoachSx from '../components/module/khoi/HopKeHoachSx';
import { TheNho } from '../components/module/khoi/KhoiHanhTrinh';
import { changCua, khoiCua } from '../components/duAn/chiTiet/chung';
import TabTongQuan from '../components/duAn/chiTiet/TabTongQuan';
import { TabCongViec, TabPhatSinh } from '../components/duAn/chiTiet/TabCongViec';
import TabTienDo from '../components/duAn/chiTiet/TabTienDo';
import { TabNhatKy, TabTaiLieu, TabThanhVien } from '../components/duAn/chiTiet/TabKhac';

const TAB = [
  ['tong_quan', 'Tổng quan', LayoutDashboard, TabTongQuan],
  ['cong_viec', 'Công việc', ListChecks, TabCongViec],
  ['tien_do', 'Tiến độ', Milestone, TabTienDo],
  ['phat_sinh', 'Phát sinh', Wrench, TabPhatSinh],
  ['tai_lieu', 'Tài liệu', FolderOpen, TabTaiLieu],
  ['thanh_vien', 'Thành viên', Users, TabThanhVien],
  ['nhat_ky', 'Nhật ký', History, TabNhatKy],
  // CHỖ CHO TAB "TIỀN" (docs/22 P5): thêm ['tien', 'Tiền', Banknote, TabTien] khi có hàm tiền dự án — chỉ hiện với người có quyền xem tiền của deal.
];

export default function DuAnChiTiet() {
  const { deal } = useParams();
  const [tham, setTham] = useSearchParams();
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [hop, setHop] = useState(false);
  const tai = useCallback(() => api.get(`/du-an/${deal}`).then((r) => { setD(r.data); setLoi(''); }).catch((e) => setLoi(loiCua(e))), [deal]);
  useEffect(() => { setD(null); setTb(''); tai(); }, [tai]);

  const ve = <Link to="/du-an" className="nut nut-phu"><ArrowLeft className="size-4" aria-hidden /><span className="max-sm:sr-only">Mọi dự án</span></Link>;
  if (!d) {
    return (
      <div className="p-4 md:p-8">
        <DauTrang duong={['Dự án', 'Chi tiết dự án']} tieuDe="Chi tiết dự án">{ve}</DauTrang>
        {loi ? <BaoLoi>{loi}</BaoLoi> : <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      </div>);
  }

  const dl = d.deal;
  const [chang, mauChang] = changCua(d);
  const tre = [dl, ...d.the].some((x) => x.qua_han);
  const tabHien = TAB.some(([k]) => k === tham.get('tab')) ? tham.get('tab') : 'tong_quan';
  const Than = TAB.find(([k]) => k === tabHien)[3];
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Tổng quan dự án', `#${dl.so}`]} tieuDe={dl.tieu_de}
        phu={<span className="flex flex-wrap items-center gap-2 text-[13px] font-normal tracking-normal">
          {dl.khach && <span className="text-slate-600">{dl.khach}</span>}
          <Nhan mau={mauChang}>{chang}</Nhan>{tre && <Nhan mau="do">Trễ hạn</Nhan>}
          {!dl.xem && <Nhan>Chỉ xem tóm tắt deal</Nhan>}</span>}>
        {ve}
        <button onClick={() => tai()} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        {dl.ke_hoach && <button onClick={() => setHop(true)} className="nut nut-chinh" data-huong-dan="ke-hoach-sx-du-an"><Factory className="size-4" aria-hidden />Kế hoạch SX & VC/LĐ</button>}
      </DauTrang>
      {tb && <p role="status" className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      {loi && <div className="mb-3"><BaoLoi>{loi}</BaoLoi></div>}

      {/* Ba ô CRM → Sản xuất → Lắp đặt: cột đang đứng, hạn, người phụ trách, đơn vị; bấm mở thẻ khi xem được */}
      <ol className="mb-5 flex flex-col gap-2 md:flex-row md:items-stretch">
        {khoiCua(d).map((k, i) => (
          <Fragment key={k.ma}>
            {i > 0 && <li aria-hidden className="flex justify-center text-slate-300 md:items-center"><ChevronRight className="size-4 rotate-90 md:rotate-0" /></li>}
            <li className={clsx('min-w-0 flex-1 rounded-xl p-2', k.the.some((x) => x.qua_han) ? 'bg-rose-50/60' : 'bg-slate-100/70')}>
              <div className="mb-1.5 flex items-center gap-1.5 px-1 text-[11px] font-semibold uppercase tracking-wide text-slate-500"><k.Icon className="size-3.5" aria-hidden />{k.ten}</div>
              <div className="space-y-1.5">
                {k.the.map((x) => <TheNho key={x.id} x={x} />)}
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
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      <div role="tabpanel" aria-label={TAB.find(([k]) => k === tabHien)[1]}><Than d={d} /></div>

      {hop && <HopKeHoachSx the={dl} dong={() => setHop(false)} xong={(m) => { setHop(false); setTb(m); tai(); }} />}
    </div>
  );
}
