/** Khối Bình luận & dòng thời gian của thẻ (188, 225, 226, 243): hoạt động có loại + kết quả, @nhắc tên / @Tất cả, tệp đính kèm,
 *  sửa / xoá bình luận của mình, lọc Bình luận / Thay đổi, nháp tự lưu theo thẻ; 243: trả lời theo luồng một cấp, cảm xúc,
 *  "Đã xem" dưới bình luận mới nhất của mình, bình luận riêng tư. Quyền do hàm SQL quyết; `goi` của ChiTietBanGhi tải lại thẻ.
 *  246: bình luận người khác gửi hiện ngay (kênh realtime "the:<thẻ>", chỉ mang mã → tải lại qua API), tin mẫu trả lời nhanh,
 *  lệnh "/task" như QLCV1 (247, lib/lenhTask): "/task <Loại>: nội dung | hạn 12/11" hoặc "/task : nội dung | 12/11 | người" tạo việc phát sinh
 *  ngay (người nhận theo loại / tự ghi, hạn bắt buộc) rồi đăng bình luận báo việc @nhắc người nhận. */
import { useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import clsx from 'clsx';
import { ArrowDown, ArrowRight, ArrowUp, CalendarPlus, CheckCheck, CircleDollarSign, Copy, CornerUpLeft, Download, Eye, FileText, Handshake, ListPlus, Loader2, Lock, Mail, MessageCircle, MessageSquare, Paperclip, Pencil, Phone, Plus, Reply, Send, SmilePlus, Sparkles, StickyNote, Trash2, UserRoundCog, Users, WandSparkles, Wrench, X, XCircle, Zap } from 'lucide-react';
import { useAuth } from '../../../lib/auth';
import { useTinhTrangAi } from '../../../lib/ai';
import api, { loiCua } from '../../../lib/api';
import { layClient } from '../../../lib/chat';
import { laAnh, tenAnToan, TOI_DA } from '../../../lib/chatTep';
import { chuCaiDau, gioCuaLuc, gioNgayVN, ngayVN } from '../../../lib/dinhDang';
import { nhanNgay } from '../../chat/CuocTroChuyen';
import ONgay from '../../ONgay';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../../HuyHieu';
import { NUT_CHU, TIEU_DE_KHOI } from '../Khoi';
import { datHanVaoLenh, docLenhTask, khopNguoi } from '../../../lib/lenhTask';

const KHO = 'ban_ghi';
const TEP_TOI_DA = 10;   // khớp binh_luan_ban_ghi (225)
const TEN_COT = { tieu_de: 'tiêu đề', mo_ta: 'mô tả', phu_trach_id: 'người phụ trách', han_chot: 'hạn chót', uu_tien: 'ưu tiên',
  phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực', khu_vuc: 'khu vực', truong: 'trường thông tin',
  dia_chi_lap: 'địa chỉ lắp', gio_lap: 'giờ lắp', ngay_lap: 'ngày lắp', so_ngay_lap: 'số ngày lắp', co_ngay_lap: 'lịch lắp', doi_tac_id: 'đối tác',
  tiep_nhan_boi: 'người tiếp nhận', tiep_nhan_luc: 'thời điểm tiếp nhận', ngay_xong_kh: 'ngày xong dự kiến', ngay_giao: 'ngày giao', gio_giao: 'giờ giao',
  buoc_id: 'bước', cap_nhat_luc: null };   // null = cột kỹ thuật, bỏ khỏi câu
const tenCot = (cs) => [...new Set(cs.filter((c) => TEN_COT[c] !== null).map((c) => TEN_COT[c] || 'thông tin khác'))].join(', ');
const LOAI_HD = { ghi_chu: ['Ghi chú', StickyNote], goi_dien: ['Gọi điện', Phone], gap_mat: ['Gặp mặt', Handshake],
  email: ['Email', Mail], zalo: ['Zalo', MessageCircle], bao_gia: ['Báo giá', FileText] };
const TAT_CA = { id: 'tat_ca', ho_ten: 'Tất cả' };
// 243: mã lưu trong DB (ban_ghi_binh_luan_cam_xuc) → emoji hiện + tên đọc
const CAM_XUC = [['like', '👍', 'Thích'], ['tim', '❤️', 'Yêu thích'], ['cuoi', '😄', 'Vui'], ['ngac_nhien', '😮', 'Ngạc nhiên'], ['buon', '😢', 'Buồn'], ['xong', '✅', 'Đã xong']];
const luc = gioNgayVN;
const LENH_VIEC = /^\/\s*vi[eệ]c(?![^\s:])\s*:?\s*([\s\S]+)$/i;   // 247: "/việc tên việc" → thêm việc vào thẻ
const LENH_TEN = /^\/\s*[dđ][oổ]i\s*t[eê]n(?![^\s:])\s*:?\s*([\s\S]+)$/i;   // 247: "/đổi tên: tên mới"
// 247: màu theo loại hoạt động (ô soạn, nhãn trên bong bóng)
const MAU_HD = { ghi_chu: 'bg-slate-100 text-slate-600', goi_dien: 'bg-emerald-50 text-emerald-700', gap_mat: 'bg-violet-50 text-violet-700',
  email: 'bg-sky-50 text-sky-700', zalo: 'bg-blue-50 text-blue-700', bao_gia: 'bg-amber-50 text-amber-700' };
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
function NoiDung({ chu, re, nenDam }) {
  return chu.split(re).map((p, i) => {
    if (i % 2 === 0) return p;
    if (p[0] === '@') return <b key={i} className={clsx('rounded px-1 font-semibold', nenDam ? 'bg-white/20 text-white' : 'bg-accent-50 text-accent-700')}>{p}</b>;
    const duoi = p.match(/[.,;:!?)\]]+$/)?.[0] || '';
    const url = duoi ? p.slice(0, -duoi.length) : p;
    return <span key={i}><a href={url} target="_blank" rel="noreferrer noopener" className={clsx('break-all font-medium underline', nenDam ? 'text-white' : 'text-accent-700 hover:text-accent-600')}>{url}</a>{duoi}</span>;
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
  const icon = { binh_luan: MessageSquare, tao: Sparkles, buoc: ArrowRight, sua: Pencil, gia_tri: CircleDollarSign, nguoi: Users, xoa_viec: Trash2, xoa_tep: Trash2, dong_viec: CheckCheck };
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
              {x.loai === 'sua' && (cotKhac.length > 0 || !x.doi) && <p>Sửa {tenCot(cotKhac) || 'thông tin'}</p>}
              {x.doi?.han_chot && <p>Hạn chót: <b className="so">{x.doi.han_chot.cu ? ngayVN(x.doi.han_chot.cu) : 'chưa đặt'}</b> → <b className="so">{x.doi.han_chot.moi ? ngayVN(x.doi.han_chot.moi) : 'bỏ hạn'}</b></p>}
              {x.doi?.phu_trach && <p>Phụ trách: <b>{x.doi.phu_trach.cu || 'chưa giao'}</b> → <b>{x.doi.phu_trach.moi || 'chưa giao'}</b></p>}
              {x.loai === 'gia_tri' && <p>Cập nhật giá trị tiền</p>}
              {x.loai === 'nguoi' && <p>Cập nhật người tham gia</p>}
              {x.loai === 'xoa_viec' && <p>Xoá việc <b>{x.ten}</b></p>}
              {x.loai === 'xoa_tep' && <p>Xoá tệp <b>{x.ten}</b></p>}
              {x.loai === 'dong_viec' && <p>Đóng <b className="so">{x.so}</b> việc còn mở</p>}
              {!['binh_luan', 'buoc'].includes(x.loai) && x.ly_do && <p className="text-slate-500">Lý do: {x.ly_do}</p>}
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
/** 247: một bình luận dạng tin nhắn (như chat/TinNhan): của mình bên phải nền màu nhấn, người khác bên trái có tên + chữ cái đầu;
 *  trả lời hiện trích dẫn bình luận gốc (bấm để cuộn tới); rê chuột (máy tính) / bấm (điện thoại) hiện cảm xúc + Trả lời / Sao chép / Sửa / Xoá. */
function BongBinhLuan({ x, goc, dauCum, cuoiCum, ht }) {
  const cuaToi = x.cua_toi;
  const hd = x.loai_hd && x.loai_hd !== 'ghi_chu' ? LOAI_HD[x.loai_hd] : null;
  const IconHd = hd?.[1];
  const dangChon = ht.chon === x.id;
  const dangSua = ht.sua?.id === x.id;
  const traLoiDuoc = !x.tra_loi_id || goc;   // trả lời một cấp: trả lời của trả lời → gửi vào bình luận gốc
  const daXem = ht.daXem?.binh_luan_id === x.id && ht.daXem.nguoi.length > 0;
  const nut = 'rounded-full p-1.5 text-slate-500 hover:bg-slate-100 hover:text-slate-800';
  return (
    <div id={`bl-${x.id}`} className={clsx('group flex items-end gap-2 rounded-xl transition-colors', cuaToi ? 'justify-end' : 'justify-start',
      dauCum ? 'mt-3' : 'mt-0.5', ht.sang === x.id && 'bg-amber-100/70')}>
      {!cuaToi && <span className="w-7 shrink-0">{cuoiCum && <ChuCai chu={chuCaiDau(x.nguoi || '?')} co="ti" />}</span>}
      <div className={clsx('relative min-w-0', dangSua ? 'w-full' : 'max-w-[82%]', cuaToi && 'flex flex-col items-end')}>
        {!cuaToi && dauCum && <div className="mb-0.5 px-2 text-[11px] font-semibold text-slate-500">{x.nguoi}</div>}
        {(hd || x.rieng) && (
          <div className="mb-0.5 flex flex-wrap items-center gap-1 px-1">
            {hd && <span className={clsx('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[11px] font-semibold', MAU_HD[x.loai_hd])}><IconHd className="size-3" aria-hidden />{hd[0]}</span>}
            {x.rieng && <span title="Riêng tư: chỉ người viết, người được @nhắc và người phụ trách thẻ xem được"><Nhan mau="vang"><Lock className="size-3" aria-hidden />Riêng tư</Nhan></span>}
          </div>)}
        {goc && (
          <button type="button" onClick={() => ht.cuonDen(goc.id)}
            className={clsx('mb-0.5 max-w-full rounded-xl border-l-4 px-2.5 py-1 text-left text-[12px]', cuaToi ? 'border-accent-300 bg-accent-50 text-slate-600' : 'border-slate-300 bg-slate-100 text-slate-600')}>
            <span className="block font-semibold">{goc.nguoi}</span><span className="line-clamp-2 break-words">{goc.noi_dung}</span></button>)}
        {dangSua ? (
          <form onSubmit={ht.luuSua} className="space-y-2 rounded-2xl border border-accent-600/40 bg-white p-2">
            <textarea autoFocus rows={3} value={ht.sua.noi_dung} maxLength={5000} onChange={(e) => ht.datSua({ ...ht.sua, noi_dung: e.target.value })}
              onKeyDown={(e) => {
                if (e.key === 'Escape') { e.stopPropagation(); ht.datSua(null); }
                if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
              }}
              className="o-nhap !h-auto py-2" aria-label="Sửa bình luận" />
            {hd && <label className="block"><span className="nhan-truong">Kết quả</span>
              <input value={ht.sua.ket_qua} maxLength={500} onChange={(e) => ht.datSua({ ...ht.sua, ket_qua: e.target.value })} className="o-nhap" /></label>}
            <div className="flex justify-end gap-2">
              <button type="button" onClick={() => ht.datSua(null)} className="nut nut-phu !h-9">Huỷ</button>
              <button disabled={ht.dang || !ht.sua.noi_dung.trim()} className="nut nut-chinh !h-9">Lưu</button>
            </div>
          </form>
        ) : (
          <div onClick={() => ht.setChon(dangChon ? null : x.id)} className={clsx('flex cursor-pointer flex-col', cuaToi && 'items-end')}>
            {x.tep?.length > 0 && <div className="-mt-2 mb-1"><TepDinhKem ds={x.tep} link={ht.link} /></div>}
            <div title={luc(x.luc)} className={clsx('whitespace-pre-wrap break-words rounded-2xl px-3.5 py-2 text-[14px] leading-snug',
              cuaToi ? 'bg-accent-600 text-white' : 'bg-white text-slate-800 shadow-[0_1px_1px_rgba(15,23,42,.06)]',
              cuoiCum && (cuaToi ? 'rounded-br-md' : 'rounded-bl-md'), dangChon && 'opacity-90')}>
              <NoiDung chu={x.noi_dung} re={ht.re} nenDam={cuaToi} />
              {x.ket_qua && <p className={clsx('mt-1 border-t pt-1 text-[13px]', cuaToi ? 'border-white/25 text-white/90' : 'border-slate-100 text-slate-600')}>
                <span className="font-semibold">Kết quả:</span> {x.ket_qua}</p>}
            </div>
          </div>
        )}
        {x.cam_xuc?.length > 0 && !dangSua && (
          <div className={clsx('relative -mt-1.5 flex gap-0.5', cuaToi ? 'justify-end pr-2' : 'pl-2')}>
            {x.cam_xuc.map((c) => {
              const [, e, ten] = CAM_XUC.find((k) => k[0] === c.ma) || [];
              if (!e) return null;
              return (
                <button key={c.ma} type="button" onClick={() => ht.thaCamXuc(x, c.ma)} aria-pressed={c.cua_toi}
                  title={`${ten}: ${c.nguoi.join(', ')}`} aria-label={`${ten}, ${c.nguoi.length} người: ${c.nguoi.join(', ')}`}
                  className={clsx('flex items-center gap-0.5 rounded-full border bg-white px-1.5 text-[12px] shadow-sm', c.cua_toi ? 'border-accent-600/60' : 'border-slate-200')}>
                  <span aria-hidden>{e}</span>{c.nguoi.length > 1 && <span className="so text-[10.5px] text-slate-500">{c.nguoi.length}</span>}</button>
              );
            })}
          </div>)}
        {(cuoiCum || daXem) && !dangSua && (
          <div className="mt-0.5 flex flex-wrap items-center gap-1 px-1 text-[10.5px] text-slate-400">
            <span className="so">{gioCuaLuc(x.luc)}</span>
            {x.sua_luc && <span title={`Sửa lúc ${luc(x.sua_luc)}`}>· đã sửa</span>}
            {daXem && <span className="flex items-center gap-0.5 text-accent-600"><CheckCheck className="size-3" aria-hidden />Đã xem: {ht.daXem.nguoi.join(', ')}</span>}
          </div>)}
        {!dangSua && (
          <div className={clsx('absolute -top-9 z-10 items-center gap-0.5 rounded-full border border-slate-200 bg-white px-1 py-0.5 shadow-lg',
            cuaToi ? 'right-0' : 'left-0', dangChon ? 'flex' : 'hidden md:group-hover:flex')} role="toolbar" aria-label="Thao tác bình luận">
            {CAM_XUC.map(([ma, e, ten]) => (
              <button key={ma} type="button" onClick={() => { ht.thaCamXuc(x, ma); ht.setChon(null); }} title={ten} aria-label={ten}
                className="rounded-full px-1 text-[17px] leading-7 transition hover:scale-125">{e}</button>))}
            <span className="mx-0.5 h-5 w-px bg-slate-200" aria-hidden />
            {traLoiDuoc && <button type="button" onClick={() => { ht.traLoi(goc || x, x); ht.setChon(null); }} className={nut} aria-label="Trả lời" title="Trả lời"><CornerUpLeft className="size-4" /></button>}
            <button type="button" onClick={() => { navigator.clipboard?.writeText(x.noi_dung); ht.setChon(null); }} className={nut} aria-label="Sao chép" title="Sao chép"><Copy className="size-4" /></button>
            {cuaToi && <>
              <button type="button" onClick={() => { ht.datSua({ id: x.id, noi_dung: x.noi_dung, ket_qua: x.ket_qua || '' }); ht.setChon(null); }} className={nut} aria-label="Sửa" title="Sửa"><Pencil className="size-4" /></button>
              <button type="button" onClick={() => { ht.hoiXoa(x); ht.setChon(null); }} className={clsx(nut, 'hover:text-rose-600')} aria-label="Xoá" title="Xoá"><Trash2 className="size-4" /></button>
            </>}
          </div>)}
      </div>
    </div>
  );
}

// kieu (chia tab như QLCV1): 'binh_luan' = chỉ bình luận / hoạt động; 'lich_su' = chỉ thay đổi, không ô nhập; bỏ trống = cả hai, có chip lọc
// onDaXem (243, không bắt buộc): gọi sau khi đã ghi "đã xem" — để nơi dùng xoá số chưa đọc (chi_tiet_ban_ghi.binh_luan_chua_doc) trên nhãn tab
/** tinMau = module.tin_mau_binh_luan; phanCong = { the, module } khi được tạo phân công phát sinh (lệnh /task), null thì không có lệnh;
 *  onMoi: tải lại thẻ khi người khác vừa bình luận.
 *  lenhThe (247, lệnh "/"): { themViec(t), doiTen(t) → Promise<bool>, hen(), giao(), buoc: giai đoạn chuyển được, chuyen(g) } — thiếu hàm nào thì không có lệnh đó. */
export default function KhoiBinhLuan({ id, ds, nguoiDs, duocTep, goi, dang, kieu, onDaXem, tinMau = [], phanCong = null, onMoi, lenhThe = null }) {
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
  const [loaiPs, setLoaiPs] = useState(null);   // loại phát sinh đang dùng (kèm người chịu trách nhiệm, 247)
  const [tbPc, setTbPc] = useState('');
  const [iLenh, setILenh] = useState(0);        // 247: dòng đang chọn trong menu lệnh (↑ ↓)
  const [moThem, setMoThem] = useState(false);  // 247: bảng "+" của ô soạn (loại hoạt động, riêng tư, lệnh nhanh)
  // 247: tab Bình luận dạng nhắn tin — cũ trên, mới dưới; đang ở cuối thì giữ ở cuối khi có bình luận mới
  const cuon = useRef(null);
  const giuDay = useRef(true);
  const [chon, setChon] = useState(null);       // bình luận đang mở thanh thao tác (điện thoại)
  const [sang, setSang] = useState(null);       // bình luận vừa cuộn tới (tô sáng)
  const [keoTha, setKeoTha] = useState(false);
  const dsChat = useMemo(() => (kieu === 'binh_luan' ? ds.filter((x) => x.loai === 'binh_luan').reverse() : []), [ds, kieu]);
  const cuoiId = dsChat.at(-1)?.id;
  useLayoutEffect(() => { if (giuDay.current && cuon.current) cuon.current.scrollTop = cuon.current.scrollHeight; }, [cuoiId, dsChat.length]);
  // tab ẩn bằng hidden: lúc hiện lại khung mới có chiều cao → cuộn xuống cuối
  useEffect(() => {
    const el = cuon.current;
    if (!el || typeof IntersectionObserver === 'undefined') return undefined;
    const io = new IntersectionObserver((e) => { if (e.some((v) => v.isIntersecting) && giuDay.current) el.scrollTop = el.scrollHeight; });
    io.observe(el);
    return () => io.disconnect();
  }, [kieu]);
  const cuonDen = (bid) => {
    document.getElementById(`bl-${bid}`)?.scrollIntoView({ behavior: 'smooth', block: 'center' });
    setSang(bid); setTimeout(() => setSang((v) => (v === bid ? null : v)), 1600);
  };
  const moiNhat = ds.find((x) => x.loai === 'binh_luan')?.luc || '';   // dòng thời gian xếp mới trước
  const modulePs = phanCong?.module.id;
  useEffect(() => {
    if (!modulePs) return;
    api.get('/cai-dat-module/phat-sinh-loai', { params: { module_id: modulePs } }).then((r) => setLoaiPs(r.data.filter((l) => l.dang_dung))).catch(() => setLoaiPs([]));
  }, [modulePs]);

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
          if (!giuDay.current) setMoi((n) => n + 1);   // đang đọc bình luận cũ (không ở cuối khung) → đếm, không kéo xuống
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
  // tên nhân viên theo mã (người chịu trách nhiệm theo loại, người nhận /task)
  const tenNv = (nid) => (nguoiDs || []).find((n) => n.id === nid)?.ho_ten || nguoiNhac?.find((n) => n.id === nid)?.ho_ten || 'Người khác';
  // menu lệnh "/" (như QLCV1): giao phát sinh theo loại / tự do (246), thêm việc, đổi tên thẻ, lịch hẹn, đổi phụ trách, chuyển giai đoạn (247).
  // chu = điền sẵn vào ô rồi gõ tiếp nội dung, Enter để chạy; lam = chạy ngay khi chọn
  const lenhTatCa = lenh === null ? [] : [
    ...(phanCong ? [...(loaiPs || []).map((l) => ({ k: `ps-${l.id}`, nhom: 'Giao phát sinh', ten: l.ten, Icon: Wrench, mau: 'bg-amber-50 text-amber-700',
      chu: `/task ${l.ten}: `, hanNgay: l.han_ngay,
      goiY: (l.nguoi_phu_trach?.length ? `Chịu trách nhiệm: ${l.nguoi_phu_trach.map(tenNv).join(', ')}` : 'Chưa khai người chịu trách nhiệm — gõ @tên để giao')
        + (l.han_ngay != null ? ` · hạn ${l.han_ngay} ngày` : '') })),
      { k: 'ps', nhom: 'Giao phát sinh', ten: 'Tự do', goiY: 'nội dung | thời gian | người (gõ tên hoặc @tên)', Icon: Wrench, mau: 'bg-amber-50 text-amber-700', chu: '/task : ' }] : []),
    lenhThe?.themViec && { k: 'viec', nhom: 'Thẻ', ten: 'Thêm việc', goiY: '/việc tên việc', Icon: ListPlus, mau: 'bg-emerald-50 text-emerald-700', chu: '/việc ' },
    lenhThe?.doiTen && { k: 'ten', nhom: 'Thẻ', ten: 'Đổi tên thẻ', goiY: '/đổi tên: tên mới', Icon: Pencil, mau: 'bg-sky-50 text-sky-700', chu: '/đổi tên: ' },
    lenhThe?.hen && { k: 'hen', nhom: 'Thẻ', ten: 'Đặt lịch hẹn', goiY: 'Mở form lịch hẹn (khảo sát, lắp đặt, gặp khách)', Icon: CalendarPlus, mau: 'bg-violet-50 text-violet-700', lam: lenhThe.hen },
    lenhThe?.giao && { k: 'giao', nhom: 'Thẻ', ten: 'Đổi phụ trách', goiY: 'Chuyển người phụ trách, khu vực của thẻ', Icon: UserRoundCog, mau: 'bg-violet-50 text-violet-700', lam: lenhThe.giao },
    ...(lenhThe?.buoc || []).map((g) => ({ k: `b-${g.id}`, nhom: 'Chuyển giai đoạn', ten: g.ten, Icon: g.loai === 'huy' ? XCircle : ArrowRight,
      goiY: g.loai === 'huy' ? 'Kết thúc thẻ — phải ghi lý do' : g.chuyen_sang ? 'Thẻ tự sang pipeline kế' : 'Chuyển thẻ sang giai đoạn này',
      mau: g.loai === 'huy' ? 'bg-rose-50 text-rose-600' : 'bg-accent-50 text-accent-700', lam: () => lenhThe.chuyen(g) })),
  ].filter(Boolean);
  // đã chọn lệnh soạn ("/task ", "/việc "…) và đang gõ nội dung → đóng menu để Enter là gửi
  const daChonLenh = lenhTatCa.some((x) => x.chu && boDau(bl).startsWith(boDau(x.chu)));
  const lenhDs = daChonLenh ? [] : lenhTatCa.filter((x) => !lenh?.trim() || boDau(`${x.nhom} ${x.ten} ${x.chu || ''}`).includes(boDau(lenh.trim())));
  const iL = Math.min(iLenh, Math.max(lenhDs.length - 1, 0));
  function chonLenh(x) {
    setLenh(null);
    if (x.lam) { datBl(''); x.lam(); return; }
    // loại có hạn mặc định (245): điền sẵn "| hạn dd/mm" — vẫn sửa được ở ô Hạn của dải gợi ý
    if (x.hanNgay != null) {
      const d = new Date(); d.setDate(d.getDate() + x.hanNgay);
      datBl(`${x.chu} | hạn ${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')}`);   // con trỏ đặt trước "| hạn"
    } else datBl(x.chu);
    requestAnimationFrame(() => { const el = oBl.current; el.focus(); el.setSelectionRange(x.chu.length, x.chu.length); });
  }
  function doiBl(v, viTri) {
    datBl(v);
    if (v) setTbPc('');
    const ml = (phanCong || lenhThe) && v.match(/^\/([^:\n]{0,40})$/);
    setLenh(ml ? ml[1] : null); setILenh(0);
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
    // 247: "/việc tên việc", "/đổi tên: tên mới" — chạy lệnh trên thẻ, không gửi bình luận
    const mv = lenhThe?.themViec && bl.trim().match(LENH_VIEC);
    const mtn = !mv && lenhThe?.doiTen && bl.trim().match(LENH_TEN);
    if (mv || mtn) {
      const chu = (mv || mtn)[1].trim().slice(0, 300);
      setLenh(null); setTbPc('');
      if (await (mv ? lenhThe.themViec(chu) : lenhThe.doiTen(chu))) { datBl(''); setTbPc(mv ? `Đã thêm việc "${chu}" vào thẻ.` : `Đã đổi tên thẻ thành "${chu}".`); }
      return;
    }
    // 247: "/task …" như QLCV1 — tạo việc phát sinh ngay (khối CRM, phát sinh từ khách), người nhận theo loại hoặc tự ghi, hạn bắt buộc;
    //      rồi đăng một bình luận báo việc @nhắc người nhận (kèm tệp đang đính). Không gửi dòng lệnh thành bình luận.
    const lt = phanCong && docLenhTask(bl, loaiPs || []);
    if (lt) {
      setLenh(null); setTbPc(''); setLoiTep('');
      const viDu = lt.kieu === 'tu_do' ? '/task : thiếu 2 tấm kính | 12/11 | Nhựt' : `/task ${lt.loai?.ten || (loaiPs?.[0]?.ten ?? 'Tên loại')}: thiếu 2 tấm kính | hạn 12/11`;
      const bao = (m) => setLoiTep(m);
      if (lt.kieu === 'loai' && !lt.loai) return bao(lt.tenLoai ? `Không có loại phát sinh "${lt.tenLoai}". Gõ / rồi chọn loại trong nhóm Giao phát sinh.` : `Gõ / rồi chọn loại phát sinh, hoặc dạng tự do: ${viDu}`);
      if (!lt.tieuDe) return bao(`Ghi nội dung việc — ví dụ ${viDu}`);
      if (lt.saiThoiGian) return bao(`Không đọc được thời gian "${lt.chuThoiGian}". Ghi dạng 12/11, 12/11 15:30, hôm nay hoặc mai.`);
      if (!lt.han) return bao(`Chọn ngày hạn — ô "Hạn" ngay trên ô nhập, hoặc gõ ${lt.kieu === 'tu_do' ? '| 12/11 |' : '| hạn 12/11'}.`);
      const { khop, thieu, trung } = khopNguoi(lt.nguoi, nguoiDs || []);
      if (thieu.length || trung.length) {
        return bao([thieu.length && `Không tìm thấy: ${thieu.join(', ')}.`, trung.length && `Trùng tên, ghi rõ hơn: ${trung.join(', ')}.`].filter(Boolean).join(' '));
      }
      const ids = lt.kieu === 'tu_do' ? khop.map((n) => n.id) : [...(lt.loai.nguoi_phu_trach || [])];
      for (const x of [...khop.map((n) => n.id), ...await idNhac(bl)]) if (!ids.includes(x)) ids.push(x);
      if (!ids.length) {
        return bao(lt.kieu === 'tu_do' ? `Ghi người chịu trách nhiệm ở ô cuối — ví dụ ${viDu}`
          : `Loại "${lt.loai.ten}" chưa khai người chịu trách nhiệm — khai ở Cài đặt → Phát sinh, hoặc gõ @tên ngay trong câu này.`);
      }
      const tenNhan = ids.map(tenNv).filter((t) => t !== 'Người khác');
      const baoViec = `⚠️ Đã tạo phát sinh «${lt.tieuDe}»${lt.loai ? ` — loại ${lt.loai.ten}` : ''} — giao ${tenNhan.map((t) => `@${t}`).join(', ')} — hạn ${lt.han.chu}`;
      giuDay.current = true; setMoi(0);
      const ok = await goi(async () => {
        await api.post(`/ban-ghi/${id}/viec`, { tieu_de: lt.tieuDe.slice(0, 300), ps_nguon: 'khach', ps_khoi: 'crm', ps_loai_id: lt.loai?.id ?? null, uu_tien: 'thuong',
          han: lt.han.ngay, han_gio: lt.han.gio, nguoi_lam_id: ids[0], nguoi_cung: ids.slice(1, 21) });
        await api.post(`/ban-ghi/${id}/binh-luan/gui`, { noi_dung: baoViec, nhac: ids.slice(0, 20), loai: 'ghi_chu', ket_qua: null, tep: tep.map((t) => t.id), tat_ca: false, rieng: false });
      });
      if (ok) { datBl(''); setTep([]); setTraLoi(null); setTbPc('Đã tạo việc phát sinh — người nhận thấy ở Giao việc (Của tôi); xem ở tab Phát sinh.'); }
      return;
    }
    const than = { noi_dung: noiDung, nhac: await idNhac(bl), loai, ket_qua: loai === 'ghi_chu' ? null : ketQua.trim() || null,
      tep: tep.map((t) => t.id), tat_ca: bl.includes(`@${TAT_CA.ho_ten}`), rieng,
      ...(kieu === 'binh_luan' && traLoi && { tra_loi_id: traLoi.id }) };
    // 243: route gửi trong banGhiKhoi nhận thêm rieng / tra_loi_id
    giuDay.current = true; setMoi(0);
    // xoá ô ngay khi máy chủ nhận, không chờ goi tải lại cả thẻ
    await goi(async () => {
      await api.post(`/ban-ghi/${id}/binh-luan/gui`, than);
      datBl(''); setGoiY(null); setKetQua(''); setTep([]); setLoai('ghi_chu'); setRieng(false);
      if (kieu === 'binh_luan') setTraLoi(null);
    });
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

  const popup = (viTri) => (<>
          {goiYDs.length > 0 && (
            <ul className={clsx('absolute z-10 overflow-hidden', viTri, ' rounded-xl border border-slate-200 bg-white shadow-lg')} role="listbox" aria-label="Nhắc tên">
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
            <div className={clsx('absolute z-20 overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-xl', viTri)}>
              <div className="flex items-center justify-between gap-2 border-b border-slate-100 px-3 py-2 text-[11px] text-slate-500">
                <span className="flex items-center gap-1 font-semibold uppercase tracking-wide"><Zap className="size-3.5 text-amber-500" aria-hidden />Lệnh nhanh</span>
                <span className="max-sm:hidden">↑ ↓ chọn · Enter dùng · Esc đóng</span>
              </div>
              <ul className="max-h-72 overflow-y-auto py-1" role="listbox" aria-label="Lệnh nhanh">
                {lenhDs.map((x, i) => (
                  <li key={x.k}>
                    {(i === 0 || lenhDs[i - 1].nhom !== x.nhom) && <div className="px-3 pb-1 pt-2 text-[10.5px] font-semibold uppercase tracking-wide text-slate-400">{x.nhom}</div>}
                    <button type="button" role="option" aria-selected={i === iL}
                      ref={(el) => { if (el && i === iL) el.scrollIntoView({ block: 'nearest' }); }}   // ↑ ↓ tới dòng khuất thì cuộn menu theo
                      onMouseDown={(e) => { e.preventDefault(); chonLenh(x); }} onMouseEnter={() => setILenh(i)}
                      className={clsx('flex w-full items-center gap-2.5 px-3 py-1.5 text-left text-[13px]', i === iL && 'bg-slate-100')}>
                      <span className={clsx('flex size-8 shrink-0 items-center justify-center rounded-lg', x.mau)}><x.Icon className="size-4" aria-hidden /></span>
                      <span className="min-w-0 flex-1"><span className="block truncate font-semibold text-slate-800">{x.ten}</span>
                        <span className="block truncate text-[11.5px] text-slate-500">{x.goiY}</span></span>
                      {x.lam && <span className="shrink-0 rounded-full bg-slate-100 px-2 py-0.5 text-[10.5px] font-semibold text-slate-500">Chạy ngay</span>}
                    </button>
                  </li>))}
              </ul>
            </div>
          )}
  </>);
  const hop = (<>
      {xoa && (
        <HopThoai tieuDe="Xoá bình luận?" moTa={<span className="break-words">{xoa.noi_dung.length > 120 ? `${xoa.noi_dung.slice(0, 120)}…` : xoa.noi_dung}</span>} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={xacNhanXoa} disabled={dang} className="nut nut-huy">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Trash2 className="size-4" aria-hidden />}Xoá bình luận</button></>}>
          <p className="text-[13px] text-slate-600">Bình luận bị xoá hẳn, không khôi phục được.{xoa.tep?.length > 0 && ' Tệp đính kèm vẫn nằm ở khối Tệp của thẻ.'}</p>
        </HopThoai>
      )}
  </>);

  if (kieu === 'binh_luan') {
    // cùng người, cùng ngày, cách ≤ 5 phút → một cụm (tên / chữ cái đầu hiện một lần), như Nhắn tin
    const cung = (u, v) => u && v && u.nguoi === v.nguoi && !v.tra_loi_id && Math.abs(new Date(v.luc) - new Date(u.luc)) <= 300000
      && new Date(u.luc).toDateString() === new Date(v.luc).toDateString();
    const theoId = new Map(dsChat.map((x) => [x.id, x]));
    const ht = { re, link, sua, datSua: setSua, luuSua, hoiXoa: setXoa, dang, thaCamXuc, chon, setChon, daXem, cuonDen, sang,
      // trả lời một cấp: bấm Trả lời ở một câu trả lời → gắn vào bình luận gốc và @nhắc người viết câu đó để họ vẫn được báo
      traLoi: (g, x) => {
        setTraLoi(g);
        if (x && x.id !== g.id && !x.cua_toi && x.nguoi && !bl.includes(`@${x.nguoi}`)) datBl(`@${x.nguoi} ${bl}`);
        oBl.current?.focus();
      } };
    const IconLoai = LOAI_HD[loai][1];
    const lt = phanCong ? docLenhTask(bl, loaiPs || []) : null;
    let goiYTask = null;
    if (lt) {
      const { khop, thieu, trung } = khopNguoi(lt.nguoi, nguoiDs || []);
      const sai = (thieu.length > 0 || trung.length > 0) && (
        <span className="text-rose-700">{thieu.length > 0 && ` · không tìm thấy: ${thieu.join(', ')}`}{trung.length > 0 && ` · trùng tên, ghi rõ hơn: ${trung.join(', ')}`}</span>);
      const oHan = (
        <div className="mt-1 flex flex-wrap items-center gap-1.5">
          <span className="font-semibold">Hạn:</span>
          <ONgay value={lt.han?.ngay || ''} onChange={(e) => datBl(datHanVaoLenh(bl, e.target.value, lt.han?.gio || ''))} aria-label="Ngày hạn việc phát sinh"
            className="h-7 w-32 rounded-md border border-violet-200 bg-white px-1.5 text-[12px] text-slate-800" />
          <input type="time" value={lt.han?.gio || ''} disabled={!lt.han} onChange={(e) => datBl(datHanVaoLenh(bl, lt.han.ngay, e.target.value))} aria-label="Giờ hạn (không bắt buộc)"
            className="h-7 rounded-md border border-violet-200 bg-white px-1.5 text-[12px] text-slate-800 disabled:opacity-50" />
          {lt.han ? <span>{lt.han.chu}</span> : <span className="font-semibold text-rose-700">bắt buộc chọn ngày</span>}
          {lt.saiThoiGian && <span className="text-rose-700">· không đọc được "{lt.chuThoiGian}"</span>}
        </div>);
      const kem = tep.length > 0 && <div className="mt-0.5">{tep.length} tệp gửi kèm bình luận báo việc</div>;
      goiYTask = lt.kieu === 'loai' && !lt.loai ? (
        <div className="rounded-xl border border-amber-200 bg-amber-50 px-3 py-2 text-[12px] text-amber-900">
          {lt.tenLoai ? <>Không có loại phát sinh "<b>{lt.tenLoai}</b>". </> : null}Gõ <b>/</b> rồi chọn loại phát sinh, hoặc chọn «Tự do» để ghi <span className="font-mono">/task : nội dung | 12/11 | Nhựt</span>
        </div>
      ) : lt.kieu === 'tu_do' ? (
        <div className="rounded-xl border border-violet-200 bg-violet-50 px-3 py-2 text-[12px] text-violet-900">
          <div><b>📝 Việc tự do</b> · <span className="font-mono text-violet-700">nội dung | thời gian | người</span> · ô người gõ tên hoặc @tên</div>
          <div className="mt-0.5">{khop.length ? <>Chịu trách nhiệm: <b>{khop.map((n) => n.ho_ten).join(', ')}</b></> : <span className="text-rose-700">Ghi người chịu trách nhiệm ở ô cuối — tên hoặc @tên</span>}{sai}</div>
          {oHan}{kem}
        </div>
      ) : (
        <div className="rounded-xl border border-violet-200 bg-violet-50 px-3 py-2 text-[12px] text-violet-900">
          <div><b>⚠️ {lt.loai.ten}</b> · {lt.loai.nguoi_phu_trach?.length
            ? <>Chịu trách nhiệm: <b>{lt.loai.nguoi_phu_trach.map(tenNv).join(', ')}</b></>
            : <span className="text-rose-700">Chưa khai người chịu trách nhiệm — gõ @tên để giao</span>}
            {khop.length > 0 && <> · thêm <b>{khop.map((n) => n.ho_ten).join(', ')}</b></>}{sai}
            <span className="text-violet-700"> · gõ @tên để thêm người</span></div>
          {oHan}{kem}
        </div>
      );
    }
    const cuoiCung = () => { const el = cuon.current; if (el) el.scrollTo({ top: el.scrollHeight, behavior: 'smooth' }); setMoi(0); };
    return (
      <div ref={goc} className="the flex h-[min(76vh,720px)] min-h-[440px] flex-col overflow-hidden">
        <div className="flex items-center gap-2 border-b border-slate-100 px-4 py-3">
          <h3 className={clsx(TIEU_DE_KHOI, 'flex-1')}><MessageSquare aria-hidden />Bình luận <span className="so text-xs font-medium text-slate-400">{dsChat.length}</span></h3>
          {aiSan && <button onClick={() => vietAi('tom_tat')} disabled={!!ai.dang}
            className="flex items-center gap-1 rounded-full bg-violet-50 px-2.5 py-1 text-xs font-semibold text-violet-700 hover:bg-violet-100 disabled:opacity-50">
            {ai.dang === 'tom_tat' ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <Sparkles className="size-3.5" aria-hidden />}Tóm tắt</button>}
        </div>
        {(ai.loi || ai.tom_tat) && (
          <div className="max-h-44 overflow-y-auto border-b border-slate-100 px-4 py-2">
            {ai.loi && <p className="rounded-lg bg-rose-50 px-3 py-2 text-[13px] text-rose-700">{ai.loi}</p>}
            {ai.tom_tat && (
              <div className="text-[13px]">
                <div className="mb-1 flex items-center gap-1.5 text-xs font-semibold text-violet-700"><Sparkles className="size-3.5" aria-hidden />Tóm tắt bởi AI — có thể sai, kiểm lại
                  <button onClick={() => setAi((x) => ({ ...x, tom_tat: null }))} className="ml-auto rounded p-0.5 hover:bg-violet-100" aria-label="Đóng tóm tắt"><X className="size-3.5" /></button></div>
                <p className="whitespace-pre-wrap leading-relaxed text-slate-700">{ai.tom_tat}</p>
              </div>)}
          </div>)}
        <div ref={cuon} aria-live="polite"
          onScroll={(e) => { const el = e.currentTarget; giuDay.current = el.scrollHeight - el.scrollTop - el.clientHeight < 60; if (giuDay.current) setMoi(0); }}
          onDragOver={(e) => { if (duocTep && e.dataTransfer.types.includes('Files')) { e.preventDefault(); setKeoTha(true); } }}
          onDragLeave={() => setKeoTha(false)}
          onDrop={(e) => { if (!duocTep) return; e.preventDefault(); setKeoTha(false); const f = [...e.dataTransfer.files]; if (f.length) taiLen(f); }}
          onClick={(e) => { if (e.target === e.currentTarget) setChon(null); }}
          className={clsx('relative flex-1 overflow-y-auto bg-slate-50/70 px-3 pb-3 pt-10', keoTha && 'ring-2 ring-inset ring-accent-600')}>
          {keoTha && <div className="pointer-events-none absolute inset-2 z-10 flex items-center justify-center rounded-xl bg-accent-50/90 text-[14px] font-semibold text-accent-700">Thả tệp vào đây để gửi kèm bình luận</div>}
          {!dsChat.length && <p className="py-16 text-center text-[13px] text-slate-500">Chưa có bình luận nào — gửi bình luận đầu tiên ở ô bên dưới 👋</p>}
          {dsChat.map((x, i) => {
            const truoc = dsChat[i - 1]; const sau = dsChat[i + 1];
            const ngayMoi = !truoc || new Date(truoc.luc).toDateString() !== new Date(x.luc).toDateString();
            return (
              <div key={x.id}>
                {ngayMoi && <div className="my-3 text-center text-[11px] font-semibold text-slate-400">{nhanNgay(x.luc)}</div>}
                <BongBinhLuan x={x} goc={x.tra_loi_id ? theoId.get(x.tra_loi_id) : null} dauCum={!cung(truoc, x)} cuoiCum={!cung(x, sau)} ht={ht} />
              </div>
            );
          })}
          {moi > 0 && (
            <div className="pointer-events-none sticky bottom-1 z-10 flex justify-center">
              <button type="button" onClick={cuoiCung}
                className="pointer-events-auto flex items-center gap-1.5 rounded-full bg-accent-600 px-3.5 py-1.5 text-xs font-semibold text-white shadow-lg hover:bg-accent-700">
                <ArrowDown className="size-3.5" aria-hidden />{moi} bình luận mới</button>
            </div>)}
        </div>
        <form onSubmit={guiBl} className="relative space-y-2 border-t border-slate-100 bg-white p-2.5">
          {popup('inset-x-2.5 bottom-full mb-2')}
          <BaoLoi>{loiTep}</BaoLoi>
          {tbPc && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-700">{tbPc}</p>}
          {goiYTask && <div className="mr-14">{goiYTask}</div>}
          {traLoi && (
            <div className="flex items-start gap-2 rounded-xl border-l-4 border-accent-600 bg-accent-50/60 px-3 py-1.5 text-[12.5px]">
              <div className="min-w-0 flex-1"><div className="font-semibold text-accent-700">Trả lời {traLoi.nguoi}</div>
                <div className="truncate text-slate-600">{traLoi.noi_dung}</div>
                {traLoi.rieng && <div className="flex items-center gap-1 text-slate-500"><Lock className="size-3" aria-hidden />Trả lời cũng riêng tư như bình luận gốc.</div>}</div>
              <button type="button" onClick={() => setTraLoi(null)} className="rounded p-1 text-slate-400 hover:text-slate-700" aria-label="Bỏ trả lời"><X className="size-4" /></button>
            </div>)}
          {tep.length > 0 && (
            <ul className="flex flex-wrap gap-1.5" aria-label="Tệp sẽ gửi kèm">
              {tep.map((t) => (
                <li key={t.id} className="flex max-w-full items-center gap-1 rounded-lg bg-slate-100 py-1 pl-2.5 pr-1 text-xs font-medium text-slate-700">
                  <Paperclip className="size-3.5 shrink-0 text-slate-500" aria-hidden /><span className="truncate">{t.ten}</span>
                  <button type="button" onClick={() => setTep((x) => x.filter((y) => y.id !== t.id))} className="rounded p-2 text-slate-500 hover:bg-slate-200 lg:p-1"
                    aria-label={`Bỏ ${t.ten} khỏi bình luận`} title="Bỏ khỏi bình luận — tệp vẫn nằm ở khối Tệp của thẻ"><X className="size-3.5" /></button>
                </li>))}
            </ul>)}
          {(loai !== 'ghi_chu' || rieng) && (
            <div className="flex flex-wrap items-center gap-1.5 md:pr-14">
              {loai !== 'ghi_chu' && <>
                <span className={clsx('flex h-8 shrink-0 items-center gap-1 rounded-full pl-2.5 pr-0.5 text-[12px] font-semibold', MAU_HD[loai])}>
                  <IconLoai className="size-3.5" aria-hidden />{LOAI_HD[loai][0]}
                  <button type="button" onClick={() => { setLoai('ghi_chu'); setKetQua(''); }} className="rounded-full p-1 hover:bg-black/5" aria-label={`Bỏ ${LOAI_HD[loai][0]}`}><X className="size-3.5" /></button></span>
                <input value={ketQua} onChange={(e) => setKetQua(e.target.value)} maxLength={500} placeholder="Kết quả (không bắt buộc)" aria-label="Kết quả"
                  className="h-8 min-w-[140px] flex-1 rounded-full border border-slate-200 bg-white px-3 text-[13px] focus:border-accent-600 focus:outline-none" />
              </>}
              {rieng && <span className="flex h-8 shrink-0 items-center gap-1 rounded-full bg-amber-50 pl-2.5 pr-0.5 text-[12px] font-semibold text-amber-700"
                title="Chỉ bạn, người được @nhắc và người phụ trách thẻ xem được (quản trị cũng không thấy)">
                <Lock className="size-3.5" aria-hidden />Riêng tư
                <button type="button" onClick={() => setRieng(false)} className="rounded-full p-1 hover:bg-black/5" aria-label="Tắt riêng tư"><X className="size-3.5" /></button></span>}
            </div>)}
          {tinMau.length > 0 && !bl.trim() && !traLoi && (
            <div className="-mx-2.5 flex gap-1.5 overflow-x-auto px-2.5 [scrollbar-width:none]" aria-label="Trả lời nhanh">
              {tinMau.map((t) => (
                <button key={t} type="button" onClick={() => { datBl(t); oBl.current?.focus(); }} title="Trả lời nhanh"
                  className="h-8 max-w-[240px] shrink-0 truncate rounded-full border border-accent-600/25 bg-accent-50/60 px-3 text-[12.5px] font-medium text-accent-700 transition hover:bg-accent-50">{t}</button>))}
            </div>)}
          {moThem && <>
            <button type="button" tabIndex={-1} className="fixed inset-0 z-10 cursor-default" aria-label="Đóng bảng thêm" onClick={() => setMoThem(false)} />
            <div className="absolute bottom-full left-2.5 z-20 mb-2 w-[min(330px,calc(100%-20px))] rounded-2xl border border-slate-200 bg-white p-3 shadow-xl"
              onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setMoThem(false); } }}>
              <div className="mb-2 text-[11px] font-semibold uppercase tracking-wide text-slate-500">Loại hoạt động</div>
              <div className="grid grid-cols-3 gap-1" role="radiogroup" aria-label="Loại hoạt động">
                {Object.entries(LOAI_HD).map(([k, [ten, Icon]]) => (
                  <button key={k} type="button" role="radio" aria-checked={loai === k} onClick={() => { setLoai(k); setMoThem(false); oBl.current?.focus(); }}
                    className={clsx('flex flex-col items-center gap-1 rounded-xl border px-1 py-2 text-[11.5px] font-semibold transition',
                      loai === k ? 'border-accent-600/50 bg-accent-50/60 text-accent-700' : 'border-transparent text-slate-600 hover:bg-slate-50')}>
                    <span className={clsx('flex size-9 items-center justify-center rounded-full', MAU_HD[k])}><Icon className="size-4" aria-hidden /></span>{ten}</button>))}
              </div>
              <div className="mt-2 space-y-0.5 border-t border-slate-100 pt-2">
                <button type="button" onClick={() => { setRieng(!rieng); setMoThem(false); oBl.current?.focus(); }}
                  className="flex w-full items-center gap-2.5 rounded-xl px-2 py-2 text-left text-[13px] hover:bg-slate-50">
                  <span className={clsx('flex size-8 shrink-0 items-center justify-center rounded-lg', rieng ? 'bg-amber-100 text-amber-700' : 'bg-slate-100 text-slate-500')}><Lock className="size-4" aria-hidden /></span>
                  <span className="min-w-0 flex-1"><b className="block font-semibold">{rieng ? 'Tắt riêng tư' : 'Bình luận riêng tư'}</b>
                    <span className="block text-[11.5px] text-slate-500">Chỉ bạn, người được @nhắc và người phụ trách thẻ xem được</span></span></button>
                {(phanCong || lenhThe) && (
                  <button type="button" onClick={() => { setMoThem(false); doiBl('/', 1); requestAnimationFrame(() => oBl.current?.focus()); }}
                    className="flex w-full items-center gap-2.5 rounded-xl px-2 py-2 text-left text-[13px] hover:bg-slate-50">
                    <span className="flex size-8 shrink-0 items-center justify-center rounded-lg bg-amber-50 text-amber-600"><Zap className="size-4" aria-hidden /></span>
                    <span className="min-w-0 flex-1"><b className="block font-semibold">Lệnh nhanh</b>
                      <span className="block text-[11.5px] text-slate-500">Giao phát sinh, thêm việc, lịch hẹn, chuyển giai đoạn… — hoặc gõ /</span></span></button>)}
              </div>
            </div>
          </>}
          {/* md:pr-14 chừa chỗ nút chat nổi trên máy tính; điện thoại nút chat nằm dưới ngăn thẻ nên không chừa (ô soạn chỉ còn 110px) */}
          <div className="flex items-end gap-1 md:pr-14">
            <button type="button" onClick={() => setMoThem(!moThem)} aria-expanded={moThem} title="Loại hoạt động, riêng tư, lệnh nhanh"
              aria-label="Thêm: loại hoạt động, riêng tư, lệnh nhanh"
              className={clsx('flex size-10 shrink-0 items-center justify-center rounded-full transition', moThem ? 'rotate-45 bg-accent-600 text-white' : 'text-accent-600 hover:bg-accent-50')}>
              <Plus className="size-5" aria-hidden /></button>
            {duocTep && <>
              <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; if (f.length) taiLen(f); }} />
              <button type="button" onClick={() => oTep.current.click()} disabled={!!dangTai}
                className="flex size-10 shrink-0 items-center justify-center rounded-full text-slate-500 hover:bg-slate-100 disabled:opacity-40"
                aria-label="Đính kèm tệp" title={dangTai ? `Đang tải ${dangTai}` : 'Đính kèm tệp (tối đa 20 MB mỗi tệp) — hoặc dán / kéo thả ảnh'}>
                {dangTai ? <Loader2 className="size-5 animate-spin" aria-hidden /> : <Paperclip className="size-5" aria-hidden />}</button>
            </>}
            <div className="flex min-w-0 flex-1 items-end rounded-3xl bg-slate-100 transition focus-within:bg-white focus-within:ring-2 focus-within:ring-accent-600/30">
            <textarea ref={oBl} rows={1} value={bl} onChange={(e) => doiBl(e.target.value, e.target.selectionStart)} maxLength={5000} aria-label="Bình luận"
              placeholder={(rieng ? 'Bình luận riêng tư' : 'Aa') + ' — @ nhắc tên' + (phanCong || lenhThe ? ', / lệnh nhanh' : '')}
              onKeyDown={(e) => {
                if (lenhDs.length && (e.key === 'ArrowDown' || e.key === 'ArrowUp')) {
                  e.preventDefault(); setILenh((iL + (e.key === 'ArrowDown' ? 1 : lenhDs.length - 1)) % lenhDs.length); return;
                }
                if (lenhDs.length && (e.key === 'Enter' || e.key === 'Tab') && !e.ctrlKey && !e.metaKey) { e.preventDefault(); chonLenh(lenhDs[iL]); return; }
                if (goiYDs.length && (e.key === 'Enter' || e.key === 'Tab')) { e.preventDefault(); chonNhac(goiYDs[0]); return; }
                if (e.key === 'Escape' && (lenh !== null || goiY !== null || traLoi)) { e.stopPropagation(); setLenh(null); setGoiY(null); if (lenh === null && goiY === null) setTraLoi(null); return; }
                // như Nhắn tin: Enter gửi, Shift+Enter xuống dòng (bộ gõ tiếng Việt đang ghép chữ thì không gửi)
                if (e.key === 'Enter' && !e.shiftKey && !e.nativeEvent.isComposing) { e.preventDefault(); e.currentTarget.form.requestSubmit(); }
              }}
              onPaste={(e) => { const f = [...e.clipboardData.files]; if (f.length && duocTep && !e.clipboardData.getData('text/plain')) { e.preventDefault(); taiLen(f); } }}
              onBlur={() => { setGoiY(null); setLenh(null); }}
              className="max-h-32 min-h-10 min-w-0 flex-1 resize-none bg-transparent px-4 py-2.5 text-[14px] leading-snug [field-sizing:content] focus:outline-none" />
            {aiSan && <button type="button" onClick={() => vietAi('binh_luan')} disabled={!!ai.dang} title={bl.trim() ? 'AI viết lại ý bạn đã gõ cho rõ ràng' : 'AI soạn nháp bình luận từ tình hình việc'}
              className="m-1 flex size-8 shrink-0 items-center justify-center rounded-full text-violet-600 hover:bg-violet-50 disabled:opacity-40" aria-label="Soạn bình luận bằng AI">
              {ai.dang === 'binh_luan' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <WandSparkles className="size-4" aria-hidden />}</button>}
            </div>
            <button disabled={dang || !!dangTai || !(bl.trim() || tep.length)} aria-label="Gửi"
              className="flex size-10 shrink-0 items-center justify-center rounded-full bg-accent-600 text-white disabled:bg-slate-200 disabled:text-slate-400">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}</button>
          </div>
        </form>
        {hop}
      </div>
    );
  }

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
              if (lenhDs.length && (e.key === 'Enter' || e.key === 'Tab') && !e.ctrlKey && !e.metaKey) { e.preventDefault(); chonLenh(lenhDs[iL]); return; }
              if (e.key === 'Escape' && lenh !== null) { e.stopPropagation(); setLenh(null); return; }
              if (goiYDs.length && (e.key === 'Enter' || e.key === 'Tab')) { e.preventDefault(); chonNhac(goiYDs[0]); return; }
              if (e.key === 'Escape' && goiY !== null) { e.stopPropagation(); setGoiY(null); return; }
              if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
            }}
            // chép ô từ Excel / Word: bảng tạm có cả chữ lẫn ảnh chụp vùng chép → có chữ thì để dán chữ như thường
            onPaste={(e) => { const f = [...e.clipboardData.files]; if (f.length && duocTep && !e.clipboardData.getData('text/plain')) { e.preventDefault(); taiLen(f); } }}
            onBlur={() => { setGoiY(null); setLenh(null); }}
            className="o-nhap !h-auto py-2" aria-label="Bình luận" />
          {popup('inset-x-0 top-full mt-1')}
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
      {hop}
    </div>
  );
}
