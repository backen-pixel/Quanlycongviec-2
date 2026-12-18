/**
 * Tab "Cần xử lý" của trang dự án (docs/36 D5, pkmax-bit chốt 17/12) — thay tab Điều khiển; là tab mở đầu tiên.
 * Một danh sách việc phải làm ngay, mỗi dòng có nút làm luôn (lib/canXuLyDuAn.js gom, hàm thuần có test):
 *   lệnh chưa nhận → Nhắc nhận lệnh · việc quá hạn / đang chặn chuyển cột → mở thẻ đúng việc · vật tư trễ (621) → mở thẻ, sang Mua hàng ·
 *   còn thiếu để qua chặng (620, chỉ nhắc) · đợt thanh toán quá hạn (286, chỉ người xem tiền) → tab Vật tư – Tiền.
 * Dưới danh sách: đề nghị đổi hạn đang chờ (duyệt tại chỗ, 415 / 450) và phát sinh đang mở (538).
 * Chỉ API đã có quyền; lỗi tải dữ liệu phụ (trục, điều kiện, tiền) thì bỏ loại đó, không chặn tab.
 */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { CheckCircle2, CircleAlert, ShoppingCart, SlidersHorizontal } from 'lucide-react';
import { homNay, ngayVN, tienVN } from '../../../lib/dinhDang';
import { canXuLy } from '../../../lib/canXuLyDuAn';
import { BaoLoi } from '../../HuyHieu';
import { NutNhac } from '../HopNhac';
import { DeNghiHanCho } from '../../module/DeNghiHan';
import { DeNghiCho, Khoi } from './KhoiDieuKhien';
import PhatSinhDangMo from './PhatSinhDangMo';
import { useLay } from './chung';

const TEN_TRE = { qua_hen: 'quá ngày hẹn về', muon: 'về muộn hơn ngày cần', chua_ve: 'quá ngày cần, chưa có ngày về' };
const NUT = 'nut nut-phu !h-8 shrink-0 !px-2.5 text-xs';

export default function TabCanXuLy({ d, mo, moThe }) {
  const hom = homNay();
  const deal = d.deal;
  const [lanDn, setLanDn] = useState(0);   // duyệt / từ chối đề nghị ngay ở đây → tải lại hai danh sách + chuông
  const truc = useLay(`/du-an/${deal.id}/truc`);
  const dkc = useLay(`/du-an/${deal.id}/dieu-kien`);
  const tien = useLay(deal.xem ? `/du-an/${deal.id}/tien` : null);
  const dk = useLay(`/du-an/${deal.id}/dieu-khien`, lanDn);
  const choToi = useLay('/han/de-nghi', lanDn).data || [];   // đề nghị chờ CHÍNH MÌNH duyệt (415); máy chủ vẫn tự kiểm quyền duyệt
  const the = new Map([deal, ...d.the].map((x) => [x.id, x]));
  const idDn = new Set((dk.data?.de_nghi || []).map((r) => r.id));
  const dnToi = choToi.filter((r) => idDn.has(r.id));
  const dnKhac = dk.data?.de_nghi?.filter((r) => !dnToi.some((x) => x.id === r.id));
  const taiDn = () => { setLanDn((x) => x + 1); window.dispatchEvent(new Event('thong-bao-moi')); };
  const ds = canXuLy(d, { truc: truc.data, dieuKien: dkc.data, tien: tien.data, hom });
  const nutMo = (x, them) => x?.mo_duoc && (
    <button type="button" onClick={() => moThe({ ...x, ...them })} className={NUT}><SlidersHorizontal className="size-3.5" aria-hidden />Mở để xử lý</button>);
  const tenThe = (x) => (x ? `${x.module} #${x.so}` : '');

  // mỗi loại → [câu chính, dòng phụ, nút]
  const dong = (r) => {
    if (r.loai === 'chua_nhan') return [<><b className="font-semibold">{r.the.cong_ty}</b> chưa nhận lệnh</>, `${r.the.tieu_de} · ${tenThe(r.the)}`,
      <><NutNhac nhoGon id={r.the.id} ten={`#${r.the.so} ${r.the.tieu_de}`} chu="Nhắc nhận lệnh" />{nutMo(r.the)}</>];
    if (r.loai === 'viec') { const x = the.get(r.viec.ban_ghi_id); return [<>Việc <b className="font-semibold">{r.viec.tieu_de}</b> {r.qua ? `quá hạn ${ngayVN(r.viec.han)}` : 'đang chặn chuyển cột'}</>,
      [r.viec.nguoi_lam || 'Chưa giao người', tenThe(x), r.qua && r.chan && 'đang chặn chuyển cột'].filter(Boolean).join(' · '), nutMo(x, { tab: 'cong_viec', viec: r.viec.id })]; }
    if (r.loai === 'vat_tu') { const y = r.vat_tu; const x = the.get(y.the); return [<>Vật tư <b className="font-semibold">{y.ten}</b> {TEN_TRE[r.tre]}</>,
      [y.ve_ngay && `về ${ngayVN(y.ve_ngay)}`, y.can_ngay && `cần ${ngayVN(y.can_ngay)}`, tenThe(x)].filter(Boolean).join(' · '),
      <><Link to={`/purchasing?tab=${y.trang_thai === 'cho_mua' ? 'yeu_cau' : 'don'}`} className={NUT}><ShoppingCart className="size-3.5" aria-hidden />Mua hàng</Link>
        {nutMo(x, { tab: x?.id === deal.id ? 'thu_mua' : null })}</>]; }
    if (r.loai === 'thieu') return [<>Còn thiếu để qua chặng: <b className="font-semibold">{r.dk.ten}</b></>,
      r.dk.muc === 'chan' ? 'Khi anh Hùng duyệt đợt 2 sẽ chặn chuyển chặng — hiện chỉ nhắc' : 'Chỉ nhắc, không chặn', null];
    return [<>Đợt thanh toán <b className="font-semibold">{r.dot.ten}</b> quá hạn {ngayVN(r.dot.han)}</>, `${tienVN(r.dot.so_tien)} · chưa thu đủ`,
      <button type="button" onClick={() => mo('tien')} className={NUT}>Xem tiền</button>];
  };

  return (
    <div className="space-y-4" data-huong-dan="dieu-khien-du-an">
      <section className="the p-4 sm:p-5" aria-label="Việc cần xử lý ngay">
        <h2 className="mb-2 flex items-baseline gap-2 text-[17px] font-semibold text-navy-900">Việc cần xử lý ngay
          <span className="so text-xs font-normal text-slate-500">{ds.length ? `${ds.length} việc` : ''}</span></h2>
        {!ds.length ? (
          <p className="flex items-center gap-2 py-4 text-[13px] text-emerald-700"><CheckCircle2 className="size-4" aria-hidden />
            Không có việc nào cần xử lý ngay trên các phần bạn xem được.</p>
        ) : (
          <ul className="divide-y divide-slate-100">
            {ds.map((r, i) => { const [chinh, phu, nut] = dong(r); return (
              <li key={i} className="flex flex-wrap items-center gap-x-3 gap-y-2 py-2.5">
                <CircleAlert className={clsx('size-4 shrink-0', r.muc === 'do' ? 'text-rose-500' : 'text-amber-500')} aria-label={r.muc === 'do' ? 'Gấp' : 'Cần xem'} />
                <div className="min-w-0 flex-1 basis-64">
                  <p className="text-[13px] leading-snug text-navy-900">{chinh}</p>
                  {phu && <p className="truncate text-xs text-slate-500">{phu}</p>}
                </div>
                <div className="flex flex-wrap justify-end gap-1.5">{nut}</div>
              </li>); })}
          </ul>)}
      </section>

      <Khoi tieuDe="Đề nghị đổi hạn đang chờ">{dk.loi ? <BaoLoi>{dk.loi}</BaoLoi> : <>
        {dnToi.length > 0 && <div className="mb-2 overflow-hidden rounded-lg border border-amber-200"><DeNghiHanCho ds={dnToi} tai={taiDn} /></div>}
        {(!dnToi.length || dnKhac?.length > 0) && <DeNghiCho ds={dnKhac} the={the} />}</>}</Khoi>

      <PhatSinhDangMo dealId={deal.id} />
    </div>
  );
}
