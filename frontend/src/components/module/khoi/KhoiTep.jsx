/** Khối Tệp của thẻ (060) — hiện khi module bật "tep". Tải lên thẳng kho "ban_ghi/<thẻ>/…" rồi API ghi dòng (cỡ, loại lấy từ kho). */
import { useEffect, useRef, useState } from 'react';
import { FileText, Loader2, Paperclip, Trash2, Upload } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { layClient } from '../../../lib/chat';
import { coTep, laAnh, tenAnToan, TOI_DA } from '../../../lib/chatTep';
import { gioNgayVN } from '../../../lib/dinhDang';
import { BaoLoi, HopThoai } from '../../HuyHieu';

const KHO = 'ban_ghi';
const tieuDe = 'flex items-center gap-1.5 text-[12px] font-bold uppercase tracking-wide text-slate-500';

export default function KhoiTep({ id, duocSua }) {
  const [ds, setDs] = useState(null);
  const [link, setLink] = useState({});
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState('');
  const [ghiChu, setGhiChu] = useState('');
  const [xoa, setXoa] = useState(null);
  const oTep = useRef(null);

  async function tai() {
    try {
      const { data } = await api.get(`/ban-ghi/${id}/tep`);
      setDs(data);
      if (data.length) {
        const sb = await layClient();
        const { data: ky } = await sb.storage.from(KHO).createSignedUrls(data.map((t) => t.duong), 3600);
        setLink(Object.fromEntries((ky || []).map((x) => [x.path, x.signedUrl])));
      }
    } catch (e) { setDs((x) => x || []); setLoi(loiCua(e)); }
  }
  useEffect(() => { setDs(null); setLoi(''); tai(); }, [id]); // eslint-disable-line react-hooks/exhaustive-deps

  async function taiLen(files) {
    setLoi('');
    const sb = await layClient();
    for (const f of files) {
      if (f.size > TOI_DA) { setLoi(`"${f.name}" lớn hơn 20 MB`); continue; }
      setDang(f.name);
      const duong = `${id}/${crypto.randomUUID()}/${tenAnToan(f.name)}`;
      const { error } = await sb.storage.from(KHO).upload(duong, f, { contentType: f.type || 'application/octet-stream', upsert: false });
      if (error) { setLoi(/mime|type/i.test(error.message) ? `Không nhận loại tệp "${f.name}"` : `Không tải lên được "${f.name}"`); continue; }
      try { await api.post(`/ban-ghi/${id}/tep`, { duong, ten: f.name, ghi_chu: ghiChu.trim() || null }); } catch (e) { setLoi(loiCua(e)); }
    }
    setDang(''); setGhiChu(''); tai();
  }

  async function xacNhanXoa() {
    setDang('xoa');
    try { await api.delete(`/ban-ghi/${id}/tep/${xoa.id}`); setXoa(null); await tai(); } catch (e) { setLoi(loiCua(e)); setXoa(null); } finally { setDang(''); }
  }

  return (
    <div className="the space-y-3 p-4">
      <h3 className={tieuDe}><Paperclip className="size-3.5" aria-hidden />Tệp{ds?.length ? ` (${ds.length})` : ''}</h3>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : !ds.length ? (
        <p className="py-4 text-center text-[13px] text-slate-500">Chưa có tệp.{duocSua && ' Tải lên báo giá, bản vẽ, ảnh hiện trạng…'}</p>
      ) : (
        <ul className="divide-y divide-slate-100">
          {ds.map((t) => (
            <li key={t.id} className="flex items-center gap-3 py-2">
              <a href={link[t.duong]} target="_blank" rel="noreferrer" className="flex size-11 shrink-0 items-center justify-center overflow-hidden rounded-lg bg-slate-100" aria-label={`Mở ${t.ten}`}>
                {laAnh(t) && link[t.duong] ? <img src={link[t.duong]} alt="" className="size-full object-cover" /> : <FileText className="size-5 text-accent-600" aria-hidden />}
              </a>
              <div className="min-w-0 flex-1 text-[13px]">
                <a href={link[t.duong]} target="_blank" rel="noreferrer" className="block truncate font-semibold text-navy-900 hover:underline">{t.ten}</a>
                <div className="truncate text-[11.5px] text-slate-500">{coTep(Number(t.co))} · {t.nguoi_tao || '—'} · {gioNgayVN(t.tao_luc)}</div>
                {t.ghi_chu && <div className="truncate text-[12px] text-slate-600">{t.ghi_chu}</div>}
              </div>
              {duocSua && <button onClick={() => setXoa(t)} className="rounded p-2 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá ${t.ten}`} title="Xoá tệp"><Trash2 className="size-4" /></button>}
            </li>
          ))}
        </ul>
      )}
      {duocSua && (
        <div className="flex gap-2">
          <input value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} maxLength={1000} placeholder="Ghi chú cho tệp sắp tải (không bắt buộc)" aria-label="Ghi chú tệp" className="o-nhap !h-9 flex-1 text-[13px]" />
          <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; if (f.length) taiLen(f); }} />
          <button onClick={() => oTep.current.click()} disabled={!!dang} className="nut nut-phu !h-9 text-[13px]" title={dang && dang !== 'xoa' ? `Đang tải ${dang}` : 'Tối đa 20 MB mỗi tệp'}>
            {dang && dang !== 'xoa' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Upload className="size-4" aria-hidden />}Tải lên</button>
        </div>
      )}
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
