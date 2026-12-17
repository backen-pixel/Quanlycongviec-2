/**
 * Bảng "Vật tư của đơn" ở tab Vật tư (docs/36 D5, 17/12): MỘT bảng mọi yêu cầu vật tư của các thẻ mình xem đủ — cả mua sớm trên deal —
 * từ luoi_truc_du_an (609): trạng thái, ngày hẹn về, ngày cần, trễ (lib/trucChinh.js vatTuTre). Trễ xếp trước, đã về xếp cuối.
 * Mỗi dòng: Mua hàng (yêu cầu chờ mua / đơn mua) · Mở để xử lý (ngăn thẻ; deal mở tab Thu mua). Đầu bảng: Yêu cầu vật tư (thẻ Sản xuất đang mở).
 * Yêu cầu đã huỷ, mã đơn mua, ghi chú: ở "Chi tiết theo thẻ" bên dưới (TabVatTu). Lỗi tải → câu trung tính.
 */
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { PackagePlus, ShoppingCart, SlidersHorizontal } from 'lucide-react';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { vatTuTre } from '../../../lib/trucChinh';
import { Nhan } from '../../HuyHieu';
import { TRONG, useLay } from './chung';

const TT = { cho_mua: ['Chờ mua', 'vang'], da_dat: ['Đã đặt', 'lam'], da_ve: ['Đã về', 'xanh'], tam_dung: ['Tạm dừng', 'do'] };
const TEN_TRE = { qua_hen: 'Quá ngày hẹn về', muon: 'Về muộn hơn ngày cần', chua_ve: 'Quá ngày cần, chưa có ngày về' };
const CAN_THEO = { xuong_xong: 'xưởng xong', ngay_lap: 'ngày lắp' };
const NUT = 'nut nut-phu !h-8 shrink-0 !px-2.5 text-xs';

export default function VatTuDon({ d, moThe }) {
  const hom = homNay();
  const truc = useLay(`/du-an/${d.deal.id}/truc`);
  const the = new Map([d.deal, ...d.the].map((x) => [x.id, x]));
  const sx = d.the.find((x) => x.module_ma === 'san_xuat' && !x.ket_thuc_luc && x.mo_duoc);
  const hang = (y) => (vatTuTre(y, hom) ? 0 : y.trang_thai === 'da_ve' ? 2 : 1);
  const ds = (truc.data?.vat_tu || []).map((y) => ({ ...y, tre: vatTuTre(y, hom) })).sort((a, b) => hang(a) - hang(b) || (a.can_ngay || '9').localeCompare(b.can_ngay || '9'));
  const soTre = ds.filter((y) => y.tre).length;
  return (
    <section className="the p-4 sm:p-5" aria-label="Vật tư của đơn" data-huong-dan="vat-tu-cua-don">
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <p className="so flex-1 text-[13px] text-slate-600">{truc.data && (ds.length
          ? <>{ds.length} vật tư · {ds.filter((y) => y.trang_thai === 'da_ve').length} đã về{soTre > 0 && <span className="font-semibold text-rose-600"> · {soTre} trễ</span>}</> : '')}</p>
        {sx && moThe && <button type="button" onClick={() => moThe({ ...sx, bam: 'yeu-cau-vat-tu', toi: 'khoi-vat-tu' })} className="nut nut-phu !h-9 text-[13px]">
          <PackagePlus className="size-4" aria-hidden />Yêu cầu vật tư</button>}
      </div>
      {truc.loi ? <p className={TRONG}>Chưa xem được vật tư của đơn này.</p>
        : !truc.data ? <div className="h-24 animate-pulse rounded-xl bg-slate-100" />
          : !ds.length ? <p className="py-4 text-[13px] text-slate-500">Chưa có yêu cầu vật tư nào trên các thẻ bạn xem được.</p> : (
            <div className="overflow-x-auto">
              <table className="w-full min-w-[46rem] text-[13px]">
                <thead className="bg-slate-50 text-left text-xs text-slate-500">
                  <tr>{['Vật tư', 'Số lượng', 'Thẻ', 'Trạng thái', 'Hẹn về', 'Cần', ''].map((t, i) => <th key={i} className={clsx('px-3 py-2 font-semibold', i === 1 && 'text-right')}>{t}</th>)}</tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {ds.map((y) => { const x = the.get(y.the); const [tt, mau] = TT[y.trang_thai] || [y.trang_thai, 'xam']; return (
                    <tr key={y.id} className={clsx(y.tre && 'bg-rose-50/50')}>
                      <td className="px-3 py-2"><span className="font-medium text-navy-900">{y.ten}</span>
                        {y.tre && <span className="block text-xs font-semibold text-rose-600">{TEN_TRE[y.tre]}</span>}</td>
                      <td className="so px-3 py-2 text-right">{Number(y.so_luong).toLocaleString('vi-VN')} {y.don_vi}</td>
                      <td className="px-3 py-2 text-slate-600">{x ? `${x.module} #${x.so}` : '—'}</td>
                      <td className="px-3 py-2"><Nhan mau={mau}>{tt}</Nhan></td>
                      <td className="so px-3 py-2">{y.ve_ngay ? ngayVN(y.ve_ngay) : <span className="text-slate-400">—</span>}</td>
                      <td className="so px-3 py-2">{y.can_ngay ? <>{ngayVN(y.can_ngay)}{CAN_THEO[y.can_theo] && <span className="block text-[11px] text-slate-500">theo {CAN_THEO[y.can_theo]}</span>}</> : <span className="text-slate-400">—</span>}</td>
                      <td className="px-3 py-2"><div className="flex justify-end gap-1.5">
                        <Link to={`/purchasing?tab=${y.trang_thai === 'cho_mua' ? 'yeu_cau' : 'don'}`} className={NUT}><ShoppingCart className="size-3.5" aria-hidden />Mua hàng</Link>
                        {x?.mo_duoc && moThe && <button type="button" onClick={() => moThe({ ...x, tab: x.id === d.deal.id ? 'thu_mua' : null })} className={NUT}><SlidersHorizontal className="size-3.5" aria-hidden />Mở để xử lý</button>}
                      </div></td>
                    </tr>); })}
                </tbody>
              </table>
            </div>)}
    </section>
  );
}
