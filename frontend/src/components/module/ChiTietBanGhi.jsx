import { useCallback, useEffect, useRef, useState } from 'react';
import clsx from 'clsx';
import { Link } from 'react-router-dom';
import { AlarmClock, ArrowLeft, ArrowRight, Check, ChevronRight, CircleDollarSign, Flag, Info, ListChecks, Loader2, MessageSquare, MessagesSquare, Pencil, Plus, Receipt, Send, ShieldCheck, Sparkles, Users, WandSparkles, Workflow, X, XCircle } from 'lucide-react';
import { useAuth } from '../../lib/auth';
import { useTinhTrangAi } from '../../lib/ai';
import { DongChay } from '../luong/LanChay';
import api, { loiCua } from '../../lib/api';
import { chuCaiDau, gioNgayVN, ngayVN } from '../../lib/dinhDang';
import ONgay from '../ONgay';
import { ketThuc, nhomHan, TEN_PIPELINE, tien, UU_TIEN } from '../../lib/module';
import { BaoLoi, ChuCai, Nhan } from '../HuyHieu';
import { DongXem, NUT_CHU, roiO, TIEU_DE_KHOI, TIEU_DE_NHO } from './Khoi';
import { ChiaLead, KhoiHoiThoai, KhoiKhach } from './KhoiKhach';
import KhoiChungTu from './khoi/KhoiChungTu';
import KhoiGiaoCheo from './khoi/KhoiGiaoCheo';
import KhoiHanhTrinh from './khoi/KhoiHanhTrinh';
import KhoiKpi from './khoi/KhoiKpi';
import KhoiTruong from './KhoiTruong';
import KhoiTep from './khoi/KhoiTep';
import KhoiViec from './khoi/KhoiViec';
import { useHoiLyDo } from './HopLyDo';

const TEN_COT = { tieu_de: 'tiêu đề', mo_ta: 'mô tả', phu_trach_id: 'người phụ trách', han_chot: 'hạn chót', uu_tien: 'ưu tiên',
  phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực', truong: 'trường thông tin' };
const luc = gioNgayVN;
const boDau = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').toLowerCase();

/** Thanh giai đoạn: bấm để chuyển. Giai đoạn đã qua tô đậm; thắng / huỷ ở cuối. */
// 110: chỉ giai đoạn cùng pipeline với bước thẻ đang đứng (module có pipeline theo khu vực)
const buocCuaThe = (ds, id) => { const pl = ds.find((b) => b.id === id)?.pipeline_id; return pl ? ds.filter((b) => b.pipeline_id === pl) : ds; };

// bản vẽ 02: giai đoạn đã qua nền xanh nhạt có dấu ✓, giai đoạn hiện tại nền xanh đậm, chưa tới nền xám; ngăn bằng ›
function ThanhGiaiDoan({ buoc, hienTai, duoc, chuyen }) {
  const thuong = buoc.filter((b) => !ketThuc(b));
  const cuoi = buoc.filter(ketThuc);
  const iHt = thuong.findIndex((b) => b.id === hienTai);
  const ht = buoc.find((b) => b.id === hienTai);
  const daThang = ht?.loai === 'thang';
  return (
    <div className="flex flex-wrap gap-1.5">
      <div className="flex min-w-0 flex-1 items-center gap-1 overflow-x-auto">
        {thuong.map((b, i) => {
          const qua = daThang || (ht && !ketThuc(ht) && i < iHt);
          return (
            <span key={b.id} className="flex min-w-[112px] flex-1 items-center gap-1">
              {i > 0 && <ChevronRight className="size-4 shrink-0 text-slate-300" aria-hidden />}
              <button disabled={!duoc || b.id === hienTai} onClick={() => chuyen(b)} title={b.ten} aria-current={b.id === hienTai ? 'step' : undefined}
                className={clsx('flex h-9 min-w-0 flex-1 items-center justify-center gap-1 rounded-lg px-2 text-[12.5px] font-semibold transition disabled:cursor-default',
                  b.id === hienTai ? 'bg-accent-600 text-white shadow-sm' : qua ? 'bg-accent-50 text-accent-700 enabled:hover:bg-accent-100' : 'bg-slate-100 text-slate-500 enabled:hover:bg-accent-50 enabled:hover:text-accent-700')}>
                <span className="truncate">{b.ten}</span>{qua && <Check className="size-3.5 shrink-0" aria-hidden />}
                {b.chuyen_sang && <span className="shrink-0 text-[11px] font-medium opacity-70">→ {TEN_PIPELINE[b.chuyen_sang]}</span>}
              </button>
            </span>
          );
        })}
      </div>
      {cuoi.map((b) => (
        <button key={b.id} disabled={!duoc || b.id === hienTai} onClick={() => chuyen(b)}
          className={clsx('flex h-9 items-center gap-1 rounded-lg px-3 text-[12.5px] font-bold disabled:cursor-default',
            b.id === hienTai ? (b.loai === 'thang' ? 'bg-emerald-600 text-white' : 'bg-rose-600 text-white')
              : b.loai === 'thang' ? 'border border-emerald-300 text-emerald-700 enabled:hover:bg-emerald-50' : 'border border-rose-200 text-rose-600 enabled:hover:bg-rose-50')}>
          {b.loai === 'thang' ? <Check className="size-4" aria-hidden /> : <XCircle className="size-4" aria-hidden />}{b.ten}
        </button>
      ))}
    </div>
  );
}

function DongThoiGian({ ds }) {
  const icon = { binh_luan: MessageSquare, tao: Sparkles, buoc: ArrowRight, sua: Pencil, gia_tri: CircleDollarSign, nguoi: Users };
  return (
    <ol className="space-y-3">
      {ds.map((x, i) => {
        const Icon = icon[x.loai] || Pencil;
        return (
          <li key={i} className="flex gap-3">
            <span className={clsx('mt-0.5 flex size-7 shrink-0 items-center justify-center rounded-full', x.loai === 'binh_luan' ? 'bg-accent-50 text-accent-700' : 'bg-slate-100 text-slate-500')}>
              <Icon className="size-3.5" aria-hidden /></span>
            <div className="min-w-0 flex-1 text-[13px]">
              <div className="text-[11.5px] text-slate-500"><b className="font-semibold text-slate-700">{x.nguoi || 'Hệ thống'}</b> · {luc(x.luc)}</div>
              {x.loai === 'binh_luan' && <p className="mt-1 whitespace-pre-wrap rounded-lg bg-slate-50 px-3 py-2">{x.noi_dung}</p>}
              {x.loai === 'tao' && <p>Tạo bản ghi</p>}
              {x.loai === 'buoc' && <p>Chuyển <b>{x.tu_buoc}</b> → <b>{x.den_buoc}</b>{x.ly_do && <span className="block text-slate-500">Lý do: {x.ly_do}</span>}</p>}
              {x.loai === 'sua' && <p>Sửa {(x.cot_doi || []).map((c) => TEN_COT[c] || c).join(', ') || 'thông tin'}</p>}
              {x.loai === 'gia_tri' && <p>Cập nhật giá trị tiền</p>}
              {x.loai === 'nguoi' && <p>Cập nhật người tham gia</p>}
            </div>
          </li>
        );
      })}
    </ol>
  );
}

/** Quy trình liên module (023): yêu cầu duyệt của bản ghi này và các bản ghi đã bàn giao đi / nhận về (tóm tắt, không có tiền). */
function QuyTrinh({ d, goi, dong }) {
  if (!d.lien_ket?.length && !d.cho_duyet?.length) return null;
  const duyet = (r, dongY) => {
    const ly = dongY ? undefined : window.prompt('Lý do từ chối:');
    if (!dongY && !ly) return;
    goi(() => api.post(`/luong/cho-duyet/${r.id}`, { dong_y: dongY, ly_do: ly }));
  };
  return (
    <div className="the p-5">
      <h3 className={clsx(TIEU_DE_KHOI, 'mb-3')}><Workflow aria-hidden />Quy trình</h3>
      <ul className="space-y-2">
        {d.cho_duyet.map((r) => (
          <li key={r.id} className={clsx('rounded-lg border px-3 py-2 text-[12.5px]', r.trang_thai === 'cho' ? 'border-violet-200 bg-violet-50' : r.trang_thai === 'dong_y' ? 'border-emerald-200 bg-emerald-50' : 'border-rose-200 bg-rose-50')}>
            <div className="flex items-center gap-1.5 font-semibold"><ShieldCheck className="size-3.5" aria-hidden />
              {r.trang_thai === 'cho' ? `Chờ ${r.vai_tro || 'người có thẩm quyền'} duyệt` : r.trang_thai === 'dong_y' ? `Đã duyệt — ${r.nguoi_duyet || ''}` : `Bị từ chối — ${r.nguoi_duyet || ''}`}</div>
            {r.ly_do && <div className="text-slate-600">Lý do: {r.ly_do}</div>}
            {r.duyet_duoc && (
              <div className="mt-2 flex gap-2">
                <button onClick={() => duyet(r, true)} className="nut nut-chinh !h-8 !px-3 text-[12.5px]"><Check className="size-4" aria-hidden />Đồng ý</button>
                <button onClick={() => duyet(r, false)} className="nut nut-huy !h-8 !px-3 text-[12.5px]"><X className="size-4" aria-hidden />Từ chối</button>
              </div>
            )}
          </li>
        ))}
        {d.lien_ket.map((x) => {
          const noiDung = <>
            <span className="flex items-center gap-1 text-[11px] font-semibold uppercase tracking-wide text-slate-400">
              {x.chieu === 'di' ? <><ArrowRight className="size-3" aria-hidden />Đã bàn giao sang</> : <><ArrowLeft className="size-3" aria-hidden />Nhận từ</>} {x.module}{x.cong_ty && ` · ${x.cong_ty}`}</span>
            <span className="block truncate font-semibold text-navy-900">#{x.so} {x.tieu_de}</span>
            <span className="text-slate-500">Đang ở: <b className={clsx(x.buoc_loai === 'thang' ? 'text-emerald-700' : x.buoc_loai === 'huy' ? 'text-rose-600' : 'text-slate-700')}>{x.buoc}</b>
              {x.phu_trach && ` · ${x.phu_trach}`}{x.han_chot && ` · hẹn ${ngayVN(x.han_chot)}`}</span>
          </>;
          return (
            <li key={`${x.chieu}-${x.id}`}>
              {x.mo_duoc
                ? <Link to={`/modules/${x.module_ma}?record=${x.id}`} onClick={dong} className="block rounded-lg border border-slate-200 px-3 py-2 text-[12.5px] hover:border-accent-600/50 hover:bg-accent-50/40">{noiDung}</Link>
                : <div className="rounded-lg border border-dashed border-slate-200 px-3 py-2 text-[12.5px]">{noiDung}</div>}
            </li>
          );
        })}
      </ul>
    </div>
  );
}

/** Nhật ký quy trình của việc này (025): các bước luồng đã chạy — để biết vì sao chưa bàn giao / chưa nhắc. Ẩn khi trống; đóng sẵn vì ít dùng. */
function NhatKyQuyTrinh({ id, lanTai }) {
  const [ds, setDs] = useState([]);
  useEffect(() => { api.get('/luong/nhat-ky', { params: { ban_ghi_id: id } }).then((r) => setDs(r.data)).catch(() => setDs([])); }, [id, lanTai]);
  if (!ds.length) return null;
  return (
    <details className="the p-4">
      <summary className="-m-4 p-4 text-[13px] font-semibold text-slate-700">Nhật ký quy trình ({ds.length} bước)</summary>
      <ul className="mt-3 space-y-1.5">{ds.map((r) => <DongChay key={r.id} r={r} />)}</ul>
    </details>
  );
}

export default function ChiTietBanGhi({ id, module, nguoiDs, dong, daDoi }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [bl, setBl] = useState('');
  const [dang, setDang] = useState(false);
  const [suaTen, setSuaTen] = useState(false);
  const [tab, setTab] = useState(null);       // null = tab làm việc đầu tiên của module
  const [suaTt, setSuaTt] = useState(false);  // mục Thông tin: false = xem dạng chữ
  const [hoiLyDo, hopLyDo] = useHoiLyDo(module.id);
  // @nhắc tên trong bình luận (188, như chat 018): danh sách người xem được thẻ tải khi gõ @ lần đầu
  const [nguoiNhac, setNguoiNhac] = useState(null);
  const [goiY, setGoiY] = useState(null); // chữ đang gõ sau "@"
  const oBl = useRef(null);
  const [lanCt, setLanCt] = useState(0);   // tăng khi khối Hành trình ghi / xoá phát sinh → khối Chứng từ tải lại (phát sinh có phí sinh hoá đơn)
  const { congTy } = useAuth();
  const aiSan = useTinhTrangAi(congTy?.id)?.san_sang;
  const [ai, setAi] = useState({}); // { dang: 'tom_tat' | 'binh_luan', tom_tat, loi }
  // AI viết hộ: chỉ trả chữ — tóm tắt hiện trong khung, bình luận điền vào ô để người dùng sửa rồi tự bấm gửi
  async function vietAi(kieu) {
    setAi((x) => ({ ...x, dang: kieu, loi: '' }));
    try {
      const r = await api.post('/ai/viet', { ban_ghi_id: id, kieu, ...(kieu === 'binh_luan' && bl.trim() && { y: bl.trim().slice(0, 1000) }) });
      if (kieu === 'binh_luan') setBl(r.data.chu); else setAi((x) => ({ ...x, tom_tat: r.data.chu }));
      setAi((x) => ({ ...x, dang: null }));
    } catch (e) { setAi((x) => ({ ...x, dang: null, loi: loiCua(e) })); }
  }

  const tai = useCallback(() => api.get(`/ban-ghi/${id}`).then((r) => setD(r.data)).catch((e) => setLoi(loiCua(e))), [id]);
  useEffect(() => { setD(null); setLoi(''); setNguoiNhac(null); setSuaTt(false); tai(); }, [tai]);
  useEffect(() => { const f = (e) => e.key === 'Escape' && dong(); window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f); }, [dong]);

  async function goi(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); daDoi(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  const sua = (body) => goi(() => api.patch(`/ban-ghi/${id}`, body));
  const chuyen = async (b) => {
    let ly;
    const cu = module.buoc.find((g) => g.id === d?.buoc_id);
    if (b.loai === 'huy') { ly = await hoiLyDo(`Lý do chuyển sang "${b.ten}"`); if (!ly) return; }
    else if (b.thu_tu < cu?.thu_tu && !window.confirm(`Đưa thẻ lùi về giai đoạn "${b.ten}"?`)) return;
    goi(() => api.post(`/ban-ghi/${id}/chuyen-buoc`, { buoc_id: b.id, ly_do: ly }));
  };
  const goiYDs = goiY === null || !nguoiNhac ? [] : nguoiNhac.filter((m) => boDau(m.ho_ten).includes(boDau(goiY))).slice(0, 6);
  function doiBl(v, viTri) {
    setBl(v);
    const m = v.slice(0, viTri).match(/(?:^|\s)@([^\s@]{0,30})$/);
    setGoiY(m ? m[1] : null);
    if (m && !nguoiNhac) { setNguoiNhac([]); api.get(`/ban-ghi/${id}/nguoi-nhac`).then((r) => setNguoiNhac(r.data)).catch(() => setNguoiNhac(null)); }
  }
  function chonNhac(m) {
    const el = oBl.current; const viTri = el.selectionStart;
    const truoc = bl.slice(0, viTri).replace(/@([^\s@]{0,30})$/, `@${m.ho_ten} `);
    setBl(truoc + bl.slice(viTri)); setGoiY(null);
    requestAnimationFrame(() => { el.focus(); el.setSelectionRange(truoc.length, truoc.length); });
  }
  const guiBl = async (e) => {
    e.preventDefault();
    const nhac = (nguoiNhac || []).filter((m) => bl.includes(`@${m.ho_ten}`)).map((m) => m.id);
    if (bl.trim() && await goi(() => api.post(`/ban-ghi/${id}/binh-luan`, { noi_dung: bl, nhac }))) { setBl(''); setGoiY(null); }
  };
  const q = d?.quyen || {};
  const thamGia = (d?.nguoi || []).filter((n) => n.vai === 'tham_gia');

  const dsBuoc = d ? buocCuaThe(module.buoc, d.buoc_id) : [];
  const ht = dsBuoc.find((g) => g.id === d?.buoc_id);
  // nút "Chuyển sang Deal" (bản vẽ 02): giai đoạn kế tiếp có cờ tự chuyển pipeline — bấm như bấm giai đoạn đó trên thanh
  const dich = ht && !ketThuc(ht) ? dsBuoc.slice(dsBuoc.indexOf(ht) + 1).find((g) => g.chuyen_sang && !ketThuc(g)) : null;
  const han = d && !d.ket_thuc_luc && d.han_chot ? nhomHan(d.han_chot) : null;

  const coChungTu = !!module.chuc_nang?.chung_tu && !!q.xem_tien;
  const soBl = d?.dong_thoi_gian.filter((x) => x.loai === 'binh_luan').length;
  const dsTab = [['thong_tin', 'Thông tin', Info, 'lg:hidden'],
    (module.chuc_nang?.viec || module.chuc_nang?.tep) && ['viec', 'Việc & tệp', ListChecks],
    coChungTu && ['ban_hang', 'Bán hàng', Receipt],
    module.chuc_nang?.hoi_thoai && ['hoi_thoai', 'Hội thoại', MessagesSquare],
    ['binh_luan', `Bình luận${soBl ? ` (${soBl})` : ''}`, MessageSquare],
    ['quy_trinh', 'Quy trình', Workflow]].filter(Boolean);
  const macDinh = dsTab[1][0];   // tab làm việc đầu tiên
  // tab đang nhớ có thể không còn (đổi thẻ / đổi quyền xem tiền) → về mặc định
  const tabHien = dsTab.some(([k]) => k === tab) ? tab : macDinh;
  // 'thong_tin' chỉ là tab ở điện thoại; từ lg cột trái luôn hiện nên cột phải rơi về panel mặc định
  const an = (k) => ({ hidden: tabHien !== k && !(tabHien === 'thong_tin' && k === macDinh),
    className: clsx('space-y-5', tabHien === 'thong_tin' && 'max-lg:hidden') });
  const chuaCo = (t) => <span className="font-normal text-slate-500">{t}</span>;

  return (
    <div className="fixed inset-0 z-40 flex justify-end" role="dialog" aria-modal="true" aria-label="Chi tiết bản ghi">
      <div className="hien-mo absolute inset-0 bg-navy-900/40 backdrop-blur-[2px]" onClick={dong} />
      <div className="truot-phai relative flex h-full w-full max-w-6xl flex-col bg-slate-50 shadow-2xl">
        {/* đầu ngăn (bản vẽ 02): đường dẫn · tiêu đề · chip trạng thái; nút chuyển pipeline + đóng bên phải */}
        <header className="flex items-start gap-3 border-b border-slate-200 bg-white px-5 py-4 sm:px-6">
          <div className="min-w-0 flex-1">
            <nav aria-label="Vị trí" className="flex flex-wrap items-center gap-1.5 text-[12.5px] text-slate-500">
              <span>{module.ten}</span>
              {ht?.nhom && <><span aria-hidden>›</span><span>{TEN_PIPELINE[ht.nhom]}</span></>}
              <span aria-hidden>›</span><span className="so font-medium text-accent-600">#{d?.so}</span>
            </nav>
            {!d ? <div className="mt-1 h-8 w-64 animate-pulse rounded bg-slate-100" /> : suaTen ? (
              <form onSubmit={async (e) => { e.preventDefault(); if (await sua({ tieu_de: e.target.t.value })) setSuaTen(false); }} className="mt-1 flex gap-2">
                <input name="t" autoFocus defaultValue={d.tieu_de} maxLength={300} className="o-nhap !h-9 font-semibold" aria-label="Tiêu đề" />
                <button className="nut nut-chinh !h-9">Lưu</button><button type="button" onClick={() => setSuaTen(false)} className="nut nut-phu !h-9">Huỷ</button></form>
            ) : (
              <h2 className="mt-1 flex items-start gap-2 text-xl font-bold leading-7 tracking-[-0.02em] sm:text-2xl sm:leading-8">{d.tieu_de}
                {q.sua && <button onClick={() => setSuaTen(true)} className="mt-0.5 shrink-0 rounded p-1 text-slate-400 hover:bg-slate-100" aria-label="Sửa tiêu đề"><Pencil className="size-4" /></button>}</h2>
            )}
            {d && (
              <div className="mt-2 flex flex-wrap items-center gap-1.5">
                {ht && <Nhan mau={ht.loai === 'thang' ? 'xanh' : ht.loai === 'huy' ? 'do' : 'lam'}>{ht.ten}</Nhan>}
                {d.uu_tien === 'cao' && !d.ket_thuc_luc && <Nhan mau="do"><Flag className="mr-1 inline size-3" aria-hidden />Ưu tiên cao</Nhan>}
                {d.ket_thuc_luc && <Nhan mau="xam">Kết thúc {ngayVN(d.ket_thuc_luc.slice(0, 10))}</Nhan>}
              </div>
            )}
            {d?.ly_do_ket_thuc && <p className="mt-1.5 text-[13px] text-slate-600"><span className="font-semibold">Lý do {ht?.loai === 'huy' ? 'thua / huỷ' : 'kết thúc'}:</span> {d.ly_do_ket_thuc}</p>}
          </div>
          {dang && <Loader2 className="mt-2 size-5 animate-spin text-accent-600" aria-hidden />}
          {dich && q.chuyen_buoc && (
            <button onClick={() => chuyen(dich)} disabled={dang} className="nut nut-nhan mt-1 hidden sm:inline-flex" title={`Chuyển sang giai đoạn "${dich.ten}" — thẻ tự sang pipeline ${TEN_PIPELINE[dich.chuyen_sang]}`}>
              Chuyển sang {TEN_PIPELINE[dich.chuyen_sang]}<ArrowRight className="size-4" aria-hidden /></button>)}
          <button onClick={dong} className="rounded-lg p-2 text-slate-500 hover:bg-slate-100" aria-label="Đóng"><X className="size-5" /></button>
        </header>

        {/* lg trở lên: dải giai đoạn, rồi hai cột cuộn riêng (thông tin để xem 320px | vùng làm việc theo tab); nhỏ hơn: cuộn một cột, thông tin là một tab */}
        <div className="flex min-h-0 flex-1 flex-col overflow-y-auto lg:overflow-hidden">
          {d && (
            <div className="shrink-0 border-b border-slate-200 bg-white px-5 py-3 sm:px-6">
              <div className="flex flex-wrap items-center gap-3">
                <div className="min-w-0 flex-1 basis-[28rem]"><ThanhGiaiDoan buoc={dsBuoc} hienTai={d.buoc_id} duoc={q.chuyen_buoc && !dang} chuyen={chuyen} /></div>
                {d.han_chot && (
                  <span className={clsx('so flex shrink-0 items-center gap-1.5 rounded-lg px-3 py-2 text-[13px] font-semibold',
                    han === 'qua_han' ? 'bg-rose-50 text-rose-700' : han === 'hom_nay' ? 'bg-amber-50 text-amber-700' : 'bg-slate-100 text-slate-600')}>
                    <AlarmClock className="size-4" aria-hidden />Hạn: {han === 'hom_nay' ? 'hôm nay' : ngayVN(d.han_chot)}{han === 'qua_han' && ' · quá hạn'}</span>)}
              </div>
              {dich && q.chuyen_buoc && (
                <button onClick={() => chuyen(dich)} disabled={dang} className="nut nut-nhan mt-3 w-full sm:hidden">
                  Chuyển sang {TEN_PIPELINE[dich.chuyen_sang]}<ArrowRight className="size-4" aria-hidden /></button>)}
            </div>
          )}
          {loi && <div className="px-5 pt-3 sm:px-6 lg:pb-3"><BaoLoi>{loi}</BaoLoi></div>}
          {d && (
            <div className="grid grid-cols-[minmax(0,1fr)] gap-5 p-5 sm:p-6 lg:min-h-0 lg:flex-1 lg:grid-cols-[320px_minmax(0,1fr)] lg:grid-rows-[minmax(0,1fr)] lg:gap-0 lg:p-0">
              {/* cột trái: thông tin để xem — không thẻ con, dạng chữ, bấm Sửa mới thành ô nhập. Dưới lg là tab "Thông tin" (một thẻ trắng dưới thanh tab) */}
              <aside className={clsx(tabHien !== 'thong_tin' && 'max-lg:hidden',
                'min-w-0 divide-y divide-slate-100 rounded-xl border border-slate-200 bg-white px-4 *:py-4 max-lg:order-last lg:overflow-y-auto lg:rounded-none lg:border-0 lg:border-r lg:px-5')}>
                {module.chuc_nang?.doi_tac && <KhoiKhach id={id} duocSua={q.sua} lanTai={d.cap_nhat_luc} />}
                <div>
                  <div className="flex items-center justify-between gap-2">
                    <h3 className={TIEU_DE_NHO}><Info className="size-4" aria-hidden />Thông tin</h3>
                    {q.sua && <button type="button" onClick={(e) => { roiO(e); setSuaTt(!suaTt); }} className={NUT_CHU}>{suaTt ? 'Xong' : 'Sửa'}</button>}
                  </div>
                  {suaTt && q.sua ? (
                    <fieldset disabled={!q.sua || dang} className="mt-2 grid gap-3">
                      <label className="block"><span className="nhan-truong">Người phụ trách</span>
                        <select value={d.phu_trach_id || ''} onChange={(e) => sua({ phu_trach_id: e.target.value || null })} className="o-nhap">
                          <option value="">— Chưa giao —</option>
                          {!nguoiDs.some((n) => n.id === d.phu_trach_id) && d.phu_trach_id && <option value={d.phu_trach_id}>{d.phu_trach}</option>}
                          {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
                      <label className="block"><span className="nhan-truong">Hạn chót</span>
                        <ONgay value={d.han_chot || ''} onChange={(e) => (e.target.value || null) !== d.han_chot && sua({ han_chot: e.target.value || null })} className="o-nhap" /></label>
                      <label className="block"><span className="nhan-truong">Ưu tiên</span>
                        <select value={d.uu_tien} onChange={(e) => sua({ uu_tien: e.target.value })} className="o-nhap">
                          {Object.entries(UU_TIEN).map(([k, [t]]) => <option key={k} value={k}>{t}</option>)}</select></label>
                      {q.xem_tien && <label className="block"><span className="nhan-truong">Giá trị dự kiến (đ)</span>
                        <input type="number" min="0" step="1000" defaultValue={d.gia_tri ?? ''} key={d.gia_tri} className="o-nhap so"
                          onBlur={(e) => { const v = e.target.value === '' ? null : Number(e.target.value); if (v !== (d.gia_tri == null ? null : Number(d.gia_tri))) sua({ gia_tri: v }); }} />
                        {d.gia_tri != null && <span className="mt-1 block text-xs text-slate-500">{tien(d.gia_tri)} · chỉ người có quyền "Xem giá trị tiền" thấy, mỗi lần mở được ghi nhật ký</span>}</label>}
                      <label className="block"><span className="nhan-truong">Mô tả</span>
                        <textarea rows={4} defaultValue={d.mo_ta || ''} key={d.mo_ta} maxLength={5000} className="o-nhap !h-auto py-2"
                          onBlur={(e) => (e.target.value.trim() || null) !== d.mo_ta && sua({ mo_ta: e.target.value.trim() || null })} /></label>
                    </fieldset>
                  ) : (
                    <dl className="mt-1">
                      <DongXem nhan="Phụ trách">{d.phu_trach || chuaCo('Chưa giao')}</DongXem>
                      <DongXem nhan="Hạn chót">{d.han_chot
                        ? <span className={clsx('so', han === 'qua_han' && 'text-rose-700', han === 'hom_nay' && 'text-amber-700')}>{ngayVN(d.han_chot)}{han === 'qua_han' && ' · quá hạn'}{han === 'hom_nay' && ' · hôm nay'}</span>
                        : chuaCo('Chưa đặt')}</DongXem>
                      <DongXem nhan="Ưu tiên">{UU_TIEN[d.uu_tien]?.[0]}</DongXem>
                      {q.xem_tien && <DongXem nhan="Giá trị">{d.gia_tri != null ? <span className="so">{tien(d.gia_tri)}</span> : chuaCo('Chưa nhập')}</DongXem>}
                      <DongXem nhan="Mô tả">{d.mo_ta && <span className="whitespace-pre-wrap font-normal">{d.mo_ta}</span>}</DongXem>
                    </dl>
                  )}
                </div>
                <KhoiTruong id={id} module={module} giaTri={d.truong} duocSua={q.sua && !dang} goi={goi} />
                <div>
                  <h3 className={clsx(TIEU_DE_NHO, 'mb-2')}><Users className="size-4" aria-hidden />Người tham gia</h3>
                  <ul className="space-y-1">
                    {thamGia.map((n) => (
                      <li key={n.id} className="flex items-center gap-2.5 py-1 text-sm">
                        <ChuCai chu={chuCaiDau(n.ho_ten)} co="ti" /><span className="min-w-0 flex-1 truncate">{n.ho_ten}</span>
                        {q.sua && <button onClick={() => goi(() => api.put(`/ban-ghi/${id}/nguoi`, { nguoi: thamGia.filter((x) => x.id !== n.id).map((x) => x.id) }))}
                          className="rounded p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600" aria-label={`Bỏ ${n.ho_ten}`}><X className="size-3.5" /></button>}
                      </li>))}
                    {!thamGia.length && <li className="text-[13px] text-slate-500">{d.phu_trach_id ? 'Chưa có ai ngoài người phụ trách.' : 'Chưa có ai.'}</li>}
                  </ul>
                  {q.sua && (
                    <label className="relative mt-2 block"><Plus className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden /><span className="sr-only">Thêm người tham gia</span>
                      <select value="" onChange={(e) => e.target.value && goi(() => api.put(`/ban-ghi/${id}/nguoi`, { nguoi: [...thamGia.map((x) => x.id), e.target.value] }))}
                        className="o-nhap !h-9 pl-9 text-[13px]">
                        <option value="">Thêm người tham gia…</option>
                        {nguoiDs.filter((n) => n.id !== d.phu_trach_id && !thamGia.some((x) => x.id === n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}
                      </select></label>
                  )}
                </div>
                <p className="text-xs text-slate-500">Tạo bởi {d.nguoi_tao_ten || '—'} · <span className="so">{luc(d.tao_luc)}</span>{d.ket_thuc_luc && <> · Kết thúc <span className="so">{ngayVN(d.ket_thuc_luc.slice(0, 10))}</span></>}</p>
              </aside>

              {/* cột phải: vùng làm việc theo tab; panel của tab ẩn vẫn gắn (hidden) để không mất chữ đang gõ.
                  Dưới lg là "contents": thanh tab thành ô lưới nên dính suốt cả khi xem tab Thông tin (aside nằm ngoài section) */}
              <section className="min-w-0 max-lg:contents lg:space-y-5 lg:overflow-y-auto lg:px-6 lg:pb-6">
                <div className="sticky top-0 z-10 -mx-1 bg-slate-50 px-1 py-2 lg:pt-4">
                  <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Phần của thẻ">
                    {dsTab.map(([k, t, Icon, lop]) => (
                      <button key={k} role="tab" aria-selected={tabHien === k} onClick={() => setTab(k)}
                        className={clsx('flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-lg px-3.5 py-2 text-[13px] font-semibold transition', lop, tabHien === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
                        <Icon className="size-4" aria-hidden />{t}</button>))}
                  </div>
                </div>
                {module.ma === 'marketing' && q.chot && !d.ket_thuc_luc && <ChiaLead id={id} xong={() => { tai(); daDoi(); }} />}
                <div {...an('viec')}>
                  {module.chuc_nang?.viec && <KhoiViec id={id} duocSua={q.sua} nguoiDs={nguoiDs} doiNguoi={tai} giaiDoan={module.buoc} buocId={d.buoc_id} moduleId={module.id} />}
                  {module.chuc_nang?.tep && <KhoiTep id={id} duocSua={q.sua} />}
                </div>
                {coChungTu && <div {...an('ban_hang')}><KhoiChungTu the={d} lanTai={lanCt} xong={() => { tai(); daDoi(); }} /></div>}
                {module.chuc_nang?.hoi_thoai && <div {...an('hoi_thoai')}><KhoiHoiThoai id={id} lanTai={d.cap_nhat_luc} /></div>}
                <div {...an('binh_luan')}>
                  <div className="the p-5">
                    <div className="mb-3 flex items-center gap-2">
                      <h3 className={clsx(TIEU_DE_KHOI, 'flex-1')}><MessageSquare aria-hidden />Bình luận & dòng thời gian</h3>
                      {aiSan && <button onClick={() => vietAi('tom_tat')} disabled={!!ai.dang}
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
                    <form onSubmit={guiBl} className="mb-4 space-y-2">
                      <div className="relative">
                      <textarea ref={oBl} rows={3} value={bl} onChange={(e) => doiBl(e.target.value, e.target.selectionStart)} maxLength={5000} placeholder="Bình luận — gõ @ để nhắc tên"
                        onKeyDown={(e) => {
                          if (goiYDs.length && (e.key === 'Enter' || e.key === 'Tab')) { e.preventDefault(); chonNhac(goiYDs[0]); return; }
                          if (e.key === 'Escape' && goiY !== null) { e.stopPropagation(); setGoiY(null); return; }
                          if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit();
                        }}
                        onBlur={() => setGoiY(null)}
                        className="o-nhap !h-auto py-2" aria-label="Bình luận" />
                      {goiYDs.length > 0 && (
                        <ul className="absolute inset-x-0 top-full z-10 mt-1 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-lg" role="listbox" aria-label="Nhắc tên">
                          {goiYDs.map((m, i) => (
                            <li key={m.id}><button type="button" role="option" aria-selected={i === 0}
                              onMouseDown={(e) => { e.preventDefault(); chonNhac(m); }}
                              className={clsx('flex w-full items-center gap-2 px-3 py-2 text-left text-[13px] hover:bg-slate-50', i === 0 && 'bg-slate-50')}>
                              <ChuCai chu={chuCaiDau(m.ho_ten)} co="ti" />{m.ho_ten}</button></li>))}
                        </ul>
                      )}
                      </div>
                      <div className="flex justify-end gap-2">
                        {aiSan && <button type="button" onClick={() => vietAi('binh_luan')} disabled={!!ai.dang} title={bl.trim() ? 'AI viết lại ý bạn đã gõ cho rõ ràng' : 'AI soạn nháp bình luận từ tình hình việc'}
                          className="nut nut-phu !h-9 !px-3 text-violet-700" aria-label="Soạn bình luận bằng AI">
                          {ai.dang === 'binh_luan' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <WandSparkles className="size-4" aria-hidden />}</button>}
                        <button disabled={dang || !bl.trim()} className="nut nut-chinh !h-9"><Send className="size-4" aria-hidden />Gửi</button>
                      </div>
                    </form>
                    <DongThoiGian ds={d.dong_thoi_gian} />
                  </div>
                </div>
                <div {...an('quy_trinh')}>
                  <KhoiHanhTrinh the={d} module={module} dong={dong} xong={() => { tai(); daDoi(); setLanCt((x) => x + 1); }} />
                  <KhoiGiaoCheo the={d} module={module} nguoiDs={nguoiDs} xong={tai} />
                  <KhoiGiaoCheo ma="su_kien" the={d} module={module} nguoiDs={nguoiDs} xong={tai} />
                  <QuyTrinh d={d} goi={goi} dong={dong} />
                  <NhatKyQuyTrinh id={id} lanTai={d.cap_nhat_luc} />
                  <KhoiKpi id={id} lanTai={d.cap_nhat_luc} />
                  <p className="hidden py-10 text-center text-[13px] text-slate-500 only:block">Thẻ này chưa có hành trình, quy trình hay điểm KPI.</p>
                </div>
              </section>
            </div>
          )}
        </div>
      </div>
      {hopLyDo}
    </div>
  );
}
