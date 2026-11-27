/** Khối Bình luận & dòng thời gian của thẻ (188, 225, 226, 243): hoạt động có loại + kết quả, @nhắc tên / @Tất cả, tệp đính kèm,
 *  sửa / xoá bình luận của mình, lọc Bình luận / Thay đổi, nháp tự lưu theo thẻ; 243: trả lời theo luồng một cấp, cảm xúc,
 *  "Đã xem" dưới bình luận mới nhất của mình, bình luận riêng tư. Quyền do hàm SQL quyết; `goi` của ChiTietBanGhi tải lại thẻ.
 *  246: bình luận người khác gửi hiện ngay (kênh realtime "the:<thẻ>", chỉ mang mã → tải lại qua API), tin mẫu trả lời nhanh,
 *  lệnh "/task <Loại>: nội dung" mở hộp Phân công phát sinh điền sẵn (QLCV1 CommentSlashTaskForm). */
import { useEffect, useMemo, useRef, useState } from 'react';
import clsx from 'clsx';
import { ArrowRight, ArrowUp, CircleDollarSign, Download, Eye, FileText, Handshake, Loader2, Lock, Mail, MessageCircle, MessageSquare, Paperclip, Pencil, Phone, Reply, Send, SmilePlus, Sparkles, StickyNote, Trash2, Users, WandSparkles, Wrench, X } from 'lucide-react';
import { useAuth } from '../../../lib/auth';
import { useTinhTrangAi } from '../../../lib/ai';
import api, { loiCua } from '../../../lib/api';
import { layClient } from '../../../lib/chat';
import { laAnh, tenAnToan, TOI_DA } from '../../../lib/chatTep';
import { chuCaiDau, gioNgayVN, ngayVN } from '../../../lib/dinhDang';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../../HuyHieu';
import { NUT_CHU, TIEU_DE_KHOI } from '../Khoi';
import { HopPhanCong } from './KhoiPhanCong';

const KHO = 'ban_ghi';
const TEP_TOI_DA = 10;   // khớp binh_luan_ban_ghi (225)
const TEN_COT = { tieu_de: 'tiêu đề', mo_ta: 'mô tả', phu_trach_id: 'người phụ trách', han_chot: 'hạn chót', uu_tien: 'ưu tiên',
  phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực', truong: 'trường thông tin' };
const LOAI_HD = { ghi_chu: ['Ghi chú', StickyNote], goi_dien: ['Gọi điện', Phone], gap_mat: ['Gặp mặt', Handshake],
  email: ['Email', Mail], zalo: ['Zalo', MessageCircle], bao_gia: ['Báo giá', FileText] };
const TAT_CA = { id: 'tat_ca', ho_ten: 'Tất cả' };
// 243: mã lưu trong DB (ban_ghi_binh_luan_cam_xuc) → emoji hiện + tên đọc
const CAM_XUC = [['like', '👍', 'Thích'], ['tim', '❤️', 'Yêu thích'], ['cuoi', '😄', 'Vui'], ['ngac_nhien', '😮', 'Ngạc nhiên'], ['buon', '😢', 'Buồn'], ['xong', '✅', 'Đã xong']];
const luc = gioNgayVN;
const LENH_TASK = /^\/\s*(?:task|viec|việc)(?![^\s:])\s*([\s\S]*)$/i;   // "/task <Loại>: nội dung" hoặc "/task nội dung"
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

/** 243: hàng cảm xúc (số theo loại, rê chuột thấy ai thả) + nút chọn cảm xúc + "Trả lời" (chỉ bình luận gốc — luồng một cấp). */
function TuongTac({ x, tl, cap2 }) {
  const mo = tl.moCx === x.id;
  const chip = 'inline-flex min-h-10 items-center gap-1 rounded-full border px-2 text-xs lg:min-h-8';
  return (
    <div className="mt-1 flex flex-wrap items-center gap-1">
      {(x.cam_xuc || []).map((c) => {
        const [, e, ten] = CAM_XUC.find((k) => k[0] === c.ma) || [];
        if (!e) return null;
        return (
          <button key={c.ma} type="button" onClick={() => tl.thaCamXuc(x, c.ma)} aria-pressed={c.cua_toi}
            title={`${ten}: ${c.nguoi.join(', ')}`} aria-label={`${ten}, ${c.nguoi.length} người: ${c.nguoi.join(', ')}`}
            className={clsx(chip, c.cua_toi ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:bg-slate-50')}>
            <span aria-hidden>{e}</span><span className="so font-semibold">{c.nguoi.length}</span></button>
        );
      })}
      <button type="button" onClick={() => tl.datMoCx(mo ? null : x.id)} aria-expanded={mo} aria-label="Thả cảm xúc" title="Thả cảm xúc"
        className="inline-flex min-h-10 items-center rounded-full px-2 text-slate-500 hover:bg-slate-100 lg:min-h-8"><SmilePlus className="size-4" aria-hidden /></button>
      {mo && (
        <span role="group" aria-label="Chọn cảm xúc" className="flex rounded-full border border-slate-200 bg-white px-1">
          {CAM_XUC.map(([ma, e, ten]) => (
            <button key={ma} type="button" onClick={() => { tl.datMoCx(null); tl.thaCamXuc(x, ma); }} title={ten} aria-label={ten}
              onKeyDown={(ev) => { if (ev.key === 'Escape') { ev.stopPropagation(); tl.datMoCx(null); } }}
              className="flex size-10 items-center justify-center rounded-full hover:bg-slate-100 lg:size-8"><span aria-hidden>{e}</span></button>))}
        </span>
      )}
      {!cap2 && <button type="button" onClick={() => tl.datTraLoi({ id: x.id, noi_dung: '' })} className={NUT_CHU}>
        <Reply className="mr-1 size-3.5" aria-hidden />Trả lời</button>}
    </div>
  );
}

// tl (243, chỉ tab Bình luận): { con: Map gốc → trả lời (cũ trước), daXem, thaCamXuc, moCx, datMoCx, traLoi, datTraLoi, guiTraLoi }
function DongThoiGian({ ds, re, link, sua, datSua, luuSua, hoiXoa, dang, tl }) {
  const icon = { binh_luan: MessageSquare, tao: Sparkles, buoc: ArrowRight, sua: Pencil, gia_tri: CircleDollarSign, nguoi: Users };
  const laCon = new Set([...(tl?.con?.values() || [])].flat().map((x) => x.id));
  const mot = (x, i, cap2) => {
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
                {x.rieng && <span title="Riêng tư: chỉ người viết, người được @nhắc và người phụ trách thẻ xem được"><Nhan mau="vang"><Lock className="size-3" aria-hidden />Riêng tư</Nhan></span>}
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
              {tl && x.loai === 'binh_luan' && !dangSua && <TuongTac x={x} tl={tl} cap2={cap2} />}
              {x.id && tl?.daXem?.binh_luan_id === x.id && tl.daXem.nguoi.length > 0 && (
                <p className="mt-1 flex items-center gap-1 text-xs text-slate-500"><Eye className="size-3.5 shrink-0" aria-hidden />Đã xem: {tl.daXem.nguoi.join(', ')}</p>)}
              {x.id && tl?.traLoi?.id === x.id && (
                <form onSubmit={tl.guiTraLoi} className="mt-2 space-y-2">
                  <textarea autoFocus rows={2} value={tl.traLoi.noi_dung} maxLength={5000} onChange={(e) => tl.datTraLoi({ ...tl.traLoi, noi_dung: e.target.value })}
                    onKeyDown={(e) => {
                      if (e.key === 'Escape') { e.stopPropagation(); tl.datTraLoi(null); }
                      if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
                    }}
                    placeholder={`Trả lời ${x.nguoi || ''} — gõ @tên để nhắc thêm người`} className="o-nhap !h-auto py-2" aria-label={`Trả lời bình luận của ${x.nguoi || ''}`} />
                  {x.rieng && <p className="flex items-center gap-1 text-xs text-slate-500"><Lock className="size-3.5 shrink-0" aria-hidden />Trả lời cũng riêng tư như bình luận gốc.</p>}
                  <div className="flex justify-end gap-2">
                    <button type="button" onClick={() => tl.datTraLoi(null)} className="nut nut-phu !h-9">Huỷ</button>
                    <button disabled={dang || !tl.traLoi.noi_dung.trim()} className="nut nut-chinh !h-9"><Send className="size-4" aria-hidden />Trả lời</button>
                  </div>
                </form>
              )}
              {!cap2 && tl?.con?.get(x.id)?.length > 0 && (
                <ol className="mt-3 space-y-3 border-l-2 border-slate-100 pl-3" aria-label={`Trả lời bình luận của ${x.nguoi || ''}`}>
                  {tl.con.get(x.id).map((c, j) => mot(c, j, true))}
                </ol>)}
            </div>
          </li>
        );
  };
  return <ol className="space-y-3">{ds.filter((x) => !laCon.has(x.id)).map((x, i) => mot(x, i, false))}</ol>;
}

/** ds = dong_thoi_gian của chi_tiet_ban_ghi; nguoiDs = đồng nghiệp (để tô @tên); duocTep = có quyền sửa thẻ (tải tệp cần quyền này);
 *  goi(fn) → true khi xong và thẻ đã tải lại. Gắn kèm key={id} để đổi thẻ là đổi nháp. */
// kieu (chia tab như QLCV1): 'binh_luan' = chỉ bình luận / hoạt động; 'lich_su' = chỉ thay đổi, không ô nhập; bỏ trống = cả hai, có chip lọc
// onDaXem (243, không bắt buộc): gọi sau khi đã ghi "đã xem" — để nơi dùng xoá số chưa đọc (chi_tiet_ban_ghi.binh_luan_chua_doc) trên nhãn tab
/** tinMau = module.tin_mau_binh_luan; phanCong = { the, module } khi được tạo phân công phát sinh (lệnh /task), null thì không có lệnh;
 *  onMoi: tải lại thẻ khi người khác vừa bình luận. */
export default function KhoiBinhLuan({ id, ds, nguoiDs, duocTep, goi, dang, kieu, onDaXem, tinMau = [], phanCong = null, onMoi }) {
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
  // 243
  const [rieng, setRieng] = useState(false);
  const [traLoi, setTraLoi] = useState(null);  // { id: bình luận gốc, noi_dung } đang trả lời
  const [moCx, setMoCx] = useState(null);      // id bình luận đang mở bảng chọn cảm xúc
  const [daXem, setDaXem] = useState(null);    // { binh_luan_id, nguoi } của da_xem_binh_luan
  const goc = useRef(null);
  const daGhi = useRef(null);
  // 246
  const [moi, setMoi] = useState(0);            // bình luận mới tới khi đang cuộn xa đầu khối
  const [lenh, setLenh] = useState(null);       // chữ đang gõ sau "/" ở đầu ô → menu lệnh
  const [loaiPs, setLoaiPs] = useState(null);   // loại phát sinh đang dùng (tải khi gõ "/" lần đầu)
  const [hopPc, setHopPc] = useState(null);     // macDinh của hộp Phân công phát sinh
  const [tbPc, setTbPc] = useState('');
  const moiNhat = ds.find((x) => x.loai === 'binh_luan')?.luc || '';   // dòng thời gian xếp mới trước

  // Ghi "đã xem" khi khối thực sự hiện (tab ẩn bằng hidden nên khối vẫn gắn) và mỗi lần có bình luận mới hơn lần ghi trước
  useEffect(() => {
    if (kieu === 'lich_su' || !goc.current || typeof IntersectionObserver === 'undefined') return undefined;
    const io = new IntersectionObserver((e) => {
      if (!e.some((x) => x.isIntersecting) || daGhi.current === moiNhat) return;
      daGhi.current = moiNhat;
      api.post(`/ban-ghi/${id}/binh-luan/da-xem`).then((r) => { setDaXem(r.data); onDaXem?.(); }).catch(() => { daGhi.current = null; });
    });
    io.observe(goc.current);
    return () => io.disconnect();
  }, [id, kieu, moiNhat]); // eslint-disable-line react-hooks/exhaustive-deps

  // 246: kênh "the:<thẻ>" — người khác bình luận thì tải lại; khối đang cuộn khỏi màn hình thì đếm để hiện nút "bình luận mới"
  useEffect(() => {
    if (kieu !== 'binh_luan') return undefined;
    let sb; let kenh; let huy = false;
    layClient().then((c) => {
      if (huy || !c) return;
      sb = c;
      kenh = sb.channel(`the:${id}`, { config: { private: true } })
        .on('broadcast', { event: 'binh_luan' }, ({ payload }) => {
          if (payload?.nguoi_id && payload.nguoi_id === toi?.nhan_vien?.id) return;
          onMoi?.();
          // bình luận mới nằm ngay dưới ô soạn: ô soạn đã cuộn khuất (hoặc khối ở dưới màn hình) thì người xem không thấy → đếm
          const r = (goc.current?.querySelector('form') || goc.current)?.getBoundingClientRect();
          if (r && r.height && (r.bottom < 0 || r.top > window.innerHeight)) setMoi((n) => n + 1);
        }).subscribe();
    }).catch(() => {});
    return () => { huy = true; if (sb && kenh) sb.removeChannel(kenh); };
  }, [id, kieu]); // eslint-disable-line react-hooks/exhaustive-deps

  // trả lời gom dưới bình luận gốc, cũ trước (ds xếp mới trước); gốc không thấy được thì trả lời hiện như bình luận thường
  const con = useMemo(() => {
    const coId = new Set(ds.map((x) => x.id));
    const m = new Map();
    [...ds].reverse().forEach((x) => { if (x.tra_loi_id && coId.has(x.tra_loi_id)) m.set(x.tra_loi_id, [...(m.get(x.tra_loi_id) || []), x]); });
    return m;
  }, [ds]);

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
  // menu lệnh "/": mỗi loại phát sinh một dòng + Tự do (như QLCV1 buildPhatSinhSlashCommands)
  const lenhDs = lenh === null || !phanCong ? [] : [...(loaiPs || []).map((l) => ({ id: l.id, ten: l.ten, chu: `/task ${l.ten}: ` })),
    { id: '', ten: 'Tự do', chu: '/task ' }].filter((x) => boDau(`task viec phat sinh ${x.ten}`).includes(boDau(lenh.replace(/^(task|viec|việc)\s*/i, ''))));
  function chonLenh(x) {
    datBl(x.chu); setLenh(null);
    requestAnimationFrame(() => { const el = oBl.current; el.focus(); el.setSelectionRange(x.chu.length, x.chu.length); });
  }
  function doiBl(v, viTri) {
    datBl(v);
    const ml = phanCong && v.match(/^\/([^:\n]{0,40})$/);
    setLenh(ml ? ml[1] : null);
    if (ml && !loaiPs) {
      setLoaiPs([]);
      api.get('/cai-dat-module/phat-sinh-loai', { params: { module_id: phanCong.module.id } })
        .then((r) => setLoaiPs(r.data.filter((l) => l.dang_dung))).catch(() => setLoaiPs([]));
    }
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
    // 246: "/task <Loại>: nội dung" không gửi bình luận — mở hộp Phân công phát sinh điền sẵn, tạo xong mới xoá ô
    const mt = phanCong && bl.trim().match(LENH_TASK);
    if (mt) {
      let dsLoai = loaiPs;   // nháp khôi phục có sẵn "/task …" mà chưa gõ "/" trong phiên này → tải loại trước khi khớp tên
      if (!dsLoai?.length) {
        dsLoai = await api.get('/cai-dat-module/phat-sinh-loai', { params: { module_id: phanCong.module.id } })
          .then((r) => r.data.filter((l) => l.dang_dung)).catch(() => []);
        setLoaiPs(dsLoai);
      }
      const [dau, ...sau] = mt[1].split(':');
      const l = sau.length ? dsLoai.find((x) => boDau(x.ten.trim()) === boDau(dau.trim())) : null;
      const tieu = (l ? sau.join(':') : mt[1]).trim();
      setLenh(null); setTbPc('');
      setHopPc({ tieu_de: tieu.slice(0, 200), ...(l && { ps_loai_id: l.id }) });
      return;
    }
    const than = { noi_dung: noiDung, nhac: await idNhac(bl), loai, ket_qua: loai === 'ghi_chu' ? null : ketQua.trim() || null,
      tep: tep.map((t) => t.id), tat_ca: bl.includes(`@${TAT_CA.ho_ten}`), rieng };
    // 243: route gửi trong banGhiKhoi nhận thêm rieng / tra_loi_id
    if (await goi(() => api.post(`/ban-ghi/${id}/binh-luan/gui`, than))) { datBl(''); setGoiY(null); setKetQua(''); setTep([]); setLoai('ghi_chu'); setRieng(false); }
  };
  // id người được @nhắc trong chữ — nháp khôi phục có sẵn "@tên" mà chưa gõ @ lần nào trong phiên này → vẫn phải tra id
  async function idNhac(chu) {
    const dsNhac = chu.includes('@') && !nguoiNhac?.length ? await taiNguoiNhac() : nguoiNhac || [];
    return dsNhac.filter((m) => chu.includes(`@${m.ho_ten}`)).map((m) => m.id).slice(0, 20);
  }
  // 243: trả lời một bình luận gốc (người viết gốc được báo trong hàm SQL); cảm xúc bật / tắt
  const guiTraLoi = async (e) => {
    e.preventDefault();
    const noiDung = traLoi?.noi_dung.trim();
    if (dang || !noiDung) return;
    const than = { noi_dung: noiDung, nhac: await idNhac(noiDung), tra_loi_id: traLoi.id, tat_ca: noiDung.includes(`@${TAT_CA.ho_ten}`) };
    if (await goi(() => api.post(`/ban-ghi/${id}/binh-luan/gui`, than))) setTraLoi(null);
  };
  const thaCamXuc = (x, ma) => { if (!dang) goi(() => api.post(`/ban-ghi/${id}/binh-luan/${x.id}/cam-xuc`, { cam_xuc: ma })); };
  const tl = kieu === 'lich_su' ? null
    : { con, daXem, thaCamXuc, moCx, datMoCx: setMoCx, traLoi, datTraLoi: setTraLoi, guiTraLoi };
  const luuSua = async (e) => {
    e.preventDefault();
    if (dang || !sua.noi_dung.trim()) return;
    if (await goi(() => api.patch(`/ban-ghi/${id}/binh-luan/${sua.id}`, { noi_dung: sua.noi_dung, ket_qua: sua.ket_qua.trim() || null }))) setSua(null);
  };
  const xacNhanXoa = async () => { await goi(() => api.delete(`/ban-ghi/${id}/binh-luan/${xoa.id}`)); setXoa(null); };

  const dsLoc = loc ? ds.filter((x) => (x.loai === 'binh_luan') === (loc === 'binh_luan')) : ds;

  return (
    <div ref={goc} className="the p-5">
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
        {tinMau.length > 0 && (
          <div className="flex flex-wrap items-center gap-1.5" aria-label="Trả lời nhanh">
            <span className="text-xs font-semibold text-slate-500">Trả lời nhanh:</span>
            {tinMau.map((t) => (
              <button key={t} type="button" onClick={() => { datBl(bl.trim() ? `${bl.trimEnd()} ${t}` : t); oBl.current?.focus(); }}
                className="min-h-9 max-w-full truncate rounded-full border border-slate-200 bg-white px-3 text-xs font-medium text-slate-700 hover:border-accent-600 hover:text-accent-700 lg:min-h-8">{t}</button>))}
          </div>)}
        <div className="relative">
          <textarea ref={oBl} rows={3} value={bl} onChange={(e) => doiBl(e.target.value, e.target.selectionStart)} maxLength={5000}
            placeholder={(loai === 'ghi_chu' ? 'Bình luận — gõ @ để nhắc tên' : `Nội dung ${LOAI_HD[loai][0].toLowerCase()} — gõ @ để nhắc tên`) + (phanCong ? ', / để giao phát sinh' : '')}
            onKeyDown={(e) => {
              if (lenhDs.length && (e.key === 'Enter' || e.key === 'Tab') && !e.ctrlKey && !e.metaKey) { e.preventDefault(); chonLenh(lenhDs[0]); return; }
              if (e.key === 'Escape' && lenh !== null) { e.stopPropagation(); setLenh(null); return; }
              if (goiYDs.length && (e.key === 'Enter' || e.key === 'Tab')) { e.preventDefault(); chonNhac(goiYDs[0]); return; }
              if (e.key === 'Escape' && goiY !== null) { e.stopPropagation(); setGoiY(null); return; }
              if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
            }}
            // chép ô từ Excel / Word: bảng tạm có cả chữ lẫn ảnh chụp vùng chép → có chữ thì để dán chữ như thường
            onPaste={(e) => { const f = [...e.clipboardData.files]; if (f.length && duocTep && !e.clipboardData.getData('text/plain')) { e.preventDefault(); taiLen(f); } }}
            onBlur={() => { setGoiY(null); setLenh(null); }}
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
          {lenhDs.length > 0 && (
            <ul className="absolute inset-x-0 top-full z-10 mt-1 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-lg" role="listbox" aria-label="Lệnh giao phát sinh">
              <li className="px-3 pt-2 text-[11px] font-semibold uppercase tracking-wide text-slate-500">Giao phát sinh</li>
              {lenhDs.map((x, i) => (
                <li key={x.id || 'tu-do'}><button type="button" role="option" aria-selected={i === 0}
                  onMouseDown={(e) => { e.preventDefault(); chonLenh(x); }}
                  className={clsx('flex w-full items-center gap-2 px-3 py-2 text-left text-[13px] hover:bg-slate-50', i === 0 && 'bg-slate-50')}>
                  <span className="flex size-6 items-center justify-center rounded-full bg-amber-50 text-amber-700"><Wrench className="size-3.5" aria-hidden /></span>
                  <span><b className="font-semibold">{x.ten}</b> <span className="text-slate-500">— {x.id ? `/task ${x.ten}: nội dung` : '/task nội dung, chọn loại trong hộp'}</span></span></button></li>))}
            </ul>
          )}
        </div>
        {tbPc && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-700">{tbPc}</p>}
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
          <label className="mr-auto flex min-h-9 cursor-pointer items-center gap-1.5 text-xs font-semibold text-slate-600"
            title="Riêng tư: chỉ bạn, người được @nhắc và người phụ trách thẻ xem được (quản trị cũng không thấy)">
            <input type="checkbox" checked={rieng} onChange={(e) => setRieng(e.target.checked)} className="size-4 accent-accent-600" />
            <Lock className="size-3.5" aria-hidden />Riêng tư</label>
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
      {moi > 0 && (
        <div className="pointer-events-none sticky top-2 z-10 mb-2 flex justify-center">
          <button type="button" onClick={() => { setMoi(0); goc.current?.scrollIntoView({ behavior: 'smooth', block: 'start' }); }}
            className="pointer-events-auto flex items-center gap-1.5 rounded-full bg-accent-600 px-3.5 py-1.5 text-xs font-semibold text-white shadow-lg hover:bg-accent-700">
            <ArrowUp className="size-3.5" aria-hidden />{moi} bình luận mới</button>
        </div>)}
      {hopPc && (
        <HopPhanCong the={phanCong.the} module={phanCong.module} nguoiDs={nguoiDs} macDinh={hopPc} dong={() => setHopPc(null)}
          daLuu={async () => { setHopPc(null); datBl(''); setTbPc('Đã tạo phân công phát sinh — xem ở tab Phát sinh.'); onMoi?.(); }} taiLai={() => {}} />)}
      {/* kiểu xem của dòng thời gian (không phải bộ lọc dữ liệu — mục 9): bấm lại chip đang chọn để xem tất cả */}
      {!kieu && <div className="mb-3 flex flex-wrap gap-1.5" role="group" aria-label="Xem dòng thời gian">
        {[['binh_luan', 'Bình luận'], ['thay_doi', 'Thay đổi']].map(([k, t]) => (
          <button key={k} type="button" aria-pressed={loc === k} onClick={() => setLoc(loc === k ? null : k)}
            className={clsx('min-h-10 rounded-full border px-3 text-xs font-semibold transition lg:min-h-9',
              loc === k ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-600 hover:border-slate-300 hover:text-slate-900')}>
            {t} <span className="so font-medium opacity-70">{ds.filter((x) => (x.loai === 'binh_luan') === (k === 'binh_luan')).length}</span></button>))}
      </div>}
      {dsLoc.length
        ? <DongThoiGian ds={dsLoc} re={re} link={link} sua={sua} datSua={setSua} luuSua={luuSua} hoiXoa={setXoa} dang={dang} tl={tl} />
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
