/**
 * Chi tiết dự án (285, docs/22 P2) — /du-an/:deal: một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt, gom về một trang.
 * Đầu trang: tên, khách, chặng + dự báo theo hạn đang chạy (cùng luật với danh sách — lib/duAnChiTiet.js, không theo hạn cột của thẻ), ba ô CRM · Sản xuất · Lắp đặt (TheNho của khối Hành trình — bấm mở thẻ khi xem được).
 * Dự án bao trùm phần sau CRM (docs/22 mục 1a): ngoài việc / tiến độ còn có tab Vật tư – Mua hàng (264) và Tiền (286).
 * Tab lưu trên ?tab=. Thao tác ngay trên trang (5.5, chỉ trong quyền đang có): Giao việc / Gia hạn trên deal (ThaoTacDuAn), Nhắc phụ trách thẻ
 * Sản xuất / Lắp đặt ở ba ô (404), Kế hoạch SX & VC/LĐ ở đầu trang. Việc khác (chuyển cột, tải tệp) làm trong thẻ.
 * Tab Quyết định – Rủi ro (5.11, 422): sổ ghi của dự án, chỉ người xem được deal.
 * Quyền do hàm SQL quyết: thẻ mình không xem được chỉ có tóm tắt, không việc / tệp / nhật ký / vật tư. Tiền chỉ nằm ở tab Tiền, theo quyền xem tiền của deal.
 */
import { Fragment, useCallback, useEffect, useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, Banknote, ChevronRight, Factory, FolderOpen, History, LayoutDashboard, ListChecks, Milestone, NotebookPen, Package, RefreshCw, Users, Wrench } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { homNay } from '../lib/dinhDang';
import { CHANG_DU_AN } from '../lib/duAn';
import { duBaoDuAn } from '../lib/duAnChiTiet';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import HopKeHoachSx from '../components/module/khoi/HopKeHoachSx';
import { TheNho } from '../components/module/khoi/KhoiHanhTrinh';
import { hanChu, NhanDuBao } from '../components/duAn/TheDuAn';
import { khoiCua } from '../components/duAn/chiTiet/chung';
import TabTongQuan from '../components/duAn/chiTiet/TabTongQuan';
import { TabCongViec, TabPhatSinh } from '../components/duAn/chiTiet/TabCongViec';
import TabTienDo from '../components/duAn/chiTiet/TabTienDo';
import { TabNhatKy, TabTaiLieu, TabThanhVien } from '../components/duAn/chiTiet/TabKhac';
import { TabTien, TabVatTu } from '../components/duAn/chiTiet/TabErp';
import TabSo from '../components/duAn/chiTiet/TabSo';
import ThaoTacDuAn from '../components/duAn/chiTiet/ThaoTacDuAn';
import { NutNhac } from '../components/duAn/HopNhac';
import ChuongDuAn from '../components/duAn/ChuongDuAn';

const TAB = [
  ['tong_quan', 'Tổng quan', LayoutDashboard, TabTongQuan],
  ['cong_viec', 'Công việc', ListChecks, TabCongViec],
  ['tien_do', 'Tiến độ', Milestone, TabTienDo],
  ['phat_sinh', 'Phát sinh', Wrench, TabPhatSinh],
  ['vat_tu', 'Vật tư – Mua hàng', Package, TabVatTu],
  ['tai_lieu', 'Tài liệu', FolderOpen, TabTaiLieu],
  ['thanh_vien', 'Thành viên', Users, TabThanhVien],
  ['nhat_ky', 'Nhật ký', History, TabNhatKy],
  ['so', 'Quyết định – Rủi ro', NotebookPen, TabSo, (d) => d.deal.xem],   // 422: chỉ người xem được deal
  // Tiền (286): chỉ có khi xem được deal (xưởng, đội lắp không thấy tab); quyền xem tiền do hàm tien_du_an quyết khi mở tab
  ['tien', 'Tiền', Banknote, TabTien, (d) => d.deal.xem],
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
  const db = duBaoDuAn(d, homNay());   // chặng, hạn đang chạy, dự báo — cùng luật với ds_du_an (284)
  const dsTab = TAB.filter((t) => !t[4] || t[4](d));
  const tabHien = dsTab.some(([k]) => k === tham.get('tab')) ? tham.get('tab') : 'tong_quan';
  const Than = dsTab.find(([k]) => k === tabHien)[3];
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Tổng quan dự án', `#${dl.so}`]} tieuDe={dl.tieu_de}
        phu={<span className="flex flex-wrap items-center gap-2 text-[13px] font-normal tracking-normal">
          {dl.khach && <span className="text-slate-600">{dl.khach}</span>}
          <Nhan mau="lam">Chặng: {CHANG_DU_AN.find(([ma]) => ma === db.chang)[1]}</Nhan><NhanDuBao p={db} />
          {db.han_dang_chay && <span className="so text-slate-600">{hanChu(db)}</span>}
          {!dl.xem && <Nhan>Chỉ xem tóm tắt deal</Nhan>}</span>}>
        {ve}
        <button onClick={() => tai()} className="nut nut-phu" aria-label="Làm mới"><RefreshCw className="size-4" aria-hidden /><span className="max-sm:sr-only">Làm mới</span></button>
        {dl.ke_hoach && <button onClick={() => setHop(true)} className="nut nut-chinh" data-huong-dan="ke-hoach-sx-du-an"><Factory className="size-4" aria-hidden />Kế hoạch SX & VC/LĐ</button>}
        <ChuongDuAn deal={deal} />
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
                {k.the.map((x) => (k.ma === 'crm' ? <TheNho key={x.id} x={x} /> : (
                  <div key={x.id}><TheNho x={x} />{!x.ket_thuc_luc && x.phu_trach && <div className="mt-1 px-1"><NutNhac nho id={x.id} ten={`#${x.so} ${x.tieu_de}`} /></div>}</div>)))}
                {!k.the.length && <p className="px-1 py-2 text-[13px] text-slate-500">Chưa bàn giao</p>}
              </div>
            </li>
          </Fragment>))}
      </ol>

      {dl.xem && <ThaoTacDuAn deal={dl} xong={(m) => { setTb(m); tai(); }} />}

      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Phần của dự án">
        {dsTab.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tabHien === k} onClick={() => setTham(k === 'tong_quan' ? {} : { tab: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3.5 py-2 text-[13px] font-semibold transition',
              tabHien === k ? 'bg-navy-900 text-white shadow-sm' : 'text-slate-600 hover:bg-white hover:text-slate-900')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      <div role="tabpanel" aria-label={dsTab.find(([k]) => k === tabHien)[1]}><Than d={d} /></div>

      {hop && <HopKeHoachSx the={dl} dong={() => setHop(false)} xong={(m) => { setHop(false); setTb(m); tai(); }} />}
    </div>
  );
}
