/**
 * Cài đặt của một module (CRM dùng trước): giai đoạn, nguồn lead, hạn xử lý, người mặc định theo giai đoạn (120), lý do thua (181) — tương đương nhóm "Cài đặt" CRM của QLCV1.
 * Chỉ quản trị hệ sinh thái sửa; người khác xem chỉ đọc. API: /cai-dat-module (054) + hộp SuaModule của /luong/module.
 */
import { Navigate, useParams, useSearchParams } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowRightLeft, CalendarClock, Columns3, Layers, ListPlus, Megaphone, PhoneOff, Receipt, Tag, ThumbsDown, Trophy, UserCheck, Users } from 'lucide-react';
import { useAuth } from '../lib/auth';
import { useModules } from '../lib/module';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import { TabGiaiDoan, TabHan, TabNguon } from '../components/module/caiDat/TabCaiDat';
import { TabTruong } from '../components/module/caiDat/TabTruong';
import { TabNhan } from '../components/module/caiDat/TabNhan';
import { TabKpi } from '../components/module/caiDat/TabKpi';
import { TabSoChan } from '../components/module/caiDat/TabSoChan';
import { TabNguoiMacDinh } from '../components/module/caiDat/TabNguoiMacDinh';
import { TabPhatSinh } from '../components/module/caiDat/TabPhatSinh';
import { TabLyDo } from '../components/module/caiDat/TabLyDo';
import { TabErp } from '../components/module/caiDat/TabErp';
import { TabThanhVienSx } from '../components/module/caiDat/TabThanhVienSx';
import { TabGiaiDoanTt } from '../components/module/caiDat/TabGiaiDoanTt';

const TAB = [['stages', 'Pipeline & nhiệm vụ', Layers, TabGiaiDoan], ['summary', '5 giai đoạn', Columns3, TabGiaiDoanTt],   // 403
  // 05/12: tab chỉ hiện ở phần dùng nó — lead / tin Facebook, Zalo vào CRM, Marketing; thua chỉ ở deal. Phát sinh: thẻ mọi phần đều có
  ['sources', 'Nguồn lead', Megaphone, TabNguon, ['crm', 'marketing']], ['deadlines', 'Hạn xử lý', CalendarClock, TabHan], ['assignees', 'Người mặc định', UserCheck, TabNguoiMacDinh],
  ['lost', 'Lý do thua', ThumbsDown, TabLyDo, ['crm']],
  ['fields', 'Trường', ListPlus, TabTruong], ['tags', 'Nhãn', Tag, TabNhan], ['kpi', 'KPI', Trophy, TabKpi], ['blocked', 'Số chặn', PhoneOff, TabSoChan, ['crm', 'marketing']],
  ['extras', 'Phát sinh', Receipt, TabPhatSinh],
  ['erp', 'Bàn giao & đồng bộ', ArrowRightLeft, TabErp, ['san_xuat', 'ldvc']],   // 262: [.., module dùng được]
  ['members', 'Thành viên dự án', Users, TabThanhVienSx, ['san_xuat']]];   // 293

export default function ModuleCaiDat() {
  const { ma } = useParams();
  const [tham, setTham] = useSearchParams();
  const { congTy, coQuyen, laQuanTriHst } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const dsTab = TAB.filter((t) => !t[4] || t[4].includes(ma));
  const tab = dsTab.find(([k]) => k === tham.get('tab')) || dsTab[0];
  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem mục {module.ten}.</BaoLoi></div>;
  const sua = laQuanTriHst();
  const Noi = tab[3];
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Cài đặt']} tieuDe={`Cài đặt ${module.ten}`}
        phu={<Nhan mau={sua ? 'lam' : 'xam'}>{sua ? 'Toàn hệ sinh thái' : 'Chỉ xem'}</Nhan>} />
      {/* bản vẽ 06: tab gạch chân, không nền */}
      <div className="an-thanh-cuon mb-6 flex max-w-full gap-1 overflow-x-auto border-b border-slate-200 max-md:flex-wrap" role="tablist" aria-label="Mục cài đặt">
        {dsTab.map(([k, t, Icon]) => (
          <button key={k} role="tab" aria-selected={tab[0] === k} onClick={() => setTham({ tab: k })}
            className={clsx('-mb-px flex shrink-0 items-center gap-1.5 border-b-2 px-3 py-3 text-sm font-semibold transition',
              tab[0] === k ? 'border-accent-600 text-accent-600' : 'border-transparent text-slate-500 hover:text-navy-900')}>
            <Icon className="size-4" aria-hidden />{t}</button>))}
      </div>
      <Noi key={tab[0]} module={module} hst={congTy.he_sinh_thai_id} sua={sua} />
    </div>
  );
}
