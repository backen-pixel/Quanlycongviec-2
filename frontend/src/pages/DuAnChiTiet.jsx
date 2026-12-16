/**
 * Chi tiết dự án (285, docs/22 P2; làm gọn theo docs/29) — /projects/:deal: một dự án = deal gốc + chuỗi thẻ Sản xuất / Lắp đặt, gom về một trang.
 * Đầu trang: tên, khách; MỘT nút Thao tác (Giao việc, Gia hạn deal, Kế hoạch SX & VC/LĐ, Làm mới); góc phải để chuông thông báo theo dự án.
 * Dải Tình trạng trả lời ngay: đang ở đâu, việc tiếp theo, ai đang giữ, có trễ không (cùng luật dự báo với danh sách — lib/duAnChiTiet.js).
 * Bố cục theo bản vẽ Stitch design/stitch-erp/chi-tiet-du-an-trung-tam-dieu-khien.png: chip chặng + dự báo ở đầu trang; thanh nút điều khiển nhanh;
 * 4 thẻ Tình trạng; hai cột — trái: Thông tin dự án, Công nợ, chuỗi thẻ CRM → SX → LĐ (nút Điều khiển mở ngăn thẻ ngay tại trang, Nhắc 404);
 * phải: Trục chính × 4 luồng (602).
 * 6 tab (lưu trên ?tab=; mã tab cũ tự chuyển sang tab gộp): Tổng quan · Điều khiển (bảng điều khiển một dự án, 450) · Công việc (+ Phát sinh) ·
 * Tiến độ · Vật tư – Tiền · Hồ sơ (Sổ quyết định – rủi ro, Nhật ký, Thành viên, Tài liệu).
 * Quyền do hàm SQL quyết: thẻ mình không xem được chỉ có tóm tắt, không việc / tệp / nhật ký / vật tư. Tiền chỉ theo quyền xem tiền của deal.
 */
import { useCallback, useEffect, useState } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, FolderOpen, Gauge, LayoutDashboard, ListChecks, Milestone, Package, SlidersHorizontal } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import { khoiCua } from '../components/duAn/chiTiet/chung';
import TabTongQuan from '../components/duAn/chiTiet/TabTongQuan';
import TabDieuKhien from '../components/duAn/chiTiet/TabDieuKhien';
import TabTienDo from '../components/duAn/chiTiet/TabTienDo';
import { TabHoSo, TabVatTuTien, TabViec } from '../components/duAn/chiTiet/TabGop';
import ThaoTacDuAn, { useSuaDeal } from '../components/duAn/chiTiet/ThaoTacDuAn';
import ThanhDieuKhien from '../components/duAn/chiTiet/ThanhDieuKhien';
import TinhTrang from '../components/duAn/chiTiet/TinhTrang';
import ThongTinDuAn, { CongNoDuAn } from '../components/duAn/chiTiet/ThongTinDuAn';
import LuoiTrucChinh from '../components/duAn/chiTiet/LuoiTrucChinh';
import NganThe from '../components/duAn/chiTiet/NganThe';
import { NutNhac } from '../components/duAn/HopNhac';
import ChuongDuAn from '../components/duAn/ChuongDuAn';
import { NhanDuBao } from '../components/duAn/TheDuAn';
import { homNay, ngayVN } from '../lib/dinhDang';
import { CHANG7 } from '../lib/duAn';
import { chang7ChiTiet, duBaoDuAn } from '../lib/duAnChiTiet';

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
  const xin = TAB_CU[tham.get('tab')] || tham.get('tab');
  const tabHien = TAB.some(([k]) => k === xin) ? xin : 'tong_quan';
  const [, , , Than] = TAB.find(([k]) => k === tabHien);
  const mo = (k) => { setTham(k === 'tong_quan' ? {} : { tab: k }, { replace: true }); window.scrollTo({ top: 0, behavior: 'smooth' }); };
  const ten = (t) => (typeof t === 'function' ? t(d) : t);
  // nút ở đầu trang mở tab rồi cuộn tới thanh tab
  const moTab = (k) => { setTham(k === 'tong_quan' ? {} : { tab: k }, { replace: true }); setTimeout(() => document.querySelector('[aria-label="Phần của dự án"]')?.scrollIntoView({ behavior: 'smooth', block: 'start' }), 50); };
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

      <ThanhDieuKhien d={d} sua={sua} setHop={setHop} moThe={setMoThe} mo={moTab} />
      <TinhTrang d={d} />

      {/* bản vẽ Stitch: trái = thông tin, công nợ, chuỗi thẻ (mỗi thẻ nút Điều khiển mở ngăn thẻ tại trang); phải = trục chính × 4 luồng */}
      <div className="mb-5 grid items-start gap-4 xl:grid-cols-[22rem_minmax(0,1fr)]">
        <div className="space-y-4">
          <ThongTinDuAn d={d} />
          <CongNoDuAn d={d} mo={moTab} />
          <section aria-label="Chuỗi thẻ" className="space-y-2">
            {khoiCua(d).flatMap((k) => k.the.map((x) => (
              <div key={x.id} className={clsx('the flex items-center gap-3 px-4 py-3', x.qua_han && 'ring-1 ring-rose-200')}>
                <k.Icon className="size-4 shrink-0 text-slate-400" aria-hidden />
                <div className="min-w-0 flex-1">
                  <p className="truncate text-[13px] font-semibold text-navy-900">{k.ten} #{x.so}</p>
                  <p className="truncate text-xs text-slate-500">{[x.buoc, x.han_chot && `hạn ${ngayVN(x.han_chot)}`, x.phu_trach || 'Chưa giao'].filter(Boolean).join(' · ')}</p>
                </div>
                {k.ma !== 'crm' && !x.ket_thuc_luc && x.phu_trach && <NutNhac nho id={x.id} ten={`#${x.so} ${x.tieu_de}`} />}
                {x.mo_duoc
                  ? <button type="button" onClick={() => setMoThe(x)} className="nut nut-phu !h-8 shrink-0 !px-3 text-xs"><SlidersHorizontal className="size-3.5" aria-hidden />Điều khiển</button>
                  : <span className="shrink-0 text-[11px] text-slate-400" title={`Cần quyền ở ${x.cong_ty || 'công ty của thẻ'}`}>Chỉ tóm tắt</span>}
              </div>)))}
            {d.the.length === 0 && <p className="the px-4 py-3 text-[13px] text-slate-500">Chưa bàn giao Sản xuất / Lắp đặt</p>}
          </section>
        </div>
        {/* 602: trục chính 10 chặng × 4 luồng */}
        <LuoiTrucChinh d={d} moThe={setMoThe} mo={moTab} lamMoi={tai} />
      </div>
      {moThe && <NganThe x={moThe} dong={() => { setMoThe(null); tai(); }} daDoi={tai} />}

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
