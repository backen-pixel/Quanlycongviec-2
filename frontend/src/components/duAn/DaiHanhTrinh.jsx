/**
 * A1 — Dải hành trình của trang Tổng quan dự án, trình bày theo 10 chặng của TRỤC CHÍNH (610, docs/36):
 *   1 Cọc · 2 Thiết kế · 3 Đàm phán · 4 Hợp đồng · 5 Chốt bản vẽ · 6 Sản xuất · 7 Chờ giao · 8 Đang lắp · 9 Chờ thu tiền · 10 Hoàn thành.
 * Chặng 1–4 là deal CRM CHƯA vào danh sách dự án: số lấy từ `truoc` (dem_chang_truc), bấm thì mở bảng Deal của CRM.
 * Chặng 5–10 là bảy chặng của ds_du_an (287): bấm = lọc danh sách bên dưới (bấm lại để bỏ). Chặng 5 = "chờ bàn giao" + deal ở cột gắn cờ Chốt bản vẽ.
 * Chặng 6 giữ hai ô (chờ xưởng nhận, đang sản xuất) để không mất bộ lọc cũ. Chặng cuối chỉ đếm dự án xong trong tháng này.
 * `truoc` null (CSDL chưa áp 610, hoặc lỗi tải) → chặng 1–4 ghi "—", không bịa số 0. Điện thoại: cuộn ngang trong khung.
 */
import { Fragment } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { ChevronRight, Ruler } from 'lucide-react';
import { TEN_PHAN } from '../../lib/duAn';
import { ICON_PHAN, MAU_PHAN } from './DangO';

// [phần, tên nhóm, [ô]] — ô: { n: số chặng, ten, ma: mã chặng của ds_du_an (lọc được) | truoc: mã chặng trước bàn giao, cong: cộng thêm số của chặng trước }
const NHOM = [
  ['crm', 'CRM · lời hứa', [{ n: 1, ten: 'Cọc', truoc: 'coc' }]],
  ['du_an', 'Dự án · trước xưởng', [{ n: 2, ten: 'Thiết kế', truoc: 'thiet_ke' }, { n: 3, ten: 'Đàm phán', truoc: 'dam_phan' }, { n: 4, ten: 'Hợp đồng', truoc: 'hop_dong' },
    { n: 5, ten: 'Chốt bản vẽ', ma: 'cho_ban_giao', cong: 'chot_ban_ve' }]],
  ['san_xuat', TEN_PHAN.san_xuat, [{ n: 6, ten: 'Chờ xưởng nhận', ma: 'cho_xuong_nhan' }, { n: 6, ten: 'Đang sản xuất', ma: 'san_xuat' }, { n: 7, ten: 'Chờ giao', ma: 'cho_giao' }]],
  ['ldvc', TEN_PHAN.ldvc, [{ n: 8, ten: 'Đang lắp', ma: 'giao_lap' }]],
  ['ke_toan', TEN_PHAN.ke_toan, [{ n: 9, ten: 'Chờ thu tiền', ma: 'cho_thu_tien' }]],
  ['xong', TEN_PHAN.xong, [{ n: 10, ten: 'Hoàn thành tháng này', ma: 'xong' }]],
];
const MAU = { ...MAU_PHAN, du_an: ['bg-teal-50 text-teal-700 ring-teal-200', '', 'text-teal-700'] };
const ICON = { ...ICON_PHAN, du_an: Ruler };
const O = 'block h-full w-full min-w-28 rounded-lg bg-white px-3 py-2 text-left transition';

function SoO({ n, ten, so, tre }) {
  return (<>
    <span className="block whitespace-nowrap text-[11px] font-semibold uppercase tracking-wide text-slate-500">{n} · {ten}</span>
    <span className="mt-0.5 flex items-baseline gap-1.5 whitespace-nowrap">
      <span className={clsx('so text-xl font-semibold', so ? 'text-navy-900' : 'text-slate-300')}>{so ?? '—'}</span>
      {tre > 0 && <span className="so text-xs font-semibold text-rose-700">{tre} trễ</span>}</span>
  </>);
}

export default function DaiHanhTrinh({ dem, truoc, chon, onChon }) {
  return (
    <nav aria-label="Hành trình dự án theo trục chính" className="the mb-4 overflow-x-auto p-3">
      <ol className="flex min-w-max items-stretch gap-2">
        {NHOM.map(([phan, tenNhom, o], i) => {
          const Icon = ICON[phan];
          return (
            <Fragment key={phan}>
              {i > 0 && <li aria-hidden className="flex items-center text-slate-300"><ChevronRight className="size-5" /></li>}
              {/* nhãn nhóm một dòng + khung giãn hết chiều cao: các nhóm luôn thẳng hàng dù tên nhóm dài ngắn khác nhau */}
              <li className="flex flex-1 flex-col" style={{ flexGrow: o.length }}>
                <p className={clsx('mb-1 flex items-center gap-1.5 whitespace-nowrap px-1 text-[11px] font-bold uppercase tracking-wide', MAU[phan][2])}>
                  <Icon className="size-3.5 shrink-0" aria-hidden />{tenNhom}</p>
                <ol className={clsx('flex flex-1 items-stretch gap-1 rounded-xl p-1 ring-1', MAU[phan][0].replace(/text-\S+/, ''))}>
                  {o.map((c) => {
                    if (c.truoc) {   // deal CRM chưa vào danh sách dự án: không lọc được ở đây → mở bảng Deal
                      const d = truoc?.[c.truoc];
                      return (
                        <li key={c.truoc} className="flex-1">
                          <Link to="/modules/crm?pipeline=deal" title={`${c.ten}: deal CRM chưa bàn giao xưởng — mở bảng Deal`} className={clsx(O, 'hover:bg-white/60')}>
                            <SoO n={c.n} ten={c.ten} so={truoc ? d?.so || 0 : null} tre={d?.tre} /></Link>
                        </li>);
                    }
                    const d = dem[c.ma]; const them = c.cong ? truoc?.[c.cong] : null;
                    return (
                      <li key={c.ma} className="flex-1">
                        <button type="button" aria-pressed={chon === c.ma} onClick={() => onChon(chon === c.ma ? '' : c.ma)} title={`Chỉ xem dự án ở chặng ${c.ten}`}
                          className={clsx(O, chon === c.ma ? 'ring-2 ring-accent-600' : 'hover:bg-white/60')}>
                          <SoO n={c.n} ten={c.ten} so={d.so + (them?.so || 0)} tre={d.tre + (them?.tre || 0)} /></button>
                      </li>);
                  })}
                </ol>
              </li>
            </Fragment>);
        })}
      </ol>
    </nav>
  );
}
