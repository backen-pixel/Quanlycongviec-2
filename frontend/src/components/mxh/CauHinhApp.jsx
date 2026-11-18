/**
 * Thông tin để khai trong Meta app / Zalo app (GET /ket-noi/cau-hinh): URL webhook, URL quay về, tên miền — kèm nút chép,
 * và biến môi trường nào máy chủ đã đặt. Tên từng ô ghi đúng như trên trang Meta / Zalo (tiếng Anh) để dán cho khớp.
 * Chưa đặt đủ biến thì mở sẵn; đủ rồi thì thu gọn.
 */
import { useEffect, useState } from 'react';
import { CheckCircle2, CircleAlert, Wrench } from 'lucide-react';
import api from '../../lib/api';
import NutChep from '../NutChep';

const O = {
  facebook: (d) => [
    ['Webhooks › Callback URL', 'Messenger › Webhooks: Meta gọi vào đây khi khách nhắn Trang', d.webhook],
    ['Facebook Login for Business › Valid OAuth Redirect URIs', 'Đăng nhập Facebook xong quay về đây', d.callback],
    ['App settings › Basic › App domains', '', d.ten_mien],
  ],
  zalo: (d) => [
    ['Webhook › Webhook URL', 'Zalo gọi vào đây khi khách nhắn OA', d.webhook],
    ['Official Account › Callback URL', 'Chủ OA cho phép xong quay về đây', d.callback],
    ['Domain verification › Domain', 'Xác thực tên miền trên Zalo for Developers', d.ten_mien],
  ],
};
const GHI_CHU = {
  facebook: 'Webhooks › Verify token: chuỗi tự đặt, giống hệt biến FB_VERIFY_TOKEN. Tick các trường messages, messaging_postbacks, message_echoes.',
  zalo: 'OA Secret Key nhập ở bước nối OA bên dưới (mỗi OA một khoá), không đặt trong biến môi trường.',
};

export default function CauHinhApp({ kenh }) {
  const [d, setD] = useState(null);
  useEffect(() => { api.get('/ket-noi/cau-hinh').then((r) => setD(r.data[kenh])).catch(() => setD(false)); }, [kenh]);
  if (!d) return null;
  const thieu = Object.entries(d.bien).filter(([k, co]) => !co && k !== 'FB_LOGIN_CONFIG_ID');   // config ID tuỳ chọn
  return (
    <details open={thieu.length > 0} className="rounded-lg border border-slate-200 bg-slate-50/60 p-4 text-[13px]">
      <summary className="flex cursor-pointer items-center gap-2 font-semibold">
        <Wrench className="size-4 text-accent-600" aria-hidden />Cấu hình app {kenh === 'zalo' ? 'Zalo' : 'Meta'}
        {thieu.length ? <span className="text-[#92400e]">— máy chủ còn thiếu {thieu.length} biến</span> : <span className="font-normal text-slate-500">— đã đủ biến</span>}
      </summary>
      <div className="mt-3 space-y-3">
        {O[kenh](d).map(([ten, moTa, gt]) => (
          <div key={ten}>
            <div className="font-semibold text-navy-800">{ten}</div>
            {moTa && <div className="text-xs text-slate-500">{moTa}</div>}
            <div className="mt-1 flex gap-2">
              <code className="flex h-9 min-w-0 flex-1 items-center overflow-x-auto whitespace-nowrap rounded-lg bg-white px-3 text-[12.5px] ring-1 ring-slate-200">{gt || '(chưa đặt APP_URL)'}</code>
              {gt && <NutChep chu={gt} />}
            </div>
          </div>
        ))}
        <p className="text-xs text-slate-500">{GHI_CHU[kenh]}</p>
        <div>
          <div className="mb-1 font-semibold text-navy-800">Biến môi trường trên máy chủ</div>
          <ul className="flex flex-wrap gap-1.5">
            {Object.entries(d.bien).map(([k, co]) => (
              <li key={k} className={co ? 'flex items-center gap-1 rounded-full bg-[#ecfdf5] px-2.5 py-1 text-xs font-semibold text-[#065f46]' : 'flex items-center gap-1 rounded-full bg-[#fffbeb] px-2.5 py-1 text-xs font-semibold text-[#92400e]'}>
                {co ? <CheckCircle2 className="size-3.5" aria-hidden /> : <CircleAlert className="size-3.5" aria-hidden />}{k}
                <span className="sr-only">{co ? 'đã đặt' : 'chưa đặt'}</span>{k === 'FB_LOGIN_CONFIG_ID' && !co && <span className="font-normal">(cần khi app loại Business)</span>}
              </li>))}
          </ul>
        </div>
      </div>
    </details>
  );
}
