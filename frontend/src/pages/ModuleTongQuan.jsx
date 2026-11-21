/**
 * Trang Tổng quan (dashboard) của một module — mục menu riêng như "Dashboard CRM" của QLCV1.
 * Dùng chung component TongQuan với kiểu xem Tổng quan trên trang module (047); thêm chọn kỳ (052) — số của kỳ và chênh lệch với kỳ trước.
 */
import { useState } from 'react';
import { Link, Navigate, useNavigate, useParams } from 'react-router-dom';
import { Columns3 } from 'lucide-react';
import { useAuth } from '../lib/auth';
import { useModules } from '../lib/module';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import TongQuan from '../components/module/TongQuan';
import ChonKy, { kyMacDinh } from '../components/module/ChonKy';

export default function ModuleTongQuan() {
  const { ma } = useParams();
  const nav = useNavigate();
  const { congTy, coQuyen } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === ma);
  const [ky, setKy] = useState(kyMacDinh);
  if (dsModule && !module) return <Navigate to="/dashboard" replace />;
  if (!module) return <div className="p-8"><div className="h-64 animate-pulse rounded-lg bg-slate-100" /></div>;
  if (!coQuyen(`${ma}.xem`)) return <div className="p-8"><BaoLoi>Bạn chưa được cấp quyền xem module {module.ten}.</BaoLoi></div>;
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module.ten, 'Tổng quan']} tieuDe={`Tổng quan ${module.ten}`} phu={<Nhan mau="lam">{congTy.ten}</Nhan>}>
        <ChonKy tu={ky.tu} den={ky.den} onChange={setKy} />
        <Link to={`/modules/${ma}?view=kanban`} className="nut nut-phu"><Columns3 className="size-4" aria-hidden />Mở Kanban</Link>
      </DauTrang>
      <TongQuan congTyId={congTy.id} moduleId={module.id} laCrm={ma === 'crm'} tu={ky.tu} den={ky.den}
        onMo={(id) => nav(`/modules/${ma}?view=kanban&record=${id}`)} />
    </div>
  );
}
