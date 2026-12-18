/**
 * Tự động theo từng Trang / OA (033): trả lời tin đầu, giao lead cho người ít việc nhất trong vai trò, báo lead mới, tìm SĐT trong tin.
 * Chạy ngay khi tin về (DB, ghi_tin_khach). Sửa: quyền "Quản lý kết nối kênh".
 * Công tắc "Chạy tự động" (040): tạm dừng / chạy lại mọi mục của từng Trang hoặc tất cả; cài đặt từng mục giữ nguyên.
 * Tiến trình (041): nhật ký từng việc tự động đã làm với khách (xong / bỏ qua + lý do / lỗi + lý do), tự tải lại khi có tin.
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { Loader2, Save } from 'lucide-react';
import clsx from 'clsx';
import api, { loiCua } from '../../lib/api';
import { useAuth } from '../../lib/auth';
import { BaoLoi } from '../HuyHieu';
import HopLoc from '../HopLoc';
import { gioNgayVN } from '../../lib/dinhDang';
import { kenhCua } from './kenh';

const MUC = [['tao_the', 'Lead khi có tên + SĐT'], ['tra_loi_tin_dau', 'Trả lời tin đầu'], ['giao_nguoi', 'Tự giao người'], ['bao_lead_moi', 'Báo lead mới'], ['tim_sdt', 'Tìm SĐT']];
const mucBat = (td, m) => (m === 'tao_the' ? td.tao_the === 'du_ten_sdt' : td[m] && typeof td[m] === 'object' ? Boolean(td[m].bat) : Boolean(td[m]));
const dangChay = (k) => k.tu_dong?.chay !== false;   // chưa có khoá "chay" = đang chạy

function CongTac({ bat, doi, khoa, nhan, ban }) {
  return (
    <button type="button" role="switch" aria-checked={bat} aria-label={nhan} aria-busy={ban || undefined} disabled={khoa} onClick={doi}
      className={clsx('cham-rong relative h-5 w-9 shrink-0 rounded-full transition-colors disabled:cursor-not-allowed disabled:opacity-60', bat ? 'bg-accent-600' : 'bg-slate-200')}>
      <span className={clsx('absolute top-0.5 size-4 rounded-full shadow transition-all', bat ? 'left-[18px] bg-white' : 'left-0.5 bg-slate-400')} />
    </button>
  );
}

/** Bảng chạy tự động: mỗi Trang một công tắc + các mục đang bật; bật / tắt tất cả. */
function ChayTuDong({ ds, xong }) {
  const [dang, setDang] = useState(null);   // id Trang đang đổi, 'bat_ca' / 'tat_ca'
  const [loi, setLoi] = useState('');
  async function dat(ids, chay, khoa) {
    setDang(khoa); setLoi('');
    try { await api.put('/ket-noi/chay-tu-dong', { ids, chay }); await xong(); } catch (e) { setLoi(loiCua(e)); }
    setDang(null);
  }
  const soChay = ds.filter(dangChay).length;
  return (
    <section className="the p-5">
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <h3 className="flex-1 font-semibold">Chạy tự động <span className="font-normal text-slate-500">{soChay}/{ds.length}</span></h3>
        <button onClick={() => dat(ds.map((k) => k.id), true, 'bat_ca')} disabled={Boolean(dang) || soChay === ds.length} className="nut nut-phu">
          {dang === 'bat_ca' && <Loader2 className="size-4 animate-spin" aria-hidden />}Bật tất cả</button>
        <button onClick={() => dat(ds.map((k) => k.id), false, 'tat_ca')} disabled={Boolean(dang) || soChay === 0} className="nut nut-phu">
          {dang === 'tat_ca' && <Loader2 className="size-4 animate-spin" aria-hidden />}Tắt tất cả</button>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      <ul className="divide-y divide-slate-100">
        {ds.map((k) => {
          const chay = dangChay(k);
          const KI = kenhCua(k.kenh).Icon;
          const muc = MUC.filter(([m]) => mucBat(k.tu_dong || {}, m));
          return (
            <li key={k.id} className="flex items-center gap-3 py-2.5">
              <KI className={clsx('size-4 shrink-0', chay ? 'text-accent-600' : 'text-slate-400')} aria-hidden />
              <span className="min-w-0 flex-1">
                <b className="block truncate text-[13px] font-semibold">{k.ten}</b>
                <span className="mt-1 flex flex-wrap gap-1">
                  {muc.length ? muc.map(([m, ten]) => (
                    <span key={m} className={clsx('rounded px-1.5 py-0.5 text-[11px]', chay ? 'bg-accent-50 text-accent-700' : 'bg-slate-100 text-slate-500 line-through')}>{ten}</span>
                  )) : <span className="rounded bg-slate-100 px-1.5 py-0.5 text-[11px] text-slate-500">Chưa bật mục nào</span>}
                </span>
              </span>
              <span className={clsx('shrink-0 text-xs font-semibold', chay ? 'text-[#065f46]' : 'text-slate-500')}>{chay ? 'Đang chạy' : 'Đã tắt'}</span>
              <CongTac bat={chay} doi={() => dat([k.id], !chay, k.id)} khoa={Boolean(dang)} ban={dang === k.id} nhan={`Chạy tự động — ${k.ten}`} />
            </li>
          );
        })}
      </ul>
    </section>
  );
}

const VIEC = { chay: 'Chạy tự động', tao_lead: 'Tạo lead', chuyen_lead: 'Chuyển lead', giao_nguoi: 'Tự giao người', tra_loi_tin_dau: 'Trả lời tin đầu',
  bao_lead: 'Báo lead mới', tim_sdt: 'Tìm SĐT', lay_ten: 'Lấy tên khách' };
const KET_QUA = { xong: ['Xong', 'bg-[#ecfdf5] text-[#065f46]'], bo_qua: ['Bỏ qua', 'bg-slate-100 text-slate-600'], loi: ['Lỗi', 'bg-[#fef2f2] text-[#991b1b]'] };

/** Tiến trình: việc tự động đã làm (mới → cũ), lọc theo Trang. Tải lại khi có tin (gom 2 giây) + 20 giây một lần. */
function TienTrinh({ congTyId, kenh, ds }) {
  const [loc, setLoc] = useState('');
  const [nk, setNk] = useState(null);
  const [loi, setLoi] = useState('');
  const lan = useRef(0);   // chỉ nhận phản hồi của lần tải mới nhất (đổi lọc nhanh không bị kết quả cũ đè)
  const tai = useCallback(() => {
    const so = ++lan.current;
    return api.get('/ket-noi/nhat-ky-tu-dong', { params: { cong_ty_id: congTyId, kenh, ket_noi_id: loc || undefined } })
      .then((r) => { if (so === lan.current) { setNk(r.data); setLoi(''); } })
      .catch((e) => { if (so === lan.current) { setNk((x) => x ?? []); setLoi(loiCua(e)); } });
  }, [congTyId, kenh, loc]);
  useEffect(() => {
    tai();
    const h = setInterval(() => { if (!document.hidden) tai(); }, 20000);
    let cho;
    const khiDoi = () => { clearTimeout(cho); cho = setTimeout(tai, 2000); };   // tin dồn dập → một lần tải
    window.addEventListener('hop-thu-doi', khiDoi);
    return () => { clearInterval(h); clearTimeout(cho); window.removeEventListener('hop-thu-doi', khiDoi); };
  }, [tai]);
  const hien = nk || [];
  const trangLoc = ds.find((k) => k.id === loc);
  return (
    <section className="the p-5">
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <h3 className="flex-1 font-semibold">Tiến trình</h3>
        <HopLoc khoa="tu-dong-tien-trinh" tieuDe="Lọc tiến trình" rong={300} onXoa={() => setLoc('')}
          chip={trangLoc ? [{ khoa: 'trang', nhan: trangLoc.ten, bo: () => setLoc('') }] : []}>
          <label className="block text-[13px]"><span className="nhan-truong">{kenhCua(kenh).donVi}</span>
            <select value={loc} onChange={(e) => setLoc(e.target.value)} className="o-nhap !h-9 text-[13px]">
              <option value="">Tất cả</option>
              {ds.map((k) => <option key={k.id} value={k.id}>{k.ten}</option>)}</select></label>
        </HopLoc>
      </div>
      <BaoLoi>{loi}</BaoLoi>
      {nk === null ? <div className="h-24 animate-pulse rounded-lg bg-slate-100" /> : !hien.length ? (
        <p className="py-6 text-center text-[13px] text-slate-500">Chưa có việc tự động nào.</p>
      ) : (
        <ol className="max-h-[480px] divide-y divide-slate-100 overflow-y-auto">
          {hien.map((x) => {
            const [nhanKq, mauKq] = KET_QUA[x.ket_qua] || [x.ket_qua, 'bg-slate-100 text-slate-600'];
            return (
              <li key={x.id} className="flex flex-wrap items-baseline gap-x-3 gap-y-1 py-2 text-[13px]">
                <span className="w-28 shrink-0 text-xs tabular-nums text-slate-500">{gioNgayVN(x.luc)}</span>
                <span className={clsx('shrink-0 rounded px-1.5 py-0.5 text-[11px] font-semibold', mauKq)}>{nhanKq}</span>
                <b className="shrink-0 font-semibold">{VIEC[x.viec] || x.viec}</b>
                <span className="min-w-0 flex-1 break-words text-slate-700">{x.chi_tiet}</span>
                <span className="w-full truncate text-xs text-slate-500 sm:w-auto sm:max-w-[40%]">{x.khach || '—'}{!loc && ` · ${x.trang}`}</span>
              </li>
            );
          })}
        </ol>
      )}
    </section>
  );
}

function MotKetNoi({ k, duocSua, dsVaiTro, xong }) {
  const td = k.tu_dong || {};
  const [f, setF] = useState({
    tra_loi: Boolean(td.tra_loi_tin_dau?.bat), noi_dung: td.tra_loi_tin_dau?.noi_dung || 'Cảm ơn anh/chị đã nhắn tin. Nhân viên sẽ phản hồi trong ít phút ạ.',
    giao: Boolean(td.giao_nguoi?.bat), vai_tro: td.giao_nguoi?.vai_tro || 'nhan_vien',
    bao: Boolean(td.bao_lead_moi), sdt: Boolean(td.tim_sdt), sdt_trang: (td.sdt_trang || []).join(', '), du: td.tao_the === 'du_ten_sdt',
  });
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const bat = (x) => (e) => setF({ ...f, [x]: e.target.checked });

  async function luu() {
    setDang(true); setLoi(''); setTb('');
    try {
      await api.put(`/ket-noi/${k.id}/tu-dong`, { tu_dong: {
        tra_loi_tin_dau: { bat: f.tra_loi, noi_dung: f.noi_dung.trim() }, giao_nguoi: { bat: f.giao, vai_tro: f.vai_tro },
        bao_lead_moi: f.bao, tim_sdt: f.sdt, tao_the: f.du ? 'du_ten_sdt' : 'luon', // đã tắt tìm SĐT: ô ẩn → giữ danh sách đã lưu, không gửi chữ đang ẩn
        sdt_trang: f.sdt ? f.sdt_trang.split(/[,;\n]/).map((x) => x.trim()).filter(Boolean) : (td.sdt_trang || []) } });
      setTb('Đã lưu tự động'); xong();
    } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }

  const dong = 'flex items-start gap-3 rounded-lg bg-slate-50 p-3 text-[13px]';
  const kc = kenhCua(k.kenh);
  return (
    <section className="the p-5">
      <h3 className="mb-3 flex items-center gap-2 font-semibold"><kc.Icon className="size-4 text-accent-600" aria-hidden />{k.ten}
        {!dangChay(k) && <span className="rounded bg-slate-100 px-1.5 py-0.5 text-[11px] font-semibold text-slate-500">Đã tắt</span>}</h3>
      <fieldset disabled={!duocSua || dang} className="space-y-2">
        <label className={dong}><input type="checkbox" checked={f.du} onChange={bat('du')} className="mt-0.5 size-4" />
          <span><b className="font-semibold">Chỉ tạo lead khi có tên + SĐT</b></span></label>
        <label className={dong}><input type="checkbox" checked={f.tra_loi} onChange={bat('tra_loi')} className="mt-0.5 size-4" />
          <span className="min-w-0 flex-1"><b className="font-semibold">Tự trả lời tin đầu</b>
            {f.tra_loi && <textarea rows={2} value={f.noi_dung} onChange={(e) => setF({ ...f, noi_dung: e.target.value })} maxLength={1000} aria-label="Nội dung trả lời tự động" className="o-nhap mt-2 !h-auto py-2" />}</span></label>
        <label className={dong}><input type="checkbox" checked={f.giao} onChange={bat('giao')} className="mt-0.5 size-4" />
          <span className="min-w-0 flex-1"><b className="font-semibold">Tự giao người phụ trách</b>
            {f.giao && <select value={f.vai_tro} onChange={(e) => setF({ ...f, vai_tro: e.target.value })} aria-label="Vai trò nhận lead" className="o-nhap mt-2 !h-9 text-[13px]">
              {dsVaiTro.map((v) => <option key={v.ma} value={v.ma}>{v.ten}</option>)}</select>}</span></label>
        <label className={dong}><input type="checkbox" checked={f.bao} onChange={bat('bao')} className="mt-0.5 size-4" />
          <span><b className="font-semibold">Báo lead mới</b></span></label>
        <label className={dong}><input type="checkbox" checked={f.sdt} onChange={bat('sdt')} className="mt-0.5 size-4" />
          <span><b className="font-semibold">Tìm SĐT trong tin nhắn</b></span></label>
        {f.sdt && <input value={f.sdt_trang} onChange={(e) => setF({ ...f, sdt_trang: e.target.value })} maxLength={400}
          placeholder="SĐT của Trang / shop, cách nhau dấu phẩy" aria-label="SĐT của Trang / shop (không lấy làm số khách)" className="o-nhap !h-9 text-[13px]" />}
      </fieldset>
      <div className="mt-3 space-y-2"><BaoLoi>{loi}</BaoLoi>{tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}</div>
      {duocSua && <div className="mt-3 flex justify-end"><button onClick={luu} disabled={dang} className="nut nut-chinh">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Save className="size-4" aria-hidden />}Lưu tự động</button></div>}
    </section>
  );
}

export default function TuDong({ congTyId, kenh, duocSua }) {
  const { dsVaiTro } = useAuth();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const tai = () => api.get('/ket-noi', { params: { cong_ty_id: congTyId } }).then((r) => setDs(r.data.filter((k) => k.kenh === kenh && k.trang_thai !== 'da_go')))
    .catch((e) => { setDs(false); setLoi(loiCua(e)); });
  useEffect(() => { tai(); }, [congTyId, kenh]); // eslint-disable-line react-hooks/exhaustive-deps

  if (!duocSua) return <p className="the p-6 text-[13px] text-slate-600">Cần quyền "Quản lý kết nối kênh" để xem và sửa tự động.</p>;
  return (
    <div className="space-y-4">
      <BaoLoi>{loi}</BaoLoi>
      {ds === null ? <div className="h-40 animate-pulse rounded-2xl bg-slate-100" /> : ds && (!ds.length
        ? <p className="the p-6 text-center text-[13px] text-slate-500">Chưa nối {kenhCua(kenh).donVi} nào. Nối ở mục "Cài đặt" trước.</p>
        : <>
          <ChayTuDong ds={ds} xong={tai} />
          <TienTrinh congTyId={congTyId} kenh={kenh} ds={ds} />
          <div className="grid gap-4 xl:grid-cols-2">{ds.map((k) => <MotKetNoi key={k.id} k={k} duocSua={duocSua} dsVaiTro={dsVaiTro} xong={tai} />)}</div>
        </>)}
    </div>
  );
}
