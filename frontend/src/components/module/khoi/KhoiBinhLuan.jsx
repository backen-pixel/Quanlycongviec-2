/** Khối Bình luận & dòng thời gian của thẻ (188, 225, 226): hoạt động có loại + kết quả, @nhắc tên / @Tất cả, tệp đính kèm,
 *  sửa / xoá bình luận của mình, lọc Bình luận / Thay đổi, nháp tự lưu theo thẻ. Quyền do hàm SQL quyết; `goi` của ChiTietBanGhi tải lại thẻ. */
import { useEffect, useMemo, useRef, useState } from 'react';
import clsx from 'clsx';
import { ArrowRight, CircleDollarSign, Download, FileText, Handshake, Loader2, Mail, MessageCircle, MessageSquare, Paperclip, Pencil, Phone, Send, Sparkles, StickyNote, Trash2, Users, WandSparkles, X } from 'lucide-react';
import { useAuth } from '../../../lib/auth';
import { useTinhTrangAi } from '../../../lib/ai';
import api, { loiCua } from '../../../lib/api';
import { layClient } from '../../../lib/chat';
import { laAnh, tenAnToan, TOI_DA } from '../../../lib/chatTep';
import { chuCaiDau, gioNgayVN, ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../../HuyHieu';
import { NUT_CHU, TIEU_DE_KHOI } from '../Khoi';

const KHO = 'ban_ghi';
const TEP_TOI_DA = 10;   // khớp binh_luan_ban_ghi (225)
const TEN_COT = { tieu_de: 'tiêu đề', mo_ta: 'mô tả', phu_trach_id: 'người phụ trách', han_chot: 'hạn chót', uu_tien: 'ưu tiên',
  phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực', truong: 'trường thông tin' };
const LOAI_HD = { ghi_chu: ['Ghi chú', StickyNote], goi_dien: ['Gọi điện', Phone], gap_mat: ['Gặp mặt', Handshake],
  email: ['Email', Mail], zalo: ['Zalo', MessageCircle], bao_gia: ['Báo giá', FileText] };
const TAT_CA = { id: 'tat_ca', ho_ten: 'Tất cả' };
const luc = gioNgayVN;
const boDau = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').toLowerCase();

// khoá nháp = `nhap-binh-luan:<nhân viên>:<thẻ>` — theo người, để máy dùng chung không lộ nháp của người đăng nhập trước
const docNhap = (khoa) => { try { return localStorage.getItem(khoa) || ''; } catch { return ''; } };
const ghiNhap = (khoa, v) => { try { if (v) localStorage.setItem(khoa, v); else localStorage.removeItem(khoa); } catch { /* chế độ riêng tư */ } };

/** Biểu thức bắt link http(s) và @tên (tên dài xét trước để "@Nguyễn Văn An" không dừng ở "@Nguyễn Văn"). */
function reNoiDung(dsTen) {
  const ten = [...new Set([TAT_CA.ho_ten, ...dsTen])].filter(Boolean).sort((a, b) => b.length - a.length)
    .map((t) => t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'));
  return new RegExp(`(https?://[^\\s<>"]+|@(?:${ten.join('|')}))`, 'g');
}
/** Nội dung bình luận: tô @tên, biến URL thành link (chỉ http / https; dấu câu cuối URL để lại ngoài link). */
function NoiDung({ chu, re }) {
  return chu.split(re).map((p, i) => {
    if (i % 2 === 0) return p;
    if (p[0] === '@') return <b key={i} className="rounded bg-accent-50 px-1 font-semibold text-accent-700">{p}</b>;
    const duoi = p.match(/[.,;:!?)\]]+$/)?.[0] || '';
    const url = duoi ? p.slice(0, -duoi.length) : p;
    return <span key={i}><a href={url} target="_blank" rel="noreferrer noopener" className="break-all font-medium text-accent-700 underline hover:text-accent-600">{url}</a>{duoi}</span>;
  });
}

function TepDinhKem({ ds, link }) {
  if (!ds?.length) return null;
  return (
    <div className="mt-2 flex flex-wrap gap-2">
      {ds.map((t) => (laAnh(t) ? (
        <a key={t.id} href={link[t.duong]} target="_blank" rel="noreferrer" title={t.ten} aria-label={`Mở ảnh ${t.ten}`}
          className="block size-20 overflow-hidden rounded-lg bg-slate-100">
          {link[t.duong] && <img src={link[t.duong]} alt="" loading="lazy" className="size-full object-cover" />}</a>
      ) : (
        <a key={t.id} href={link[t.duong] && `${link[t.duong]}&download=${encodeURIComponent(t.ten)}`} title={`Tải ${t.ten}`}
          className="inline-flex min-h-10 max-w-full items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-2.5 text-[13px] font-medium text-accent-700 hover:bg-accent-50">
          <Download className="size-4 shrink-0" aria-hidden /><span className="truncate">{t.ten}</span></a>
      )))}
    </div>
  );
}

function DongThoiGian({ ds, re, link, sua, datSua, luuSua, hoiXoa, dang }) {
  const icon = { binh_luan: MessageSquare, tao: Sparkles, buoc: ArrowRight, sua: Pencil, gia_tri: CircleDollarSign, nguoi: Users };
  return (
    <ol className="space-y-3">
      {ds.map((x, i) => {
        const hd = x.loai === 'binh_luan' && x.loai_hd && x.loai_hd !== 'ghi_chu' ? LOAI_HD[x.loai_hd] : null;
        const Icon = hd?.[1] || icon[x.loai] || Pencil;
        const dangSua = sua && sua.id === x.id;
        // cột đã có dòng "cũ → mới" riêng thì không nhắc lại trong câu "Sửa …"
        const cotKhac = (x.cot_doi || []).filter((c) => !(c === 'han_chot' && x.doi?.han_chot) && !(c === 'phu_trach_id' && x.doi?.phu_trach));
        return (
          <li key={x.id || i} className="flex gap-3">
            <span className={clsx('mt-0.5 flex size-7 shrink-0 items-center justify-center rounded-full', x.loai === 'binh_luan' ? 'bg-accent-50 text-accent-700' : 'bg-slate-100 text-slate-500')}>
              <Icon className="size-3.5" aria-hidden /></span>
            <div className="min-w-0 flex-1 text-[13px]">
              <div className="flex flex-wrap items-center gap-x-1.5 text-xs text-slate-500">
                <b className="font-semibold text-slate-700">{x.nguoi || 'Hệ thống'}</b><span>· {luc(x.luc)}</span>
                {hd && <Nhan mau="lam">{hd[0]}</Nhan>}
                {x.sua_luc && <span title={`Sửa lúc ${luc(x.sua_luc)}`}>· đã sửa</span>}
                {x.cua_toi && !dangSua && (
                  <span className="ml-auto flex">
                    <button type="button" onClick={() => datSua({ id: x.id, noi_dung: x.noi_dung, ket_qua: x.ket_qua || '' })} className={NUT_CHU}>Sửa</button>
                    <button type="button" onClick={() => hoiXoa(x)} className={clsx(NUT_CHU, '!text-rose-700 hover:!bg-rose-50')}>Xoá</button>
                  </span>)}
              </div>
              {x.loai === 'binh_luan' && (dangSua ? (
                <form onSubmit={luuSua} className="mt-1 space-y-2">
                  <textarea autoFocus rows={3} value={sua.noi_dung} maxLength={5000} onChange={(e) => datSua({ ...sua, noi_dung: e.target.value })}
                    onKeyDown={(e) => {
                      if (e.key === 'Escape') { e.stopPropagation(); datSua(null); }
                      if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
                    }}
                    className="o-nhap !h-auto py-2" aria-label="Sửa bình luận" />
                  {hd && <label className="block"><span className="nhan-truong">Kết quả</span>
                    <input value={sua.ket_qua} maxLength={500} onChange={(e) => datSua({ ...sua, ket_qua: e.target.value })} className="o-nhap" /></label>}
                  <div className="flex justify-end gap-2">
                    <button type="button" onClick={() => datSua(null)} className="nut nut-phu !h-9">Huỷ</button>
                    <button disabled={dang || !sua.noi_dung.trim()} className="nut nut-chinh !h-9">Lưu bình luận</button>
                  </div>
                </form>
              ) : (
                <div className="mt-1 rounded-lg bg-slate-50 px-3 py-2">
                  <p className="whitespace-pre-wrap break-words"><NoiDung chu={x.noi_dung} re={re} /></p>
                  {x.ket_qua && <p className="mt-1 break-words text-slate-600"><span className="font-semibold">Kết quả:</span> {x.ket_qua}</p>}
                  <TepDinhKem ds={x.tep} link={link} />
                </div>
              ))}
              {x.loai === 'tao' && <p>Tạo bản ghi</p>}
              {x.loai === 'buoc' && <p>Chuyển <b>{x.tu_buoc}</b> → <b>{x.den_buoc}</b>{x.ly_do && <span className="block text-slate-500">Lý do: {x.ly_do}</span>}</p>}
              {x.loai === 'sua' && (cotKhac.length > 0 || !x.doi) && <p>Sửa {cotKhac.map((c) => TEN_COT[c] || c).join(', ') || 'thông tin'}</p>}
              {x.doi?.han_chot && <p>Hạn chót: <b className="so">{x.doi.han_chot.cu ? ngayVN(x.doi.han_chot.cu) : 'chưa đặt'}</b> → <b className="so">{x.doi.han_chot.moi ? ngayVN(x.doi.han_chot.moi) : 'bỏ hạn'}</b></p>}
              {x.doi?.phu_trach && <p>Phụ trách: <b>{x.doi.phu_trach.cu || 'chưa giao'}</b> → <b>{x.doi.phu_trach.moi || 'chưa giao'}</b></p>}
              {x.loai === 'gia_tri' && <p>Cập nhật giá trị tiền</p>}
              {x.loai === 'nguoi' && <p>Cập nhật người tham gia</p>}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

/** ds = dong_thoi_gian của chi_tiet_ban_ghi; nguoiDs = đồng nghiệp (để tô @tên); duocTep = có quyền sửa thẻ (tải tệp cần quyền này);
 *  goi(fn) → true khi xong và thẻ đã tải lại. Gắn kèm key={id} để đổi thẻ là đổi nháp. */
// kieu (chia tab như QLCV1): 'binh_luan' = chỉ bình luận / hoạt động; 'lich_su' = chỉ thay đổi, không ô nhập; bỏ trống = cả hai, có chip lọc
export default function KhoiBinhLuan({ id, ds, nguoiDs, duocTep, goi, dang, kieu }) {
  const { congTy, toi } = useAuth();
  const khoaNhap = `nhap-binh-luan:${toi?.nhan_vien?.id}:${id}`;
  const [bl, setBl] = useState(() => docNhap(khoaNhap));
  const [loai, setLoai] = useState('ghi_chu');
  const [ketQua, setKetQua] = useState('');
  const [tep, setTep] = useState([]);        // tệp đã tải lên thẻ, chờ gắn vào bình luận: { id, ten }
  const [dangTai, setDangTai] = useState('');
  const [loiTep, setLoiTep] = useState('');
  const [locChon, setLoc] = useState(null);  // null = tất cả | 'binh_luan' | 'thay_doi'
  const loc = kieu === 'lich_su' ? 'thay_doi' : kieu === 'binh_luan' ? 'binh_luan' : locChon;
  const [sua, setSua] = useState(null);      // { id, noi_dung, ket_qua } đang sửa
  const [xoa, setXoa] = useState(null);
  const [link, setLink] = useState({});
  // @nhắc tên (188, như chat 018): danh sách người xem được thẻ tải khi gõ @ lần đầu
  const [nguoiNhac, setNguoiNhac] = useState(null);
  const [goiY, setGoiY] = useState(null); // chữ đang gõ sau "@"
  const oBl = useRef(null);
  const oTep = useRef(null);
  const aiSan = useTinhTrangAi(congTy?.id)?.san_sang;
  const [ai, setAi] = useState({}); // { dang: 'tom_tat' | 'binh_luan', tom_tat, loi }

  const datBl = (v) => { setBl(v); ghiNhap(khoaNhap, v); };
  // AI viết hộ: chỉ trả chữ — tóm tắt hiện trong khung, bình luận điền vào ô để người dùng sửa rồi tự bấm gửi
  async function vietAi(kieu) {
    setAi((x) => ({ ...x, dang: kieu, loi: '' }));
    try {
      const r = await api.post('/ai/viet', { ban_ghi_id: id, kieu, ...(kieu === 'binh_luan' && bl.trim() && { y: bl.trim().slice(0, 1000) }) });
      if (kieu === 'binh_luan') datBl(r.data.chu); else setAi((x) => ({ ...x, tom_tat: r.data.chu }));
      setAi((x) => ({ ...x, dang: null }));
    } catch (e) { setAi((x) => ({ ...x, dang: null, loi: loiCua(e) })); }
  }

  const re = useMemo(() => reNoiDung((nguoiDs || []).map((n) => n.ho_ten)), [nguoiDs]);
  // link xem tệp đính kèm (ký 1 giờ). shortcut: không ký lại khi hết hạn — mở lại thẻ là có link mới; nâng cấp nếu người dùng để ngăn mở quá 1 giờ
  const duongs = useMemo(() => [...new Set(ds.flatMap((x) => (x.tep || []).map((t) => t.duong)))], [ds]);
  useEffect(() => {
    const can = duongs.filter((p) => !link[p]);
    if (!can.length) return undefined;
    let con = true;
    layClient().then((sb) => sb.storage.from(KHO).createSignedUrls(can, 3600))
      .then(({ data }) => con && setLink((l) => ({ ...l, ...Object.fromEntries((data || []).filter((k) => k.signedUrl).map((k) => [k.path, k.signedUrl])) })))
      .catch(() => {});
    return () => { con = false; };
  }, [duongs]); // eslint-disable-line react-hooks/exhaustive-deps

  const nguoiHop = goiY === null || !nguoiNhac ? [] : nguoiNhac.filter((m) => boDau(m.ho_ten).includes(boDau(goiY)));
  const goiYDs = goiY === null ? [] : [...(boDau(TAT_CA.ho_ten).includes(boDau(goiY)) ? [TAT_CA] : []), ...nguoiHop].slice(0, 6);
  const taiNguoiNhac = () => api.get(`/ban-ghi/${id}/nguoi-nhac`).then((r) => { setNguoiNhac(r.data); return r.data; }).catch(() => { setNguoiNhac(null); return []; });
  function doiBl(v, viTri) {
    datBl(v);
    const m = v.slice(0, viTri).match(/(?:^|\s)@([^\s@]{0,30})$/);
    setGoiY(m ? m[1] : null);
    if (m && !nguoiNhac) { setNguoiNhac([]); taiNguoiNhac(); }
  }
  function chonNhac(m) {
    const el = oBl.current; const viTri = el.selectionStart;
    const truoc = bl.slice(0, viTri).replace(/@([^\s@]{0,30})$/, `@${m.ho_ten} `);
    datBl(truoc + bl.slice(viTri)); setGoiY(null);
    requestAnimationFrame(() => { el.focus(); el.setSelectionRange(truoc.length, truoc.length); });
  }

  // Tệp đi qua khối Tệp sẵn có: tải lên kho "ban_ghi/<thẻ>/…", ghi dòng bằng POST /ban-ghi/:id/tep, giữ id để gửi kèm bình luận
  async function taiLen(files) {
    if (dangTai) { setLoiTep('Đang tải tệp khác lên — chờ xong rồi dán lại.'); return; } // nút bị khoá nhưng dán vẫn tới đây
    setLoiTep('');
    if (tep.length + files.length > TEP_TOI_DA) { setLoiTep(`Mỗi bình luận tối đa ${TEP_TOI_DA} tệp`); return; }
    const sb = await layClient();
    for (const f of files) {
      if (f.size > TOI_DA) { setLoiTep(`"${f.name}" lớn hơn 20 MB`); continue; }
      setDangTai(f.name);
      const duong = `${id}/${crypto.randomUUID()}/${tenAnToan(f.name)}`;
      const { error } = await sb.storage.from(KHO).upload(duong, f, { contentType: f.type || 'application/octet-stream', upsert: false });
      if (error) { setLoiTep(/mime|type/i.test(error.message) ? `Không nhận loại tệp "${f.name}"` : `Không tải lên được "${f.name}"`); continue; }
      try { const r = await api.post(`/ban-ghi/${id}/tep`, { duong, ten: f.name }); setTep((x) => [...x, { id: r.data.id, ten: f.name }]); } catch (e) { setLoiTep(loiCua(e)); }
    }
    setDangTai('');
  }

  const guiBl = async (e) => {
    e.preventDefault();
    if (dang || dangTai) return;   // Ctrl+Enter không qua nút Gửi đang khoá: chặn gửi đôi và gửi khi tệp chưa tải xong
    const noiDung = bl.trim() || tep.map((t) => t.ten).join(', ');   // chỉ gửi tệp thì lấy tên tệp làm nội dung
    if (!noiDung) return;
    // nháp khôi phục có sẵn "@tên" mà chưa gõ @ lần nào trong phiên này → vẫn phải tra id người được nhắc
    const dsNhac = bl.includes('@') && !nguoiNhac?.length ? await taiNguoiNhac() : nguoiNhac || [];
    const nhac = dsNhac.filter((m) => bl.includes(`@${m.ho_ten}`)).map((m) => m.id).slice(0, 20);
    const than = { noi_dung: noiDung, nhac, loai, ket_qua: loai === 'ghi_chu' ? null : ketQua.trim() || null,
      tep: tep.map((t) => t.id), tat_ca: bl.includes(`@${TAT_CA.ho_ten}`) };
    if (await goi(() => api.post(`/ban-ghi/${id}/binh-luan`, than))) { datBl(''); setGoiY(null); setKetQua(''); setTep([]); setLoai('ghi_chu'); }
  };
  const luuSua = async (e) => {
    e.preventDefault();
    if (dang || !sua.noi_dung.trim()) return;
    if (await goi(() => api.patch(`/ban-ghi/${id}/binh-luan/${sua.id}`, { noi_dung: sua.noi_dung, ket_qua: sua.ket_qua.trim() || null }))) setSua(null);
  };
  const xacNhanXoa = async () => { await goi(() => api.delete(`/ban-ghi/${id}/binh-luan/${xoa.id}`)); setXoa(null); };

  const dsLoc = loc ? ds.filter((x) => (x.loai === 'binh_luan') === (loc === 'binh_luan')) : ds;

  return (
    <div className="the p-5">
      <div className="mb-3 flex items-center gap-2">
        <h3 className={clsx(TIEU_DE_KHOI, 'flex-1')}><MessageSquare aria-hidden />{kieu === 'lich_su' ? 'Lịch sử thay đổi' : kieu === 'binh_luan' ? 'Bình luận & hoạt động' : 'Bình luận & dòng thời gian'}</h3>
        {aiSan && kieu !== 'lich_su' && <button onClick={() => vietAi('tom_tat')} disabled={!!ai.dang}
          className="flex items-center gap-1 rounded-full bg-violet-50 px-2.5 py-1 text-xs font-semibold text-violet-700 hover:bg-violet-100 disabled:opacity-50">
          {ai.dang === 'tom_tat' ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <Sparkles className="size-3.5" aria-hidden />}Tóm tắt</button>}
      </div>
      {ai.loi && <p className="mb-3 rounded-lg bg-rose-50 px-3 py-2 text-[13px] text-rose-700">{ai.loi}</p>}
      {ai.tom_tat && (
        <div className="mb-4 rounded-xl border border-violet-200 bg-violet-50/60 p-3 text-[13px]">
          <div className="mb-1 flex items-center gap-1.5 text-xs font-semibold text-violet-700"><Sparkles className="size-3.5" aria-hidden />Tóm tắt bởi AI — có thể sai, kiểm lại
            <button onClick={() => setAi((x) => ({ ...x, tom_tat: null }))} className="ml-auto rounded p-0.5 hover:bg-violet-100" aria-label="Đóng tóm tắt"><X className="size-3.5" /></button></div>
          <p className="whitespace-pre-wrap leading-relaxed text-slate-700">{ai.tom_tat}</p>
        </div>
      )}
      {kieu !== 'lich_su' && <form onSubmit={guiBl} className="mb-4 space-y-2">
        <div className="flex flex-wrap gap-1.5" role="radiogroup" aria-label="Loại hoạt động">
          {Object.entries(LOAI_HD).map(([k, [ten, Icon]]) => (
            <button key={k} type="button" role="radio" aria-checked={loai === k} onClick={() => setLoai(k)}
              className={clsx('flex min-h-10 items-center gap-1.5 rounded-full border px-3 text-xs font-semibold transition lg:min-h-9',
                loai === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:border-slate-300 hover:text-slate-900')}>
              <Icon className="size-3.5" aria-hidden />{ten}</button>))}
        </div>
        <div className="relative">
          <textarea ref={oBl} rows={3} value={bl} onChange={(e) => doiBl(e.target.value, e.target.selectionStart)} maxLength={5000}
            placeholder={loai === 'ghi_chu' ? 'Bình luận — gõ @ để nhắc tên' : `Nội dung ${LOAI_HD[loai][0].toLowerCase()} — gõ @ để nhắc tên`}
            onKeyDown={(e) => {
              if (goiYDs.length && (e.key === 'Enter' || e.key === 'Tab')) { e.preventDefault(); chonNhac(goiYDs[0]); return; }
              if (e.key === 'Escape' && goiY !== null) { e.stopPropagation(); setGoiY(null); return; }
              if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
            }}
            // chép ô từ Excel / Word: bảng tạm có cả chữ lẫn ảnh chụp vùng chép → có chữ thì để dán chữ như thường
            onPaste={(e) => { const f = [...e.clipboardData.files]; if (f.length && duocTep && !e.clipboardData.getData('text/plain')) { e.preventDefault(); taiLen(f); } }}
            onBlur={() => setGoiY(null)}
            className="o-nhap !h-auto py-2" aria-label="Bình luận" />
          {goiYDs.length > 0 && (
            <ul className="absolute inset-x-0 top-full z-10 mt-1 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-lg" role="listbox" aria-label="Nhắc tên">
              {goiYDs.map((m, i) => (
                <li key={m.id}><button type="button" role="option" aria-selected={i === 0}
                  onMouseDown={(e) => { e.preventDefault(); chonNhac(m); }}
                  className={clsx('flex w-full items-center gap-2 px-3 py-2 text-left text-[13px] hover:bg-slate-50', i === 0 && 'bg-slate-50')}>
                  {m === TAT_CA
                    ? <><span className="flex size-6 items-center justify-center rounded-full bg-accent-50 text-accent-700"><Users className="size-3.5" aria-hidden /></span>
                      <span><b className="font-semibold">Tất cả</b> <span className="text-slate-500">— người phụ trách và người tham gia</span></span></>
                    : <><ChuCai chu={chuCaiDau(m.ho_ten)} co="ti" />{m.ho_ten}</>}</button></li>))}
            </ul>
          )}
        </div>
        {loai !== 'ghi_chu' && (
          <label className="block"><span className="nhan-truong">Kết quả</span>
            <input value={ketQua} onChange={(e) => setKetQua(e.target.value)} maxLength={500} className="o-nhap" /></label>)}
        {tep.length > 0 && (
          <ul className="flex flex-wrap gap-1.5" aria-label="Tệp sẽ gửi kèm">
            {tep.map((t) => (
              <li key={t.id} className="flex max-w-full items-center gap-1 rounded-lg bg-slate-100 py-1 pl-2.5 pr-1 text-xs font-medium text-slate-700">
                <Paperclip className="size-3.5 shrink-0 text-slate-500" aria-hidden /><span className="truncate">{t.ten}</span>
                <button type="button" onClick={() => setTep((x) => x.filter((y) => y.id !== t.id))} className="rounded p-2 text-slate-500 hover:bg-slate-200 lg:p-1"
                  aria-label={`Bỏ ${t.ten} khỏi bình luận`} title="Bỏ khỏi bình luận — tệp vẫn nằm ở khối Tệp của thẻ"><X className="size-3.5" /></button>
              </li>))}
          </ul>)}
        <BaoLoi>{loiTep}</BaoLoi>
        <div className="flex justify-end gap-2">
          {duocTep && <>
            <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; if (f.length) taiLen(f); }} />
            <button type="button" onClick={() => oTep.current.click()} disabled={!!dangTai} className="nut nut-phu !h-9 !px-3"
              aria-label="Đính kèm tệp" title={dangTai ? `Đang tải ${dangTai}` : 'Đính kèm tệp (tối đa 20 MB mỗi tệp) — hoặc dán ảnh vào ô bình luận'}>
              {dangTai ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Paperclip className="size-4" aria-hidden />}</button>
          </>}
          {aiSan && <button type="button" onClick={() => vietAi('binh_luan')} disabled={!!ai.dang} title={bl.trim() ? 'AI viết lại ý bạn đã gõ cho rõ ràng' : 'AI soạn nháp bình luận từ tình hình việc'}
            className="nut nut-phu !h-9 !px-3 text-violet-700" aria-label="Soạn bình luận bằng AI">
            {ai.dang === 'binh_luan' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <WandSparkles className="size-4" aria-hidden />}</button>}
          <button disabled={dang || !!dangTai || !(bl.trim() || tep.length)} className="nut nut-chinh !h-9"><Send className="size-4" aria-hidden />Gửi</button>
        </div>
      </form>}
      {/* kiểu xem của dòng thời gian (không phải bộ lọc dữ liệu — mục 9): bấm lại chip đang chọn để xem tất cả */}
      {!kieu && <div className="mb-3 flex flex-wrap gap-1.5" role="group" aria-label="Xem dòng thời gian">
        {[['binh_luan', 'Bình luận'], ['thay_doi', 'Thay đổi']].map(([k, t]) => (
          <button key={k} type="button" aria-pressed={loc === k} onClick={() => setLoc(loc === k ? null : k)}
            className={clsx('min-h-10 rounded-full border px-3 text-xs font-semibold transition lg:min-h-9',
              loc === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:border-slate-300 hover:text-slate-900')}>
            {t} <span className="so font-medium opacity-70">{ds.filter((x) => (x.loai === 'binh_luan') === (k === 'binh_luan')).length}</span></button>))}
      </div>}
      {dsLoc.length
        ? <DongThoiGian ds={dsLoc} re={re} link={link} sua={sua} datSua={setSua} luuSua={luuSua} hoiXoa={setXoa} dang={dang} />
        : <p className="py-10 text-center text-[13px] text-slate-500">{loc === 'binh_luan' ? 'Chưa có bình luận nào. Viết bình luận đầu tiên ở ô phía trên.' : 'Chưa có thay đổi nào được ghi lại.'}</p>}
      {xoa && (
        <HopThoai tieuDe="Xoá bình luận?" moTa={<span className="break-words">{xoa.noi_dung.length > 120 ? `${xoa.noi_dung.slice(0, 120)}…` : xoa.noi_dung}</span>} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={xacNhanXoa} disabled={dang} className="nut nut-huy">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Trash2 className="size-4" aria-hidden />}Xoá bình luận</button></>}>
          <p className="text-[13px] text-slate-600">Bình luận bị xoá hẳn, không khôi phục được.{xoa.tep?.length > 0 && ' Tệp đính kèm vẫn nằm ở khối Tệp của thẻ.'}</p>
        </HopThoai>
      )}
    </div>
  );
}
