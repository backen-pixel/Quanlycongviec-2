/**
 * Lịch lắp tuần (262, docs/18 2.3) — module Lắp đặt – Vận chuyển của công ty đang chọn: 7 ngày từ thứ Hai, mỗi ngày các thẻ giao / lắp,
 * lọc theo người (phụ trách hoặc tham gia), xuất CSV. Bấm thẻ mở chi tiết.
 * 298: dữ liệu từ GET /ban-ghi/lich-lap (tra_lap_dat — quyền xem như Kanban): có giờ lấy / giờ lắp, lắp nhiều ngày hiện đủ các ngày.
 */
import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ChevronLeft, ChevronRight, Download, MapPin, Users } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { useModules } from '../lib/module';
import { CHUA_BAT_LDVC, congNgay, dauTuan, lichTuan } from '../lib/lichLap';
import { taiCsv } from '../lib/csv';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import { NhanCanhBao } from '../components/module/NhanCanhBao';

const THU = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật'];

export default function LichLapTuan() {
  const { congTy } = useAuth();
  const dsModule = useModules(congTy?.id);
  const module = dsModule?.find((m) => m.ma === 'ldvc');
  const [dau, setDau] = useState(() => dauTuan(homNay()));
  const [nguoi, setNguoi] = useState('');
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  useEffect(() => {
    if (!module || !congTy) return;
    setDs(null); setLoi('');
    api.get('/ban-ghi/lich-lap', { params: { tu: dau, den: congNgay(dau, 6) } })
      .then((r) => setDs(r.data.filter((b) => b.cong_ty_id === congTy.id))).catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [module, congTy, dau]);
  const tenGd = useMemo(() => Object.fromEntries((module?.buoc || []).map((g) => [g.id, g.ten])), [module]);
  const nguoiDs = useMemo(() => [...new Set((ds || []).flatMap((b) => [b.phu_trach, ...(b.nguoi_tham_gia || [])]).filter(Boolean))].sort(), [ds]);
  const tuan = useMemo(() => lichTuan(ds, dau, nguoi), [ds, dau, nguoi]);
  const tong = tuan.reduce((a, d) => a + d.viec.length, 0);
  const hom = homNay();

  if (!dsModule) return <div className="p-4 md:p-8"><div className="h-72 animate-pulse rounded-xl bg-slate-100" /></div>;   // chưa biết công ty có Lắp đặt không: không vẽ khung lịch
  if (!module) return <div className="p-4 md:p-8"><BaoLoi>{CHUA_BAT_LDVC}</BaoLoi></div>;
  const gioCua = (loai, b) => (loai === 'giao' ? b.gio_giao : b.gio_lap) || '';
  const xuat = () => taiCsv(`lich-lap-${dau}.csv`, [['Ngày', 'Việc', 'Giờ', 'Số', 'Thẻ', 'Giai đoạn', 'Phụ trách', 'Người tham gia', 'Ngày giao', 'Ngày lắp', 'Địa chỉ lắp'],
    ...tuan.flatMap((d) => d.viec.map(({ loai, b, thu, tong: n }) => [ngayVN(d.ngay), loai === 'giao' ? 'Giao' : `Lắp${n ? ` ${thu}/${n}` : ''}`, gioCua(loai, b),
      b.so, b.tieu_de, tenGd[b.buoc_id] || b.giai_doan || '', b.phu_trach || '', (b.nguoi_tham_gia || []).join(', '),
      b.ngay_giao ? ngayVN(b.ngay_giao) : '', b.ngay_lap ? ngayVN(b.ngay_lap) : '', b.dia_chi_lap || '']))]);
  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={[module?.ten || 'Lắp đặt', 'Lịch lắp tuần']} tieuDe="Lịch lắp tuần"
        phu={<span className="text-[13px] text-slate-500">{congTy?.ten}</span>}>
        <Link to="/modules/ldvc/dispatch" className="nut nut-phu"><Users className="size-4" aria-hidden />Bảng điều phối đội</Link>
      </DauTrang>
      <div className="mb-4 flex flex-wrap items-center gap-2">
        <div className="flex items-center gap-1">
          <button onClick={() => setDau(congNgay(dau, -7))} className="nut nut-phu !h-10 !px-3" aria-label="Tuần trước"><ChevronLeft className="size-4" aria-hidden /></button>
          <button onClick={() => setDau(dauTuan(hom))} className="nut nut-phu !h-10">Tuần này</button>
          <button onClick={() => setDau(congNgay(dau, 7))} className="nut nut-phu !h-10 !px-3" aria-label="Tuần sau"><ChevronRight className="size-4" aria-hidden /></button>
        </div>
        <span className="so text-[14px] font-semibold">{ngayVN(dau)} – {ngayVN(congNgay(dau, 6))}</span>
        <span className="text-[13px] text-slate-500">· {tong} lượt giao / lắp</span>
        <span className="flex-1" />
        <select value={nguoi} onChange={(e) => setNguoi(e.target.value)} className="o-nhap !h-10 !w-auto text-[13px]" aria-label="Lọc theo người phụ trách hoặc tham gia">
          <option value="">Mọi người</option>
          {nguoiDs.map((n) => <option key={n} value={n}>{n}</option>)}</select>
        <button onClick={xuat} disabled={!ds} data-huong-dan="xuat-lich-lap" className="nut nut-phu !h-10"><Download className="size-4" aria-hidden />Xuất CSV</button>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {!ds ? <div className="h-72 animate-pulse rounded-xl bg-slate-100" /> : (
        <>
        {tong === 0 && <p role="status" className="mb-3 rounded-lg bg-slate-50 px-3 py-2 text-[13px] text-slate-700">
          {nguoi ? `Không có lịch của ${nguoi} trong tuần này.` : 'Tuần này chưa có thẻ Lắp đặt nào có ngày giao hoặc ngày lắp.'} Ngày lắp đặt được đặt ở deal (Sale chốt); ngày lấy hàng đặt ở thẻ Lắp đặt. Bấm "Tuần trước / Tuần sau" để xem tuần khác.</p>}
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-7">
          {tuan.map((d, i) => (
            <section key={d.ngay} aria-label={`${THU[i]} ${ngayVN(d.ngay)}`}
              className={clsx('the min-h-[7rem] p-3', d.ngay === hom && 'ring-2 ring-accent-600/50')}>
              <h3 className="mb-2 flex items-baseline gap-2 text-[13px] font-semibold text-slate-900">{THU[i]}
                <span className="so font-normal text-slate-500">{ngayVN(d.ngay)}</span>
                {d.viec.length > 0 && <span className="so ml-auto rounded-full bg-slate-100 px-2 text-[11px] text-slate-600">{d.viec.length}</span>}</h3>
              <ul className="space-y-1.5">
                {d.viec.map(({ loai, b, thu, tong: n }) => (
                  <li key={`${loai}-${b.id}`}>
                    <Link to={`/modules/ldvc?record=${b.id}`} className="block rounded-lg border border-slate-200 px-2.5 py-2 text-[13px] hover:border-accent-600/50 hover:bg-accent-50/40">
                      <span className="flex items-center gap-1.5"><Nhan mau={loai === 'giao' ? 'lam' : 'xanh'}>{loai === 'giao' ? 'Giao' : 'Lắp'}</Nhan>
                        <span className="so text-[11px] text-slate-400">#{b.so}</span>{gioCua(loai, b) && <span className="so text-[11px] text-slate-600">{gioCua(loai, b)}</span>}
                        {n && <span className="so text-[11px] text-slate-500">ngày {thu}/{n}</span>}{b.ket_thuc && <span className="text-[11px] text-emerald-700">xong</span>}</span>
                      {b.canh_bao && <span className="mt-1 flex flex-wrap gap-1"><NhanCanhBao x={b.canh_bao} /></span>}
                      <span className="mt-1 block truncate font-medium">{b.tieu_de}</span>
                      {b.dia_chi_lap && <span className="flex items-start gap-1 text-[12px] text-slate-600"><MapPin className="mt-0.5 size-3.5 shrink-0 text-slate-400" aria-hidden /><span className="sr-only">Địa chỉ lắp: </span>{b.dia_chi_lap}</span>}
                      <span className="block truncate text-[12px] text-slate-500">{[tenGd[b.buoc_id] || b.giai_doan, b.phu_trach || 'Chưa giao', ...(b.nguoi_tham_gia || []).filter((x) => x !== b.phu_trach)].filter(Boolean).join(' · ')}</span>
                    </Link>
                  </li>))}
                {!d.viec.length && <li className="py-3 text-center text-[12px] text-slate-400">Không có lịch</li>}
              </ul>
            </section>))}
        </div></>)}
    </div>
  );
}
