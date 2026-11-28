/** Khối Tệp của thẻ (060, 220) — hiện khi module bật "tep". Tải lên thẳng kho "ban_ghi/<thẻ>/…" rồi API ghi dòng (cỡ, loại lấy từ kho).
 *  220: tệp chia 6 nhóm (chip lọc + đổi nhóm trên dòng), xem ảnh / video trong hộp thoại, dán và kéo thả để tải lên, tải về giữ tên.
 *  243: kiểu xem "Theo việc" (giai đoạn › việc, tệp không gắn việc vào "Chung"); tải tất cả thành ZIP cùng cấu trúc thư mục. */
import { useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { ChevronLeft, ChevronRight, Download, Factory, FileArchive, FileText, Loader2, Paperclip, Play, Trash2, Upload, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { layClient } from '../../../lib/chat';
import { coTep, tenAnToan, TOI_DA } from '../../../lib/chatTep';
import { gioNgayVN } from '../../../lib/dinhDang';
import { taoZip } from '../../../lib/zip';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { TIEU_DE_KHOI as tieuDe } from '../Khoi';

const KHO = 'ban_ghi';
const NHOM = [['yeu_cau', 'Yêu cầu KH'], ['ban_ve', 'Bản vẽ'], ['hinh_anh', 'Hình ảnh'], ['hop_dong', 'Hợp đồng'], ['so_do', 'Số đo'], ['khac', 'Khác']];
const TEN_NHOM = Object.fromEntries(NHOM);
// cùng luật với them_tep_ban_ghi (220) khi không gửi nhóm
const goiYNhom = (f) => (/\.(dwg|dxf)$/i.test(f.name) ? 'ban_ve' : f.type.startsWith('image/') ? 'hinh_anh' : 'khac');
// chỉ ảnh trình duyệt vẽ được: image/vnd.dwg, heic, tiff, psd… là tệp thường (mở / tải về), không vào hộp xem
const laAnh = (t) => /^image\/(jpeg|png|gif|webp|avif|bmp|svg\+xml)$/.test(t.loai || '');
const laVideo = (t) => (t.loai || '').startsWith('video/');
// kho trả Content-Disposition: attachment với đúng tên gốc (có dấu) khi link ký có &download=<tên>
const linkTaiVe = (url, ten) => url && `${url}&download=${encodeURIComponent(ten)}`;
const NUT_TOI = 'flex size-10 shrink-0 items-center justify-center rounded-full text-white hover:bg-white/15';
const ZIP_TOI_DA = 300 * 1024 * 1024;   // gom trong bộ nhớ trình duyệt: quá mức này máy yếu / điện thoại dễ treo
const KIEU_XEM = [['loai', 'Theo loại'], ['viec', 'Theo việc']];

/** 243: gom tệp theo việc gắn, xếp theo thứ tự giai đoạn của việc rồi tên việc; tệp không gắn việc thành nhóm "Chung" ở cuối. */
function chiaTheoViec(ds) {
  const m = new Map();
  for (const t of ds) {
    const k = t.viec_id || '';
    if (!m.has(k)) m.set(k, { k, giaiDoan: k ? t.giai_doan || 'Giai đoạn khác' : '', viec: k ? t.viec : 'Chung', thu: k ? t.giai_doan_thu ?? 1e6 : 1e9, ds: [] });
    m.get(k).ds.push(t);
  }
  return [...m.values()].sort((a, b) => a.thu - b.thu || a.viec.localeCompare(b.viec, 'vi'));
}
// tên thư mục / tệp trong ZIP: bỏ ký tự Windows cấm, không để trống
const tenZip = (s) => (s || '').replace(/[\\/:*?"<>|\u0000-\u001f]+/g, '-').replace(/^[\s.]+|[\s.]+$/g, '').slice(0, 120) || 'Không tên';

/** Tải một tệp lên kho của thẻ rồi ghi dòng (them: ghi_chu / nhom / viec_id). Trả câu lỗi, '' khi xong. Dùng chung với tệp minh chứng của việc (240). */
export async function taiTepThe(id, f, them = {}) {
  if (f.size > TOI_DA) return `"${f.name}" lớn hơn 20 MB`;
  const sb = await layClient();
  const duong = `${id}/${crypto.randomUUID()}/${tenAnToan(f.name)}`;
  const { error } = await sb.storage.from(KHO).upload(duong, f, { contentType: f.type || 'application/octet-stream', upsert: false });
  if (error) return /mime|type/i.test(error.message) ? `Không nhận loại tệp "${f.name}"` : `Không tải lên được "${f.name}"`;
  try { await api.post(`/ban-ghi/${id}/tep`, { duong, ten: f.name, nhom: goiYNhom(f), ...them }); return ''; } catch (e) { return loiCua(e); }
}

/** Link ký (1 giờ) cho danh sách tệp: { duong: url }. */
export async function kyLink(ds) {
  if (!ds.length) return {};
  const sb = await layClient();
  const { data: ky } = await sb.storage.from(KHO).createSignedUrls(ds.map((t) => t.duong), 3600);
  return Object.fromEntries((ky || []).map((x) => [x.path, x.signedUrl]));
}

/** Xem ảnh / video toàn màn: ← → lướt, Esc đóng. */
function XemTep({ tep, url, thu, tong, truoc, sau, dong }) {
  useEffect(() => {
    const f = (e) => {
      const lam = { Escape: dong, ArrowLeft: truoc, ArrowRight: sau }[e.key];
      if (!lam || (e.key !== 'Escape' && e.target.tagName === 'VIDEO')) return; // ← → trên video là tua
      e.stopPropagation(); e.preventDefault(); lam(); // chặn ở pha bắt: Esc không đóng luôn ngăn chi tiết thẻ phía sau
    };
    window.addEventListener('keydown', f, true);
    return () => window.removeEventListener('keydown', f, true);
  }, [dong, truoc, sau]);

  return (
    <div className="hien-mo fixed inset-0 z-[60] flex flex-col bg-navy-950/90" role="dialog" aria-modal="true" aria-label={`Xem ${tep.ten}`}>
      <div className="flex items-center gap-2 px-3 py-2 text-white">
        <div className="min-w-0 flex-1 px-1">
          <div className="truncate text-[13px] font-semibold">{tep.ten}</div>
          <div className="so text-xs text-white/70">{thu + 1} / {tong} · {coTep(Number(tep.co))}</div>
        </div>
        <a href={linkTaiVe(url, tep.ten)} className={NUT_TOI} aria-label={`Tải về ${tep.ten}`} title="Tải về"><Download className="size-5" aria-hidden /></a>
        <button autoFocus onClick={dong} className={NUT_TOI} aria-label="Đóng" title="Đóng (Esc)"><X className="size-6" aria-hidden /></button>
      </div>
      <div className="flex min-h-0 flex-1 items-center gap-1 px-1 pb-3 sm:gap-3 sm:px-3" onClick={(e) => e.target === e.currentTarget && dong()}>
        {tong > 1 && <button onClick={truoc} className={NUT_TOI} aria-label="Tệp trước" title="Trước (←)"><ChevronLeft className="size-6" aria-hidden /></button>}
        <div className="flex h-full min-w-0 flex-1 items-center justify-center" onClick={(e) => e.target === e.currentTarget && dong()}>
          {laVideo(tep)
            ? <video key={tep.id} src={url} controls playsInline className="max-h-full max-w-full rounded-lg bg-black" />
            : <img key={tep.id} src={url} alt={tep.ghi_chu || tep.ten} className="max-h-full max-w-full rounded-lg object-contain" />}
        </div>
        {tong > 1 && <button onClick={sau} className={NUT_TOI} aria-label="Tệp sau" title="Sau (→)"><ChevronRight className="size-6" aria-hidden /></button>}
      </div>
    </div>
  );
}

/** 273: tệp Sale đã chia sẻ từ deal gốc — ở thẻ Sản xuất / Lắp đặt, chỉ xem / tải (kể cả xưởng công ty khác). */
export function TepTuCrm({ id }) {
  const [ds, setDs] = useState(null);
  const [link, setLink] = useState({});
  const [loi, setLoi] = useState('');
  useEffect(() => {
    setDs(null); setLoi('');
    api.get(`/ban-ghi/${id}/tep-crm`).then(async (r) => { setDs(r.data); if (r.data.length) setLink(await kyLink(r.data)); })
      .catch((e) => { setDs([]); setLoi(loiCua(e)); });
  }, [id]);
  return (
    <div className="the space-y-3 p-5">
      <h3 className={tieuDe}><Factory className="size-3.5" aria-hidden />Tài liệu từ CRM{ds?.length ? ` (${ds.length})` : ''}</h3>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-12 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="text-[13px] text-slate-500">Sale chưa chia sẻ tài liệu nào từ deal (bản vẽ, số đo, hình ảnh…).</p>
      ) : (
        <ul className="divide-y divide-slate-100">{ds.map((t) => {
          const url = link[t.duong];
          return (
            <li key={t.id} className="flex items-center gap-3 py-2">
              <a href={url} target="_blank" rel="noreferrer" className="flex size-11 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-slate-100" aria-label={`Mở ${t.ten}`}>
                {laAnh(t) && url ? <img src={url} alt="" loading="lazy" className="size-full object-cover" /> : <FileText className="size-5 text-accent-600" aria-hidden />}</a>
              <div className="min-w-0 flex-1 text-[13px]">
                <a href={url} target="_blank" rel="noreferrer" className="block truncate font-semibold text-navy-900 hover:underline">{t.ten}</a>
                <div className="truncate text-xs text-slate-500">{coTep(Number(t.co))} · {t.nguoi_tao || '—'} · {gioNgayVN(t.tao_luc)}</div>
                {t.ghi_chu && <div className="truncate text-xs text-slate-600">{t.ghi_chu}</div>}
              </div>
              <Nhan>{TEN_NHOM[t.nhom] || 'Khác'}</Nhan>
              <a href={linkTaiVe(url, t.ten)} className="rounded p-2 text-slate-400 hover:bg-accent-50 hover:text-accent-700" aria-label={`Tải về ${t.ten}`} title="Tải về"><Download className="size-4" aria-hidden /></a>
            </li>);
        })}</ul>)}
    </div>
  );
}

/** chiaSe (273, 275): thẻ CRM — 'sua' (có quyền Bàn giao Sản xuất / Lắp đặt): nút chia sẻ sang xưởng / lắp đặt trên mỗi tệp;
 *  'xem': chỉ nhãn "Đã chia sẻ xưởng". */
export default function KhoiTep({ id, duocSua, chiaSe }) {
  const [ds, setDs] = useState(null);
  const [link, setLink] = useState({});
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState('');
  const [ghiChu, setGhiChu] = useState('');
  const [xoa, setXoa] = useState(null);
  const [loc, setLoc] = useState('');       // '' = tất cả nhóm
  const [xem, setXem] = useState(null);     // id tệp đang xem
  const [keoTha, setKeoTha] = useState(false);
  const [kieuXem, setKieuXem] = useState('loai');   // 243: 'loai' = chip nhóm tệp | 'viec' = theo giai đoạn › việc
  const [zip, setZip] = useState(null);             // 243: { xong, tong } khi đang gom ZIP
  const oTep = useRef(null);
  const goc = useRef(null);

  // 243: tải mọi tệp (đã lọc theo quyền xem ở ds_tep_ban_ghi) rồi đóng ZIP <Giai đoạn>/<Việc>/tệp, tệp không gắn việc vào "Chung/"
  async function taiZip() {
    const tongCo = ds.reduce((s, t) => s + Number(t.co || 0), 0);
    if (tongCo > ZIP_TOI_DA) { setLoi(`Tổng ${coTep(tongCo)} — quá 300 MB, trình duyệt không gom ZIP được. Tải từng tệp ở danh sách.`); return; }
    setLoi(''); setZip({ xong: 0, tong: ds.length });
    try {
      const ky = await kyLink(ds);
      const dung = new Set();
      const tep = [];
      const hong = [];
      for (const n of chiaTheoViec(ds)) {
        const thuMuc = n.k ? `${tenZip(n.giaiDoan)}/${tenZip(n.viec)}/` : 'Chung/';
        for (const t of n.ds) {
          try {
            const r = await fetch(ky[t.duong]);
            if (!r.ok) throw new Error(r.status);
            const ten = tenZip(t.ten);
            const cham = ten.lastIndexOf('.');
            let duong = thuMuc + ten;
            for (let i = 2; dung.has(duong.toLowerCase()); i++) duong = cham > 0 ? `${thuMuc}${ten.slice(0, cham)} (${i})${ten.slice(cham)}` : `${thuMuc}${ten} (${i})`;
            dung.add(duong.toLowerCase());
            tep.push({ ten: duong, du_lieu: new Uint8Array(await r.arrayBuffer()) });
          } catch { hong.push(t.ten); }
          setZip((z) => ({ ...z, xong: z.xong + 1 }));
        }
      }
      if (!tep.length) { setLoi('Không tải được tệp nào để gom ZIP — thử lại sau.'); return; }
      const url = URL.createObjectURL(taoZip(tep));
      const a = document.createElement('a');
      a.href = url; a.download = `tai-lieu-${id.slice(0, 8)}.zip`; a.click();
      setTimeout(() => URL.revokeObjectURL(url), 60000);
      if (hong.length) setLoi(`Đã tải ZIP nhưng thiếu ${hong.length} tệp không tải được: ${hong.join(', ')}`);
    } catch (e) { setLoi(loiCua(e)); } finally { setZip(null); }
  }

  async function tai() {
    try {
      const { data } = await api.get(`/ban-ghi/${id}/tep`);
      setDs(data);
      if (data.length) setLink(await kyLink(data));
    } catch (e) { setDs((x) => x || []); setLoi(loiCua(e)); }
  }
  useEffect(() => { setDs(null); setLoi(''); setLoc(''); setXem(null); tai(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps

  async function taiLen(files) {
    if (!files.length) return;
    if (dang) { setLoi('Đang tải tệp khác lên — chờ xong rồi thả / dán lại.'); return; } // nút bị khoá, nhưng dán và kéo thả vẫn tới đây
    setLoi('');
    for (const f of files) {
      setDang(f.name);
      // đang lọc một nhóm → tệp vào nhóm đó (không biến mất khỏi danh sách đang xem); không thì gợi ý theo loại tệp
      const l = await taiTepThe(id, f, { ghi_chu: ghiChu.trim() || null, nhom: loc || goiYNhom(f) });
      if (l) setLoi(l);
    }
    setDang(''); setGhiChu(''); tai();
  }

  // Dán (Ctrl+V) ở bất kỳ đâu trên trang khi khối đang hiện; đang gõ trong ô nhập thì để ô đó tự xử lý
  useEffect(() => {
    if (!duocSua) return undefined;
    const f = (e) => {
      const tep = [...(e.clipboardData?.files || [])];
      // defaultPrevented: việc đang mở (khối Việc) đã nhận tệp dán
      if (!tep.length || e.defaultPrevented || !goc.current?.getClientRects().length || e.target.closest?.('input, textarea, [contenteditable="true"]')) return;
      e.preventDefault(); taiLen(tep);
    };
    document.addEventListener('paste', f);
    return () => document.removeEventListener('paste', f);
  });

  async function doiNhom(t, nhom) {
    setLoi('');
    setDs((x) => x.map((y) => (y.id === t.id ? { ...y, nhom } : y)));
    try { await api.patch(`/ban-ghi/${id}/tep/${t.id}`, { nhom }); } catch (e) { setLoi(loiCua(e)); tai(); }
  }

  async function doiChiaSe(t) {
    setLoi('');
    setDs((x) => x.map((y) => (y.id === t.id ? { ...y, chia_se_xuong: !t.chia_se_xuong } : y)));
    try { await api.put(`/ban-ghi/${id}/tep/${t.id}/chia-se`, { chia_se: !t.chia_se_xuong }); } catch (e) { setLoi(loiCua(e)); tai(); }
  }

  async function xacNhanXoa() {
    setDang('xoa');
    try { await api.delete(`/ban-ghi/${id}/tep/${xoa.id}`); setXoa(null); await tai(); } catch (e) { setLoi(loiCua(e)); setXoa(null); } finally { setDang(''); }
  }

  const nhomViec = kieuXem === 'viec' && ds ? chiaTheoViec(ds) : [];
  const hien = kieuXem === 'viec' ? nhomViec.flatMap((n) => n.ds) : (ds || []).filter((t) => !loc || t.nhom === loc);   // thứ tự lướt ảnh theo đúng thứ tự hiện
  const dsXem = hien.filter((t) => (laAnh(t) || laVideo(t)) && link[t.duong]);
  const viTri = dsXem.findIndex((t) => t.id === xem);
  const buoc = (n) => () => setXem(dsXem[(viTri + n + dsXem.length) % dsXem.length].id);
  const dangTai = dang && dang !== 'xoa';

  const dong = (t) => {
    const url = link[t.duong];
    const moXem = (laAnh(t) || laVideo(t)) && url;
    const hinh = laAnh(t) && url ? <img src={url} alt="" loading="lazy" className="size-full object-cover" />
      : laVideo(t) ? <Play className="size-5 text-accent-600" aria-hidden /> : <FileText className="size-5 text-accent-600" aria-hidden />;
    const lopHinh = 'flex size-11 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-slate-100';
    const lopTen = 'block max-w-full truncate text-left font-semibold text-navy-900 hover:underline';
    return (
      <li key={t.id} className="flex flex-wrap items-center gap-x-3 gap-y-1.5 py-2">
        {moXem ? <button onClick={() => setXem(t.id)} className={lopHinh} aria-label={`Xem ${t.ten}`}>{hinh}</button>
          : <a href={url} target="_blank" rel="noreferrer" className={lopHinh} aria-label={`Mở ${t.ten}`}>{hinh}</a>}
        <div className="min-w-0 flex-1 text-[13px]">
          {moXem ? <button onClick={() => setXem(t.id)} className={lopTen}>{t.ten}</button>
            : <a href={url} target="_blank" rel="noreferrer" className={lopTen}>{t.ten}</a>}
          <div className="truncate text-xs text-slate-500">{coTep(Number(t.co))} · {t.nguoi_tao || '—'} · {gioNgayVN(t.tao_luc)}</div>
          {t.ghi_chu && <div className="truncate text-xs text-slate-600">{t.ghi_chu}</div>}
          {/* xem theo việc thì tên việc đã ở đầu nhóm */}
          {t.viec && kieuXem !== 'viec' && <div className="mt-0.5 flex min-w-0"><span className="min-w-0 truncate" title={`Minh chứng của việc: ${t.viec}`}><Nhan mau="lam">Việc: {t.viec}</Nhan></span></div>}
        </div>
        {/* điện thoại: nhóm xuống dòng riêng, thẳng cột với tên tệp */}
        <div className="max-sm:order-last max-sm:basis-full max-sm:pl-14">
          {duocSua ? (
            <select value={t.nhom} onChange={(e) => doiNhom(t, e.target.value)} aria-label={`Nhóm của ${t.ten}`} title="Đổi nhóm tệp" className="o-nhap !h-9 !w-auto !px-2 text-xs">
              {NHOM.map(([k, ten]) => <option key={k} value={k}>{ten}</option>)}
            </select>
          ) : <Nhan>{TEN_NHOM[t.nhom] || 'Khác'}</Nhan>}
        </div>
        {chiaSe === 'sua' && duocSua && (
          <button onClick={() => doiChiaSe(t)} aria-pressed={!!t.chia_se_xuong} data-huong-dan="chia-se-xuong"
            title={t.chia_se_xuong ? 'Xưởng / lắp đặt đang xem được tệp này — bấm để thôi chia sẻ' : 'Cho xưởng / lắp đặt của deal xem và tải tệp này'}
            className={clsx('flex h-9 shrink-0 items-center gap-1 rounded-full border px-2.5 text-xs font-semibold transition max-sm:order-last',
              t.chia_se_xuong ? 'border-emerald-300 bg-emerald-50 text-emerald-700' : 'border-slate-200 text-slate-500 hover:bg-slate-50')}>
            <Factory className="size-3.5" aria-hidden />{t.chia_se_xuong ? 'Đã chia sẻ xưởng' : 'Chia sẻ xưởng'}</button>)}
        {chiaSe && !(chiaSe === 'sua' && duocSua) && t.chia_se_xuong && <Nhan mau="xanh">Đã chia sẻ xưởng</Nhan>}
        <a href={linkTaiVe(url, t.ten)} className="rounded p-2 text-slate-400 hover:bg-accent-50 hover:text-accent-700" aria-label={`Tải về ${t.ten}`} title="Tải về"><Download className="size-4" aria-hidden /></a>
        {duocSua && <button onClick={() => setXoa(t)} className="rounded p-2 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá ${t.ten}`} title="Xoá tệp"><Trash2 className="size-4" aria-hidden /></button>}
      </li>
    );
  };

  return (
    <div ref={goc} className={clsx('the relative space-y-4 p-5', keoTha && 'ring-2 ring-inset ring-accent-600')}
      onDragOver={(e) => { if (duocSua && e.dataTransfer.types.includes('Files')) { e.preventDefault(); setKeoTha(true); } }}
      onDragLeave={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) setKeoTha(false); }}
      onDrop={(e) => { if (!duocSua) return; e.preventDefault(); setKeoTha(false); taiLen([...e.dataTransfer.files]); }}>
      <div className="flex items-center gap-2">
        <h3 className={clsx(tieuDe, 'flex-1')}><Paperclip className="size-3.5" aria-hidden />Tệp{ds?.length ? ` (${ds.length})` : ''}</h3>
        {!!ds?.length && (
          <button onClick={taiZip} disabled={!!zip} className="nut nut-phu !h-9 text-[13px]" aria-label="Tải tất cả tệp thành một file ZIP"
            title="Gom mọi tệp thành một file ZIP, thư mục theo giai đoạn › việc; tệp không gắn việc vào thư mục Chung">
            {zip ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <FileArchive className="size-4" aria-hidden />}
            <span className="max-sm:sr-only">{zip ? `Đang gom ${zip.xong}/${zip.tong}` : 'Tải tất cả (ZIP)'}</span></button>
        )}
      </div>
      {zip && <p className="sr-only" role="status">Đang gom tệp {zip.xong} trên {zip.tong}</p>}
      <BaoLoi>{loi}</BaoLoi>
      {/* kiểu xem (không phải bộ lọc — mục 9): theo loại tệp có chip nhóm; theo việc gom giai đoạn › việc */}
      {!!ds?.length && (
        <div className="flex gap-1.5" role="group" aria-label="Kiểu xem tệp">
          {KIEU_XEM.map(([k, ten]) => (
            <button key={k} onClick={() => { setKieuXem(k); setLoc(''); }} aria-pressed={kieuXem === k}
              className={clsx('min-h-9 rounded border px-3 text-xs font-semibold transition',
                kieuXem === k ? 'border-navy-900 bg-navy-900 text-white' : 'border-slate-200 text-slate-600 hover:bg-slate-50')}>{ten}</button>
          ))}
        </div>
      )}
      {!!ds?.length && kieuXem === 'loai' && (
        <div className="-mx-1 flex gap-1.5 overflow-x-auto px-1 pb-1" role="group" aria-label="Lọc tệp theo nhóm">
          {[['', 'Tất cả'], ...NHOM].map(([k, ten]) => {
            const n = k ? ds.filter((t) => t.nhom === k).length : ds.length;
            return (
              <button key={k} onClick={() => setLoc(k)} aria-pressed={loc === k}
                className={clsx('min-h-9 shrink-0 whitespace-nowrap rounded-full border px-3 text-xs font-semibold transition',
                  loc === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 text-slate-600 hover:bg-slate-50', !n && loc !== k && 'opacity-60')}>
                {ten} <span className="so font-normal">{n}</span></button>
            );
          })}
        </div>
      )}
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="text-center text-[13px] text-slate-500">Chưa có tệp.{duocSua && ' Tải lên, kéo thả hoặc dán (Ctrl+V) báo giá, bản vẽ, ảnh hiện trạng…'}</p>
      ) : !hien.length ? (
        <p className="text-center text-[13px] text-slate-500">Chưa có tệp nào trong nhóm {TEN_NHOM[loc]}.{duocSua && ' Tệp tải lên lúc này sẽ vào nhóm này.'}</p>
      ) : kieuXem === 'viec' ? (
        <div className="space-y-4">
          {nhomViec.map((n) => (
            <section key={n.k} aria-label={n.k ? `${n.giaiDoan} › ${n.viec}` : 'Chung — tệp không gắn việc'}>
              <h4 className="flex flex-wrap items-baseline gap-x-2 border-b border-slate-100 pb-1 text-[13px] font-semibold text-navy-900">
                {n.k ? <><span className="nhan-nho text-slate-500">{n.giaiDoan}</span><span className="min-w-0 break-words">{n.viec}</span></>
                  : <span>Chung <span className="font-normal text-slate-500">— tệp không gắn việc</span></span>}
                <span className="so text-xs font-normal text-slate-500">{n.ds.length}</span>
              </h4>
              <ul className="divide-y divide-slate-100">{n.ds.map(dong)}</ul>
            </section>
          ))}
        </div>
      ) : (
        <ul className="divide-y divide-slate-100">{hien.map(dong)}</ul>
      )}
      {duocSua && (
        <div className="flex gap-2">
          <input value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} maxLength={1000} placeholder="Ghi chú cho tệp sắp tải (không bắt buộc)" aria-label="Ghi chú tệp" className="o-nhap !h-9 flex-1 text-[13px]" />
          <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiLen(f); }} />
          <button onClick={() => oTep.current.click()} disabled={!!dang} className="nut nut-phu !h-9 text-[13px]"
            title={dangTai ? `Đang tải ${dang}` : 'Tối đa 20 MB mỗi tệp. Cũng có thể kéo thả hoặc dán (Ctrl+V).'}>
            {dangTai ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Upload className="size-4" aria-hidden />}Tải lên</button>
        </div>
      )}
      {keoTha && <div className="pointer-events-none absolute inset-2 z-10 !mt-0 flex items-center justify-center rounded-xl bg-accent-50/90 text-sm font-semibold text-accent-700">Thả tệp vào đây để tải lên{loc ? ` nhóm ${TEN_NHOM[loc]}` : ''}</div>}
      {viTri >= 0 && <XemTep tep={dsXem[viTri]} url={link[dsXem[viTri].duong]} thu={viTri} tong={dsXem.length} truoc={buoc(-1)} sau={buoc(1)} dong={() => setXem(null)} />}
      {xoa && (
        <HopThoai tieuDe="Xoá tệp?" moTa={xoa.ten} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={xacNhanXoa} disabled={dang === 'xoa'} className="nut nut-huy">{dang === 'xoa' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Trash2 className="size-4" aria-hidden />}Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Tệp bị xoá khỏi thẻ và kho, không khôi phục được.</p>
        </HopThoai>
      )}
    </div>
  );
}
