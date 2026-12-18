import { LogOut, RotateCcw, ServerCrash } from 'lucide-react';

/**
 * K3 / K13: mở app mà máy chủ tạm không đọc được quyền (503) hoặc mất mạng. Phiên vẫn giữ nguyên:
 * báo rõ + nút "Thử lại"; "Đăng xuất" chỉ khi người dùng tự chọn.
 */
export default function LoiTaiPhien({ loi, thuLai, dangXuat }) {
  return (
    <div role="alert" className="flex h-full flex-col items-center justify-center gap-4 p-6 text-center">
      <span className="grid size-12 place-items-center rounded-2xl bg-amber-50 text-amber-600"><ServerCrash className="size-6" aria-hidden /></span>
      <p className="max-w-sm text-[15px] font-semibold text-slate-800">{loi}</p>
      <p className="max-w-sm text-[13px] text-slate-500">Bạn vẫn đang đăng nhập. Nếu lỗi kéo dài, báo quản trị hệ thống.</p>
      <div className="flex flex-wrap justify-center gap-2">
        <button autoFocus onClick={thuLai} className="nut nut-chinh"><RotateCcw className="size-4" aria-hidden />Thử lại</button>
        {dangXuat && <button onClick={dangXuat} className="nut nut-phu"><LogOut className="size-4" aria-hidden />Đăng xuất</button>}
      </div>
    </div>
  );
}
