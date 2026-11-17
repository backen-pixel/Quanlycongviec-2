import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import {
  ArrowRight, BadgeCheck, Boxes, Briefcase, Building, ClipboardList, Download, History, Landmark, Network, Server,
  Settings, ShieldCheck, UserPlus, Users, Wallet, Zap, KeyRound, Activity,
} from 'lucide-react';
import api, { loiCua, taiFile } from '../lib/api';
import { useAuth } from '../lib/auth';
import { useSucKhoe } from '../lib/useSucKhoe';
import { moTaNhatKy } from '../lib/nhatKy';
import { BaoLoi, Nhan, TheSo } from '../components/HuyHieu';
import { MAU } from '../lib/module';
import { CotNgang, CotNgay } from '../components/BieuDoCot';
import { SAP_CO, usePhanHe } from '../lib/phanHe';

// Số liệu nhỏ trên ô phân hệ (nếu có).
const SO = {
  nhan_su: (d) => `${d.nhan_su.dang_lam} hồ sơ đang làm`,
  he_thong: (d) => `${d.to_chuc.vai_tro} vai trò`,
};

function loiChao() {
  const h = new Date().getHours();
  return h < 11 ? 'Chào buổi sáng' : h < 14 ? 'Chào buổi trưa' : h < 18 ? 'Chào buổi chiều' : 'Chào buổi tối';
}

export default function TongQuan() {
  const { toi, congTy, coQuyen } = useAuth();
  const { online, ms } = useSucKhoe();
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [loc, setLoc] = useState('tat_ca');
  const { ds: dsPh } = usePhanHe();

  useEffect(() => {
    if (!congTy) return;
    setD(null);
    api.get('/tong-quan', { params: { cong_ty_id: congTy.id } }).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [congTy]);

  if (loi) return <div className="p-8"><BaoLoi>{loi}</BaoLoi></div>;
  const xemNk = coQuyen('nhat_ky.xem');
  const tlTk = d && d.nhan_su.dang_lam ? Math.round((d.nhan_su.co_tai_khoan / d.nhan_su.dang_lam) * 100) : 0;
  const tatCa = [...dsPh.map((ph) => ({ ...ph, to: ph.vao, so: SO[ph.ma] })), ...SAP_CO];
  const phanHe = tatCa.filter((p) => loc === 'tat_ca' || (loc === 'chay' ? p.to : !p.to));

  return (
    <div className="space-y-6 p-4 md:p-8">
      <section className="relative flex flex-wrap items-start justify-between gap-6 overflow-hidden rounded-2xl bg-gradient-to-br from-navy-900 via-[#1e3a8a] to-cham-600 p-7 text-white shadow-[0_20px_40px_-20px_rgba(30,58,138,.7)]">
        <span className="pointer-events-none absolute -right-16 -top-24 size-72 rounded-full bg-cham-500/30 blur-3xl" aria-hidden />
        <span className="pointer-events-none absolute -bottom-28 left-1/3 size-72 rounded-full bg-accent-600/30 blur-3xl" aria-hidden />
        <div className="max-w-2xl">
          <h1 className="relative text-[30px] font-bold leading-9 tracking-[-0.02em]">{loiChao()}, {toi.nhan_vien.ho_ten}</h1>
          <span className="relative mt-3 inline-flex items-center gap-1.5 rounded-full bg-white/15 px-3 py-1 text-xs font-semibold uppercase tracking-wide text-white ring-1 ring-white/20">
            <span className="size-1.5 rounded-full bg-current" aria-hidden />{congTy?.he_sinh_thai.ten}
          </span>
          <p className="relative mt-3 text-[15px] text-blue-100">Trung tâm điều hành {congTy?.ten}. Số liệu dưới đây đếm trực tiếp từ cơ sở dữ liệu trong phạm vi quyền của bạn.</p>
        </div>
        <div className="relative flex flex-wrap gap-2">
          <button onClick={() => taiFile('/nhan-vien/xuat', { cong_ty_id: congTy.id, hien_nghi: '1' }, 'bao-cao-nhan-su.csv')} className="nut relative bg-white/10 text-white ring-1 ring-white/25 backdrop-blur hover:bg-white/20"><Download className="size-4" aria-hidden /> Xuất báo cáo tổng hợp</button>
          {coQuyen('nhan_vien.them') && <Link to="/nhan-vien/them" className="nut relative bg-white text-navy-900 shadow-lg hover:bg-blue-50"><UserPlus className="size-4" aria-hidden /> Thêm nhân viên mới</Link>}
        </div>
      </section>

      <section>
        <div className="mb-4 flex flex-wrap items-end justify-between gap-3">
          <div><h2 className="text-xl font-semibold tracking-[-0.02em]">Phân hệ</h2><p className="text-[13px] text-slate-500">Mỗi phân hệ có menu riêng — chọn để vào làm việc</p></div>
          <div className="flex rounded bg-white p-1 text-[13px] font-semibold ring-1 ring-slate-200" role="tablist">
            {[['tat_ca', `Tất cả (${tatCa.length})`], ['chay', 'Đang hoạt động'], ['sap_co', 'Sắp có']].map(([k, t]) => (
              <button key={k} role="tab" aria-selected={loc === k} onClick={() => setLoc(k)} className={clsx('rounded px-3 py-1.5', loc === k ? 'bg-accent-600 text-white' : 'text-slate-600')}>{t}</button>
            ))}
          </div>
        </div>
        <div key={loc} className="hien-dan grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          {phanHe.map(({ ten, phu, icon: Icon, to, moTa, so, mau }) => (
            <article key={ten} className={clsx('the flex flex-col p-5', to ? 'the-noi' : 'opacity-60 grayscale')}>
              <div className="mb-4 flex items-start justify-between">
                <span className={clsx('flex size-12 items-center justify-center rounded-xl text-white shadow-[0_8px_18px_-8px_rgba(15,23,42,.5)]', mau ? (MAU[mau] || MAU.xanh).cham : 'bg-slate-400')}><Icon className="size-6" aria-hidden /></span>
                {to ? <Nhan mau="xanh" tron>Đang kích hoạt</Nhan> : <Nhan tron>Sắp có</Nhan>}
              </div>
              <h3 className="text-lg font-semibold">{ten}</h3>
              <p className="text-xs text-slate-500">{phu}</p>
              <p className="mt-3 flex-1 text-[13px] text-slate-600">{moTa}</p>
              <div className="mt-4 flex items-center justify-between border-t border-slate-200 pt-3 text-xs">
                <span className="so min-w-0 truncate text-slate-500">{to ? (d && so ? so(d) : 'Đang kích hoạt') : 'Chưa kích hoạt'}</span>
                {to && <Link to={to} className="flex items-center gap-1 font-semibold text-accent-600">Vào phân hệ <ArrowRight className="size-3.5" aria-hidden /></Link>}
              </div>
            </article>
          ))}
        </div>
      </section>

      <div className="hien-dan grid grid-cols-2 gap-3 sm:gap-4 xl:grid-cols-4">
        <TheSo nhan="Tổng nhân sự hiện hành" so={d?.nhan_su.dang_lam} donVi="nhân viên" icon={Users} phu={d && `Thử việc: ${d.nhan_su.thu_viec} · Đã nghỉ: ${d.nhan_su.nghi_viec}`} />
        <TheSo nhan="Nhóm vai trò quản trị" so={d?.to_chuc.vai_tro} donVi="nhóm quyền" icon={ShieldCheck} tong="tim" phu="Riêng cho hệ sinh thái này" />
        <TheSo nhan="Truy cập hệ thống hôm nay" so={xemNk ? d?.dang_nhap_hom_nay : '—'} donVi={xemNk ? 'lượt đăng nhập' : ''} icon={KeyRound} tong="xanh"
          phu={xemNk ? (d?.dang_nhap_sai_hom_nay ? `⚠ ${d.dang_nhap_sai_hom_nay} lần đăng nhập sai hôm nay` : 'Không có đăng nhập sai hôm nay') : 'Cần quyền xem nhật ký'} phuMau={d?.dang_nhap_sai_hom_nay ? 'text-rose-600' : undefined} />
        <TheSo nhan="Cơ cấu tổ chức" so={d?.to_chuc.phong_ban} donVi="phòng ban" icon={Building} tong="vang" phu={d && `${d.to_chuc.khu_vuc} khu vực · ${d.to_chuc.chuc_danh} chức danh`} />
      </div>

      <div className="grid gap-4 lg:grid-cols-2">
        <section className="the p-5">
          <div className="mb-4 flex items-start justify-between gap-3">
            <div><h2 className="font-semibold">Nhân sự theo phòng ban</h2><p className="text-xs text-slate-500">Đang làm việc, không tính người đã nghỉ</p></div>
            <Network className="size-4 text-slate-400" aria-hidden />
          </div>
          {!d ? <div className="h-36 animate-pulse rounded bg-slate-100" /> : !d.theo_phong_ban.length
            ? <p className="py-8 text-center text-[13px] text-slate-500">Chưa có nhân viên</p>
            : <CotNgang ds={d.theo_phong_ban} donVi="người" tieuDe="Nhân sự theo phòng ban" />}
        </section>
        <section className="the p-5">
          <div className="mb-4 flex items-start justify-between gap-3">
            <div><h2 className="font-semibold">Lượt đăng nhập 14 ngày</h2>
              <p className="text-xs text-slate-500">{xemNk && d ? `Tổng ${d.dang_nhap_14_ngay.reduce((t, x) => t + x.so, 0)} lượt · rê chuột vào cột để xem từng ngày` : 'Đếm từ nhật ký đăng nhập'}</p></div>
            <KeyRound className="size-4 text-slate-400" aria-hidden />
          </div>
          {!xemNk ? <p className="py-8 text-center text-[13px] text-slate-500">Cần quyền xem nhật ký</p>
            : !d ? <div className="h-36 animate-pulse rounded bg-slate-100" />
            : <div className="pt-4"><CotNgay ds={d.dang_nhap_14_ngay} donVi="lượt" tieuDe="Lượt đăng nhập 14 ngày gần nhất" /></div>}
        </section>
      </div>

      <div className="grid gap-4 lg:grid-cols-3">
        <div className="the p-5">
          <div className="mb-3 flex items-center justify-between"><span className="nhan-nho">Máy chủ ứng dụng</span><Server className="size-4 text-slate-400" aria-hidden /></div>
          <div className="flex items-center gap-3">
            <span className={clsx('size-3 rounded-full', online === false ? 'bg-red-500' : 'bg-emerald-500')} aria-hidden />
            <span className="text-lg font-semibold">{online === false ? 'Mất kết nối' : 'Đang hoạt động'}</span>
          </div>
          <p className="so mt-2 text-[13px] text-slate-500">Thời gian phản hồi: <b className="text-navy-900">{ms ?? '—'}ms</b> · đo lại mỗi 30 giây</p>
        </div>
        <div className="the p-5">
          <div className="mb-3 flex items-center justify-between"><span className="nhan-nho">Tài khoản đăng nhập</span><Activity className="size-4 text-slate-400" aria-hidden /></div>
          <div className="so text-lg font-semibold">{d ? `${d.nhan_su.co_tai_khoan} / ${d.nhan_su.dang_lam}` : '—'} <span className="text-[13px] font-normal text-slate-500">nhân viên đã có tài khoản</span></div>
          <div className="mt-3 h-2 rounded-full bg-slate-100"><div className="h-2 rounded-full bg-accent-600" style={{ width: `${tlTk}%` }} /></div>
        </div>
        <div className="the p-5">
          <div className="mb-3 flex items-center justify-between"><span className="nhan-nho">Cách ly dữ liệu</span><BadgeCheck className="size-4 text-slate-400" aria-hidden /></div>
          <div className="text-lg font-semibold">{toi.cong_ty.filter((c) => c.he_sinh_thai_id === congTy?.he_sinh_thai_id).length} công ty trong hệ sinh thái</div>
          <p className="mt-2 text-[13px] text-slate-500">Dữ liệu hệ sinh thái khác không truy cập được, kể cả bằng API.</p>
        </div>
      </div>


      <div className="grid gap-6 xl:grid-cols-[1fr_420px]">
        <section className="the p-6">
          <div className="mb-4 flex items-start justify-between gap-3">
            <div className="flex items-center gap-3">
              <span className="flex size-10 items-center justify-center rounded bg-accent-50 text-accent-700"><History className="size-5" aria-hidden /></span>
              <div><h2 className="font-semibold">Nhật ký hoạt động gần nhất</h2><p className="text-xs text-slate-500">Biến động hồ sơ, phân quyền & tài khoản</p></div>
            </div>
            {xemNk && <Link to="/nhat-ky" className="text-[13px] font-semibold text-accent-600">Xem toàn bộ</Link>}
          </div>
          {!d && <div className="h-40 animate-pulse rounded bg-slate-100" />}
          {d && d.hoat_dong.length === 0 && <p className="py-8 text-center text-[13px] text-slate-500">{xemNk ? 'Chưa có hoạt động' : 'Bạn chưa có quyền xem nhật ký kiểm toán'}</p>}
          <ol className="divide-y divide-slate-100">
            {d?.hoat_dong.map((r) => (
              <li key={r.id} className="py-3">
                <div className="flex justify-between gap-3"><span className="font-semibold">{moTaNhatKy(r)}</span>
                  <span className="so shrink-0 text-xs text-slate-500">{new Date(r.luc).toLocaleString('vi-VN', { dateStyle: 'short', timeStyle: 'short' })}</span></div>
                <div className="mt-0.5 text-[13px] text-slate-500">Bởi <b className="text-slate-700">{r.nguoi}</b>{r.doi_tuong && <> · {r.doi_tuong}</>}{r.ly_do && <> · Lý do: {r.ly_do}</>}</div>
              </li>
            ))}
          </ol>
        </section>
        <section className="the p-6">
          <h2 className="mb-4 flex items-center gap-2 font-semibold"><Zap className="size-5 text-accent-600" aria-hidden />Lối tắt quản trị nhanh</h2>
          <div className="grid grid-cols-2 gap-3">
            {[['/nhan-vien/them', UserPlus, 'Thêm nhân viên', 'Tạo hồ sơ mới', 'nhan_vien.them'], ['/phan-quyen', ShieldCheck, 'Phân quyền', 'Ma trận vai trò'],
              ['/chuc-danh', ClipboardList, 'Danh mục chức danh', 'Thêm / ngừng chức danh'], ['/cau-hinh', Settings, 'Cấu hình công ty', 'MST, địa chỉ, liên hệ']]
              .filter(([, , , , q]) => !q || coQuyen(q)).map(([to, Icon, t, p]) => (
                <Link key={to} to={to} className="rounded bg-slate-50 p-4 ring-1 ring-slate-200 hover:bg-accent-50">
                  <Icon className="mb-2 size-5 text-accent-600" aria-hidden /><div className="font-semibold">{t}</div><div className="text-xs text-slate-500">{p}</div>
                </Link>
              ))}
          </div>
        </section>
      </div>
    </div>
  );
}
