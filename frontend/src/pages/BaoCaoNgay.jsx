import { useCallback, useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { CalendarCheck, Check, ChevronLeft, ChevronRight, Lock, MessageSquare, Pencil, Plus, Save, Send, Sparkles, Trash2, Users, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { gioCuaLuc, homNay, ngayVN } from '../lib/dinhDang';
import { BaoLoi, DauTrang, HopThoai, Nhan } from '../components/HuyHieu';
import ONgay from '../components/ONgay';

/** Báo cáo hằng ngày (migration 027): I–II công việc (kế hoạch / kết quả, số tự động từ module), III mài dao, IV đề xuất. */
const PHAN = [
  ['cong_viec', 'I – II. Công việc', 'Kế hoạch: việc quá hạn + tới hạn hôm nay · Kết quả: việc đã làm trong ngày'],
  ['mai_dao', 'III. Mài dao', 'Học, rèn kỹ năng, cải tiến — tự điền'],
  ['de_xuat', 'IV. Đề xuất', 'Về trí lực, nguồn lực, sức lực — tự điền'],
];
const KIEU_KQ = [['', 'Tự điền số'], ['vao_buoc', 'Số việc chuyển vào giai đoạn'], ['tao_moi', 'Số việc tạo mới'], ['tuong_tac', 'Số việc có tương tác']];
const TRANG_THAI = { da_nop: ['Đã nộp', 'xanh'], nhap: ['Nháp', 'vang'], chua_co: ['Chưa có phiếu', 'xam'] };
const cong = (ngay, n) => { const d = new Date(`${ngay}T00:00:00`); d.setDate(d.getDate() + n); return d.toLocaleDateString('sv-SE'); };
const gio = (t) => (t || '').slice(0, 5);

/** Ô số tự động: số + nhãn "tạm tính" (chưa chốt) */
function SoTuDong({ v, tamTinh }) {
  return (
    <span className="inline-flex items-center gap-1.5">
      <b className="so text-[15px]">{v ?? '—'}</b>
      <span className={clsx('rounded px-1.5 py-0.5 text-[10.5px] font-semibold', tamTinh ? 'bg-amber-50 text-amber-700' : 'bg-emerald-50 text-emerald-700')}>
        {tamTinh ? 'tạm tính' : 'đã chốt'}</span>
    </span>
  );
}

/** Một phiếu: xem hoặc sửa (chủ phiếu, hôm nay / hôm qua). */
function Phieu({ p, sua, luu, dang }) {
  const [doi, setDoi] = useState({});
  const [moi, setMoi] = useState([]);
  const [xoa, setXoa] = useState([]);
  const [ghiChu, setGhiChu] = useState(p.ghi_chu || '');
  useEffect(() => { setDoi({}); setMoi([]); setXoa([]); setGhiChu(p.ghi_chu || ''); }, [p]);
  const gt = (d, k) => (doi[d.id] && k in doi[d.id] ? doi[d.id][k] : d[k]) ?? '';
  const dat = (d, k, v) => setDoi((x) => ({ ...x, [d.id]: { ...x[d.id], [k]: v } }));
  const sodo = (v) => (v === '' ? '' : Number(v));
  function guiLuu(nop) {
    const dong = [
      ...Object.entries(doi).filter(([id]) => !xoa.includes(id)).map(([id, v]) => ({ id, ...Object.fromEntries(Object.entries(v).map(([k, x]) => [k, ['ke_hoach', 'ket_qua'].includes(k) ? sodo(x) : x])) })),
      ...xoa.map((id) => ({ id, xoa: true })),
      ...moi.filter((m) => m.nhan.trim()).map(({ khoa: _, ke_hoach: kh, ket_qua: kq, ...m }) => ({ ...m, ke_hoach: sodo(kh), ket_qua: sodo(kq) })),
    ];
    luu({ dong, ghi_chu: ghiChu, nop });
  }
  const oNhap = 'o-nhap !h-9 text-[13px]';
  return (
    <div className="space-y-4">
      {!sua && p.sua_duoc === false && <p className="flex items-center gap-1.5 text-[12.5px] text-slate-500"><Lock className="size-3.5" aria-hidden />Phiếu đã khoá (chỉ sửa được hôm nay và hôm qua).</p>}
      {PHAN.map(([phan, ten, goiY]) => {
        const ds = p.dong.filter((d) => d.phan === phan && !xoa.includes(d.id));
        const dsMoi = moi.filter((m) => m.phan === phan);
        if (!ds.length && !dsMoi.length && !sua) return null;
        return (
          <section key={phan} className="the overflow-hidden">
            <div className="flex flex-wrap items-baseline gap-x-3 border-b border-slate-100 px-4 py-3">
              <h3 className="font-semibold">{ten}</h3><span className="text-[12px] text-slate-500">{goiY}</span>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[640px] text-[13px]">
                <thead className="bg-slate-50 text-left text-[11.5px] font-semibold uppercase tracking-wide text-slate-500">
                  <tr><th className="px-4 py-2">Hạng mục</th>
                    {phan === 'cong_viec' ? <><th className="w-36 px-3 py-2">Kế hoạch{p.mau && ` · ${gio(p.mau.gio_ke_hoach)}`}</th><th className="w-36 px-3 py-2">Kết quả{p.mau && ` · ${gio(p.mau.gio_ket_qua)}`}</th><th className="px-3 py-2">Ghi chú</th></>
                      : phan === 'mai_dao' ? <><th className="px-3 py-2">Dự định</th><th className="px-3 py-2">Đã làm</th></> : <th className="px-3 py-2">Nội dung</th>}
                    {sua && <th className="w-10" />}</tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {ds.map((d) => (
                    <tr key={d.id} className="align-top">
                      <td className="px-4 py-2.5">
                        {sua && d.rieng ? <input value={gt(d, 'nhan')} onChange={(e) => dat(d, 'nhan', e.target.value)} maxLength={200} className={oNhap} aria-label="Tên dòng" />
                          : <span className="font-medium text-navy-900">{d.nhan}</span>}
                        {d.module && <span className="block text-[11.5px] text-slate-500">{d.module}{d.giai_doan && ` · ${d.giai_doan}`}</span>}
                      </td>
                      {phan === 'cong_viec' && <>
                        <td className="px-3 py-2.5">{d.tu_dong_kh ? <SoTuDong v={d.ke_hoach} tamTinh={d.tam_tinh_kh} />
                          : sua ? <input type="number" min="0" value={gt(d, 'ke_hoach')} onChange={(e) => dat(d, 'ke_hoach', e.target.value)} className={clsx(oNhap, 'so')} aria-label={`Kế hoạch ${d.nhan}`} />
                            : <b className="so">{d.ke_hoach ?? '—'}</b>}</td>
                        <td className="px-3 py-2.5">{d.tu_dong_kq ? <SoTuDong v={d.ket_qua} tamTinh={d.tam_tinh_kq} />
                          : sua ? <input type="number" min="0" value={gt(d, 'ket_qua')} onChange={(e) => dat(d, 'ket_qua', e.target.value)} className={clsx(oNhap, 'so')} aria-label={`Kết quả ${d.nhan}`} />
                            : <b className="so">{d.ket_qua ?? '—'}</b>}</td>
                      </>}
                      {(phan === 'mai_dao' ? ['ke_hoach_ghi_chu', 'ket_qua_ghi_chu'] : ['ket_qua_ghi_chu']).map((k) => (
                        <td key={k} className="px-3 py-2.5">{sua
                          ? <textarea rows={1} value={gt(d, k)} onChange={(e) => dat(d, k, e.target.value)} maxLength={1000} className="o-nhap !h-auto min-h-9 py-1.5 text-[13px]" aria-label={`${k === 'ke_hoach_ghi_chu' ? 'Dự định' : 'Ghi chú'} ${d.nhan}`} />
                          : <span className="whitespace-pre-wrap text-slate-700">{d[k] || <span className="text-slate-300">—</span>}</span>}</td>))}
                      {sua && <td className="py-2.5 pr-2">{d.rieng && <button onClick={() => setXoa((x) => [...x, d.id])} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label={`Xoá ${d.nhan}`}><Trash2 className="size-4" /></button>}</td>}
                    </tr>))}
                  {dsMoi.map((m) => {
                    const dm = (k, v) => setMoi((x) => x.map((y) => (y.khoa === m.khoa ? { ...y, [k]: v } : y)));
                    return (
                      <tr key={m.khoa} className="bg-accent-50/30 align-top">
                        <td className="px-4 py-2.5"><input autoFocus value={m.nhan} onChange={(e) => dm('nhan', e.target.value)} maxLength={200} placeholder="Tên hạng mục" className={oNhap} aria-label="Tên dòng mới" /></td>
                        {phan === 'cong_viec' && ['ke_hoach', 'ket_qua'].map((k) => <td key={k} className="px-3 py-2.5"><input type="number" min="0" value={m[k]} onChange={(e) => dm(k, e.target.value)} className={clsx(oNhap, 'so')} aria-label={k} /></td>)}
                        {(phan === 'mai_dao' ? ['ke_hoach_ghi_chu', 'ket_qua_ghi_chu'] : ['ket_qua_ghi_chu']).map((k) => (
                          <td key={k} className="px-3 py-2.5"><textarea rows={1} value={m[k]} onChange={(e) => dm(k, e.target.value)} maxLength={1000} className="o-nhap !h-auto min-h-9 py-1.5 text-[13px]" aria-label={k} /></td>))}
                        <td className="py-2.5 pr-2"><button onClick={() => setMoi((x) => x.filter((y) => y.khoa !== m.khoa))} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Bỏ dòng mới"><X className="size-4" /></button></td>
                      </tr>);
                  })}
                  {!ds.length && !dsMoi.length && <tr><td colSpan={5} className="px-4 py-3 text-[12.5px] text-slate-400">Chưa có hạng mục.</td></tr>}
                </tbody>
              </table>
            </div>
            {sua && <button onClick={() => setMoi((x) => [...x, { khoa: Math.random(), phan, nhan: '', ke_hoach: '', ket_qua: '', ke_hoach_ghi_chu: '', ket_qua_ghi_chu: '' }])}
              className="flex items-center gap-1 px-4 py-2.5 text-[12.5px] font-semibold text-accent-700 hover:underline"><Plus className="size-4" aria-hidden />Thêm dòng của tôi</button>}
          </section>
        );
      })}
      <section className="the space-y-3 p-4">
        <label className="block"><span className="nhan-truong">Ghi chú trong ngày</span>
          {sua ? <textarea rows={2} value={ghiChu} onChange={(e) => setGhiChu(e.target.value)} maxLength={2000} className="o-nhap !h-auto py-2" />
            : <p className="whitespace-pre-wrap text-[13.5px] text-slate-700">{p.ghi_chu || <span className="text-slate-400">Không có</span>}</p>}</label>
        {p.nhan_xet && (
          <div className="rounded-xl border border-violet-200 bg-violet-50/60 p-3 text-[13px]">
            <div className="mb-1 flex items-center gap-1.5 text-[11.5px] font-semibold text-violet-700"><MessageSquare className="size-3.5" aria-hidden />Nhận xét của {p.nhan_xet_boi_ten || 'quản lý'} · {gioCuaLuc(p.nhan_xet_luc)}</div>
            <p className="whitespace-pre-wrap">{p.nhan_xet}</p>
          </div>)}
        {sua && (
          <div className="flex flex-wrap items-center justify-end gap-2">
            {p.trang_thai === 'da_nop' && <span className="mr-auto text-[12.5px] text-emerald-700">Đã nộp lúc {gioCuaLuc(p.nop_luc)} — vẫn sửa được tới hết ngày mai.</span>}
            <button disabled={dang} onClick={() => guiLuu(false)} className="nut nut-phu"><Save className="size-4" aria-hidden />Lưu nháp</button>
            <button disabled={dang} onClick={() => guiLuu(true)} className="nut nut-chinh"><Send className="size-4" aria-hidden />{p.trang_thai === 'da_nop' ? 'Nộp lại' : 'Nộp báo cáo'}</button>
          </div>)}
      </section>
    </div>
  );
}

function PhieuCuaToi({ congTyId, ngay }) {
  const [p, setP] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => {
    setP(null); setLoi(''); setTb('');
    api.get('/bao-cao-ngay/cua-toi', { params: { cong_ty_id: congTyId, ngay } }).then((r) => setP(r.data)).catch((e) => setLoi(loiCua(e)));
  }, [congTyId, ngay]);
  async function luu(body) {
    setDang(true); setLoi(''); setTb('');
    try { const r = await api.put(`/bao-cao-ngay/${p.id}`, body); setP({ ...r.data, phai_bao_cao: p.phai_bao_cao }); setTb(body.nop ? 'Đã nộp báo cáo.' : 'Đã lưu nháp.'); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  if (loi && !p) return <BaoLoi>{loi}</BaoLoi>;
  if (!p) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  if (!p.id) return <div className="the p-8 text-center text-[13.5px] text-slate-500"><CalendarCheck className="mx-auto mb-2 size-8 text-slate-300" aria-hidden />{p.ly_do}</div>;
  return (
    <div className="space-y-3">
      <div className="flex flex-wrap items-center gap-2 text-[13px]">
        <Nhan mau={TRANG_THAI[p.trang_thai][1]} tron>{TRANG_THAI[p.trang_thai][0]}</Nhan>
        {p.mau && <span className="text-slate-500">Mẫu: <b className="text-slate-700">{p.mau.ten}</b> · chốt kế hoạch {gio(p.mau.gio_ke_hoach)}, kết quả {gio(p.mau.gio_ket_qua)}</span>}
        {p.phai_bao_cao === false && <Nhan mau="xam">Ngày nghỉ — không bắt buộc</Nhan>}
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800"><Check className="mr-1 inline size-4" aria-hidden />{tb}</p>}
      <Phieu p={p} sua={p.sua_duoc} luu={luu} dang={dang} />
    </div>
  );
}

function Nhom({ congTyId, ngay }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [mo, setMo] = useState(null);
  const tai = useCallback(() => api.get('/bao-cao-ngay/nhom', { params: { cong_ty_id: congTyId, ngay } }).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e))), [congTyId, ngay]);
  useEffect(() => { setDs(null); tai(); }, [tai]);
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <div className="h-64 animate-pulse rounded-2xl bg-slate-100" />;
  const phai = ds.filter((x) => x.phai_bao_cao);
  const daNop = phai.filter((x) => x.trang_thai === 'da_nop').length;
  return (
    <div className="space-y-3">
      <p className="text-[13.5px] text-slate-600"><b className="text-navy-900">{daNop}/{phai.length}</b> người đã nộp · {ds.length - phai.length} người nghỉ / không bắt buộc hôm nay.</p>
      <div className="the overflow-x-auto">
        <table className="w-full min-w-[720px] text-[13px]">
          <thead className="bg-slate-50 text-left text-[11.5px] font-semibold uppercase tracking-wide text-slate-500">
            <tr><th className="px-4 py-2">Nhân viên</th><th className="px-3 py-2">Mẫu</th><th className="px-3 py-2">Trạng thái</th>
              <th className="px-3 py-2 text-right">Kế hoạch</th><th className="px-3 py-2 text-right">Kết quả</th><th className="px-3 py-2 text-right">Đạt</th><th className="w-10" /></tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {ds.map((x) => {
              const [tt, mau] = x.phai_bao_cao || x.bcn_id ? TRANG_THAI[x.trang_thai] : ['Nghỉ', 'xam'];
              const dat = x.tong_ke_hoach > 0 && x.tong_ket_qua != null ? Math.round((x.tong_ket_qua / x.tong_ke_hoach) * 100) : null;
              return (
                <tr key={x.nhan_vien_id} className={clsx(x.bcn_id && 'cursor-pointer hover:bg-slate-50')} onClick={() => x.bcn_id && setMo(x)}>
                  <td className="px-4 py-2.5"><div className="font-semibold text-navy-900">{x.ho_ten}</div>
                    <div className="text-[11.5px] text-slate-500">{[x.phong_ban, x.khu_vuc].filter(Boolean).join(' · ') || '—'}</div></td>
                  <td className="px-3 py-2.5 text-slate-600">{x.mau}</td>
                  <td className="px-3 py-2.5"><Nhan mau={mau} tron>{tt}</Nhan>{x.nop_luc && <span className="ml-1.5 text-[11.5px] text-slate-500">{gioCuaLuc(x.nop_luc)}</span>}</td>
                  <td className="so px-3 py-2.5 text-right">{x.tong_ke_hoach ?? '—'}</td>
                  <td className="so px-3 py-2.5 text-right">{x.tong_ket_qua ?? '—'}</td>
                  <td className={clsx('so px-3 py-2.5 text-right font-semibold', dat == null ? 'text-slate-400' : dat >= 100 ? 'text-emerald-700' : dat >= 70 ? 'text-amber-700' : 'text-rose-600')}>{dat == null ? '—' : `${dat}%`}</td>
                  <td className="py-2.5 pr-3 text-right">{x.co_nhan_xet && <MessageSquare className="inline size-4 text-violet-500" aria-label="Đã nhận xét" />}</td>
                </tr>);
            })}
            {!ds.length && <tr><td colSpan={7} className="px-4 py-8 text-center text-slate-500">Không có ai trong phạm vi bạn xem có mẫu báo cáo.</td></tr>}
          </tbody>
        </table>
      </div>
      <p className="text-[11.5px] text-slate-500">Tổng kế hoạch / kết quả chỉ tính phần I–II đã chốt hoặc tự điền; "Đạt" = kết quả ÷ kế hoạch.</p>
      {mo && <XemPhieu id={mo.bcn_id} dong={() => setMo(null)} daNhanXet={tai} />}
    </div>
  );
}

function XemPhieu({ id, dong, daNhanXet }) {
  const { toi } = useAuth();
  const [p, setP] = useState(null);
  const [nx, setNx] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { api.get(`/bao-cao-ngay/${id}`).then((r) => { setP(r.data); setNx(r.data.nhan_xet || ''); }).catch((e) => setLoi(loiCua(e))); }, [id]);
  async function gui() {
    setDang(true); setLoi('');
    try { await api.post(`/bao-cao-ngay/${id}/nhan-xet`, { noi_dung: nx }); const r = await api.get(`/bao-cao-ngay/${id}`); setP(r.data); daNhanXet(); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  const cuaToi = p && p.nhan_vien_id === toi?.nhan_vien?.id;
  return (
    <HopThoai tieuDe={p ? `${p.ho_ten} · ${ngayVN(p.ngay)}` : 'Đang tải…'} moTa={p?.mau?.ten} dong={dong} rong="max-w-4xl"
      chan={p && !cuaToi && <div className="flex w-full flex-wrap items-end gap-2">
        <label className="min-w-0 flex-1"><span className="nhan-truong">Nhận xét của bạn (người này được báo qua chuông)</span>
          <textarea rows={2} value={nx} onChange={(e) => setNx(e.target.value)} maxLength={2000} className="o-nhap !h-auto py-2" /></label>
        <button disabled={dang || !nx.trim()} onClick={gui} className="nut nut-chinh"><MessageSquare className="size-4" aria-hidden />Gửi nhận xét</button></div>}>
      <BaoLoi>{loi}</BaoLoi>
      {p ? <Phieu p={p} sua={false} /> : <div className="h-48 animate-pulse rounded-xl bg-slate-100" />}
    </HopThoai>
  );
}

/** Soạn mẫu: tên, vai trò áp dụng, giờ chốt, các mục (mục công việc gắn module / giai đoạn để hệ thống tự đếm). */
function SuaMau({ mau, congTyId, modules, dong, xong }) {
  const { dsVaiTro } = useAuth();
  const [f, setF] = useState(() => mau ? { ...mau, gio_ke_hoach: gio(mau.gio_ke_hoach), gio_ket_qua: gio(mau.gio_ket_qua) }
    : { ten: '', vai_tro: [], gio_ke_hoach: '08:00', gio_ket_qua: '16:45', dang_dung: true, muc: [] });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const doiMuc = (i, patch) => setF((x) => ({ ...x, muc: x.muc.map((m, j) => (j === i ? { ...m, ...patch } : m)) }));
  const themMuc = (phan) => setF((x) => ({ ...x, muc: [...x.muc, { phan, nhan: '', module_id: null, buoc_id: null, kieu_ket_qua: null }] }));
  function goiY(md) {
    const buoc = md.buoc.filter((b) => b.loai !== 'huy');
    setF((x) => ({ ...x, ten: x.ten || md.ten, muc: [
      ...buoc.map((b) => ({ phan: 'cong_viec', nhan: b.ten, module_id: md.id, buoc_id: b.id, kieu_ket_qua: b.loai === 'bat_dau' ? null : 'vao_buoc' })),
      { phan: 'cong_viec', nhan: `${md.ten}: việc mới tạo`, module_id: md.id, buoc_id: null, kieu_ket_qua: 'tao_moi' },
      { phan: 'cong_viec', nhan: `${md.ten}: việc có tương tác`, module_id: md.id, buoc_id: null, kieu_ket_qua: 'tuong_tac' },
      { phan: 'mai_dao', nhan: 'Học / đào tạo nội bộ' }, { phan: 'mai_dao', nhan: 'Rèn kỹ năng' }, { phan: 'mai_dao', nhan: 'Cải tiến quy trình / công cụ' },
      { phan: 'de_xuat', nhan: 'Về trí lực' }, { phan: 'de_xuat', nhan: 'Về nguồn lực' }, { phan: 'de_xuat', nhan: 'Về sức lực' },
    ] }));
  }
  async function luu() {
    setDang(true); setLoi('');
    const body = { cong_ty_id: congTyId, ten: f.ten, vai_tro: f.vai_tro, gio_ke_hoach: f.gio_ke_hoach, gio_ket_qua: f.gio_ket_qua, dang_dung: f.dang_dung,
      muc: f.muc.map(({ id, phan, nhan, module_id: m, buoc_id: b, kieu_ket_qua: k }) => ({ ...(id && { id }), phan, nhan, module_id: phan === 'cong_viec' ? m || null : null,
        buoc_id: phan === 'cong_viec' && m ? b || null : null, kieu_ket_qua: phan === 'cong_viec' && m ? k || null : null })) };
    try { if (mau) await api.put(`/bao-cao-ngay/mau/${mau.id}`, body); else await api.post('/bao-cao-ngay/mau', body); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe={mau ? 'Sửa mẫu báo cáo' : 'Mẫu báo cáo mới'} moTa="Phiếu đã tạo giữ nguyên; thay đổi áp cho phiếu từ lần tạo sau." dong={dong} rong="max-w-4xl"
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button><button disabled={dang} onClick={luu} className="nut nut-chinh"><Save className="size-4" aria-hidden />Lưu mẫu</button></>}>
      <div className="space-y-4">
        <BaoLoi>{loi}</BaoLoi>
        <div className="grid gap-3 sm:grid-cols-[1fr_auto_auto]">
          <label><span className="nhan-truong">Tên mẫu</span><input value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value })} maxLength={120} className="o-nhap" placeholder="Ví dụ: Kinh doanh" /></label>
          <label><span className="nhan-truong">Chốt kế hoạch</span><input type="time" value={f.gio_ke_hoach} onChange={(e) => setF({ ...f, gio_ke_hoach: e.target.value })} className="o-nhap so" /></label>
          <label><span className="nhan-truong">Chốt kết quả</span><input type="time" value={f.gio_ket_qua} onChange={(e) => setF({ ...f, gio_ket_qua: e.target.value })} className="o-nhap so" /></label>
        </div>
        <div><span className="nhan-truong">Áp cho vai trò</span>
          <div className="flex flex-wrap gap-1.5">{dsVaiTro.map((v) => {
            const co = f.vai_tro.includes(v.ma);
            return <button key={v.ma} type="button" aria-pressed={co} onClick={() => setF({ ...f, vai_tro: co ? f.vai_tro.filter((x) => x !== v.ma) : [...f.vai_tro, v.ma] })}
              className={clsx('rounded-full border px-3 py-1 text-[12.5px] font-semibold', co ? 'border-accent-600 bg-accent-600 text-white' : 'border-slate-200 text-slate-600 hover:border-accent-600/50')}>{v.ten}</button>;
          })}</div>
          <p className="mt-1 text-[11.5px] text-slate-500">Mỗi người dùng mẫu đầu tiên khớp vai trò của họ ở công ty này.</p></div>
        <label className="flex items-center gap-2 text-[13px]"><input type="checkbox" checked={f.dang_dung} onChange={(e) => setF({ ...f, dang_dung: e.target.checked })} className="size-4" />Đang dùng</label>
        {modules.length > 0 && <div className="flex flex-wrap items-center gap-2 rounded-xl bg-accent-50 p-3 text-[12.5px]">
          <Sparkles className="size-4 text-accent-700" aria-hidden /><span className="text-navy-800">Gợi ý mục từ giai đoạn của module (thay danh sách hiện tại):</span>
          {modules.map((m) => <button key={m.id} type="button" onClick={() => goiY(m)} className="rounded-full bg-white px-3 py-1 font-semibold text-accent-700 shadow-sm hover:bg-accent-100">{m.ten}</button>)}
        </div>}
        {PHAN.map(([phan, ten]) => (
          <div key={phan} className="rounded-xl border border-slate-200">
            <div className="flex items-center justify-between border-b border-slate-100 px-3 py-2"><b className="text-[13px]">{ten}</b>
              <button type="button" onClick={() => themMuc(phan)} className="flex items-center gap-1 text-[12.5px] font-semibold text-accent-700 hover:underline"><Plus className="size-3.5" aria-hidden />Thêm mục</button></div>
            <ul className="divide-y divide-slate-100">
              {f.muc.map((m, i) => m.phan !== phan ? null : (
                <li key={m.id || `m${i}`} className="grid gap-2 p-2.5 sm:grid-cols-[1.3fr_1fr_1fr_1.2fr_auto]">
                  <input value={m.nhan} onChange={(e) => doiMuc(i, { nhan: e.target.value })} maxLength={200} placeholder="Tên mục" className="o-nhap !h-9 text-[13px]" aria-label="Tên mục" />
                  {phan === 'cong_viec' ? <>
                    <select value={m.module_id || ''} onChange={(e) => doiMuc(i, { module_id: e.target.value || null, buoc_id: null, kieu_ket_qua: null })} className="o-nhap !h-9 text-[13px]" aria-label="Module">
                      <option value="">Tự điền (không module)</option>{modules.map((md) => <option key={md.id} value={md.id}>{md.ten}</option>)}</select>
                    <select value={m.buoc_id || ''} disabled={!m.module_id} onChange={(e) => doiMuc(i, { buoc_id: e.target.value || null })} className="o-nhap !h-9 text-[13px]" aria-label="Giai đoạn">
                      <option value="">Mọi giai đoạn</option>{(modules.find((md) => md.id === m.module_id)?.buoc || []).map((b) => <option key={b.id} value={b.id}>{b.ten}</option>)}</select>
                    <select value={m.kieu_ket_qua || ''} disabled={!m.module_id} onChange={(e) => doiMuc(i, { kieu_ket_qua: e.target.value || null })} className="o-nhap !h-9 text-[13px]" aria-label="Cách tính kết quả">
                      {KIEU_KQ.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
                  </> : <span className="text-[12px] text-slate-400 sm:col-span-3 sm:self-center">Người làm báo cáo tự điền chữ</span>}
                  <button type="button" onClick={() => setF((x) => ({ ...x, muc: x.muc.filter((_, j) => j !== i) }))} className="justify-self-end rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label="Xoá mục"><Trash2 className="size-4" /></button>
                </li>))}
            </ul>
          </div>))}
        <p className="text-[12px] text-slate-500">Mục công việc gắn module: <b>kế hoạch</b> = số việc người đó phụ trách, chưa xong, hạn chót đã tới (ở giai đoạn đã chọn);
          <b> kết quả</b> theo cách tính đã chọn, đếm thao tác của chính người đó trong ngày, tới giờ chốt kết quả.</p>
      </div>
    </HopThoai>
  );
}

function Mau({ congTyId, hst }) {
  const [ds, setDs] = useState(null);
  const [modules, setModules] = useState([]);
  const [sua, setSua] = useState(null); // {} = mới
  const [loi, setLoi] = useState('');
  const tai = useCallback(() => api.get('/bao-cao-ngay/mau', { params: { cong_ty_id: congTyId } }).then((r) => setDs(r.data)).catch((e) => setLoi(loiCua(e))), [congTyId]);
  useEffect(() => { tai(); }, [tai]);
  useEffect(() => {
    if (hst) api.get('/luong/module', { params: { he_sinh_thai_id: hst } })
      .then((r) => setModules(r.data.filter((m) => m.dang_hoat_dong && (m.cong_ty_ids || []).includes(congTyId)).map((m) => ({ ...m, buoc: m.buoc.filter((b) => b.dang_hoat_dong !== false) }))))
      .catch(() => setModules([]));
  }, [hst, congTyId]);
  const { dsVaiTro } = useAuth();
  const tenVt = (v) => dsVaiTro.find((x) => x.ma === v)?.ten || v;
  return (
    <div className="space-y-3">
      <BaoLoi>{loi}</BaoLoi>
      <div className="flex justify-end"><button onClick={() => setSua({})} className="nut nut-chinh"><Plus className="size-4" aria-hidden />Mẫu mới</button></div>
      {!ds ? <div className="h-40 animate-pulse rounded-2xl bg-slate-100" /> : !ds.length ? (
        <div className="the p-8 text-center text-[13.5px] text-slate-500">Chưa có mẫu. Tạo mẫu cho từng nhóm vai trò (vd Kinh doanh, Admin kinh doanh), có thể gợi ý mục từ giai đoạn CRM.</div>
      ) : (
        <ul className="grid gap-3 md:grid-cols-2">{ds.map((m) => (
          <li key={m.id} className={clsx('the p-4', !m.dang_dung && 'opacity-60')}>
            <div className="flex items-start gap-2"><div className="min-w-0 flex-1"><div className="font-semibold">{m.ten}{!m.dang_dung && ' (ngừng)'}</div>
              <div className="text-[12px] text-slate-500">Chốt {gio(m.gio_ke_hoach)} / {gio(m.gio_ket_qua)} · {m.muc.length} mục</div></div>
              <button onClick={() => setSua(m)} className="rounded-lg p-2 text-slate-400 hover:bg-slate-100" aria-label={`Sửa mẫu ${m.ten}`}><Pencil className="size-4" /></button></div>
            <div className="mt-2 flex flex-wrap gap-1">{m.vai_tro.length ? m.vai_tro.map((v) => <Nhan key={v} mau="lam">{tenVt(v)}</Nhan>) : <span className="text-[12px] text-rose-600">Chưa chọn vai trò — chưa ai dùng</span>}</div>
          </li>))}</ul>)}
      {sua && <SuaMau mau={sua.id ? sua : null} congTyId={congTyId} modules={modules} dong={() => setSua(null)} xong={() => { setSua(null); tai(); }} />}
    </div>
  );
}

export default function BaoCaoNgay() {
  const { congTy, coQuyen } = useAuth();
  const [ngay, setNgay] = useState(homNay());
  const tabs = useMemo(() => [['toi', 'Phiếu của tôi', CalendarCheck], ...(coQuyen('bao_cao_ngay.xem') ? [['nhom', 'Nhóm', Users]] : []),
    ...(coQuyen('to_chuc.sua') ? [['mau', 'Mẫu báo cáo', Pencil]] : [])], [coQuyen]);
  const [tab, setTab] = useState('toi');
  if (!congTy) return null;
  return (
    <div className="mx-auto max-w-6xl p-4 md:p-8">
      <DauTrang duong={['Nhân sự', 'Báo cáo hằng ngày']} tieuDe="Báo cáo hằng ngày"
        moTa="Kế hoạch và kết quả công việc mỗi ngày. Số liệu gắn module do hệ thống tự đếm và chốt theo giờ của mẫu; phần mài dao, đề xuất tự điền.">
        {tab !== 'mau' && <div className="flex items-center gap-1">
          <button onClick={() => setNgay((d) => cong(d, -1))} className="nut nut-phu !px-2" aria-label="Ngày trước"><ChevronLeft className="size-4" /></button>
          <ONgay value={ngay} max={homNay()} onChange={(e) => e.target.value && setNgay(e.target.value)} className="o-nhap !w-36" aria-label="Ngày báo cáo" />
          <button disabled={ngay >= homNay()} onClick={() => setNgay((d) => cong(d, 1))} className="nut nut-phu !px-2" aria-label="Ngày sau"><ChevronRight className="size-4" /></button>
        </div>}
      </DauTrang>
      {tabs.length > 1 && (
        <div className="mb-4 inline-flex rounded-lg border border-slate-200 bg-white p-0.5" role="tablist" aria-label="Phần báo cáo">
          {tabs.map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={tab === k} onClick={() => setTab(k)}
              className={clsx('flex items-center gap-1.5 rounded-md px-3 py-1.5 text-[13px] font-semibold', tab === k ? 'bg-accent-600 text-white' : 'text-slate-600 hover:bg-slate-50')}>
              <Icon className="size-4" aria-hidden />{t}</button>))}
        </div>)}
      {tab === 'toi' && <PhieuCuaToi congTyId={congTy.id} ngay={ngay} />}
      {tab === 'nhom' && <Nhom congTyId={congTy.id} ngay={ngay} />}
      {tab === 'mau' && <Mau congTyId={congTy.id} hst={congTy.he_sinh_thai_id} />}
    </div>
  );
}
