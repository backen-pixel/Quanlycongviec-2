import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { Link } from 'react-router-dom';
import { ArrowLeft, ArrowRight, Check, CircleDollarSign, Loader2, MessageSquare, Pencil, Plus, Send, ShieldCheck, Sparkles, Users, WandSparkles, Workflow, X, XCircle } from 'lucide-react';
import { useAuth } from '../../lib/auth';
import { useTinhTrangAi } from '../../lib/ai';
import { DongChay } from '../luong/LanChay';
import api, { loiCua } from '../../lib/api';
import { chuCaiDau, gioNgayVN, ngayVN } from '../../lib/dinhDang';
import ONgay from '../ONgay';
import { ketThuc, tien, UU_TIEN } from '../../lib/module';
import { BaoLoi, ChuCai } from '../HuyHieu';
import { ChiaLead, KhoiHoiThoai, KhoiKhach } from './KhoiKhach';
import KhoiChungTu from './khoi/KhoiChungTu';
import KhoiHanhTrinh from './khoi/KhoiHanhTrinh';
import KhoiTruong from './KhoiTruong';
import KhoiTep from './khoi/KhoiTep';
import KhoiViec from './khoi/KhoiViec';

const TEN_COT = { tieu_de: 'tiêu đề', mo_ta: 'mô tả', phu_trach_id: 'người phụ trách', han_chot: 'hạn chót', uu_tien: 'ưu tiên',
  phong_ban_id: 'phòng ban', khu_vuc_id: 'khu vực', truong: 'trường thông tin' };
const luc = gioNgayVN;

/** Thanh giai đoạn: bấm để chuyển. Giai đoạn đã qua tô đậm; thắng / huỷ ở cuối. */
// 110: chỉ giai đoạn cùng pipeline với bước thẻ đang đứng (module có pipeline theo khu vực)
const buocCuaThe = (ds, id) => { const pl = ds.find((b) => b.id === id)?.pipeline_id; return pl ? ds.filter((b) => b.pipeline_id === pl) : ds; };

function ThanhGiaiDoan({ buoc, hienTai, duoc, chuyen }) {
  const thuong = buoc.filter((b) => !ketThuc(b));
  const cuoi = buoc.filter(ketThuc);
  const iHt = thuong.findIndex((b) => b.id === hienTai);
  const ht = buoc.find((b) => b.id === hienTai);
  return (
    <div className="flex flex-wrap gap-1.5">
      <div className="flex min-w-0 flex-1 overflow-x-auto rounded-lg">
        {thuong.map((b, i) => (
          <button key={b.id} disabled={!duoc || b.id === hienTai} onClick={() => chuyen(b)} title={b.ten}
            className={clsx('min-w-[104px] flex-1 truncate px-2 py-2 text-[12px] font-semibold transition first:rounded-l-lg last:rounded-r-lg disabled:cursor-default',
              ht && !ketThuc(ht) && i <= iHt ? 'bg-accent-600 text-white' : ht?.loai === 'thang' ? 'bg-emerald-500 text-white' : 'bg-slate-100 text-slate-600 enabled:hover:bg-accent-50',
              i > 0 && 'ml-0.5')}>
            {b.ten}
          </button>
        ))}
      </div>
      {cuoi.map((b) => (
        <button key={b.id} disabled={!duoc || b.id === hienTai} onClick={() => chuyen(b)}
          className={clsx('flex items-center gap-1 rounded-lg px-3 py-2 text-[12px] font-bold disabled:cursor-default',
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
    <div className="the p-4">
      <h3 className="mb-2 flex items-center gap-1.5 text-[12px] font-bold uppercase tracking-wide text-slate-500"><Workflow className="size-3.5" aria-hidden />Quy trình</h3>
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

/** Nhật ký quy trình của việc này (025): các bước luồng đã chạy — để biết vì sao chưa bàn giao / chưa nhắc. Ẩn khi trống. */
function NhatKyQuyTrinh({ id, lanTai }) {
  const [ds, setDs] = useState([]);
  const [mo, setMo] = useState(false);
  useEffect(() => { api.get('/luong/nhat-ky', { params: { ban_ghi_id: id } }).then((r) => setDs(r.data)).catch(() => setDs([])); }, [id, lanTai]);
  if (!ds.length) return null;
  const hien = mo ? ds : ds.slice(0, 3);
  return (
    <div className="the p-4">
      <h3 className="mb-2 flex items-center gap-1.5 text-[12px] font-bold uppercase tracking-wide text-slate-500"><Workflow className="size-3.5" aria-hidden />Nhật ký quy trình</h3>
      <ul className="space-y-1.5">{hien.map((r) => <DongChay key={r.id} r={r} />)}</ul>
      {ds.length > 3 && <button onClick={() => setMo(!mo)} className="mt-2 text-[12px] font-semibold text-accent-700 hover:underline">{mo ? 'Thu gọn' : `Xem cả ${ds.length} bước`}</button>}
    </div>
  );
}

export default function ChiTietBanGhi({ id, module, nguoiDs, dong, daDoi }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [bl, setBl] = useState('');
  const [dang, setDang] = useState(false);
  const [suaTen, setSuaTen] = useState(false);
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
  useEffect(() => { setD(null); setLoi(''); tai(); }, [tai]);
  useEffect(() => { const f = (e) => e.key === 'Escape' && dong(); window.addEventListener('keydown', f); return () => window.removeEventListener('keydown', f); }, [dong]);

  async function goi(fn) {
    setLoi(''); setDang(true);
    try { await fn(); await tai(); daDoi(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  const sua = (body) => goi(() => api.patch(`/ban-ghi/${id}`, body));
  const chuyen = (b) => {
    let ly;
    if (b.loai === 'huy') { ly = window.prompt(`Lý do chuyển sang "${b.ten}":`); if (!ly) return; }
    goi(() => api.post(`/ban-ghi/${id}/chuyen-buoc`, { buoc_id: b.id, ly_do: ly }));
  };
  const q = d?.quyen || {};
  const thamGia = (d?.nguoi || []).filter((n) => n.vai === 'tham_gia');

  return (
    <div className="fixed inset-0 z-40 flex justify-end" role="dialog" aria-modal="true" aria-label="Chi tiết bản ghi">
      <div className="hien-mo absolute inset-0 bg-navy-900/40 backdrop-blur-[2px]" onClick={dong} />
      <div className="truot-phai relative flex h-full w-full max-w-5xl flex-col bg-slate-50 shadow-2xl">
        <header className="flex items-start gap-3 border-b border-slate-200 bg-white px-5 py-4">
          <div className="min-w-0 flex-1">
            <div className="text-[12px] font-semibold text-slate-500">{module.ten} · #{d?.so}</div>
            {!d ? <div className="mt-1 h-7 w-64 animate-pulse rounded bg-slate-100" /> : suaTen ? (
              <form onSubmit={async (e) => { e.preventDefault(); if (await sua({ tieu_de: e.target.t.value })) setSuaTen(false); }} className="mt-1 flex gap-2">
                <input name="t" autoFocus defaultValue={d.tieu_de} maxLength={300} className="o-nhap !h-9 font-semibold" aria-label="Tiêu đề" />
                <button className="nut nut-chinh !h-9">Lưu</button><button type="button" onClick={() => setSuaTen(false)} className="nut nut-phu !h-9">Huỷ</button></form>
            ) : (
              <h2 className="mt-0.5 flex items-center gap-2 text-xl font-bold">{d.tieu_de}
                {q.sua && <button onClick={() => setSuaTen(true)} className="rounded p-1 text-slate-400 hover:bg-slate-100" aria-label="Sửa tiêu đề"><Pencil className="size-4" /></button>}</h2>
            )}
          </div>
          {dang && <Loader2 className="mt-2 size-5 animate-spin text-accent-600" aria-hidden />}
          <button onClick={dong} className="rounded-lg p-2 text-slate-500 hover:bg-slate-100" aria-label="Đóng"><X className="size-5" /></button>
        </header>

        <div className="flex-1 overflow-y-auto">
          {d && <div className="border-b border-slate-200 bg-white px-5 py-3"><ThanhGiaiDoan buoc={buocCuaThe(module.buoc, d.buoc_id)} hienTai={d.buoc_id} duoc={q.chuyen_buoc && !dang} chuyen={chuyen} /></div>}
          <div className="px-5 pt-3"><BaoLoi>{loi}</BaoLoi></div>
          {d && (
            <div className="grid gap-5 p-5 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)]">
              <section className="space-y-4">
                {module.ma === 'marketing' && q.chot && !d.ket_thuc_luc && <ChiaLead id={id} xong={() => { tai(); daDoi(); }} />}
                {module.chuc_nang?.hoi_thoai && <KhoiHoiThoai id={id} lanTai={d.cap_nhat_luc} />}
                {module.chuc_nang?.doi_tac && <KhoiKhach id={id} duocSua={q.sua} lanTai={d.cap_nhat_luc} />}
                {module.chuc_nang?.chung_tu && q.xem_tien && <KhoiChungTu the={d} xong={() => { tai(); daDoi(); }} />}
                <KhoiHanhTrinh the={d} module={module} dong={dong} xong={() => { tai(); daDoi(); }} />
                <KhoiTruong id={id} module={module} giaTri={d.truong} duocSua={q.sua && !dang} goi={goi} />
                {module.chuc_nang?.viec && <KhoiViec id={id} duocSua={q.sua} nguoiDs={nguoiDs} doiNguoi={tai} />}
                {module.chuc_nang?.tep && <KhoiTep id={id} duocSua={q.sua} />}
                <div className="the space-y-3 p-4">
                  <h3 className="text-[12px] font-bold uppercase tracking-wide text-slate-500">Thông tin</h3>
                  <fieldset disabled={!q.sua || dang} className="grid gap-3 sm:grid-cols-2">
                    <label className="block sm:col-span-2"><span className="nhan-truong">Người phụ trách</span>
                      <select value={d.phu_trach_id || ''} onChange={(e) => sua({ phu_trach_id: e.target.value || null })} className="o-nhap">
                        <option value="">— Chưa giao —</option>
                        {!nguoiDs.some((n) => n.id === d.phu_trach_id) && d.phu_trach_id && <option value={d.phu_trach_id}>{d.phu_trach}</option>}
                        {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
                    <label className="block"><span className="nhan-truong">Hạn chót</span>
                      <ONgay value={d.han_chot || ''} onChange={(e) => (e.target.value || null) !== d.han_chot && sua({ han_chot: e.target.value || null })} className="o-nhap" /></label>
                    <label className="block"><span className="nhan-truong">Ưu tiên</span>
                      <select value={d.uu_tien} onChange={(e) => sua({ uu_tien: e.target.value })} className="o-nhap">
                        {Object.entries(UU_TIEN).map(([k, [t]]) => <option key={k} value={k}>{t}</option>)}</select></label>
                    {q.xem_tien && <label className="block sm:col-span-2"><span className="nhan-truong">Giá trị (đ)</span>
                      <input type="number" min="0" step="1000" defaultValue={d.gia_tri ?? ''} key={d.gia_tri} className="o-nhap so"
                        onBlur={(e) => { const v = e.target.value === '' ? null : Number(e.target.value); if (v !== (d.gia_tri == null ? null : Number(d.gia_tri))) sua({ gia_tri: v }); }} />
                      {d.gia_tri != null && <span className="mt-1 block text-[11.5px] text-slate-500">{tien(d.gia_tri)} · chỉ người có quyền "Xem giá trị tiền" thấy, mỗi lần mở được ghi nhật ký</span>}</label>}
                    <label className="block sm:col-span-2"><span className="nhan-truong">Mô tả</span>
                      <textarea rows={4} defaultValue={d.mo_ta || ''} key={d.mo_ta} maxLength={5000} className="o-nhap !h-auto py-2"
                        onBlur={(e) => (e.target.value.trim() || null) !== d.mo_ta && sua({ mo_ta: e.target.value.trim() || null })} /></label>
                  </fieldset>
                </div>

                <div className="the p-4">
                  <h3 className="mb-2 text-[12px] font-bold uppercase tracking-wide text-slate-500">Người tham gia ({thamGia.length})</h3>
                  <ul className="mb-2 flex flex-wrap gap-1.5">
                    {thamGia.map((n) => (
                      <li key={n.id} className="flex items-center gap-1.5 rounded-full bg-slate-100 py-0.5 pl-0.5 pr-2 text-[12.5px]">
                        <ChuCai chu={chuCaiDau(n.ho_ten)} co="ti" />{n.ho_ten}
                        {q.sua && <button onClick={() => goi(() => api.put(`/ban-ghi/${id}/nguoi`, { nguoi: thamGia.filter((x) => x.id !== n.id).map((x) => x.id) }))}
                          className="text-slate-400 hover:text-rose-600" aria-label={`Bỏ ${n.ho_ten}`}><X className="size-3.5" /></button>}
                      </li>))}
                    {!thamGia.length && <li className="text-[12.5px] text-slate-400">Chưa có ai</li>}
                  </ul>
                  {q.sua && (
                    <label className="flex items-center gap-2"><Plus className="size-4 text-slate-400" aria-hidden /><span className="sr-only">Thêm người tham gia</span>
                      <select value="" onChange={(e) => e.target.value && goi(() => api.put(`/ban-ghi/${id}/nguoi`, { nguoi: [...thamGia.map((x) => x.id), e.target.value] }))}
                        className="o-nhap !h-9 text-[13px]">
                        <option value="">Thêm người tham gia…</option>
                        {nguoiDs.filter((n) => n.id !== d.phu_trach_id && !thamGia.some((x) => x.id === n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}
                      </select></label>
                  )}
                  <p className="mt-3 text-[11.5px] text-slate-500">Tạo bởi {d.nguoi_tao_ten || '—'} · {luc(d.tao_luc)}{d.ket_thuc_luc && ` · Kết thúc ${ngayVN(d.ket_thuc_luc.slice(0, 10))}`}</p>
                </div>
                <QuyTrinh d={d} goi={goi} dong={dong} />
                <NhatKyQuyTrinh id={id} lanTai={d.cap_nhat_luc} />
              </section>

              <section className="the flex min-h-[320px] flex-col p-4">
                <div className="mb-3 flex items-center gap-2">
                  <h3 className="flex-1 text-[12px] font-bold uppercase tracking-wide text-slate-500">Dòng thời gian</h3>
                  {aiSan && <button onClick={() => vietAi('tom_tat')} disabled={!!ai.dang}
                    className="flex items-center gap-1 rounded-full bg-violet-50 px-2.5 py-1 text-[12px] font-semibold text-violet-700 hover:bg-violet-100 disabled:opacity-50">
                    {ai.dang === 'tom_tat' ? <Loader2 className="size-3.5 animate-spin" aria-hidden /> : <Sparkles className="size-3.5" aria-hidden />}Tóm tắt</button>}
                </div>
                {ai.loi && <p className="mb-3 rounded-lg bg-rose-50 px-3 py-2 text-[12.5px] text-rose-700">{ai.loi}</p>}
                {ai.tom_tat && (
                  <div className="mb-4 rounded-xl border border-violet-200 bg-violet-50/60 p-3 text-[13px]">
                    <div className="mb-1 flex items-center gap-1.5 text-[11.5px] font-semibold text-violet-700"><Sparkles className="size-3.5" aria-hidden />Tóm tắt bởi AI — có thể sai, kiểm lại
                      <button onClick={() => setAi((x) => ({ ...x, tom_tat: null }))} className="ml-auto rounded p-0.5 hover:bg-violet-100" aria-label="Đóng tóm tắt"><X className="size-3.5" /></button></div>
                    <p className="whitespace-pre-wrap leading-relaxed text-slate-700">{ai.tom_tat}</p>
                  </div>
                )}
                <form onSubmit={async (e) => { e.preventDefault(); if (bl.trim() && await goi(() => api.post(`/ban-ghi/${id}/binh-luan`, { noi_dung: bl }))) setBl(''); }}
                  className="mb-4 flex items-end gap-2">
                  <textarea rows={2} value={bl} onChange={(e) => setBl(e.target.value)} maxLength={5000} placeholder="Viết bình luận…"
                    onKeyDown={(e) => { if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) e.currentTarget.form.requestSubmit(); }}
                    className="o-nhap !h-auto flex-1 py-2" aria-label="Bình luận" />
                  {aiSan && <button type="button" onClick={() => vietAi('binh_luan')} disabled={!!ai.dang} title={bl.trim() ? 'AI viết lại ý bạn đã gõ cho rõ ràng' : 'AI soạn nháp bình luận từ tình hình việc'}
                    className="nut nut-phu !h-10 !px-3 text-violet-700" aria-label="Soạn bình luận bằng AI">
                    {ai.dang === 'binh_luan' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <WandSparkles className="size-4" aria-hidden />}</button>}
                  <button disabled={dang || !bl.trim()} className="nut nut-chinh !h-10" aria-label="Gửi bình luận"><Send className="size-4" aria-hidden /></button>
                </form>
                <DongThoiGian ds={d.dong_thoi_gian} />
              </section>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
