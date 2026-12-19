import { useMemo } from 'react';
import clsx from 'clsx';
import { ChevronDown, ChevronUp } from 'lucide-react';
import { nhomHan, tien, tienGon } from '../../lib/module';
import { ymd } from '../../lib/lich';

/** Phân hệ có tiền / khách / tỷ lệ chốt (pipeline bán hàng). Phân hệ khác: số theo việc. */
export const LA_BAN_HANG = (ma) => ma === 'crm' || ma === 'marketing';
/** Ô tìm: chữ gợi ý theo phân hệ (khách chỉ có ở CRM / Marketing). */
export const CHU_TIM = (ma) => (LA_BAN_HANG(ma) ? 'Tìm tên khách, SĐT, mã #số, tên thẻ, người phụ trách…' : 'Tìm thẻ, #số, tên thẻ, người phụ trách…');

/** Số liệu tính từ thẻ đã tải (coBo = đã qua bộ lọc trong hộp + ô tìm). */
export function useSoLieu(coBo, module, homnay) {
  return useMemo(() => {
    const loai = Object.fromEntries((module?.buoc || []).map((g) => [g.id, g.loai]));
    const dangMo = coBo.filter((b) => !b.ket_thuc_luc);
    const thang = homnay.slice(0, 7);
    // shortcut: "chốt tháng này" tính theo ngày thẻ kết thúc — chưa có ngày chốt riêng; đổi khi có cột đó
    const ketThang = coBo.filter((b) => b.ket_thuc_luc && ymd(new Date(b.ket_thuc_luc)).startsWith(thang));
    const chot = ketThang.filter((b) => loai[b.buoc_id] === 'thang');
    const tong = (x) => x.reduce((a, b) => a + Number(b.gia_tri || 0), 0);
    return {
      mo: dangMo.length, moi: coBo.filter((b) => ymd(new Date(b.tao_luc)) === homnay).length,
      chuaGiao: dangMo.filter((b) => !b.phu_trach_id).length,
      quaHan: dangMo.filter((b) => nhomHan(b.han_chot, b.han_gio) === 'qua_han').length, denHan: dangMo.filter((b) => nhomHan(b.han_chot, b.han_gio) === 'hom_nay').length,
      cho: dangMo.filter((b) => b.tin_chua_doc > 0).length,
      giaTri: tong(dangMo), chuaGia: dangMo.filter((b) => b.gia_tri == null).length,
      chot: tong(chot), soChot: chot.length, tyLe: ketThang.length ? Math.round((chot.length * 100) / ketThang.length) : null,
      xongThang: ketThang.length,
    };
  }, [coBo, module, homnay]);
}

/** Các ô của dải số liệu theo phân hệ. `bam` = hành động bấm để lọc nhanh. */
export function oSoLieu({ ma, s, coKenh, coTien, setLoc, locKhachCho }) {
  const mo = { nhan: 'Thẻ đang mở', so: s.mo, ghiChu: s.moi ? `+${s.moi} thẻ mới hôm nay` : 'chưa có thẻ mới hôm nay', mauGhi: s.moi && 'text-emerald-600', bam: () => setLoc('tat_ca') };
  const chuaGiao = { nhan: 'Chưa giao', so: s.chuaGiao, mau: s.chuaGiao && 'text-amber-500', ghiChu: 'cần chia người phụ trách', bam: () => setLoc('chua_giao') };
  const quaHan = { nhan: 'Quá hạn', so: s.quaHan, mau: s.quaHan && 'text-rose-600', ghiChu: `${s.denHan} thẻ đến hạn hôm nay`, bam: () => setLoc('qua_han') };
  if (LA_BAN_HANG(ma)) return [mo, chuaGiao, quaHan,
    ...(coKenh ? [{ nhan: 'Khách đang chờ', so: s.cho, ghiChu: 'khách nhắn chưa trả lời', bam: locKhachCho }] : []),
    ...(coTien ? [
      { nhan: 'Giá trị đang theo', so: `${tienGon(s.giaTri)} đ`, tieuDe: tien(s.giaTri), ghiChu: `${s.chuaGia} thẻ chưa định giá` },
      { nhan: 'Đã chốt tháng này', so: `${tienGon(s.chot)} đ`, tieuDe: tien(s.chot), mau: 'text-emerald-600',
        ghiChu: `${s.soChot} thẻ${s.tyLe != null ? ` · tỷ lệ chốt ${s.tyLe}%` : ''}` }] : [])];
  const xong = { nhan: 'Xong tháng này', so: s.xongThang, mau: s.xongThang && 'text-emerald-600', ghiChu: 'thẻ kết thúc trong tháng' };
  if (ma === 'san_xuat' || ma === 'ldvc') return [{ ...mo, nhan: ma === 'ldvc' ? 'Việc đang mở' : 'Lệnh đang mở' },
    { ...chuaGiao, nhan: 'Chưa nhận', ghiChu: 'chưa có người phụ trách' }, quaHan, xong];
  return [mo, quaHan, xong];
}

/** Dải số liệu trên Kanban / Danh sách / Hoạt động: mỗi ô nhãn + số + ghi chú; ô có `bam` thì bấm để lọc nhanh. Thu gọn còn một dòng. */
export default function DaiSoLieu({ o, gon, doiGon }) {
  if (gon) return (
    <div className="the mb-4 flex items-center gap-x-4 gap-y-1 overflow-x-auto px-4 py-2.5 text-[13px] text-slate-500 max-md:flex-wrap">
      {o.map((x) => <span key={x.nhan} className="shrink-0 whitespace-nowrap">{x.nhan} <b className={clsx('so text-slate-900', x.mau)}>{x.so}</b></span>)}
      <button type="button" onClick={doiGon} className="ml-auto flex shrink-0 items-center gap-1 text-[12px] font-semibold text-slate-500 hover:text-accent-700" aria-expanded={false}>
        Mở rộng<ChevronDown className="size-3.5" aria-hidden /></button>
    </div>
  );
  return (
    // dưới xl: chừa hàng trên cho nút Thu gọn (pt-8) thay vì chừa pr-14 ở MỌI ô — ô hẹp trên điện thoại bị cắt nhãn ("THẺ ĐANG…")
    <section className="the relative mb-4 px-2 pb-3 pt-8 xl:py-3 xl:pr-24" aria-label="Số liệu các thẻ đang lọc">
      <button type="button" onClick={doiGon} className="cham-rong absolute right-3 top-2 flex items-center gap-1 text-[12px] font-semibold text-slate-400 hover:text-accent-700" aria-expanded>
        Thu gọn<ChevronUp className="size-3.5" aria-hidden /></button>
      <div className="grid grid-cols-2 sm:grid-cols-3 xl:flex xl:divide-x xl:divide-slate-100">
        {o.map((x) => {
          const Vo = x.bam ? 'button' : 'div';
          return (
            <Vo key={x.nhan} {...(x.bam && { type: 'button', onClick: x.bam, title: `Lọc: ${x.nhan.toLowerCase()}` })}
              className={clsx('min-w-0 flex-1 rounded-lg px-4 py-2 text-left', x.bam && 'transition hover:bg-slate-50')}>
              <p className="nhan-nho line-clamp-2 xl:truncate" title={x.nhan}>{x.nhan}</p>
              <p className={clsx('so mt-1.5 truncate text-[22px] font-bold leading-7 text-slate-900', x.mau)} title={x.tieuDe}>{x.so}</p>
              <p className={clsx('mt-1 truncate text-[12px] text-slate-500', x.mauGhi)}>{x.ghiChu}</p>
            </Vo>
          );
        })}
      </div>
    </section>
  );
}
