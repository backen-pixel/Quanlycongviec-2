import { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { TabViecMau } from './TabViecMau';
import { TabMauDuAn } from './TabMauDuAn';
import clsx from 'clsx';
import { ArrowDown, ArrowRight, ArrowUp, Building2, Copy, Info, LayoutGrid, ListChecks, Loader2, Pencil, Plus, Route, Trash2, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import SuaModule from '../../luong/SuaModule';
import SuaPipeline, { DOANH_THU } from './SuaPipeline';
import { PIPELINE, TEN_PIPELINE, useCongTyCoModule } from '../../../lib/module';
import { LOAI_BUOC } from '../../luong/mau';

const MAU_LOAI = { bat_dau: 'lam', thuong: 'xam', thang: 'xanh', huy: 'do' };
const CHAM_LOAI = { bat_dau: 'bg-accent-600', thuong: 'bg-amber-500', thang: 'bg-emerald-500', huy: 'bg-slate-500' };
export const DaLuu = ({ tb }) => (tb ? <p role="status" className="rounded-lg bg-emerald-50 px-3 py-2 text-[13px] text-emerald-800">{tb}</p> : null);
export const Cho = () => <div className="h-40 animate-pulse rounded-lg bg-slate-100" />;

/** Tải danh sách theo đường dẫn; trả [ds, setDs, loi, taiLai]. `them`: tham số thêm (vd { pipeline_id }). */
/** Tên loại giai đoạn: "Huỷ / thua" chỉ đúng với phân hệ bán hàng. */
const tenLoai = (ma, k) => (k === 'huy' && ma !== 'crm' && ma !== 'marketing' ? 'Huỷ' : LOAI_BUOC[k]);
export function useDs(duong, moduleId, them) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [lan, setLan] = useState(0);
  const khoa = JSON.stringify(them || {});
  useEffect(() => {
    let bo = false;
    api.get(duong, { params: { module_id: moduleId, ...JSON.parse(khoa) } }).then((r) => { if (!bo) setDs(r.data); }).catch((e) => { if (!bo) setLoi(loiCua(e)); });
    return () => { bo = true; };
  }, [duong, moduleId, khoa, lan]);
  return [ds, setDs, loi, () => setLan((x) => x + 1)];
}


export const tenCho = (p) => (!p.cong_ty_id ? 'Mặc định — cả hệ sinh thái' : `${p.cong_ty_ten}${p.khu_vuc_id ? ` · ${p.khu_vuc_ten}` : ' · cả công ty'}${p.phan_loai ? ` · ${p.phan_loai}` : ''}`);
// 292: lựa chọn của trường "Phân loại" (Sản xuất: Tủ bếp / Cửa…) — module không có trường này thì [] (không hiện ô chọn loại)
const useLoai = (moduleId) => { const [ds] = useDs('/cai-dat-module/truong', moduleId); return ds?.find((f) => f.ten === 'Phân loại' && f.kieu === 'chon_mot')?.lua_chon || []; };
// pipeline thẻ ở chỗ (công ty, khu vực, loại) nhận — như pipeline_cua_loai (546): công ty > mặc định, rồi khu vực, rồi đúng loại > mọi loại
const pipelineCho = (plDs, ct, kv, loai) => (plDs || []).filter((p) => (!p.phan_loai || p.phan_loai === loai)
  && (!p.cong_ty_id || (p.cong_ty_id === ct && (!p.khu_vuc_id || p.khu_vuc_id === kv))))
  .sort((a, b) => !a.cong_ty_id - !b.cong_ty_id || !a.khu_vuc_id - !b.khu_vuc_id || !a.phan_loai - !b.phan_loai)[0];

/** Sao chép pipeline (238): nguồn là pipeline bất kỳ; đích là công ty + khu vực (công ty khác cũng được). Đích đã có pipeline riêng
 *  thì bộ giai đoạn bị thay bằng bản chép — thẻ đang ở đó sang giai đoạn cùng mã, không có thì cùng loại. */
function HopSaoChep({ module, plDs, dau, dong, xong }) {
  const ctDs = useCongTyCoModule(module.id) || [];
  const [f, setF] = useState({ nguon_id: dau.nguon_id || '', cong_ty_id: dau.cong_ty_id || '', khu_vuc_id: dau.khu_vuc_id || '', ten: '' });
  const [kvDs, setKvDs] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  useEffect(() => { setKvDs([]); if (f.cong_ty_id) api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: f.cong_ty_id } }).then((r) => setKvDs(r.data)).catch(() => {}); }, [f.cong_ty_id]);
  const daCo = plDs.find((p) => p.cong_ty_id === f.cong_ty_id && (p.khu_vuc_id || '') === f.khu_vuc_id);
  const trung = daCo && daCo.id === f.nguon_id;
  async function gui() {
    setDang(true); setLoi('');
    try {
      await api.post('/cai-dat-module/pipeline/sao-chep', { nguon_id: f.nguon_id, cong_ty_id: f.cong_ty_id, khu_vuc_id: f.khu_vuc_id || null, ...(f.ten.trim() && { ten: f.ten.trim() }) });
      xong({ cong_ty_id: f.cong_ty_id, khu_vuc_id: f.khu_vuc_id });
    } catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  return (
    <HopThoai tieuDe="Sao chép pipeline" moTa="Chép bộ giai đoạn (tên, loại, cờ chuyển, hạn) của một pipeline sang công ty / khu vực khác." dong={dong}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={dang || !f.nguon_id || !f.cong_ty_id || trung} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}
          {daCo ? 'Thay pipeline đích' : 'Sao chép'}</button></>}>
      <div className="space-y-3">
        <BaoLoi>{loi}</BaoLoi>
        <label className="block"><span className="nhan-truong">Chép từ pipeline *</span>
          <select value={f.nguon_id} onChange={(e) => setF({ ...f, nguon_id: e.target.value })} className="o-nhap">
            <option value="">— Chọn pipeline nguồn —</option>
            {plDs.map((p) => <option key={p.id} value={p.id}>{tenCho(p)}{p.cong_ty_id && ` (${p.ten})`}</option>)}</select></label>
        <div className="grid gap-3 sm:grid-cols-2">
          <label className="block"><span className="nhan-truong">Sang công ty *</span>
            <select value={f.cong_ty_id} onChange={(e) => setF({ ...f, cong_ty_id: e.target.value, khu_vuc_id: '' })} className="o-nhap">
              <option value="">— Chọn công ty —</option>
              {ctDs.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
          <label className="block"><span className="nhan-truong">Khu vực</span>
            <select value={f.khu_vuc_id} onChange={(e) => setF({ ...f, khu_vuc_id: e.target.value })} disabled={!f.cong_ty_id} className="o-nhap">
              <option value="">Cả công ty</option>
              {kvDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
        </div>
        <label className="block"><span className="nhan-truong">Tên pipeline (để trống = tên khu vực / công ty)</span>
          <input value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value })} maxLength={120} className="o-nhap" /></label>
        {trung ? <p className="text-[13px] text-rose-700">Nguồn và đích là cùng một pipeline.</p>
          : daCo ? <p className="rounded-lg bg-amber-50 px-3 py-2 text-[13px] text-amber-800">Chỗ đích đã có pipeline riêng <b>{daCo.ten}</b>. Bộ giai đoạn của nó sẽ bị thay bằng bản chép;
              thẻ đang ở đó chuyển sang giai đoạn cùng mã, không có thì sang giai đoạn cùng loại.</p>
          : f.cong_ty_id && <p className="text-[13px] text-slate-500">Tạo pipeline riêng mới cho chỗ đích; thẻ ở đó chuyển sang giai đoạn tương ứng.</p>}
      </div>
    </HopThoai>
  );
}

/** Tạo pipeline cho công ty / khu vực (110): máy chủ chép pipeline đang áp cho chỗ đó (giữ mã chuẩn), thẻ đang ở đó sang bước cùng mã. */
function TaoPipeline({ module, hst, dong, xong, dau, plChon = [] }) {
  const ctDs = useCongTyCoModule(module.id) || [];   // chỉ công ty đã bật module
  const [kvDs, setKvDs] = useState([]);
  const [f, setF] = useState({ cong_ty_id: dau?.cong_ty_id || '', khu_vuc_id: dau?.khu_vuc_id || '', phan_loai: dau?.phan_loai || '', ten: '' });
  const [loi, setLoi] = useState('');
  const [dangGui, setDangGui] = useState(false);
  useEffect(() => {
    setKvDs([]);
    if (f.cong_ty_id) api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: f.cong_ty_id } }).then((r) => setKvDs(r.data)).catch(() => {});
  }, [f.cong_ty_id]);
  async function gui() {
    setDangGui(true); setLoi('');
    try {
      const r = await api.post('/cai-dat-module/pipeline', { module_id: module.id, cong_ty_id: f.cong_ty_id, khu_vuc_id: f.khu_vuc_id || null,
        ...(f.phan_loai && { phan_loai: f.phan_loai }), ...(f.ten.trim() && { ten: f.ten.trim() }) });
      xong(r.data.id);
    } catch (e) { setLoi(loiCua(e)); setDangGui(false); }
  }
  return (
    <HopThoai tieuDe="Tạo pipeline riêng" dong={dong}
      moTa="Chép giai đoạn đang áp cho chỗ đó rồi sửa. Thẻ ở đó sang giai đoạn cùng mã."
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={dangGui || !f.cong_ty_id} className="nut nut-chinh">{dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Tạo pipeline</button></>}>
      <div className="space-y-3">
        <label className="block"><span className="nhan-truong">Công ty *</span>
          <select value={f.cong_ty_id} onChange={(e) => setF({ ...f, cong_ty_id: e.target.value, khu_vuc_id: '' })} className="o-nhap">
            <option value="">— Chọn công ty —</option>{ctDs.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">Khu vực</span>
          <select value={f.khu_vuc_id} onChange={(e) => setF({ ...f, khu_vuc_id: e.target.value })} disabled={!f.cong_ty_id} className="o-nhap">
            <option value="">Cả công ty</option>{kvDs.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
        {plChon.length > 0 && <label className="block"><span className="nhan-truong">Phân loại</span>
          <select value={f.phan_loai} onChange={(e) => setF({ ...f, phan_loai: e.target.value })} className="o-nhap">
            <option value="">Mọi loại</option>{plChon.map((x) => <option key={x} value={x}>{x}</option>)}</select></label>}
        <label className="block"><span className="nhan-truong">Tên pipeline</span>
          <input value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value })} maxLength={120} placeholder="Để trống = tên khu vực / công ty" className="o-nhap" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

/** Tab Giai đoạn: liệt kê giai đoạn đang hoạt động. Module chia pipeline (CRM, 056) hiện theo Lead / Deal / Khách kèm cờ chuyển đổi và
 *  sửa bằng SuaPipeline; module khác mở hộp SuaModule có sẵn của trang Quy trình. Chỉ quản trị HST sửa.
 *  110: CRM có thể có pipeline riêng theo công ty / khu vực — chọn pipeline để xem / sửa, hoặc tạo mới (chép từ pipeline đang áp). */
export function TabGiaiDoan({ module, hst, sua }) {
  // hai tab con, nhớ trên đường dẫn (?section=) để tải lại / gửi link vẫn đúng chỗ; module không bật "viec" thì chỉ có pipeline
  const [tham, setTham] = useSearchParams();
  const coBo = !!module.chuc_nang?.viec;
  const coDuAn = module.ma === 'crm';   // 649: bộ mẫu dự án theo ô trục chính — chỉ CRM (deal là gốc dự án)
  const s = tham.get('section');
  const phan = coBo && s === 'nhiem_vu' ? 'nhiem_vu' : coDuAn && s === 'du_an' ? 'du_an' : 'pipeline';
  const PHAN = [['pipeline', 'Pipeline & giai đoạn', Route], ['nhiem_vu', 'Bộ nhiệm vụ', ListChecks], ...(coDuAn ? [['du_an', 'Bộ mẫu dự án', LayoutGrid]] : [])]
    .filter(([k]) => k !== 'nhiem_vu' || coBo);
  return (
    <div className="space-y-6">
      {PHAN.length > 1 && (
        <div className="inline-flex max-w-full overflow-x-auto rounded-xl bg-slate-100 p-1" role="tablist" aria-label="Phần cài đặt">
          {PHAN.map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={phan === k}
              onClick={() => setTham((x) => { const n = new URLSearchParams(x); if (k === 'pipeline') n.delete('section'); else n.set('section', k); return n; }, { replace: true })}
              className={clsx('flex h-10 shrink-0 items-center gap-2 whitespace-nowrap rounded-lg px-4 text-[13px] font-semibold transition',
                phan === k ? 'bg-white text-accent-700 shadow-sm' : 'text-slate-600 hover:text-slate-900')}>
              <Icon className="size-4" aria-hidden />{t}</button>))}
        </div>)}
      {phan === 'nhiem_vu' ? <TabViecMau module={module} sua={sua} /> : phan === 'du_an' ? <TabMauDuAn module={module} sua={sua} /> : <PipelineGiaiDoan module={module} hst={hst} sua={sua} />}
    </div>
  );
}

// 244: điều kiện bắt buộc trước khi thẻ thành Deal (QLCV1 hộp "Chuyển Deal"); thứ tự như máy chủ lưu
const DIEU_KIEN_DEAL = [['khach', 'Đã gắn khách'], ['sdt', 'Khách có SĐT'], ['dia_chi', 'Khách có địa chỉ'], ['khu_vuc', 'Có khu vực'], ['phu_trach', 'Có người phụ trách']];
function DieuKienDeal({ module, sua }) {
  const [ds, setDs] = useState(module.dieu_kien_deal || []);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  async function doi(k, bat) {
    const moi = DIEU_KIEN_DEAL.map(([x]) => x).filter((x) => (x === k ? bat : ds.includes(x)));
    setDang(true); setLoi(''); setTb('');
    try {
      await api.put('/cai-dat-module/dieu-kien-deal', { module_id: module.id, ds: moi });
      setDs(moi); module.dieu_kien_deal = moi;   // shortcut: sửa thẳng module trong bộ nhớ đệm useModules để chi tiết thẻ dùng ngay, tải lại trang là lấy từ máy chủ
      setTb('Đã lưu điều kiện sang Deal.');
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  return (
    <div className="the space-y-3 p-5">
      <div><h3 className="font-semibold">Điều kiện trước khi thành Deal</h3>
        <p className="text-[13px] text-slate-500">Thẻ đi từ Lead sang Deal (bấm "Sang Deal", kéo thẻ, qua cột có cờ) phải đủ các điều kiện được tích. Không tích gì = không kiểm.</p></div>
      <BaoLoi>{loi}</BaoLoi>
      <DaLuu tb={tb} />
      <fieldset disabled={!sua || dang} className="flex flex-wrap gap-x-5 gap-y-2">
        <legend className="sr-only">Điều kiện sang Deal</legend>
        {DIEU_KIEN_DEAL.map(([k, t]) => (
          <label key={k} className="flex items-center gap-2 text-[13px]">
            <input type="checkbox" checked={ds.includes(k)} onChange={(e) => doi(k, e.target.checked)} className="size-4" />{t}</label>))}
      </fieldset>
    </div>
  );
}

// 246: tin mẫu trả lời nhanh hiện trên ô bình luận của thẻ (QLCV1: "Đã nhận deal", "Đang lên bảng vẽ")
function TinMauBinhLuan({ module, sua }) {
  const [chu, setChu] = useState((module.tin_mau_binh_luan || []).join('\n'));
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const ds = chu.split('\n').map((x) => x.trim()).filter(Boolean);
  async function luu(e) {
    e.preventDefault(); setDang(true); setLoi(''); setTb('');
    try {
      await api.put('/cai-dat-module/tin-mau-binh-luan', { module_id: module.id, ds });
      module.tin_mau_binh_luan = ds;   // shortcut: như DieuKienDeal — sửa bộ nhớ đệm useModules để thẻ dùng ngay
      setChu(ds.join('\n')); setTb('Đã lưu tin mẫu.');
    } catch (e2) { setLoi(loiCua(e2)); } finally { setDang(false); }
  }
  return (
    <form onSubmit={luu} className="the space-y-3 p-5">
      <div><h3 className="font-semibold">Tin mẫu trả lời nhanh</h3>
        <p className="text-[13px] text-slate-500">Hiện thành nút bấm trên ô bình luận của thẻ. Mỗi dòng một câu, tối đa 12 câu, mỗi câu 200 ký tự.</p></div>
      <BaoLoi>{loi}</BaoLoi>
      <DaLuu tb={tb} />
      <textarea rows={4} value={chu} onChange={(e) => setChu(e.target.value)} disabled={!sua || dang} className="o-nhap !h-auto py-2"
        placeholder={['san_xuat', 'ldvc'].includes(module.ma) ? 'Đã nhận việc\nĐang thực hiện' : 'Đã nhận deal\nĐang lên bảng vẽ'} aria-label="Tin mẫu, mỗi dòng một câu" />
      {sua && <div className="flex items-center justify-end gap-3">
        <span className={clsx('so text-xs', ds.length > 12 ? 'text-rose-600' : 'text-slate-500')}>{ds.length}/12 câu</span>
        <button disabled={dang || ds.length > 12} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu tin mẫu</button>
      </div>}
    </form>
  );
}

function PipelineGiaiDoan({ module, hst, sua }) {
  const [plDs, , , taiPl] = useDs('/cai-dat-module/pipeline', module.id);
  // chọn công ty trước, rồi khu vực; pipeline hiện ra là pipeline đang áp cho chỗ đó (như pipeline_cua 110: khu vực > công ty > mặc định)
  const ctDs = useCongTyCoModule(module.id) || [];
  const [ct, setCt] = useState('');
  const [kv, setKv] = useState('');
  const [kvDs, setKvDs] = useState([]);
  useEffect(() => { setKvDs([]); if (ct) api.get('/ban-ghi/khu-vuc', { params: { cong_ty_id: ct } }).then((r) => setKvDs(r.data)).catch(() => {}); }, [ct]);
  const plChon = useLoai(module.id);
  const [phl, setPhl] = useState('');   // 292: '' = mọi loại
  // pipeline riêng đúng chỗ này (công ty, khu vực, loại); không có thì pipeline thẻ ở đây đang nhận
  const rieng = plDs?.find((p) => (p.cong_ty_id || '') === ct && (p.khu_vuc_id || '') === kv && (p.phan_loai || '') === phl);
  const pipeline = rieng || pipelineCho(plDs, ct, kv, phl);
  const [ds, , loi, taiLai] = useDs('/cai-dat-module/han', module.id, pipeline?.cong_ty_id ? { pipeline_id: pipeline.id } : undefined);
  const [hop, setHop] = useState(false);
  const [tao, setTao] = useState(false);
  const [saoChep, setSaoChep] = useState(null);   // giá trị điền sẵn của hộp sao chép
  const [hoi, setHoi] = useState(null);           // 'xoa' | 'lam_cong_ty'
  const [loiTt, setLoiTt] = useState('');
  const [dangTt, setDangTt] = useState(false);
  async function thucHien() {
    setDangTt(true); setLoiTt('');
    try {
      if (hoi === 'xoa') await api.delete(`/cai-dat-module/pipeline/${pipeline.id}`);
      else { await api.post('/cai-dat-module/pipeline/sao-chep', { nguon_id: pipeline.id, cong_ty_id: ct, khu_vuc_id: null }); setKv(''); }
      setHoi(null); taiPl(); taiLai();
    } catch (e) { setLoiTt(loiCua(e)); } finally { setDangTt(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds || !plDs) return <Cho />;
  const coPipeline = ds.some((b) => b.nhom);
  // khu vực / loại có pipeline riêng: đánh dấu trong ô chọn
  const coRieng = (c, k, l = '') => plDs.some((p) => p.cong_ty_id === c && (p.khu_vuc_id || '') === (k || '') && (p.phan_loai || '') === l);
  const nhom = coPipeline ? PIPELINE.map(([k, t]) => [t, ds.filter((b) => b.nhom === k)]) : [[null, ds]];
  const xong = () => { setHop(false); taiLai(); taiPl(); };
  return (
    <div className="space-y-6">
    <div className="the">
      <div className="flex items-center justify-between gap-3 px-5 py-4">
        <div><h2 className="text-lg font-semibold">{coPipeline ? 'Pipeline & giai đoạn' : 'Giai đoạn'}</h2>
          <p className="text-[13px] text-slate-500" title={coPipeline ? 'Cột có cờ: thẻ tới đó tự sang cột đầu của pipeline kế. Hạn đặt ở tab Hạn xử lý.' : 'Hạn đặt ở tab Hạn xử lý.'}>
            Cột Kanban theo công ty · khu vực{plChon.length > 0 && ' · phân loại'}</p></div>
        <div className="flex shrink-0 gap-2">
          {sua && ct && !rieng && <button onClick={() => setTao(true)} className="nut nut-phu"><Plus className="size-4" aria-hidden /><span className="max-sm:sr-only">Tạo pipeline riêng</span></button>}
          {/* chỗ đã chọn chưa có pipeline riêng: không cho sửa pipeline đang dùng chung (dễ tưởng đang sửa pipeline của chỗ này) */}
          {sua && pipeline && (rieng || !ct) && <button onClick={() => setHop(true)} className="nut nut-chinh"><Pencil className="size-4" aria-hidden /><span className="max-sm:sr-only">Sửa giai đoạn</span></button>}
        </div>
      </div>
      {(
        <div className="space-y-2 border-t border-slate-200 px-5 py-3">
          <div className={clsx('grid gap-2', plChon.length ? 'sm:grid-cols-3' : 'sm:grid-cols-2')}>
            <label className="block"><span className="nhan-truong">Công ty</span>
              <select value={ct} onChange={(e) => { setCt(e.target.value); setKv(''); setPhl(''); }} className="o-nhap">
                <option value="">Mặc định</option>
                {ctDs.map((c) => <option key={c.id} value={c.id}>{c.ten}{coRieng(c.id, '') ? ' · riêng' : ''}</option>)}</select></label>
            <label className="block"><span className="nhan-truong">Khu vực</span>
              <select value={kv} onChange={(e) => setKv(e.target.value)} disabled={!ct} className="o-nhap">
                <option value="">{ct ? 'Cả công ty' : '—'}</option>
                {kvDs.map((k) => <option key={k.id} value={k.id}>{k.ten}{coRieng(ct, k.id) ? ' · riêng' : ''}</option>)}</select></label>
            {plChon.length > 0 && <label className="block"><span className="nhan-truong">Phân loại</span>
              <select value={phl} onChange={(e) => setPhl(e.target.value)} disabled={!ct} className="o-nhap" title={ct ? undefined : 'Chọn công ty trước'}>
                <option value="">Mọi loại</option>
                {plChon.map((x) => <option key={x} value={x}>{x}{coRieng(ct, kv, x) ? ' · riêng' : ''}</option>)}</select></label>}
          </div>
          {sua && !phl && (
            <div className="flex flex-wrap gap-2 pt-1">
              <button onClick={() => setSaoChep({ nguon_id: pipeline?.id, cong_ty_id: ct, khu_vuc_id: kv })} className="nut nut-phu !h-9 text-[13px]">
                <Copy className="size-4" aria-hidden />Sao chép pipeline</button>
              {ct && !kv && <button onClick={() => setSaoChep({ cong_ty_id: ct, khu_vuc_id: '' })} className="nut nut-phu !h-9 text-[13px]"
                title="Chọn một pipeline có sẵn (của khu vực hay công ty khác) làm pipeline cho cả công ty này">
                <Building2 className="size-4" aria-hidden />Chọn pipeline cho công ty</button>}
              {rieng && pipeline?.khu_vuc_id && <button onClick={() => { setLoiTt(''); setHoi('lam_cong_ty'); }} className="nut nut-phu !h-9 text-[13px]">
                <Building2 className="size-4" aria-hidden />Dùng làm pipeline của công ty</button>}
              {rieng && pipeline?.cong_ty_id && <button onClick={() => { setLoiTt(''); setHoi('xoa'); }} className="nut nut-huy !h-9 text-[13px]">
                <Trash2 className="size-4" aria-hidden />Xoá pipeline này</button>}
            </div>)}
          {sua && phl && rieng && <button onClick={() => { setLoiTt(''); setHoi('xoa'); }} className="nut nut-huy !h-9 text-[13px]">
            <Trash2 className="size-4" aria-hidden />Xoá pipeline này</button>}
          <p className="text-[13px] text-slate-600">
            {rieng ? <>Pipeline riêng: <b>{pipeline.cong_ty_id ? pipeline.ten : 'Mặc định'}</b></>
              : <>Đang dùng: <b>{pipeline?.cong_ty_id ? pipeline.ten : 'Mặc định'}</b></>}
          </p>
        </div>)}
    </div>
      {coPipeline && <DieuKienDeal module={module} sua={sua} />}
      <TinMauBinhLuan module={module} sua={sua} />
      {/* bản vẽ 06: mỗi pipeline một cột thẻ, chấm màu theo loại giai đoạn, chip cờ chuyển đổi */}
      <div className={clsx('grid items-start gap-6', coPipeline && 'lg:grid-cols-3')}>
        {nhom.map(([ten, dsN]) => (
          <section key={ten || 'tat_ca'} className="the p-5">
            <div className="mb-2 flex items-center gap-2 border-b border-slate-100 pb-4">
              <h3 className="text-lg font-semibold">{ten || 'Giai đoạn'}</h3>
              <Nhan mau="lam">{dsN.length} giai đoạn</Nhan>
            </div>
            <ol>
              {dsN.map((b) => (
                <li key={b.id} className="flex flex-wrap items-center gap-x-3 gap-y-1 rounded-lg px-2 py-3 text-[14px] hover:bg-slate-50">
                  <span className={clsx('size-2.5 shrink-0 rounded-full', CHAM_LOAI[b.loai] || 'bg-slate-400')} aria-hidden />
                  <span className="min-w-[8rem] flex-1 break-words font-medium">{b.ten}</span>
                  {b.chuyen_sang && <Nhan mau="lam"><ArrowRight className="size-3" aria-hidden />{TEN_PIPELINE[b.chuyen_sang]}</Nhan>}
                  {b.loai !== 'thuong' && <Nhan mau={MAU_LOAI[b.loai]}>{tenLoai(module.ma, b.loai)}</Nhan>}
                  {/* 241: cờ giai đoạn đang bật */}
                  {b.bat_han && <Nhan mau="vang">Bắt hạn</Nhan>}
                  {b.tao_lich_hen && <Nhan mau="lam">Tự mở lịch hẹn</Nhan>}
                  {b.cho_tra_ve && <Nhan mau="xam">Cho trả về</Nhan>}
                  {b.doanh_thu && <Nhan mau="xanh">Doanh thu: {DOANH_THU[b.doanh_thu]}</Nhan>}
                  {b.tao_san_xuat && <Nhan mau="tim">Bàn giao Sản xuất</Nhan>}
                  {b.so_ngay_truoc_lap != null && <Nhan mau="xam">Hạn: lắp − {b.so_ngay_truoc_lap} ngày</Nhan>}
                  <span className="so text-xs text-slate-500">{b.han_ngay == null ? 'Không hạn' : `${b.han_ngay} ngày`}</span>
                </li>))}
              {!dsN.length && <li className="py-6 text-center text-[13px] text-slate-500">Chưa có giai đoạn.</li>}
            </ol>
          </section>
        ))}
      </div>
      {coPipeline && (
        <p className="flex items-start gap-2 rounded-lg bg-accent-50 px-4 py-3 text-[13px] text-accent-700">
          <Info className="mt-0.5 size-4 shrink-0" aria-hidden />Thẻ tới giai đoạn có cờ sẽ tự chuyển sang cột đầu của pipeline đích, giữ nguyên lịch sử.</p>
      )}
      {hop && (coPipeline
        ? <SuaPipeline pipeline={pipeline} module={module} buoc={ds} dong={() => setHop(false)} xong={xong} />
        // 292: pipeline riêng của module không chia Lead / Deal (Sản xuất…) lưu qua luu_pipeline; mặc định vẫn qua luu_module
        : <SuaModule hst={hst} module={{ ...module, buoc: ds }} pipeline={pipeline?.cong_ty_id ? pipeline : null} dong={() => setHop(false)} xong={xong} />)}
      {saoChep && <HopSaoChep module={module} plDs={plDs} dau={saoChep} dong={() => setSaoChep(null)}
        xong={(c) => { setSaoChep(null); setCt(c.cong_ty_id); setKv(c.khu_vuc_id || ''); taiPl(); taiLai(); }} />}
      {hoi && (
        <HopThoai tieuDe={hoi === 'xoa' ? 'Xoá pipeline?' : 'Dùng làm pipeline của công ty?'} moTa={pipeline?.ten} dong={() => setHoi(null)}
          chan={<><button onClick={() => setHoi(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={thucHien} disabled={dangTt} className={hoi === 'xoa' ? 'nut nut-huy' : 'nut nut-chinh'}>
              {dangTt ? <Loader2 className="size-4 animate-spin" aria-hidden /> : hoi === 'xoa' ? <Trash2 className="size-4" aria-hidden /> : <Building2 className="size-4" aria-hidden />}
              {hoi === 'xoa' ? 'Xoá pipeline' : 'Chép lên công ty'}</button></>}>
          <BaoLoi>{loiTt}</BaoLoi>
          <p className="text-[13px] text-slate-600">{hoi === 'xoa'
            ? 'Pipeline riêng này bị xoá hẳn. Thẻ đang ở đây chuyển về pipeline của công ty (hoặc mặc định), sang giai đoạn cùng mã, không có thì cùng loại. Người mặc định theo giai đoạn của nó cũng bị xoá.'
            : `Bộ giai đoạn của "${pipeline?.ten}" được chép lên pipeline của cả công ty (khu vực không có pipeline riêng sẽ dùng nó). Pipeline công ty đã có thì bị thay; thẻ đi theo giai đoạn cùng mã / cùng loại.`}</p>
        </HopThoai>)}
      {tao && <TaoPipeline module={module} hst={hst} dau={{ cong_ty_id: ct, khu_vuc_id: kv, phan_loai: phl }} plChon={plChon} dong={() => setTao(false)} xong={() => { setTao(false); taiPl(); taiLai(); }} />}
    </div>
  );
}

/** Tab Nguồn lead: danh mục mã → tên hiển thị, bật/tắt, sắp xếp. Mã chỉ sửa được khi dòng chưa lưu (khách đang giữ mã cũ). */
export function TabNguon({ module, sua }) {
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/nguon', module.id);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, k, v) => setDs(ds.map((n, j) => (j === i ? { ...n, [k]: v } : n)));
  const doiCho = (i, j) => { if (j < 0 || j >= ds.length) return; const s = [...ds]; [s[i], s[j]] = [s[j], s[i]]; setDs(s); };
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/nguon', { module_id: module.id, ds: ds.map(({ ma, ten, dang_dung }) => ({ ma, ten, dang_dung })) });
      setTb('Đã lưu danh sách nguồn.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><h2 className="text-lg font-semibold">Nguồn lead</h2>
        <p className="text-[13px] text-slate-500">Mã là giá trị lưu trên khách (facebook, zalo…); tên là chữ hiện ra. Tắt một nguồn thì không chọn được nữa, khách cũ vẫn giữ.</p></div>
      {!ds.length && <p className="py-10 text-center text-[13px] text-slate-500">Chưa có nguồn nào.{sua && ' Bấm "Thêm nguồn" để tạo.'}</p>}
      <ul className="divide-y divide-slate-100">
        {ds.map((n, i) => (
          <li key={n.id || `moi-${i}`} className="flex flex-wrap items-center gap-2 px-5 py-2.5 text-[13px] sm:flex-nowrap">
            {sua ? (<>
              <input value={n.ma} onChange={(e) => doi(i, 'ma', e.target.value)} disabled={!!n.id} aria-label={`Mã nguồn ${i + 1}`}
                className="o-nhap !h-9 w-36 font-mono text-[13px] disabled:bg-slate-50" placeholder="tiktok" />
              <input value={n.ten} onChange={(e) => doi(i, 'ten', e.target.value)} aria-label={`Tên nguồn ${i + 1}`} className="o-nhap !h-9 flex-1 text-[13px]" placeholder="TikTok" />
              <label className="flex items-center gap-1.5 whitespace-nowrap"><input type="checkbox" checked={n.dang_dung !== false} onChange={(e) => doi(i, 'dang_dung', e.target.checked)} />Đang dùng</label>
              <button onClick={() => doiCho(i, i - 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Lên" title="Lên"><ArrowUp className="size-4" /></button>
              <button onClick={() => doiCho(i, i + 1)} className="rounded p-1.5 text-slate-400 hover:bg-slate-100" aria-label="Xuống" title="Xuống"><ArrowDown className="size-4" /></button>
              <button onClick={() => setDs(ds.filter((_, j) => j !== i))} className="rounded p-1.5 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label="Bỏ nguồn" title="Bỏ nguồn"><X className="size-4" /></button>
            </>) : (<>
              <code className="w-36 text-slate-500">{n.ma}</code><span className="flex-1 font-semibold">{n.ten}</span>
              <Nhan mau={n.dang_dung ? 'xanh' : 'xam'}>{n.dang_dung ? 'Đang dùng' : 'Đã tắt'}</Nhan>
            </>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex flex-wrap items-center justify-between gap-2">
            {ds.length < 50 ? <button onClick={() => setDs([...ds, { ma: '', ten: '', dang_dung: true }])} className="nut nut-phu"><Plus className="size-4" aria-hidden />Thêm nguồn</button> : <span />}
            <button onClick={luu} disabled={dangGui || ds.some((n) => !n.ma || !n.ten.trim())} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu nguồn</button>
          </div>
        </div>)}
    </div>
  );
}

/** Tab Hạn xử lý: mỗi giai đoạn một số ngày; thẻ vào giai đoạn mà chưa có hạn thì tự lấy hôm nay + số ngày. */
export function TabHan({ module, sua }) {
  // 292: chọn pipeline (mặc định / công ty / khu vực / loại) — mỗi pipeline một bộ hạn
  const [plDs] = useDs('/cai-dat-module/pipeline', module.id);
  const [plId, setPlId] = useState('');
  const [ds, setDs, loi, taiLai] = useDs('/cai-dat-module/han', module.id, plId ? { pipeline_id: plId } : undefined);
  const [loiLuu, setLoiLuu] = useState('');
  const [tb, setTb] = useState('');
  const [dangGui, setDangGui] = useState(false);
  const doi = (i, v, k = 'han_ngay') => setDs(ds.map((b, j) => (j === i ? { ...b, [k]: v === '' ? null : Number(v) } : b)));
  const theoLap = ['san_xuat', 'ldvc'].includes(module.ma);   // 260: hạn theo ngày lắp hẹn khách
  const sai = (v) => v != null && (v < 0 || v > 365 || !Number.isInteger(v));
  async function luu() {
    setDangGui(true); setLoiLuu(''); setTb('');
    try {
      await api.put('/cai-dat-module/han', { module_id: module.id,
        ds: ds.map(({ id, han_ngay, so_ngay_truoc_lap }) => ({ buoc_id: id, han_ngay, ...(theoLap && { so_ngay_truoc_lap: so_ngay_truoc_lap ?? null }) })) });
      setTb('Đã lưu hạn xử lý.'); taiLai();
    } catch (e) { setLoiLuu(loiCua(e)); } finally { setDangGui(false); }
  }
  if (loi) return <BaoLoi>{loi}</BaoLoi>;
  if (!ds) return <Cho />;
  return (
    <div className="the">
      <div className="border-b border-slate-200 px-5 py-4"><div className="flex flex-wrap items-center justify-between gap-2"><h2 className="text-lg font-semibold">Hạn xử lý</h2>
        {plDs?.length > 1 && <select value={plId} onChange={(e) => setPlId(e.target.value)} className="o-nhap !h-9 !w-auto text-[13px]" aria-label="Pipeline">
          {plDs.map((p) => <option key={p.id} value={p.cong_ty_id ? p.id : ''}>{tenCho(p)}</option>)}</select>}</div>
        <p className="text-[13px] text-slate-500" title="Để trống = không đặt. Thẻ đã có hạn giữ nguyên.">Hạn = ngày vào giai đoạn + số ngày, khi thẻ chưa có hạn</p>
        {theoLap && <p className="mt-1 text-[13px] text-slate-500" data-huong-dan="han-theo-ngay-lap" title="Ghi đè hạn cũ; deal đổi ngày lắp thì hạn tự tính lại">
          <b>Trước ngày lắp:</b> hạn = ngày lắp − số ngày</p>}</div>
      <ul className="divide-y divide-slate-100">
        {ds.map((b, i) => (
          <li key={b.id} className="flex items-center gap-3 px-5 py-2.5 text-[13px]">
            <span className="flex-1 font-semibold">{b.ten}</span>
            <Nhan mau={MAU_LOAI[b.loai]}>{tenLoai(module.ma, b.loai)}</Nhan>
            {sua ? (
              <label className="flex items-center gap-2"><span className="sr-only">Số ngày tới hạn của {b.ten}</span>
                <input type="number" min={0} max={365} value={b.han_ngay ?? ''} onChange={(e) => doi(i, e.target.value)} placeholder="—" className="o-nhap so !h-9 !w-20 text-right text-[13px]" />
                <span className="text-slate-500">ngày</span></label>
            ) : <span className="so w-24 text-right text-slate-500">{b.han_ngay == null ? 'Không hạn' : `${b.han_ngay} ngày`}</span>}
            {theoLap && (sua ? (
              <label className="flex items-center gap-2"><span className="text-slate-500">Trước lắp</span>
                <input type="number" min={0} max={365} value={b.so_ngay_truoc_lap ?? ''} onChange={(e) => doi(i, e.target.value, 'so_ngay_truoc_lap')} placeholder="—"
                  aria-label={`Số ngày trước ngày lắp của ${b.ten}`} className="o-nhap so !h-9 !w-20 text-right text-[13px]" />
                <span className="text-slate-500">ngày</span></label>
            ) : <span className="so w-28 text-right text-slate-500">{b.so_ngay_truoc_lap == null ? '—' : `Lắp − ${b.so_ngay_truoc_lap} ngày`}</span>)}
          </li>))}
      </ul>
      {sua && (
        <div className="space-y-3 border-t border-slate-200 px-5 py-4">
          <BaoLoi>{loiLuu}</BaoLoi><DaLuu tb={tb} />
          <div className="flex justify-end">
            <button onClick={luu} disabled={dangGui || ds.some((b) => sai(b.han_ngay) || sai(b.so_ngay_truoc_lap))} className="nut nut-chinh">
              {dangGui && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu hạn</button>
          </div>
        </div>)}
    </div>
  );
}
