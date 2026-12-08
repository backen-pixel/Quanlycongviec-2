import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { ClipboardList, Flag, ListChecks, ListOrdered, Loader2, Pencil, Plus, Sparkles, Trash2, Users, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { tenLoaiTep, useCongTyCoModule } from '../../../lib/module';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { Cho, DaLuu, useDs } from './TabCaiDat';
import { ChonLoaiTep } from '../Khoi';
import { SoanForm } from '../khoi/HopForm';

const TRONG = { tieu_de: '', mo_ta: '', han_ngay: '', han_gio: '', nguoi_lam_id: '', nguoi_cung_lam: [], checklist: [], chan_chuyen: false,
  can_minh_chung: false, uu_tien: 'thuong', loai_tep: [], form: null, up_bao_gia: false };   // 253: úp báo giá   // 240: giờ hạn, người cùng làm, minh chứng, ưu tiên · 241: loại tệp minh chứng · 242: form
const UU_TIEN = [['thap', 'Thấp'], ['thuong', 'Thường'], ['cao', 'Cao']];

// bộ nhiệm vụ (235, như QLCV1): giai đoạn nhóm lead → bộ Lead; deal + khach → bộ Deal (Khách hàng dùng chung)
const BO = [['lead', 'Bộ Lead'], ['deal', 'Bộ Deal & Khách hàng']];
const boCua = (nhom) => (nhom === 'deal' || nhom === 'khach' ? 'deal' : 'lead');
// 236: mỗi loại có nhiều bộ có tên; bộ tự động (mac_dinh) là bộ hệ thống tự gắn
export const TU_DONG = { lead: 'Tự tạo khi có lead về', deal: 'Tự tạo khi chuyển sang Deal', chung: 'Tự tạo khi thẻ vào giai đoạn' };

/** Bộ nhiệm vụ (140 + 235): mẫu gắn giai đoạn theo mã chuẩn (dùng chung mọi pipeline khu vực), chia hai bộ Lead / Deal.
 *  Thẻ vào pipeline → sinh cả bộ một lần; việc của giai đoạn sau chờ tới khi thẻ vào giai đoạn đó mới có hạn và người làm.
 *  Hạn = số ngày kể từ lúc vào giai đoạn; người làm mặc định là người phụ trách thẻ hoặc một người cụ thể. Chỉ quản trị HST sửa.
 *  Dùng ở Cài đặt → Pipeline & nhiệm vụ và hộp "Bộ nhiệm vụ" trong khối Việc của thẻ (boDau = bộ mở sẵn). */
export function TabViecMau({ module, sua, boDau, choDau }) {
  const { congTy } = useAuth();
  // 237: chỗ áp dụng — công ty / khu vực ('' = dùng chung / cả công ty). Giai đoạn lấy theo pipeline đang áp cho chỗ đó (như pipeline_cua 110).
  const [ct, setCt] = useState(choDau?.cong_ty_id || '');
  const [kv, setKv] = useState(choDau?.khu_vuc_id || '');
  const ctDs = useCongTyCoModule(module.id) || [];   // chỉ công ty đã bật module này
  const [kvDs, setKvDs] = useState([]);
  useEffect(() => { setKvDs([]); if (ct) api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: ct } }).then((r) => setKvDs(r.data)).catch(() => {}); }, [ct]);
  // 291: phân loại của bộ = một lựa chọn của trường "Phân loại" (Sản xuất: Tủ bếp / Cửa…); '' = mọi loại. Module không có trường này thì không hiện ô.
  const [phl, setPhl] = useState(choDau?.phan_loai || '');
  const [truongDs] = useDs('/cai-dat-module/truong', module.id);
  const plChon = truongDs?.find((f) => f.ten === 'Phân loại' && f.kieu === 'chon_mot')?.lua_chon || [];
  const [plDs] = useDs('/cai-dat-module/pipeline', module.id);
  // pipeline của chỗ + loại (292 pipeline_cua_loai): đúng loại > mọi loại, rồi khu vực > công ty > mặc định
  const pl = plDs?.filter((p) => (!p.phan_loai || p.phan_loai === phl) && (!p.cong_ty_id || (p.cong_ty_id === ct && (!p.khu_vuc_id || p.khu_vuc_id === kv))))
    .sort((a, b) => !a.cong_ty_id - !b.cong_ty_id || !a.khu_vuc_id - !b.khu_vuc_id || !a.phan_loai - !b.phan_loai)[0];
  const [buoc, , loiBuoc] = useDs('/cai-dat-module/han', module.id, pl?.cong_ty_id ? { pipeline_id: pl.id } : undefined);
  const [mau, , loiMau, taiMau] = useDs('/cai-dat-module/viec-mau', module.id);
  const [dsBo, , loiBo, taiBo] = useDs('/cai-dat-module/viec-bo', module.id);
  const taiLai = () => { taiMau(); taiBo(); };
  const [boId, setBoId] = useState(null);     // bộ đang xem; null = bộ tự động của loại (hoặc bộ đầu)
  const [suaBo, setSuaBo] = useState(null);   // { id?, ten, loai, mac_dinh }
  const [xoaBo, setXoaBo] = useState(null);
  const [nguoiDs, setNguoiDs] = useState([]);
  const [mo, setMo] = useState(null);       // { ma_chuan, ten_buoc, ...mẫu }
  const [xoa, setXoa] = useState(null);
  const [muc, setMuc] = useState('');
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const [bo, setBo] = useState(boDau || 'lead');
  useEffect(() => { api.get('/ban-ghi/nguoi', { params: { cong_ty_id: congTy.id } }).then((r) => setNguoiDs(r.data)).catch(() => {}); }, [congTy.id]);
  const ten = Object.fromEntries(nguoiDs.map((n) => [n.id, n.ho_ten]));

  async function goi(fn, xong) {
    setDang(true); setLoi(''); setTb('');
    try { await fn(); taiLai(); setTb(xong); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  const luu = () => {
    const body = { module_id: module.id, ma_chuan: mo.ma_chuan, tieu_de: mo.tieu_de, mo_ta: mo.mo_ta || null,
      han_ngay: mo.han_ngay === '' || mo.han_ngay === null ? null : Number(mo.han_ngay), nguoi_lam_id: mo.nguoi_lam_id || null, checklist: mo.checklist, chan_chuyen: !!mo.chan_chuyen,
      han_gio: mo.han_ngay !== '' && mo.han_ngay !== null && mo.han_gio ? mo.han_gio : null, nguoi_cung_lam: mo.nguoi_cung_lam.filter((x) => x !== mo.nguoi_lam_id),
      can_minh_chung: !!mo.can_minh_chung, uu_tien: mo.uu_tien, loai_tep: mo.loai_tep || [], form: mo.form || null, up_bao_gia: !!mo.up_bao_gia, ...(mo.bo_id && { bo_id: mo.bo_id }) };
    return goi(() => (mo.id ? api.put(`/cai-dat-module/viec-mau/${mo.id}`, body) : api.post('/cai-dat-module/viec-mau', body)), 'Đã lưu mẫu việc.')
      .then((ok) => ok && setMo(null));
  };
  const dat = (k, v) => setMo((m) => ({ ...m, [k]: v }));
  const luuBo = () => {
    const body = { module_id: module.id, ten: suaBo.ten, mac_dinh: !!suaBo.mac_dinh, tuan_tu: !!suaBo.tuan_tu, ...(!suaBo.id && { loai: suaBo.loai, cong_ty_id: ct || null, khu_vuc_id: kv || null, phan_loai: phl || null }) };
    return goi(async () => {
      const r = await (suaBo.id ? api.put(`/cai-dat-module/viec-bo/${suaBo.id}`, body) : api.post('/cai-dat-module/viec-bo', body));
      setBoId(r.data.id);
    }, 'Đã lưu bộ mẫu.').then((ok) => ok && setSuaBo(null));
  };

  if (loiBuoc || loiMau || loiBo) return <BaoLoi>{loiBuoc || loiMau || loiBo}</BaoLoi>;
  if (!buoc || !mau || !dsBo) return <Cho />;
  const coBuoc = new Set(buoc.map((b) => b.ma_chuan));
  const chiaBo = buoc.some((b) => b.nhom);   // module không chia ba pipeline (ngoài CRM) → một danh sách như cũ
  const tatCa = [...buoc.filter((b) => b.loai !== 'huy').map((b) => ({ ma: b.ma_chuan, ten: b.ten, bo: boCua(b.nhom), nhom: b.nhom })),
    ...[...new Set(mau.map((m) => m.ma_chuan))].filter((m) => !coBuoc.has(m)).map((m) => ({ ma: m, ten: `Giai đoạn mã ${m} (pipeline khu vực)`, bo: null }))];
  // cột thua / huỷ không thuộc bộ (235) — chỉ hiện khi đã có mẫu, thẻ vào chính cột đó vẫn sinh việc của cột
  buoc.filter((b) => b.loai === 'huy' && mau.some((m) => m.ma_chuan === b.ma_chuan))
    .forEach((b) => tatCa.push({ ma: b.ma_chuan, ten: `${b.ten} (cột thua / huỷ)`, bo: boCua(b.nhom) }));
  const nhom = chiaBo ? tatCa.filter((b) => !b.bo || b.bo === bo) : tatCa;
  const loaiHt = chiaBo ? bo : 'chung';
  const cung = (x) => (x.cong_ty_id || '') === ct && (x.khu_vuc_id || '') === kv && (x.phan_loai || '') === phl;
  const boDs = dsBo.filter((x) => x.loai === loaiHt && cung(x));
  const boHt = boDs.find((x) => x.id === boId) || boDs.find((x) => x.mac_dinh) || boDs[0];
  // bộ thẻ ở chỗ này thật sự nhận — như bo_tu_dong (291): đúng loại > mọi loại, rồi khu vực > công ty > dùng chung
  const apDung = dsBo.filter((x) => x.loai === loaiHt && x.mac_dinh && (!x.cong_ty_id || (x.cong_ty_id === ct && (!x.khu_vuc_id || x.khu_vuc_id === kv)))
    && (!x.phan_loai || x.phan_loai === phl))
    .sort((a, b) => !a.cong_ty_id - !b.cong_ty_id || !a.khu_vuc_id - !b.khu_vuc_id || !a.phan_loai - !b.phan_loai)[0];
  const tenCho = (x) => [!x.cong_ty_id ? 'dùng chung' : x.khu_vuc_id ? 'khu vực' : 'công ty', x.phan_loai].filter(Boolean).join(' · ');
  const dem = (k) => dsBo.filter((x) => x.loai === k).length;
  return (
    // trong hộp thoại (boDau có giá trị) hộp đã có tiêu đề và khung → bỏ khung, tiêu đề lặp
    <div className={boDau ? '-mx-6 -my-5' : 'the'}>
      <div className="space-y-3 border-b border-slate-200 px-5 py-4">{!boDau && <h2 className="text-lg font-semibold">Bộ nhiệm vụ</h2>}
        <div className={clsx('grid gap-2', plChon.length ? 'sm:grid-cols-3' : 'sm:grid-cols-2')}>
          <label className="block"><span className="nhan-truong">Công ty</span>
            <select value={ct} onChange={(e) => { setCt(e.target.value); setKv(''); if (!e.target.value) setPhl(''); setBoId(null); }} className="o-nhap">
              <option value="">Dùng chung</option>
              {ctDs.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Khu vực</span>
            <select value={kv} onChange={(e) => { setKv(e.target.value); setBoId(null); }} disabled={!ct} className="o-nhap">
              <option value="">{ct ? 'Cả công ty' : '—'}</option>
              {kvDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
          {plChon.length > 0 && <label className="block"><span className="nhan-truong">Phân loại</span>
            <select value={phl} onChange={(e) => { setPhl(e.target.value); setBoId(null); }} disabled={!ct} className="o-nhap">
              <option value="">{ct ? 'Mọi loại' : '—'}</option>
              {plChon.map((x) => <option key={x} value={x}>{x}</option>)}</select></label>}
        </div>
        <p className="text-xs text-slate-500" title="Thẻ nhận bộ tự động: bộ của công ty trước bộ dùng chung; trong công ty, khu vực trước, rồi đúng loại trước mọi loại. Bộ dùng chung không gắn phân loại. Việc giai đoạn sau chờ tới giai đoạn đó mới tính hạn.">
          Pipeline: <b className="font-semibold text-slate-700">{pl ? (pl.cong_ty_id ? pl.ten : 'Mặc định') : '…'}</b> · ưu tiên: công ty → khu vực → loại → dùng chung</p>
        {chiaBo && (
          <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Bộ nhiệm vụ">
            {BO.map(([k, t]) => (
              <button key={k} role="tab" aria-selected={bo === k} onClick={() => { setBo(k); setBoId(null); }}
                className={clsx('h-9 shrink-0 whitespace-nowrap rounded-lg px-3.5 text-[13px] font-semibold transition', bo === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
                {t} <span className="so font-normal text-slate-500">({dem(k)} bộ)</span></button>))}
          </div>)}
        {/* các bộ của loại đang chọn */}
        <div className="flex flex-wrap items-center gap-2" role="group" aria-label="Chọn bộ mẫu">
          {boDs.map((x) => (
            <button key={x.id} onClick={() => setBoId(x.id)} aria-pressed={x.id === boHt?.id}
              className={clsx('flex h-9 items-center gap-1.5 rounded-lg border px-3 text-[13px] font-semibold transition',
                x.id === boHt?.id ? 'border-accent-600 bg-accent-50 text-accent-700' : 'border-slate-200 bg-white text-slate-700 hover:border-slate-300')}>
              {x.mac_dinh && <Sparkles className="size-3.5" aria-hidden />}{x.ten}</button>))}
          {sua && <button onClick={() => { setLoi(''); setSuaBo({ ten: '', loai: loaiHt, mac_dinh: !boDs.length }); }} className="nut nut-phu !h-9 text-[13px]">
            <Plus className="size-4" aria-hidden />Tạo bộ</button>}
        </div>
        {boHt ? (
          <div className="flex flex-wrap items-center gap-2 rounded-lg bg-slate-50 px-3 py-2 text-[13px]">
            <span className="min-w-0 flex-1">
              {boHt.mac_dinh
                ? <span title={TU_DONG[loaiHt]}><Nhan mau="xanh"><Sparkles className="mr-1 inline size-3" aria-hidden />Tự động</Nhan></span>
                : <span title='Chỉ áp khi bấm "Gắn thêm bộ" trên thẻ'><Nhan mau="xam">Gắn tay</Nhan></span>}
              {boHt.tuan_tu && <> <span title="Trong mỗi giai đoạn, xong việc trước mới tính hạn việc sau"><Nhan mau="lam"><ListOrdered className="mr-1 inline size-3" aria-hidden />Tuần tự</Nhan></span></>}
            </span>
            {sua && <>
              {!boHt.mac_dinh && <button onClick={() => goi(() => api.put(`/cai-dat-module/viec-bo/${boHt.id}`, { module_id: module.id, ten: boHt.ten, mac_dinh: true }), 'Đã đặt bộ tự động.')}
                disabled={dang} className="nut nut-phu !h-9 text-[13px]"><Sparkles className="size-4" aria-hidden />Đặt làm bộ tự động</button>}
              <button onClick={() => { setLoi(''); setSuaBo({ ...boHt }); }} className="rounded p-1.5 text-slate-500 hover:bg-slate-100" aria-label={`Đổi tên bộ ${boHt.ten}`} title="Đổi tên bộ"><Pencil className="size-4" /></button>
              <button onClick={() => setXoaBo(boHt)} className="rounded p-1.5 text-slate-500 hover:bg-slate-100 hover:text-rose-600" aria-label={`Xoá bộ ${boHt.ten}`} title="Xoá bộ"><Trash2 className="size-4" /></button>
            </>}
          </div>
        ) : <p className="text-[13px] text-slate-500">Chưa có bộ.</p>}
        {apDung && !cung(apDung) && !boDs.some((x) => x.mac_dinh) && (
          <p className="text-[13px] text-slate-600" title="Tạo bộ tự động ở đây để thay">Đang dùng: <b>{apDung.ten}</b> ({tenCho(apDung)})</p>)}
      </div>
      <div className="space-y-3 px-5 pt-4"><BaoLoi>{loi}</BaoLoi><DaLuu tb={tb} /></div>
      {boHt && <ul className="divide-y divide-slate-100">
        {nhom.map((b) => {
          const ds = mau.filter((m) => m.ma_chuan === b.ma && m.bo_id === boHt.id);
          return (
            <li key={b.ma} className="px-5 py-3 text-[13px]">
              <div className="flex items-center gap-2">
                <span className="min-w-0 flex-1 font-semibold">{b.ten}{b.nhom === 'khach' && <span className="ml-2 font-normal text-slate-500">· Khách hàng</span>}</span>
                {sua && <button onClick={() => { setLoi(''); setMuc(''); setMo({ ...TRONG, ma_chuan: b.ma, ten_buoc: b.ten, bo_id: boHt.id }); }} className="nut nut-phu !h-9 text-[13px]">
                  <Plus className="size-4" aria-hidden /><span className="max-sm:sr-only">Thêm mẫu</span></button>}
              </div>
              {!ds.length ? <p className="mt-1 text-slate-500">Chưa có mẫu việc.</p> : (
                <ul className="mt-2 space-y-1.5">
                  {ds.map((m) => (
                    <li key={m.id} className="flex flex-wrap items-center gap-2 rounded-lg bg-slate-50 px-3 py-2">
                      <ListChecks className="size-4 shrink-0 text-slate-400" aria-hidden />
                      <span className="min-w-0 flex-1 font-medium">{m.tieu_de}</span>
                      {m.checklist.length > 0 && <span className="text-xs text-slate-500">{m.checklist.length} mục</span>}
                      {m.uu_tien === 'cao' && <Nhan mau="do"><Flag className="mr-1 inline size-3" aria-hidden />Ưu tiên cao</Nhan>}
                      {m.chan_chuyen && <Nhan mau="vang">Chặn chuyển</Nhan>}
                      {m.can_minh_chung && <Nhan mau="vang">Cần minh chứng</Nhan>}
                      {m.up_bao_gia && <Nhan mau="xanh">Úp báo giá</Nhan>}
                      {m.loai_tep?.length > 0 && <Nhan mau="vang">Cần tệp: {tenLoaiTep(m.loai_tep)}</Nhan>}
                      {m.form && <Nhan mau="lam"><ClipboardList className="mr-1 inline size-3" aria-hidden />{m.form.tieu_de} · {m.form.truong.length} trường</Nhan>}
                      <Nhan mau="xam">{m.han_ngay === null ? 'Không hạn' : `Hạn +${m.han_ngay} ngày${m.han_gio ? `, ${m.han_gio.slice(0, 5)}` : ''}`}</Nhan>
                      <Nhan mau={m.nguoi_lam_id ? 'lam' : 'xam'}>{m.nguoi_lam_id ? (ten[m.nguoi_lam_id] || 'Người cụ thể') : 'Người phụ trách'}</Nhan>
                      {m.nguoi_cung_lam.length > 0 && <span className="flex items-center gap-1 text-xs text-slate-500"
                        title={`Cùng làm: ${m.nguoi_cung_lam.map((x) => ten[x] || 'Người khác').join(', ')}`}><Users className="size-3.5" aria-hidden />+{m.nguoi_cung_lam.length}</span>}
                      {sua && <>
                        <button onClick={() => { setLoi(''); setMuc(''); setMo({ ...m, mo_ta: m.mo_ta || '', han_ngay: m.han_ngay ?? '', han_gio: (m.han_gio || '').slice(0, 5), nguoi_lam_id: m.nguoi_lam_id || '', ten_buoc: b.ten }); }}
                          className="rounded p-1.5 text-slate-500 hover:bg-slate-100" aria-label={`Sửa mẫu ${m.tieu_de}`} title="Sửa"><Pencil className="size-4" /></button>
                        <button onClick={() => setXoa(m)} className="rounded p-1.5 text-slate-500 hover:bg-slate-100 hover:text-rose-600"
                          aria-label={`Xoá mẫu ${m.tieu_de}`} title="Xoá"><Trash2 className="size-4" /></button></>}
                    </li>))}
                </ul>)}
            </li>);
        })}
      </ul>}
      {mo && (
        <HopThoai tieuDe={mo.id ? 'Sửa mẫu việc' : 'Thêm mẫu việc'} moTa={`Giai đoạn: ${mo.ten_buoc}`} dong={() => setMo(null)} rong="max-w-2xl"
          chan={<><button onClick={() => setMo(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={luu} disabled={dang || !mo.tieu_de.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu mẫu</button></>}>
          <div className="space-y-3">
            <BaoLoi>{loi}</BaoLoi>
            <label className="block"><span className="nhan-truong">Tên việc *</span>
              <input value={mo.tieu_de} onChange={(e) => dat('tieu_de', e.target.value)} maxLength={300} className="o-nhap" autoFocus /></label>
            <label className="block"><span className="nhan-truong">Mô tả</span>
              <textarea value={mo.mo_ta} onChange={(e) => dat('mo_ta', e.target.value)} maxLength={2000} rows={2} className="o-nhap !h-auto py-2" /></label>
            <div className="grid gap-3 sm:grid-cols-2">
              <label className="block"><span className="nhan-truong">Hạn (số ngày từ lúc vào giai đoạn)</span>
                <input type="number" min={0} max={365} value={mo.han_ngay} onChange={(e) => dat('han_ngay', e.target.value)} placeholder="Không hạn" className="o-nhap so" /></label>
              <label className="block"><span className="nhan-truong">Người làm</span>
                <select value={mo.nguoi_lam_id} onChange={(e) => dat('nguoi_lam_id', e.target.value)} className="o-nhap">
                  <option value="">Người phụ trách thẻ</option>
                  {mo.nguoi_lam_id && !ten[mo.nguoi_lam_id] && <option value={mo.nguoi_lam_id}>Người cụ thể (ngoài {congTy.ten})</option>}
                  {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
            </div>
            <p className="text-xs text-slate-500">Người cụ thể không thuộc công ty của thẻ thì việc giao cho người phụ trách.</p>
            <div className="grid gap-3 sm:grid-cols-2">
              <label className="block"><span className="nhan-truong">Giờ hạn</span>
                <input type="time" value={mo.han_gio} onChange={(e) => dat('han_gio', e.target.value)} disabled={mo.han_ngay === '' || mo.han_ngay === null}
                  title={mo.han_ngay === '' || mo.han_ngay === null ? 'Đặt số ngày hạn trước' : 'Bỏ trống = cả ngày'} className="o-nhap so" /></label>
              <label className="block"><span className="nhan-truong">Ưu tiên</span>
                <select value={mo.uu_tien} onChange={(e) => dat('uu_tien', e.target.value)} className="o-nhap">
                  {UU_TIEN.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
            </div>
            <div>
              <span className="nhan-truong">Người cùng làm</span>
              <div className="flex flex-wrap items-center gap-1.5">
                {mo.nguoi_cung_lam.map((x) => (
                  <span key={x} className="flex h-8 items-center gap-1 rounded-full border border-slate-200 bg-white pl-3 pr-1 text-[13px]">{ten[x] || 'Người khác'}
                    <button type="button" onClick={() => dat('nguoi_cung_lam', mo.nguoi_cung_lam.filter((y) => y !== x))} className="rounded-full p-1 text-slate-500 hover:text-rose-600"
                      aria-label={`Bỏ ${ten[x] || 'người này'} khỏi người cùng làm`} title="Bỏ"><X className="size-3.5" /></button></span>))}
                {mo.nguoi_cung_lam.length < 20 && (
                  <select value="" onChange={(e) => e.target.value && dat('nguoi_cung_lam', [...mo.nguoi_cung_lam, e.target.value])} aria-label="Thêm người cùng làm" className="o-nhap !h-8 !w-auto text-[13px]">
                    <option value="">+ Thêm người…</option>
                    {nguoiDs.filter((n) => n.id !== mo.nguoi_lam_id && !mo.nguoi_cung_lam.includes(n.id)).map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select>)}
              </div>
              <p className="mt-1 text-xs text-slate-500">Người không thuộc công ty của thẻ được bỏ qua khi sinh việc.</p>
            </div>
            <label className="flex items-start gap-2 text-[13px]">
              <input type="checkbox" checked={!!mo.chan_chuyen} onChange={(e) => dat('chan_chuyen', e.target.checked)} className="mt-0.5" />
              <span><span className="font-semibold">Chặn chuyển giai đoạn</span>
                <span className="block text-slate-500">Thẻ chưa làm xong việc này thì không chuyển tiếp hoặc chốt được (vẫn chuyển sang cột thua / huỷ được).</span></span>
            </label>
            <label className="flex items-start gap-2 text-[13px]">
              <input type="checkbox" checked={!!mo.can_minh_chung} onChange={(e) => dat('can_minh_chung', e.target.checked)} className="mt-0.5" />
              <span><span className="font-semibold">Cần minh chứng</span>
                <span className="block text-slate-500">Phải tải tệp hoặc ghi chú kết quả mới đánh dấu xong được; người phụ trách thẻ / người giám sát đánh giá Đủ / Chưa đủ.</span></span>
            </label>
            <label className="flex items-start gap-2 text-[13px]">
              <input type="checkbox" checked={!!mo.up_bao_gia} onChange={(e) => dat('up_bao_gia', e.target.checked)} className="mt-0.5" />
              <span><span className="font-semibold">Úp báo giá (Excel)</span>
                <span className="block text-slate-500">Việc có nút "Úp báo giá": chọn file Excel → đổ dòng hàng, tạo báo giá nháp, file gốc gắn vào việc và việc tự đánh dấu xong.</span></span>
            </label>
            <div>
              <span className="nhan-truong">Loại tệp minh chứng bắt buộc</span>
              <ChonLoaiTep gt={mo.loai_tep || []} doi={(v) => dat('loai_tep', v)} />
              <span className="mt-1 block text-xs text-slate-500">Chọn thì việc chỉ đánh dấu xong được khi có ít nhất một tệp đúng một trong các loại này.</span>
            </div>
            <div>
              <span className="nhan-truong">Form điền khi làm việc</span>
              <SoanForm form={mo.form} doi={(f) => dat('form', f)} />
              {mo.form && <span className="mt-1 block text-xs text-slate-500">Việc sinh từ mẫu có nút điền form; còn trường bắt buộc trống thì chưa đánh dấu xong được.</span>}
            </div>
            <div>
              <span className="nhan-truong">Checklist</span>
              <ul className="space-y-1">
                {mo.checklist.map((c, i) => (
                  <li key={i} className="flex items-center gap-2 text-[13px]">
                    <span className="flex-1">{c}</span>
                    <button onClick={() => dat('checklist', mo.checklist.filter((_, j) => j !== i))} className="rounded p-1 text-slate-400 hover:text-rose-600"
                      aria-label={`Bỏ mục ${c}`} title="Bỏ mục"><X className="size-3.5" /></button>
                  </li>))}
              </ul>
              {mo.checklist.length < 50 && (
                <form onSubmit={(e) => { e.preventDefault(); if (muc.trim()) { dat('checklist', [...mo.checklist, muc.trim()]); setMuc(''); } }} className="mt-1 flex gap-2">
                  <input value={muc} onChange={(e) => setMuc(e.target.value)} maxLength={300} placeholder="Thêm mục…" aria-label="Thêm mục checklist" className="o-nhap !h-9 flex-1 text-[13px]" />
                  <button disabled={!muc.trim()} className="nut nut-phu !h-9 !px-2.5" aria-label="Thêm mục" title="Thêm mục"><Plus className="size-4" /></button>
                </form>)}
            </div>
          </div>
        </HopThoai>)}
      {suaBo && (
        <HopThoai tieuDe={suaBo.id ? 'Sửa bộ mẫu' : 'Tạo bộ mẫu'} moTa={suaBo.loai === 'lead' ? 'Bộ Lead' : suaBo.loai === 'deal' ? 'Bộ Deal & Khách hàng' : 'Bộ mẫu việc'}
          dong={() => setSuaBo(null)}
          chan={<><button onClick={() => setSuaBo(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={luuBo} disabled={dang || !suaBo.ten.trim()} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu bộ</button></>}>
          <div className="space-y-3">
            <BaoLoi>{loi}</BaoLoi>
            <label className="block"><span className="nhan-truong">Tên bộ *</span>
              <input value={suaBo.ten} onChange={(e) => setSuaBo((x) => ({ ...x, ten: e.target.value }))} maxLength={120} placeholder="vd: Lead nhà phố, Deal công trình" className="o-nhap" autoFocus /></label>
            <label className="flex items-start gap-2 text-[13px]">
              <input type="checkbox" checked={!!suaBo.mac_dinh} onChange={(e) => setSuaBo((x) => ({ ...x, mac_dinh: e.target.checked }))} className="mt-0.5" />
              <span><span className="font-semibold">Bộ tự động</span>
                <span className="block text-slate-500">{TU_DONG[suaBo.loai]}. Mỗi loại chỉ một bộ tự động — chọn bộ này thì bộ tự động cũ thành bộ gắn tay.</span></span>
            </label>
            <label className="flex items-start gap-2 text-[13px]">
              <input type="checkbox" checked={!!suaBo.tuan_tu} onChange={(e) => setSuaBo((x) => ({ ...x, tuan_tu: e.target.checked }))} className="mt-0.5" />
              <span><span className="font-semibold">Hạn tuần tự</span>
                <span className="block text-slate-500">Trong mỗi giai đoạn chỉ việc đầu có hạn và được báo; xong việc trước thì việc sau mới tính hạn (từ hôm đó + số ngày của mẫu).</span></span>
            </label>
          </div>
        </HopThoai>)}
      {xoaBo && (
        <HopThoai tieuDe="Xoá bộ mẫu?" moTa={xoaBo.ten} dong={() => setXoaBo(null)}
          chan={<><button onClick={() => setXoaBo(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { if (await goi(() => api.delete(`/cai-dat-module/viec-bo/${xoaBo.id}`), 'Đã xoá bộ mẫu.')) { setXoaBo(null); setBoId(null); } }} disabled={dang}
              className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá bộ</button></>}>
          <p className="text-[13px] text-slate-600">Xoá bộ cùng {mau.filter((m) => m.bo_id === xoaBo.id).length} mẫu việc trong bộ. Việc đã sinh trên các thẻ vẫn giữ nguyên.
            {xoaBo.mac_dinh && ' Đây là bộ tự động — sau khi xoá, thẻ mới không tự có việc cho tới khi đặt bộ khác làm bộ tự động.'}</p>
        </HopThoai>)}
      {xoa && (
        <HopThoai tieuDe="Xoá mẫu việc?" moTa={xoa.tieu_de} dong={() => setXoa(null)}
          chan={<><button onClick={() => setXoa(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={async () => { if (await goi(() => api.delete(`/cai-dat-module/viec-mau/${xoa.id}`), 'Đã xoá mẫu việc.')) setXoa(null); }} disabled={dang}
              className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Xoá</button></>}>
          <p className="text-[13px] text-slate-600">Thẻ vào giai đoạn sau này không còn tự có việc này. Việc đã sinh trên các thẻ vẫn giữ nguyên.</p>
        </HopThoai>)}
    </div>
  );
}
