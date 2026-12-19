import { useEffect, useRef, useState } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import clsx from 'clsx';
import { ArrowLeft, Loader2, MapPin, RotateCcw, Send, Sparkles } from 'lucide-react';
import api, { lamMoiPhien, layToken } from '../../lib/api';
import { chieuSang, useTinhTrangAi } from '../../lib/ai';
import { useAuth } from '../../lib/auth';
import { goiYAi } from '../../lib/goiYAi';
import DanhGiaAi from './DanhGiaAi';
import TheDeXuat from './TheDeXuat';

const khoaLuu = (ct) => `tro-ly-ai.${ct}`;

// Hiển thị chữ của AI an toàn (không dùng HTML): **đậm**, [tên](/đường-dẫn-nội-bộ), dòng gạch đầu dòng.
function DongChu({ dong }) {
  const phan = [];
  const re = /\*\*([^*]+)\*\*|\[([^\]]+)\]\((\/[^)\s]*)\)/g;
  let i = 0; let m;
  while ((m = re.exec(dong))) {
    if (m.index > i) phan.push(dong.slice(i, m.index));
    phan.push(m[1] ? <b key={m.index}>{m[1]}</b> : <Link key={m.index} to={m[3]} className="font-semibold text-accent-700 underline">{m[2]}</Link>);
    i = re.lastIndex;
  }
  if (i < dong.length) phan.push(dong.slice(i));
  return phan;
}
function NoiDung({ chu }) {
  return chu.split('\n').map((d, k) => {
    const g = /^\s*[-*•]\s+(.*)$/.exec(d);
    if (g) return <div key={k} className="flex gap-1.5 pl-1"><span aria-hidden>•</span><span><DongChu dong={g[1]} /></span></div>;
    return d.trim() ? <p key={k}><DongChu dong={d} /></p> : <div key={k} className="h-1.5" />;
  });
}

// Đọc luồng SSE của POST /api/ai/tro-chuyen (fetch vì axios không đọc stream).
async function hoi(body, onSuKien) {
  const goi = () => fetch('/api/ai/tro-chuyen', { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${layToken()}` }, body: JSON.stringify(body) });
  let r = await goi();
  if (r.status === 401) { await lamMoiPhien(); r = await goi(); }
  if (!r.ok) { const j = await r.json().catch(() => ({})); throw new Error(j.loi || `Lỗi ${r.status}`); }
  const doc = r.body.getReader(); const giai = new TextDecoder(); let dem = '';
  for (;;) {
    const { value, done } = await doc.read();
    if (done) break;
    dem += giai.decode(value, { stream: true });
    let k;
    while ((k = dem.indexOf('\n\n')) >= 0) {
      const khoi = dem.slice(0, k); dem = dem.slice(k + 2);
      const su = /^event: (.+)$/m.exec(khoi)?.[1]; const d = /^data: (.+)$/m.exec(khoi)?.[1];
      if (su && d) onSuKien(su, JSON.parse(d));
    }
  }
}

/** Trợ lý AI trong bong bóng chat — chỉ đọc, chạy bằng quyền người dùng (backend kiểm, DB ghi sổ). */
/** Thẻ "Dẫn tôi tới": chuyển trang rồi chiếu sáng nút cần bấm (điện thoại: đóng khung chat để thấy nút). */
function TheDanDuong({ dan, dong }) {
  const di = useNavigate();
  const { congTy } = useAuth();
  const [baoLoi, setBaoLoi] = useState('');
  async function diToi() {
    setBaoLoi('');
    di(dan.duong_dan);
    if (window.matchMedia('(max-width: 767px)').matches) dong?.();
    if (dan.nut && !(await chieuSang(dan.nut))) {
      setBaoLoi('Đã mở màn hình nhưng không thấy nút cần bấm — có thể bạn chưa có quyền, hoặc cần cuộn / chọn thêm.');
      // 644: ghi lại để vá kho hướng dẫn (nút đổi tên, việc trỏ sai màn); ghi hỏng thì bỏ qua, không làm phiền người dùng
      api.post('/ai/phan-hoi', { cong_ty_id: congTy.id, loai: 'khong_thay_nut', cau_hoi: dan.viec, ly_do: `${dan.nut} @ ${dan.duong_dan}`.slice(0, 300) }).catch(() => {});
    }
  }
  return (
    <div className="mt-1.5 rounded-xl border border-violet-200 bg-white p-2">
      <button onClick={diToi} className="flex w-full items-center gap-2 rounded-lg px-2 py-1.5 text-left text-[12.5px] font-semibold text-violet-700 hover:bg-violet-50">
        <MapPin className="size-4 shrink-0" aria-hidden /><span className="min-w-0 flex-1">Dẫn tôi tới: {dan.viec}</span></button>
      {baoLoi && <p className="px-2 pt-1 text-[11.5px] text-amber-700">{baoLoi}</p>}
    </div>
  );
}

export default function TroLyAI({ quayLai, dong }) {
  const { congTy } = useAuth();
  const { pathname, search } = useLocation();
  const tt = useTinhTrangAi(congTy?.id);
  const [ds, setDs] = useState(() => { try { return JSON.parse(sessionStorage.getItem(khoaLuu(congTy?.id)) || '[]'); } catch { return []; } });
  const [o, setO] = useState('');
  const [dang, setDang] = useState(null); // { chu, cong_cu }
  const cuoi = useRef(null);
  // việc đang mở (?record= trên trang module) — dùng cho ngữ cảnh gửi máy chủ và câu gợi ý
  const mo = pathname.startsWith('/modules/') ? new URLSearchParams(search).get('record') : null;
  const theMo = mo && /^[0-9a-f-]{36}$/i.test(mo) ? mo : null;

  useEffect(() => { try { sessionStorage.setItem(khoaLuu(congTy.id), JSON.stringify(ds.slice(-30))); } catch { /* chế độ riêng tư */ } }, [ds, congTy.id]);
  useEffect(() => { cuoi.current?.scrollIntoView({ block: 'end' }); }, [ds, dang]);

  async function gui(cau) {
    const q = (cau ?? o).trim();
    if (!q || dang) return;
    setO('');
    const moi = [...ds, { vai: 'nguoi', noi_dung: q }];
    setDs(moi);
    setDang({ chu: '', cong_cu: null });
    let chu = ''; let loi = null; let dan = null; const deXuat = []; const congCu = [];
    // ngữ cảnh: màn đang xem + việc đang mở — chỉ đường dẫn và mã, không gửi nội dung màn hình
    const nguCanh = { duong_dan: pathname, ...(theMo && { ban_ghi_id: theMo }) };
    // chỉ gửi các cặp hỏi–đáp trọn vẹn (bỏ câu trả lời lỗi) để hội thoại xen kẽ
    let lichSu = moi.filter((m, i, a) => !m.loi && !(m.vai === 'nguoi' && a[i + 1]?.vai === 'nguoi')).slice(-19);
    if (lichSu[0]?.vai === 'ai') lichSu = lichSu.slice(1);
    try {
      await hoi({ cong_ty_id: congTy.id, tin_nhan: lichSu.map(({ vai, noi_dung }) => ({ vai, noi_dung })), ngu_canh: nguCanh }, (su, d) => {
        if (su === 'chu') { chu += d.t; setDang({ chu, cong_cu: null }); }
        if (su === 'dan_duong') dan = d;
        if (su === 'de_xuat') deXuat.push(d);   // AI đề xuất — người dùng bấm duyệt mới làm
        if (su === 'cong_cu') { congCu.push(d.ten); setDang((x) => ({ ...x, cong_cu: d.nhan })); }
        if (su === 'loi') loi = d.loi;
      });
    } catch (e) { loi = e.message; }
    setDs([...moi, chu.trim() ? { vai: 'ai', noi_dung: chu.trim(), ...(loi && { canh_bao: loi }), ...(dan && { dan }), ...(deXuat.length && { de_xuat: deXuat }), ...(congCu.length && { cong_cu: congCu }) } : { vai: 'ai', noi_dung: loi || 'Không có câu trả lời', loi: true }]);
    setDang(null);
  }

  const sanSang = tt?.san_sang;
  return (
    <div className="flex min-h-0 flex-1 flex-col">
      <div className="flex items-center gap-2 border-b border-slate-100 px-2 py-2.5">
        <button onClick={quayLai} className="rounded-full p-2 text-slate-500 hover:bg-slate-100" aria-label="Về danh sách"><ArrowLeft className="size-5" /></button>
        <span className="flex size-9 items-center justify-center rounded-full bg-gradient-to-br from-accent-600 to-cham-500 text-white"><Sparkles className="size-4" aria-hidden /></span>
        <div className="min-w-0 flex-1"><div className="font-bold leading-tight">Trợ lý AI</div>
          </div>
        {ds.length > 0 && <button onClick={() => setDs([])} disabled={!!dang} className="rounded-full p-2 text-slate-400 hover:bg-slate-100" aria-label="Cuộc trò chuyện mới" title="Cuộc trò chuyện mới"><RotateCcw className="size-4" /></button>}
      </div>

      <div className="flex-1 space-y-3 overflow-y-auto px-3 py-3" aria-live="polite">
        {tt && !sanSang && <p className="rounded-xl bg-amber-50 px-3 py-2.5 text-[13px] text-amber-800">{tt.ly_do}</p>}
        {!ds.length && sanSang && (
          <div className="px-1 pt-4 text-center">
            <Sparkles className="mx-auto size-8 text-cham-500" aria-hidden />
            <p className="mt-2 text-[13.5px] font-semibold">Hỏi về đồng nghiệp, việc, nghỉ phép — hoặc "làm X ở đâu"</p>
            <div className="mt-3 flex flex-wrap justify-center gap-2">
              {goiYAi(pathname, !!theMo).map((g) => <button key={g} onClick={() => gui(g)} className="rounded-full bg-accent-50 px-3 py-1.5 text-[12.5px] font-medium text-accent-700 hover:bg-accent-100">{g}</button>)}
            </div>
          </div>
        )}
        {ds.map((m, i) => (
          <div key={i} className={clsx('flex', m.vai === 'nguoi' && 'justify-end')}>
            <div className={clsx('max-w-[88%] space-y-1 rounded-2xl px-3 py-2 text-[13.5px] leading-relaxed',
              m.vai === 'nguoi' ? 'bg-accent-600 text-white' : m.loi ? 'bg-rose-50 text-rose-700' : 'bg-slate-100 text-slate-800')}>
              {m.vai === 'ai' && !m.loi ? <NoiDung chu={m.noi_dung} /> : <p className="whitespace-pre-wrap">{m.noi_dung}</p>}
              {m.canh_bao && <p className="text-[12px] text-amber-700">⚠ {m.canh_bao}</p>}
              {m.dan && <TheDanDuong dan={m.dan} dong={dong} />}
              {m.de_xuat?.map((dx, j) => <TheDeXuat key={j} dx={dx} />)}
              {m.vai === 'ai' && !m.loi && ds[i - 1]?.vai === 'nguoi' && (
                <DanhGiaAi congTyId={congTy.id} cauHoi={ds[i - 1].noi_dung} congCu={m.cong_cu} daGui={m.danh_gia}
                  khiGui={(loai) => setDs((cu) => cu.map((x, k) => (k === i ? { ...x, danh_gia: loai } : x)))} />
              )}
            </div>
          </div>
        ))}
        {dang && (
          <div className="flex">
            <div className="max-w-[88%] space-y-1 rounded-2xl bg-slate-100 px-3 py-2 text-[13.5px] leading-relaxed text-slate-800">
              {dang.chu ? <NoiDung chu={dang.chu} /> : null}
              {(dang.cong_cu || !dang.chu) && <p className="flex items-center gap-1.5 text-[12px] text-slate-500"><Loader2 className="size-3.5 animate-spin" aria-hidden />{dang.cong_cu ? `${dang.cong_cu}…` : 'Đang suy nghĩ…'}</p>}
            </div>
          </div>
        )}
        <div ref={cuoi} />
      </div>

      <form onSubmit={(e) => { e.preventDefault(); gui(); }} className="border-t border-slate-100 p-2.5">
        <div className="flex items-end gap-2">
          <textarea rows={1} value={o} onChange={(e) => setO(e.target.value)} maxLength={4000} disabled={!sanSang}
            onKeyDown={(e) => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); gui(); } }}
            placeholder={sanSang ? 'Hỏi trợ lý…' : 'Trợ lý AI chưa sẵn sàng'} aria-label="Câu hỏi cho trợ lý AI"
            className="max-h-32 min-h-10 flex-1 resize-none rounded-2xl bg-slate-100 px-3.5 py-2.5 text-[13.5px] focus:bg-white focus:outline-none focus:ring-2 focus:ring-accent-600/30" />
          <button disabled={!o.trim() || !!dang || !sanSang} className="flex size-10 shrink-0 items-center justify-center rounded-full bg-accent-600 text-white disabled:opacity-40" aria-label="Gửi câu hỏi">
            {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}</button>
        </div>
      </form>
    </div>
  );
}
