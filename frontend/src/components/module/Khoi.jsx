/**
 * Khối nội dung của các trang CRM theo bản vẽ Stitch (docs/15): thẻ `the`, tiêu đề 18px bên trái, ghi chú ngắn bên phải,
 * chân khối có vạch chia (tổng cộng, liên kết). Dùng ở Tổng quan, Báo cáo, KPI, Khách hàng, Hàng hoá, Chứng từ.
 */
import clsx from 'clsx';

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

/** Tiêu đề khối trên chi tiết thẻ (bản vẽ 02): cột trái chữ 17px có biểu tượng xám; cột phải nhãn nhỏ in hoa. */
export const TIEU_DE_KHOI = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';
export const TIEU_DE_NHO = 'nhan-nho flex items-center gap-1.5';

/** Lớp ô đầu cột bảng theo bản vẽ: chữ nhỏ in hoa, vạch dưới. */
export const TH = 'nhan-nho border-b border-slate-200 py-2.5 font-bold';
