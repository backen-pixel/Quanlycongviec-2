/**
 * Chi tiết dự án (285, docs/22 P2; làm gọn theo docs/29) — /projects/:deal: một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt, gom về một trang.
 * Đầu trang: tên, khách; MỘT nút Thao tác (Giao việc, Gia hạn deal, Kế hoạch SX & VC/LĐ, Làm mới); góc phải để chuông thông báo theo dự án.
 * Dải Tình trạng trả lời ngay: đang ở đâu, việc tiếp theo, ai đang giữ, có trễ không (cùng luật dự báo với danh sách — lib/duAnChiTiet.js).
 * Bố cục theo bản vẽ Stitch design/stitch-erp/chi-tiet-du-an-dieu-khien-theo-phan.png (16/12): chip chặng + dự báo ở đầu trang; 4 thẻ Tình trạng;
 * Trung tâm điều khiển (tab theo phần); "Ai đang làm gì cho đơn này" trải ngang Thiết kế → Sản xuất → Lắp đặt (Nhắc 404, Mở để xử lý = ngăn thẻ tại trang);
 * hai cột — trái: Thông tin dự án, Công nợ; phải: Trục chính × 4 luồng (614).
 * 5 tab (lưu trên ?tab=; mã tab cũ tự chuyển — D5 17/12): Cần xử lý (mở đầu tiên; thay Tổng quan + Điều khiển) · Công việc (+ Phát sinh) ·
 * Tiến độ · Vật tư · Tiền (chỉ khi xem được deal) · Hồ sơ (Sổ quyết định – rủi ro, Nhật ký, Thành viên, Tài liệu).
 * Quyền do hàm SQL quyết: thẻ mình không xem được chỉ có tóm tắt, không việc / tệp / nhật ký / vật tư. Tiền chỉ theo quyền xem tiền của deal.
 */
import { useCallback, useEffect, useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, Coins, FolderOpen, Gauge, ListChecks, Milestone, Package } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import TabCanXuLy from '../components/duAn/chiTiet/TabCanXuLy';
import TabTienDo from '../components/duAn/chiTiet/TabTienDo';
import { TabHoSo, TabTienDon, TabVatTuDon, TabViec } from '../components/duAn/chiTiet/TabGop';
import ThaoTacDuAn, { useSuaDeal } from '../components/duAn/chiTiet/ThaoTacDuAn';
import ThanhDieuKhien from '../components/duAn/chiTiet/ThanhDieuKhien';
import TinhTrang from '../components/duAn/chiTiet/TinhTrang';
import ThongTinDuAn, { CongNoDuAn } from '../components/duAn/chiTiet/ThongTinDuAn';
import LuoiTrucChinh from '../components/duAn/chiTiet/LuoiTrucChinh';
import AiDangLam from '../components/duAn/chiTiet/AiDangLam';
import NganThe from '../components/duAn/chiTiet/NganThe';
import ChuongDuAn from '../components/duAn/ChuongDuAn';
import { NhanDuBao } from '../components/duAn/TheDuAn';
import { homNay } from '../lib/dinhDang';
import { CHANG7 } from '../lib/duAn';
import { chang7ChiTiet, duBaoDuAn } from '../lib/duAnChiTiet';

const TAB = [
  ['can_xu_ly', 'Cần xử lý', Gauge, TabCanXuLy],   // D5 (17/12): thay Tổng quan + Điều khiển; tab mở đầu tiên
  ['cong_viec', 'Công việc', ListChecks, TabViec],
  ['tien_do', 'Tiến độ', Milestone, TabTienDo],
  ['vat_tu', 'Vật tư', Package, TabVatTuDon],
  ['tien', 'Tiền', Coins, TabTienDon],   // chỉ khi xem được deal (lọc ở TABS)
  ['ho_so', 'Hồ sơ', FolderOpen, TabHoSo],
];
// đường cũ (?tab=…) trước khi gộp tab
const TAB_CU = { tong_quan: 'tien_do', dieu_khien: 'can_xu_ly', phat_sinh: 'cong_viec', tai_lieu: 'ho_so', thanh_vien: 'ho_so', nhat_ky: 'ho_so', so: 'ho_so' };

export default function DuAnChiTiet() {
  const { deal } = useParams();
  const [tham, setTham] = useSearchParams();
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [moThe, setMoThe] = useState(null);   // thẻ đang mở ngăn điều khiển ngay trên trang
  const [hop, setHop] = useState(null);       // hộp thoại của nút Thao tác — thanh điều khiển nhanh mở cùng các hộp này
  const sua = useSuaDeal(d?.deal || {});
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
  const TABS = TAB.filter(([k]) => k !== 'tien' || dl.xem);
  const xin = TAB_CU[tham.get('tab')] || tham.get('tab');
  const tabHien = TABS.some(([k]) => k === xin) ? xin : 'can_xu_ly';
  const [, , , Than] = TABS.find(([k]) => k === tabHien);
  const mo = (k) => { setTham(k === 'can_xu_ly' ? {} : { tab: k }, { replace: true }); window.scrollTo({ top: 0, behavior: 'smooth' }); };
  // nút ở đầu trang mở tab rồi cuộn tới thanh tab
  const moTab = (k) => { setTham(k === 'can_xu_ly' ? {} : { tab: k }, { replace: true }); setTimeout(() => document.querySelector('[aria-label="Phần của dự án"]')?.scrollIntoView({ behavior: 'smooth', block: 'start' }), 50); };
  const db = duBaoDuAn(d, homNay());
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Dự án', 'Tổng quan dự án', `#${dl.so}`]} tieuDe={dl.tieu_de}
        phu={<span className="flex flex-wrap items-center gap-2 text-[13px] font-normal tracking-normal">
          {dl.khach && <span className="text-slate-600">{dl.khach}</span>}
          <Nhan mau="lam">{CHANG7.find(([m]) => m === chang7ChiTiet(d))?.[1]}</Nhan><NhanDuBao p={db} />
          {!dl.xem && <Nhan>Chỉ xem tóm tắt deal</Nhan>}</span>}>
        {ve}
        <ThaoTacDuAn deal={dl} sua={sua} hop={hop} setHop={setHop} lamMoi={() => tai()} xong={(m) => { setTb(m); tai(); }} />
        {/* Chỗ đặt nút chuông thông báo theo dự án (phiên thông báo 440–444) — luôn là nút cuối, góc phải đầu trang. */}
        <ChuongDuAn deal={deal} the={[dl.id, ...d.the.map((x) => x.id)]} />
      </DauTrang>
      {tb && <p role="status" className="mb-3 rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p>}
      {loi && <div className="mb-3"><BaoLoi>{loi}</BaoLoi></div>}

      <TinhTrang d={d} />
      <ThanhDieuKhien d={d} sua={sua} setHop={setHop} moThe={setMoThe} mo={moTab} />
      <AiDangLam d={d} moThe={setMoThe} mo={moTab} />

      {/* bản vẽ Stitch 16/12: trái = thông tin, công nợ; phải = trục chính × 4 luồng */}
      <div className="mb-5 grid grid-cols-1 items-start gap-4 xl:grid-cols-[22rem_minmax(0,1fr)]">
        <div className="space-y-4">
          <ThongTinDuAn d={d} />
          <CongNoDuAn d={d} mo={moTab} />
        </div>
        {/* 614: trục chính 10 chặng × 4 luồng */}
        <LuoiTrucChinh d={d} moThe={setMoThe} mo={moTab} lamMoi={tai} />
      </div>
      {moThe && <NganThe x={moThe} dong={() => { setMoThe(null); tai(); }} daDoi={tai} />}

      <div className="mb-4 inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Phần của dự án">
        {TABS.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tabHien === k} onClick={() => setTham(k === 'can_xu_ly' ? {} : { tab: k }, { replace: true })}
            className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3.5 py-2 text-[13px] font-semibold transition',
              tabHien === k ? 'bg-navy-900 text-white shadow-sm' : 'text-slate-600 hover:bg-white hover:text-slate-900')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      <div role="tabpanel" aria-label={TABS.find(([k]) => k === tabHien)[1]}><Than d={d} mo={mo} moThe={setMoThe} lamMoi={tai} giaoViec={sua ? () => setHop('viec') : null} /></div>
    </div>
  );
}
