/**
 * Thông tin để khai trong Meta app / Zalo app (GET /ket-noi/cau-hinh): URL webhook, URL quay về, tên miền — kèm nút chép,
 * và biến môi trường nào máy chủ đã đặt. Tên từng ô ghi đúng như trên trang Meta / Zalo (tiếng Anh) để dán cho khớp.
 * Chưa đặt đủ biến thì mở sẵn; đủ rồi thì thu gọn.
 */
import { useEffect, useState } from 'react';
import { BookOpen, CheckCircle2, CircleAlert, KeyRound, Loader2, Wrench } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { BaoLoi, HopThoai } from '../HuyHieu';
import NutChep from '../NutChep';

const LENH_KHOA = `node -e "console.log(require('crypto').randomBytes(32).toString('base64'))"`;
const Chep = ({ gt }) => (
  <span className="mt-1 flex gap-2"><code className="flex h-9 min-w-0 flex-1 items-center overflow-x-auto whitespace-nowrap rounded-lg bg-slate-100 px-3 text-[12px]">{gt}</code><NutChep chu={gt} /></span>
);
// Từng bước làm trong Meta / Zalo + Render; giá trị cần dán lấy từ máy chủ (d) để khỏi gõ sai
const BUOC = {
  facebook: (d) => [
    ['Tạo app', <>Vào <b>developers.facebook.com › My Apps › Create App</b>, chọn loại <b>Business</b>, gắn với Business Portfolio của doanh nghiệp.</>],
    ['Lấy App ID, App Secret', <>Mở <b>App settings › Basic</b>: chép <b>App ID</b> và <b>App Secret</b> (bấm Show). Ô <b>App domains</b> dán:<Chep gt={d.ten_mien} />
      Ô <b>Privacy Policy URL</b>:<Chep gt={d.chinh_sach} />Ô <b>User data deletion</b> chọn <b>Data deletion callback URL</b> và dán:<Chep gt={d.xoa_callback} />
      Meta gửi yêu cầu có chữ ký về đây; QLCV2 kiểm bằng <code>FB_APP_SECRET</code> rồi trả mã xác nhận và trang trạng thái. (Cách khác: chọn Data deletion instructions URL và dán <code>{d.xoa_du_lieu}</code>.)
      Hai trang này lấy tên đơn vị và email liên hệ từ biến <code>DON_VI_VAN_HANH</code>, <code>EMAIL_LIEN_HE</code> của dịch vụ web <b>qlcv2</b> trên Render — đặt trước khi gửi duyệt.</>],
    ['Facebook Login for Business', <>Thêm sản phẩm <b>Facebook Login for Business</b>. Ở <b>Settings › Valid OAuth Redirect URIs</b> dán:<Chep gt={d.callback} />
      Ở <b>Configurations › Create configuration</b>: chọn <b>User access token</b>, tick quyền <code>pages_show_list</code>, <code>pages_messaging</code>, <code>pages_manage_metadata</code>, <code>pages_read_engagement</code>, rồi chép <b>Configuration ID</b>.</>],
    ['Nhập khoá app', <>Ở ô <b>Khoá app của hệ sinh thái</b> trong khung này (quản trị hệ sinh thái thấy), nhập <b>App ID</b>, <b>App Secret</b>, <b>Configuration ID</b> rồi bấm <b>Lưu khoá</b> —
      QLCV2 hỏi Meta để kiểm khoá đúng rồi mới lưu (mã hoá), và tự sinh <b>Verify token</b> cho bước 5.
      Máy chủ chỉ cần sẵn <code>KHOA_TOKEN_KENH</code> (Render › <b>qlcv2-api</b> › Environment, tạo bằng lệnh dưới, <b>giữ cố định</b>):<Chep gt={LENH_KHOA} /></>],
    ['Đăng ký webhook', <>Thêm sản phẩm <b>Messenger</b> › <b>Webhooks</b>. Ô <b>Callback URL</b> dán:<Chep gt={d.webhook} />
      Ô <b>Verify token</b> dán chuỗi hiện dưới nút <b>Lưu khoá</b> ở bước 4. Gói Free của Render có thể đang ngủ: mở trước <a className="font-semibold text-accent-700 underline" href={d.webhook.replace(/\/api\/webhooks\/.*$/, '/api/suc-khoe')} target="_blank" rel="noreferrer">địa chỉ này</a> cho máy chủ thức rồi mới bấm <b>Verify and save</b>.
      Sau đó tick các trường <code>messages</code>, <code>messaging_postbacks</code>, <code>message_echoes</code>.</>],
    ['Nối Trang', <>Bấm <b>Kết nối bằng Facebook</b> bên dưới, đăng nhập tài khoản quản trị Trang, tick các Trang rồi bấm <b>Nối</b>. Hệ thống tự đăng ký Trang vào webhook.</>],
    ['Thử', <>Dùng tài khoản Facebook khác nhắn vào Trang: tin hiện ở <b>Nhắn tin</b> và thành thẻ lead trong Marketing.</>],
  ],
  zalo: (d) => [
    ['Tạo ứng dụng', <>Vào <b>developers.zalo.me</b>, tạo ứng dụng và liên kết với <b>Zalo Official Account</b> (OA phải đã xác thực).</>],
    ['Xác thực tên miền', <>Mục <b>Domain verification</b>, nhập tên miền:<Chep gt={d.ten_mien} />
      Chọn cách <b>thẻ meta</b>, chép nguyên thẻ <code>&lt;meta ...&gt;</code> Zalo cấp, dán vào biến <code>ZALO_META</code> của dịch vụ web <b>qlcv2</b> (Static Site, không phải qlcv2-api) › <b>Environment</b>,
      bấm <b>Save, rebuild, and deploy</b>. Deploy xong, ô <code>ZALO_META</code> ở khung này chuyển xanh — quay lại Zalo bấm <b>Xác thực</b>.</>],
    ['Callback URL', <>Mục <b>Official Account › Callback URL</b> dán:<Chep gt={d.callback} /></>],
    ['Điền biến trên Render', <>Render › dịch vụ <b>qlcv2-api</b> › <b>Environment</b>: điền <code>ZALO_APP_ID</code>, <code>ZALO_APP_SECRET</code> (trang Thông tin ứng dụng) và <code>KHOA_TOKEN_KENH</code> nếu chưa có:<Chep gt={LENH_KHOA} />
      Bấm <b>Save, rebuild, and deploy</b>.</>],
    ['Đăng ký webhook', <>Mục <b>Webhook › Webhook URL</b> dán:<Chep gt={d.webhook} />Bật các sự kiện tin nhắn <code>user_send_*</code> (khách gửi) và <code>oa_send_*</code> (OA gửi). Chép <b>OA Secret Key</b> ở cùng trang cho bước sau.</>],
    ['Nối OA', <>Bấm <b>Kết nối Zalo OA</b> bên dưới, cho phép ứng dụng, rồi dán <b>OA Secret Key</b> và bấm <b>Nối OA</b>.</>],
    ['Thử', <>Nhắn vào OA từ một tài khoản Zalo khác: tin hiện ở <b>Nhắn tin</b>. Zalo chỉ cho trả lời trong 7 ngày kể từ tin cuối của khách.</>],
  ],
};
const LUU_Y = {
  facebook: 'App chưa duyệt (Development): chỉ người có vai trò trong app (Admin, Developer, Tester) nối Trang và nhắn thử được. Để khách thật nhắn vào và công ty khác tự nối: chuyển app sang Live, qua Business Verification và App Review (Advanced Access cho 4 quyền ở bước 3) — thường 2–4 tuần.',
  zalo: 'Nhắn chủ động cho khách ngoài 7 ngày phải dùng ZNS (mẫu được Zalo duyệt, trả phí từng tin) — chưa có trong QLCV2.',
};

function HuongDan({ kenh, d, dong }) {
  useEffect(() => {
    const esc = (e) => e.key === 'Escape' && dong();
    window.addEventListener('keydown', esc);
    return () => window.removeEventListener('keydown', esc);
  }, [dong]);
  return (
    <HopThoai tieuDe={kenh === 'zalo' ? 'Hướng dẫn kết nối Zalo OA' : 'Hướng dẫn kết nối Facebook'} rong="max-w-2xl" dong={dong}
      moTa="Làm một lần cho cả hệ thống (quản trị kỹ thuật). Sau đó mỗi công ty chỉ cần bấm nút kết nối."
      chan={<button type="button" onClick={dong} className="nut nut-chinh">Đã hiểu</button>}>
      <ol className="space-y-4 text-[13px]">
        {BUOC[kenh](d).map(([ten, nd], i) => (
          <li key={ten} className="flex gap-3">
            <span className="flex size-6 shrink-0 items-center justify-center rounded-full bg-accent-600 text-xs font-bold text-white">{i + 1}</span>
            <div className="min-w-0 flex-1"><div className="font-semibold text-navy-800">{ten}</div><div className="mt-0.5 leading-relaxed text-slate-600">{nd}</div></div>
          </li>
        ))}
      </ol>
      <p className="mt-5 rounded-lg bg-[#fffbeb] px-3 py-2 text-xs text-[#92400e]">{LUU_Y[kenh]}</p>
    </HopThoai>
  );
}

const O = {
  facebook: (d) => [
    ['Webhooks › Callback URL', d.webhook],
    ['Facebook Login for Business › Valid OAuth Redirect URIs', d.callback],
    ['App settings › Basic › App domains', d.ten_mien],
    ['App settings › Basic › Privacy Policy URL', d.chinh_sach],
    ['App settings › Basic › User data deletion › Data deletion callback URL', d.xoa_callback],
    ['Data deletion instructions URL (cách khác)', d.xoa_du_lieu],
  ],
  zalo: (d) => [
    ['Webhook › Webhook URL', d.webhook],
    ['Official Account › Callback URL', d.callback],
    ['Domain verification › Domain', d.ten_mien],
  ],
};

/**
 * Khoá app Facebook của hệ sinh thái (036): chỉ quản trị HST thấy (API trả 403 với người khác → ẩn).
 * App Secret không bao giờ hiện lại: để trống = giữ khoá đã lưu. Lưu xong máy chủ dùng khoá này thay biến môi trường.
 */
function KhoaAppHst({ congTyId, xong }) {
  const [d, setD] = useState(undefined);   // undefined = đang tải, null = chưa khai, false = không có quyền
  const [f, setF] = useState({ app_id: '', app_secret: '', login_config_id: '' });
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const tai = () => api.get('/ket-noi/app', { params: { cong_ty_id: congTyId } }).then((r) => {
    setD(r.data); setF({ app_id: r.data?.app_id || '', app_secret: '', login_config_id: r.data?.login_config_id || '' });
  }).catch(() => setD(false));
  useEffect(() => { tai(); }, [congTyId]); // eslint-disable-line react-hooks/exhaustive-deps
  async function luu(e) {
    e.preventDefault();
    setDang(true); setLoi(''); setTb('');
    try {
      await api.put('/ket-noi/app', { cong_ty_id: congTyId, app_id: f.app_id.trim(), app_secret: f.app_secret.trim() || null, login_config_id: f.login_config_id.trim() || null });
      setTb('Đã lưu khoá app'); await tai(); xong();
    } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }
  async function xoa() {
    if (!window.confirm('Xoá khoá app của hệ sinh thái? Máy chủ sẽ quay về dùng biến môi trường (nếu có).')) return;
    setDang(true); setLoi('');
    try { await api.delete('/ket-noi/app', { params: { cong_ty_id: congTyId } }); setTb('Đã xoá khoá app'); await tai(); xong(); } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }
  if (d === undefined || d === false) return null;
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  return (
    <form onSubmit={luu} className="space-y-3 rounded-lg bg-white p-3 ring-1 ring-slate-200">
      <div className="flex items-center gap-2 font-semibold text-navy-800"><KeyRound className="size-4 text-accent-600" aria-hidden />Khoá app của hệ sinh thái</div>
      <div className="grid gap-3 sm:grid-cols-3">
        <label className="block"><span className="nhan-truong">App ID *</span>
          <input required inputMode="numeric" pattern="[0-9]{5,30}" value={f.app_id} onChange={doi('app_id')} className="o-nhap so !h-9 text-[13px]" /></label>
        <label className="block"><span className="nhan-truong">App Secret {d ? '' : '*'}</span>
          <input type="password" autoComplete="off" required={!d} pattern="[0-9a-fA-F]{32}" value={f.app_secret} onChange={doi('app_secret')}
            placeholder={d ? 'Đã lưu — để trống nếu không đổi' : ''} className="o-nhap !h-9 text-[13px]" /></label>
        <label className="block"><span className="nhan-truong">Configuration ID</span>
          <input inputMode="numeric" pattern="[0-9]{5,30}" value={f.login_config_id} onChange={doi('login_config_id')} className="o-nhap so !h-9 text-[13px]" /></label>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}
      <div className="flex justify-end gap-2">
        {d && <button type="button" onClick={xoa} disabled={dang} className="nut nut-huy !h-9">Xoá khoá</button>}
        <button disabled={dang} className="nut nut-chinh !h-9">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu khoá</button>
      </div>
      {d?.verify_token && (
        <div>
          <div className="font-semibold text-navy-800">Webhooks › Verify token</div>
          <div className="mt-1 flex gap-2">
            <code className="flex h-9 min-w-0 flex-1 items-center overflow-x-auto whitespace-nowrap rounded-lg bg-slate-50 px-3 text-[12.5px] ring-1 ring-slate-200">{d.verify_token}</code>
            <NutChep chu={d.verify_token} />
          </div>
        </div>
      )}
    </form>
  );
}

export default function CauHinhApp({ kenh, congTyId }) {
  const [goc, setGoc] = useState(null);
  const [moHd, setMoHd] = useState(false);
  const taiCauHinh = () => api.get('/ket-noi/cau-hinh', { params: { cong_ty_id: congTyId } }).then((r) => setGoc(r.data[kenh])).catch(() => setGoc(false));
  useEffect(() => { taiCauHinh(); }, [kenh, congTyId]); // eslint-disable-line react-hooks/exhaustive-deps
  if (!goc) return null;
  // Zalo: thẻ xác thực tên miền do bản build web chèn (ZALO_META) — kiểm ngay trên trang đang mở
  const d = kenh === 'zalo' ? { ...goc, bien: { ...goc.bien, ZALO_META: !!document.querySelector('meta[name*="zalo" i]') } } : goc;
  const thieu = Object.entries(d.bien).filter(([k, co]) => !co && k !== 'FB_LOGIN_CONFIG_ID');   // config ID tuỳ chọn
  return (
    <>
    {moHd && <HuongDan kenh={kenh} d={d} dong={() => setMoHd(false)} />}{/* ngoài <details>: khung thu gọn thì nội dung bên trong bị ẩn */}
    <details className="rounded-lg border border-slate-200 bg-slate-50/60 p-4 text-[13px]">
      <summary className="flex cursor-pointer items-center gap-2 font-semibold">
        <Wrench className="size-4 text-accent-600" aria-hidden />Cấu hình app {kenh === 'zalo' ? 'Zalo' : 'Meta'}
        {thieu.length ? <span className="text-[#92400e]">— kênh chưa nối xong, nhờ quản trị hệ thống hoàn tất cấu hình</span> : <span className="font-normal text-slate-500">— đã đủ biến</span>}
        <button type="button" onClick={(e) => { e.preventDefault(); setMoHd(true); }} className="nut nut-phu ml-auto !h-8 text-[12.5px]">
          <BookOpen className="size-4" aria-hidden />Hướng dẫn</button>
      </summary>
      <div className="mt-3 space-y-3">
        {kenh === 'facebook' && congTyId && <KhoaAppHst congTyId={congTyId} xong={taiCauHinh} />}
        {O[kenh](d).map(([ten, gt]) => (
          <div key={ten}>
            <div className="font-semibold text-navy-800">{ten}</div>
            <div className="mt-1 flex gap-2">
              <code className="flex h-9 min-w-0 flex-1 items-center overflow-x-auto whitespace-nowrap rounded-lg bg-white px-3 text-[12.5px] ring-1 ring-slate-200">{gt || '(chưa đặt APP_URL)'}</code>
              {gt && <NutChep chu={gt} />}
            </div>
          </div>
        ))}
        <div>
          <div className="mb-1 font-semibold text-navy-800">Trạng thái khoá (Cài đặt hoặc biến môi trường)</div>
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
    </>
  );
}
