import { GitMerge } from 'lucide-react';

/**
 * K13 (soát vòng 1): sau 409 + "Tải lại", bản nháp được GỘP vào bản mới của máy chủ (lib/gopBanNhap.js).
 * Dải này nói rõ: ô nào người khác vừa đổi (đã lấy theo máy chủ), ô nào trùng với ô bạn sửa (mặc định theo máy chủ, bạn chọn lại được).
 * `gop` = { xungDot: [{khoa, toi, mayChu}], nguoiKhacDoi: [khoa] }; `ten(khoa)` tên hiển thị; `hien(giaTri)` chữ của một giá trị;
 * `chonCuaToi(khoa)` đặt lại ô đó theo giá trị của bạn.
 */
export default function DaiGop({ gop, ten, hien, chonCuaToi }) {
  if (!gop) return null;
  const { xungDot, nguoiKhacDoi } = gop;
  return (
    <div role="status" className="space-y-2 rounded border border-amber-300 bg-amber-50 px-4 py-3 text-[13px] text-amber-900">
      <div className="flex items-start gap-2">
        <GitMerge className="mt-0.5 size-4 shrink-0" aria-hidden />
        <div className="min-w-0 flex-1">
          <b>Đã tải bản mới và gộp với phần bạn đã sửa.</b> Thay đổi của bạn chưa lưu — xem lại rồi bấm lưu.
          {nguoiKhacDoi.length > 0
            ? <span className="mt-1 block">Người khác vừa đổi {nguoiKhacDoi.length} ô bạn không sửa (đã lấy theo bản mới): {nguoiKhacDoi.map(ten).join(', ')}.</span>
            : <span className="mt-1 block">Người khác không đổi ô nào ngoài những ô bạn đang sửa.</span>}
        </div>
      </div>
      {xungDot.length > 0 && (
        <div>
          <p className="font-semibold">{xungDot.length} ô trùng với ô bạn sửa — đang giữ giá trị của người kia, chọn lại nếu cần:</p>
          <ul className="mt-1 space-y-1">
            {xungDot.map((x) => (
              <li key={x.khoa} className="flex flex-wrap items-center gap-x-3 gap-y-1">
                <span className="min-w-0 flex-1"><b>{ten(x.khoa)}</b>: bạn muốn <b>{hien(x.toi)}</b>, người kia đã đổi thành <b>{hien(x.mayChu)}</b>.</span>
                <button type="button" onClick={() => chonCuaToi(x.khoa)} className="nut nut-phu !h-8 !px-3">Dùng của tôi</button>
              </li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}
