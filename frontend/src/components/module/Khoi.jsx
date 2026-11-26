/**
 * Khối nội dung của các trang CRM theo bản vẽ Stitch (docs/15): thẻ `the`, tiêu đề 18px bên trái, ghi chú ngắn bên phải,
 * chân khối có vạch chia (tổng cộng, liên kết). Dùng ở Tổng quan, Báo cáo, KPI, Khách hàng, Hàng hoá, Chứng từ.
 */
import clsx from 'clsx';
import { LOAI_TEP } from '../../lib/module';

export function Khoi({ tieuDe, phu, phai, chan, className, children, id }) {
  return (
    <section id={id} className={clsx('the flex flex-col p-5 sm:p-6', className)}>
      {(tieuDe || phu || phai) && (
        <div className="mb-4 flex flex-wrap items-start justify-between gap-x-4 gap-y-1">
          {tieuDe && <h2 className="flex items-center gap-2 text-lg font-semibold">{tieuDe}</h2>}
          {phu && <span className="pt-1 text-xs text-slate-500">{phu}</span>}
          {phai}
        </div>
      )}
      <div className="min-w-0 flex-1">{children}</div>
      {chan && <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-slate-100 pt-4 text-[13px] text-slate-500">{chan}</div>}
    </section>
  );
}

/** Tiêu đề khối trên chi tiết thẻ: khối làm việc chữ 17px có biểu tượng xám; mục ở cột thông tin nhãn nhỏ in hoa. */
export const TIEU_DE_KHOI = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';
export const TIEU_DE_NHO = 'nhan-nho flex items-center gap-1.5';
/** Ô biểu tượng tròn tô nhạt cạnh tiêu đề mục (điểm nhấn màu theo Stitch): mỗi mục một màu nhấn phụ. */
export const O_MAU = { xanh: 'bg-accent-50 text-accent-600', cham: 'bg-cham-500/10 text-cham-600', ngoc: 'bg-ngoc-50 text-ngoc-600', dao: 'bg-dao-50 text-dao-500' };
export function OBieuTuong({ Icon, mau = 'xanh' }) {
  return <span className={`flex size-6 shrink-0 items-center justify-center rounded-full ${O_MAU[mau]}`} aria-hidden><Icon className="size-3.5" /></span>;
}

/** Dòng xem "nhãn: giá trị" ở cột thông tin chi tiết thẻ. Không có giá trị thì không hiện dòng. */
export function DongXem({ nhan, children }) {
  if (children == null || children === '' || children === false) return null;
  return (
    <div className="flex gap-3 py-1 text-[13px]">
      <dt className="w-24 shrink-0 break-words text-slate-500">{nhan}</dt>
      <dd className="min-w-0 flex-1 break-words font-medium text-slate-900">{children}</dd>
    </div>
  );
}
/** Nút chữ đầu mục (Sửa / Xong / Hồ sơ): cao 40px trên điện thoại, 32px từ lg. */
export const NUT_CHU = 'inline-flex min-h-10 items-center rounded px-2 text-xs font-semibold text-accent-700 hover:bg-accent-50 lg:min-h-8';
/** Gọi đầu onClick của nút Sửa / Xong: ô đang gõ rời tiêu điểm để kịp lưu (onBlur) trước khi bị gỡ — máy cảm ứng có thể không tự rời ô khi chạm nút. */
export const roiO = (e) => { const o = document.activeElement; if (o && o !== e.currentTarget) o.blur(); };

/** Lớp ô đầu cột bảng theo bản vẽ: chữ nhỏ in hoa, vạch dưới. */
export const TH = 'nhan-nho border-b border-slate-200 py-2.5 font-bold';

/** Chọn nhiều loại tệp minh chứng bắt buộc (241): nhóm nút bật / tắt Ảnh · PDF · Excel · Bản vẽ · Video. gt: mảng mã; doi(mảng mới). */
export function ChonLoaiTep({ gt = [], doi, tat }) {
  return (
    <div className="flex flex-wrap gap-1.5" role="group" aria-label="Loại tệp minh chứng bắt buộc">
      {LOAI_TEP.map(([k, t]) => {
        const bat = gt.includes(k);
        return (
          <button key={k} type="button" aria-pressed={bat} disabled={tat} onClick={() => doi(bat ? gt.filter((x) => x !== k) : [...gt, k])}
            className={clsx('h-9 rounded-lg border px-3 text-[13px] font-semibold transition disabled:opacity-50',
              bat ? 'border-accent-600 bg-accent-600 text-white' : 'border-dashed border-slate-300 bg-white text-slate-600 hover:border-accent-600 hover:text-accent-700')}>{t}</button>);
      })}
    </div>
  );
}
