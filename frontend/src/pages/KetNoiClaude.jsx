import { useCallback, useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Check, Copy, Loader2, PlugZap, ShieldCheck, Sparkles, Trash2, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { gioNgayVN } from '../lib/dinhDang';
import { BaoLoi } from '../components/HuyHieu';

const DIA_CHI_MCP = `${window.location.origin}/mcp`;

function NutChep({ chu }) {
  const [da, setDa] = useState(false);
  return (
    <button type="button" onClick={async () => { try { await navigator.clipboard.writeText(chu); setDa(true); setTimeout(() => setDa(false), 1500); } catch { /* trình duyệt chặn */ } }}
      className="nut nut-phu !h-9 shrink-0" aria-label="Chép">{da ? <Check className="size-4 text-emerald-600" aria-hidden /> : <Copy className="size-4" aria-hidden />}{da ? 'Đã chép' : 'Chép'}</button>
  );
}

/** Trang "Kết nối Claude": địa chỉ MCP, cách thêm vào Claude, ứng dụng đã được cho phép (thu hồi được). */
export default function KetNoiClaude() {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const tai = useCallback(() => api.get('/oauth/ket-noi').then((r) => setDs(r.data)).catch((e) => { setDs([]); setLoi(loiCua(e)); }), []);
  useEffect(() => { tai(); }, [tai]);
  async function thuHoi(g) {
    if (!window.confirm(`Thu hồi quyền của "${g.client?.client_name || g.client?.name || 'ứng dụng'}"? Ứng dụng phải đăng nhập lại mới đọc được QLCV2.`)) return;
    try { await api.delete(`/oauth/ket-noi/${g.client?.id || g.client_id}`); tai(); } catch (e) { setLoi(loiCua(e)); }
  }
  const lenh = `claude mcp add --transport http qlcv2 ${DIA_CHI_MCP}`;
  return (
    <div className="mx-auto max-w-3xl space-y-5 p-4 md:p-8">
      <div>
        <h1 className="flex items-center gap-2 text-2xl font-bold tracking-[-0.02em]"><PlugZap className="size-6 text-cham-500" aria-hidden />Kết nối Claude</h1>
        <p className="mt-1 text-[13.5px] text-slate-600">Hỏi QLCV2 ngay trong Claude (claude.ai, Claude Desktop, Claude Code) bằng chính tài khoản của bạn.</p>
      </div>
      <section className="the space-y-4 p-5">
        <div>
          <div className="nhan-truong">Địa chỉ MCP</div>
          <div className="flex gap-2"><code className="flex h-9 min-w-0 flex-1 items-center truncate rounded-lg bg-slate-100 px-3 text-[13px]">{DIA_CHI_MCP}</code><NutChep chu={DIA_CHI_MCP} /></div>
        </div>
        <ol className="list-decimal space-y-1.5 pl-5 text-[13.5px] text-slate-700">
          <li><b>claude.ai / Claude Desktop:</b> Cài đặt → Connectors → Add custom connector → dán địa chỉ trên.</li>
          <li><b>Claude Code:</b> chạy lệnh dưới, rồi gõ <code className="rounded bg-slate-100 px-1">/mcp</code> để đăng nhập.</li>
        </ol>
        <div className="flex gap-2"><code className="flex h-9 min-w-0 flex-1 items-center truncate rounded-lg bg-slate-100 px-3 text-[12.5px]">{lenh}</code><NutChep chu={lenh} /></div>
        <p className="text-[12.5px] text-slate-600">Claude sẽ mở trang đăng nhập QLCV2 và hỏi bạn có cho phép không. claude.ai chỉ kết nối được khi QLCV2 có địa chỉ HTTPS công khai.</p>
        <ul className="space-y-1 rounded-xl bg-accent-50 p-3 text-[12.5px] text-navy-800">
          <li className="flex gap-2"><ShieldCheck className="mt-0.5 size-4 shrink-0" aria-hidden />Chỉ đọc, và chỉ thấy đúng những gì bạn được phép xem trên web.</li>
          <li className="flex gap-2"><ShieldCheck className="mt-0.5 size-4 shrink-0" aria-hidden />Không có lương, giá trị tiền, CCCD, số điện thoại. Công ty phải bật Trợ lý AI.</li>
          <li className="flex gap-2"><ShieldCheck className="mt-0.5 size-4 shrink-0" aria-hidden />Mỗi lần Claude tra cứu đều được ghi sổ sử dụng AI của công ty.</li>
        </ul>
      </section>
      <section className="the p-5">
        <h2 className="mb-3 font-semibold">Ứng dụng đã được bạn cho phép</h2>
        <BaoLoi>{loi}</BaoLoi>
        {!ds ? <Loader2 className="size-5 animate-spin text-slate-400" aria-hidden /> : !ds.length ? <p className="text-[13px] text-slate-500">Chưa có ứng dụng nào.</p> : (
          <ul className="divide-y divide-slate-100">
            {ds.map((g) => (
              <li key={g.client?.id || g.client_id} className="flex items-center gap-3 py-2.5">
                <Sparkles className="size-5 shrink-0 text-cham-500" aria-hidden />
                <div className="min-w-0 flex-1"><div className="truncate font-semibold">{g.client?.client_name || g.client?.name || 'Ứng dụng'}</div>
                  <div className="text-[12px] text-slate-500">{g.scopes?.join(', ') || g.scope}{g.granted_at && ` · từ ${gioNgayVN(g.granted_at)}`}</div></div>
                <button onClick={() => thuHoi(g)} className="nut nut-huy !h-8 !px-3 text-[12.5px]"><Trash2 className="size-4" aria-hidden />Thu hồi</button>
              </li>))}
          </ul>)}
      </section>
    </div>
  );
}

/** Trang đồng ý OAuth (Supabase chuyển tới đây với ?authorization_id=…): ứng dụng nào xin đọc QLCV2 → Cho phép / Từ chối. */
export function ChoPhepKetNoi() {
  const [tham] = useSearchParams();
  const id = tham.get('authorization_id');
  const { toi } = useAuth();
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    if (!id) { setLoi('Thiếu mã yêu cầu kết nối — mở lại từ ứng dụng.'); return; }
    api.get(`/oauth/uy-quyen/${encodeURIComponent(id)}`).then((r) => {
      if (r.data.redirect_url && !r.data.authorization_id) window.location.assign(r.data.redirect_url); // đã cho phép từ trước
      else setD(r.data);
    }).catch((e) => setLoi(loiCua(e)));
  }, [id]);
  async function tl(dongY) {
    setDang(true); setLoi('');
    try {
      const r = await api.post(`/oauth/uy-quyen/${encodeURIComponent(id)}`, { dong_y: dongY });
      if (r.data.redirect_url) window.location.assign(r.data.redirect_url); else setLoi('Không nhận được địa chỉ quay về ứng dụng.');
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  let veHost = '';
  try { veHost = d?.redirect_uri ? new URL(d.redirect_uri).host : ''; } catch { /* để trống */ }
  return (
    <div className="flex min-h-full items-center justify-center bg-slate-50 p-4">
      <div className="the w-full max-w-md p-6">
        <div className="mb-4 flex items-center gap-3">
          <span className="grid size-11 place-items-center rounded-2xl bg-gradient-to-br from-accent-600 to-cham-500 text-white"><PlugZap className="size-5" aria-hidden /></span>
          <div><div className="text-[12px] font-semibold uppercase tracking-wide text-slate-500">QLCV2 · Yêu cầu kết nối</div>
            <h1 className="text-lg font-bold">{d ? `${d.client?.client_name || d.client?.name || 'Một ứng dụng'} muốn đọc QLCV2` : 'Đang tải…'}</h1></div>
        </div>
        <BaoLoi>{loi}</BaoLoi>
        {d && <>
          <p className="text-[13.5px] text-slate-700">Đăng nhập với <b>{toi?.nhan_vien?.ho_ten}</b> ({toi?.nhan_vien?.email}). Nếu cho phép, ứng dụng sẽ:</p>
          <ul className="my-3 space-y-1.5 text-[13px] text-slate-700">
            <li className="flex gap-2"><Check className="mt-0.5 size-4 shrink-0 text-emerald-600" aria-hidden />Đọc đồng nghiệp, việc, nghỉ phép, cơ cấu — đúng phạm vi bạn được xem</li>
            <li className="flex gap-2"><X className="mt-0.5 size-4 shrink-0 text-rose-500" aria-hidden />Không sửa, tạo, duyệt hay xoá gì</li>
            <li className="flex gap-2"><X className="mt-0.5 size-4 shrink-0 text-rose-500" aria-hidden />Không thấy lương, giá trị tiền, CCCD, số điện thoại</li>
          </ul>
          {veHost && <p className="mb-4 rounded-lg bg-amber-50 px-3 py-2 text-[12.5px] text-amber-900">Sau khi chọn, bạn được chuyển về <b>{veHost}</b>. Chỉ cho phép nếu chính bạn vừa bấm kết nối từ ứng dụng đó.</p>}
          <div className="flex gap-2">
            <button disabled={dang} onClick={() => tl(false)} className="nut nut-phu flex-1">Từ chối</button>
            <button disabled={dang} onClick={() => tl(true)} className="nut nut-chinh flex-1">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Cho phép</button>
          </div>
          <p className="mt-3 text-center text-[11.5px] text-slate-500">Thu hồi bất cứ lúc nào ở mục Kết nối Claude (menu tài khoản).</p>
        </>}
      </div>
    </div>
  );
}
