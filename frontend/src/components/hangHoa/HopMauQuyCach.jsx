/**
 * 563: sửa mẫu quy cách của nhóm hàng (docs/modules/quy-cach-san-pham.md mục 4.1).
 * Nhóm chung → quản trị HST; nhóm riêng → quyền Quản lý hàng hoá (CSDL kiểm lại). Sửa mẫu không đổi dòng / chứng từ đã lưu.
 */
import { useEffect, useMemo, useState } from 'react';
import { ArrowDown, ArrowUp, Loader2, Plus, Trash2 } from 'lucide-react';
import api, { loiCua } from '../../lib/api';
import { ghepQuyCach, maTuNhan } from '../../lib/quyCach';
import { BaoLoi, HopThoai } from '../HuyHieu';

const KIEU = { so: 'Số', chon: 'Lựa chọn', chu: 'Chữ' };
const CACH_TINH = { cai: 'Không tính (giữ hệ số)', m_dai: 'm dài = A ÷ 1000', m2: 'm² = A × B ÷ 1 000 000' };
const SO_MAU = { so: 1000, chon: null, chu: 'Trắng' };   // số mẫu để xem trước

export default function HopMauQuyCach({ hst, congTy, ghiChung, ghiRieng, dong, xong }) {
  const [dsNhom, setDsNhom] = useState(null);
  const [nhomId, setNhomId] = useState('');
  const [truong, setTruong] = useState([]);
  const [heSo, setHeSo] = useState({ kieu: 'cai', a: '', b: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);

  useEffect(() => {
    api.get('/hang-hoa/nhom', { params: { he_sinh_thai_id: hst, cong_ty_id: congTy.id } })
      .then(({ data }) => setDsNhom(data)).catch((e) => { setDsNhom([]); setLoi(loiCua(e)); });
  }, [hst, congTy.id]);

  const nhom = dsNhom?.find((n) => n.id === nhomId);
  const duocSua = nhom && (nhom.cong_ty_id ? ghiRieng : ghiChung);
  function chonNhom(id) {
    setNhomId(id); setLoi('');
    const m = dsNhom.find((n) => n.id === id)?.quy_cach_mau;
    setTruong((m?.truong || []).map((t) => ({ ...t, lua_chon: (t.lua_chon || []).join('\n') })));
    setHeSo({ kieu: m?.he_so?.kieu || 'cai', a: m?.he_so?.a || '', b: m?.he_so?.b || '' });
  }

  const datT = (i, k, v) => setTruong((x) => x.map((t, j) => (j === i ? { ...t, [k]: v } : t)));
  const doiCho = (i, j) => setTruong((x) => { const y = [...x]; [y[i], y[j]] = [y[j], y[i]]; return y; });
  const themT = () => setTruong((x) => [...x, { ma: '', nhan: '', kieu: 'so', don_vi: 'mm', lua_chon: '' }]);

  // mã sinh từ nhãn khi trường chưa có mã; trùng thì thêm số
  const mau = useMemo(() => {
    const daCo = new Set();
    const ds = truong.map((t) => {
      let ma = t.ma || maTuNhan(t.nhan);
      for (let k = 2; daCo.has(ma); k++) ma = `${(t.ma || maTuNhan(t.nhan)).slice(0, 27)}_${k}`;
      daCo.add(ma);
      const lc = t.lua_chon.split('\n').map((s) => s.trim()).filter(Boolean);
      return { ma, nhan: t.nhan.trim(), kieu: t.kieu, ...(t.don_vi?.trim() && { don_vi: t.don_vi.trim() }),
        ...(t.kieu === 'chon' && { lua_chon: lc, cho_go_khac: !!t.cho_go_khac }), ...(t.bat_buoc && { bat_buoc: true }) };
    });
    return { truong: ds, he_so: { kieu: heSo.kieu, ...(heSo.kieu !== 'cai' && { a: heSo.a || null }), ...(heSo.kieu === 'm2' && { b: heSo.b || null }) } };
  }, [truong, heSo]);
  const truongSo = mau.truong.filter((t) => t.kieu === 'so');
  const xemTruoc = ghepQuyCach(mau, Object.fromEntries(mau.truong.map((t) => [t.ma, t.kieu === 'chon' ? t.lua_chon?.[0] : SO_MAU[t.kieu]])));

  async function luu(boMau) {
    setLoi(''); setDang(true);
    try {
      await api.put(`/hang-hoa/nhom/${nhomId}/mau`, { mau: boMau ? null : mau });
      xong(boMau ? `Đã bỏ mẫu quy cách của nhóm ${nhom.ten}.` : `Đã lưu mẫu quy cách của nhóm ${nhom.ten}.`);
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }

  return (
    <HopThoai tieuDe="Mẫu quy cách" rong="max-w-3xl" dong={dong}
      moTa="Mỗi nhóm hàng một mẫu. Dòng báo giá điền theo mẫu, phần mềm ghép thành chữ quy cách và tự tính hệ số. Sửa mẫu không đổi báo giá đã lập."
      chan={<>
        {duocSua && nhom.quy_cach_mau && <button type="button" onClick={() => luu(true)} disabled={dang} className="nut nut-phu mr-auto text-rose-700">Bỏ mẫu</button>}
        <button type="button" onClick={dong} className="nut nut-phu">Đóng</button>
        {duocSua && <button type="button" onClick={() => luu(false)} disabled={dang || !truong.length} className="nut nut-chinh">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />} Lưu mẫu</button>}</>}>
      <div className="space-y-4 text-[13px]">
        <label className="block"><span className="nhan-truong">Nhóm hàng</span>
          <select value={nhomId} onChange={(e) => chonNhom(e.target.value)} className="o-nhap" disabled={!dsNhom}>
            <option value="">{dsNhom ? (dsNhom.length ? '— Chọn nhóm —' : 'Chưa có nhóm. Thêm hàng có nhóm trước.') : 'Đang tải…'}</option>
            {dsNhom?.map((n) => <option key={n.id} value={n.id}>{n.ten}{n.cong_ty_id ? '' : ' (dùng chung)'}{n.quy_cach_mau ? ' ✓ có mẫu' : ''}</option>)}
          </select></label>
        {nhom && !duocSua && <p className="text-slate-500">{nhom.cong_ty_id ? 'Cần quyền Quản lý hàng hoá để sửa mẫu.' : 'Nhóm dùng chung: chỉ quản trị hệ sinh thái sửa được mẫu.'}</p>}

        {nhom && (
          <fieldset disabled={!duocSua} className="space-y-3">
            {truong.map((t, i) => (
              <div key={i} className="rounded-lg border border-slate-200 p-3">
                <div className="grid gap-2 sm:grid-cols-[1fr_8rem_6rem_auto]">
                  <label className="block"><span className="nhan-truong">Nhãn *</span>
                    <input value={t.nhan} onChange={(e) => datT(i, 'nhan', e.target.value)} maxLength={50} placeholder="Ngang" className="o-nhap !h-9" /></label>
                  <label className="block"><span className="nhan-truong">Kiểu</span>
                    <select value={t.kieu} onChange={(e) => datT(i, 'kieu', e.target.value)} className="o-nhap !h-9">
                      {Object.entries(KIEU).map(([k, n]) => <option key={k} value={k}>{n}</option>)}</select></label>
                  <label className="block"><span className="nhan-truong">Đơn vị</span>
                    <input value={t.don_vi || ''} onChange={(e) => datT(i, 'don_vi', e.target.value)} maxLength={20} placeholder="mm" className="o-nhap !h-9" /></label>
                  <div className="flex items-end gap-0.5">
                    <button type="button" onClick={() => doiCho(i, i - 1)} disabled={!i} className="rounded p-2 text-slate-500 enabled:hover:bg-slate-100" aria-label={`Đưa trường ${i + 1} lên`}><ArrowUp className="size-4" /></button>
                    <button type="button" onClick={() => doiCho(i, i + 1)} disabled={i === truong.length - 1} className="rounded p-2 text-slate-500 enabled:hover:bg-slate-100" aria-label={`Đưa trường ${i + 1} xuống`}><ArrowDown className="size-4" /></button>
                    <button type="button" onClick={() => setTruong((x) => x.filter((_, j) => j !== i))} className="rounded p-2 text-slate-500 enabled:hover:bg-rose-50 enabled:hover:text-rose-600" aria-label={`Bỏ trường ${i + 1}`}><Trash2 className="size-4" /></button>
                  </div>
                </div>
                {t.kieu === 'chon' && (
                  <label className="mt-2 block"><span className="nhan-truong">Lựa chọn (mỗi dòng một giá trị) *</span>
                    <textarea value={t.lua_chon} onChange={(e) => datT(i, 'lua_chon', e.target.value)} rows={3} placeholder={'MDF chống ẩm\nNhựa Picomat'} className="o-nhap !h-auto py-1.5" /></label>)}
                <div className="mt-2 flex flex-wrap gap-4">
                  <label className="flex items-center gap-1.5"><input type="checkbox" checked={!!t.bat_buoc} onChange={(e) => datT(i, 'bat_buoc', e.target.checked)} className="size-4 accent-accent-600" /> Bắt buộc</label>
                  {t.kieu === 'chon' && <label className="flex items-center gap-1.5"><input type="checkbox" checked={!!t.cho_go_khac} onChange={(e) => datT(i, 'cho_go_khac', e.target.checked)} className="size-4 accent-accent-600" /> Cho gõ giá trị khác</label>}
                </div>
              </div>
            ))}
            <button type="button" onClick={themT} disabled={truong.length >= 20} className="flex items-center gap-1.5 font-semibold text-accent-600 disabled:text-slate-400"><Plus className="size-4" aria-hidden /> Thêm trường</button>

            <div className="grid gap-2 sm:grid-cols-3">
              <label className="block"><span className="nhan-truong">Cách tính hệ số</span>
                <select value={heSo.kieu} onChange={(e) => setHeSo((h) => ({ ...h, kieu: e.target.value }))} className="o-nhap !h-9">
                  {Object.entries(CACH_TINH).map(([k, n]) => <option key={k} value={k}>{n}</option>)}</select></label>
              {heSo.kieu !== 'cai' && ['a', 'b'].slice(0, heSo.kieu === 'm2' ? 2 : 1).map((k) => (
                <label key={k} className="block"><span className="nhan-truong">Trường {k.toUpperCase()} (số, mm)</span>
                  <select value={heSo[k]} onChange={(e) => setHeSo((h) => ({ ...h, [k]: e.target.value }))} className="o-nhap !h-9">
                    <option value="">—</option>{truongSo.map((t) => <option key={t.ma} value={t.ma}>{t.nhan || t.ma}</option>)}</select></label>))}
            </div>
            {xemTruoc && <p className="rounded bg-slate-50 px-3 py-2 text-slate-600">Xem trước: <span className="font-medium text-slate-900">{xemTruoc}</span></p>}
          </fieldset>
        )}
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}
