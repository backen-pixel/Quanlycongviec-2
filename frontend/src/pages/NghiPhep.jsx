import { useCallback, useEffect, useState } from 'react';
import clsx from 'clsx';
import { CalendarDays, Check, List, Loader2, Send, X } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { homNay, ngayVN } from '../lib/dinhDang';
import { LOAI_NGHI, TRANG_THAI_DON } from '../lib/thue';
import { demCong, useLichCongTy } from '../lib/lich';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';
import ChonKhoangNgay from '../components/nghiPhep/ChonKhoangNgay';
import LichNghi from '../components/nghiPhep/LichNghi';

const NUA = { sang: 'buổi sáng', chieu: 'buổi chiều' };

function GuiDon({ congTyId, xong, khoang, setKhoang, lich }) {
  const [f, setF] = useState({ loai: 'phep_nam', nua_ngay: '', ly_do: '' });
  const { tu, den } = khoang;
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const motNgay = tu === den;
  const doi = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const soCong = demCong(tu, den, motNgay && f.nua_ngay, lich.congNgay);
  async function gui(e) {
    e.preventDefault(); setDang(true); setLoi('');
    try { await api.post('/nghi-phep', { ...f, nua_ngay: motNgay ? f.nua_ngay : '', tu_ngay: tu, den_ngay: den, cong_ty_id: congTyId }); setF({ ...f, ly_do: '', nua_ngay: '' }); xong('Đã gửi đơn — chờ người quản lý duyệt'); }
    catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }
  return (
    <form onSubmit={gui} className="the space-y-4 p-5">
      <h2 className="font-semibold">Gửi đơn xin nghỉ</h2>
      <label className="block"><span className="nhan-truong">Loại nghỉ</span>
        <select value={f.loai} onChange={doi('loai')} className="o-nhap">{Object.entries(LOAI_NGHI).map(([k, l]) => <option key={k} value={k}>{l.ten}</option>)}</select>
        <span className="mt-1 block text-[11.5px] text-slate-500">{LOAI_NGHI[f.loai].moTa}</span></label>
      <ChonKhoangNgay tu={tu} den={den} onChange={setKhoang} le={lich.le} congNgay={lich.congNgay} napNam={lich.napNam} />
      <label className="block"><span className="nhan-truong">Thời lượng</span>
        <select value={motNgay ? f.nua_ngay : ''} onChange={doi('nua_ngay')} disabled={!motNgay} className="o-nhap disabled:bg-slate-50">
          <option value="">Cả ngày</option><option value="sang">Nửa ngày — sáng</option><option value="chieu">Nửa ngày — chiều</option></select></label>
      <label className="block"><span className="nhan-truong">Lý do</span>
        <textarea rows={3} value={f.ly_do} onChange={doi('ly_do')} maxLength={1000} className="o-nhap !h-auto py-2" placeholder="Không bắt buộc" /></label>
      <BaoLoi>{loi}</BaoLoi>
      <p className="rounded bg-slate-50 px-3 py-2 text-[13px]">Dự kiến trừ <b className="so">{soCong.toLocaleString('vi-VN')}</b> ngày công
        <span className="block text-[11.5px] text-slate-500">Đã bỏ ngày nghỉ tuần và ngày lễ; hệ thống đếm lại khi gửi.</span></p>
      <button disabled={dang || !soCong} className="nut nut-chinh w-full">{dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Gửi đơn</button>
    </form>
  );
}

export default function NghiPhep() {
  const { toi, congTy, coQuyen, laQuanTriHst } = useAuth();
  const toiId = toi.nhan_vien.id;
  const duyetDuoc = coQuyen('nghi_phep.duyet');
  const tuDuyet = laQuanTriHst(); // DB chỉ cho quản trị hệ sinh thái tự duyệt đơn của mình
  const [tab, setTab] = useState(duyetDuoc ? 'can_duyet' : 'cua_toi');
  const [ds, setDs] = useState(null);
  const [soDu, setSoDu] = useState(null);
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [che, setChe] = useState('lich');
  const [khoang, setKhoang] = useState({ tu: homNay(), den: homNay() });
  const lich = useLichCongTy(congTy?.id);

  const tai = useCallback(() => {
    if (!congTy) return;
    Promise.all([api.get('/nghi-phep', { params: { cong_ty_id: congTy.id } }), api.get('/nghi-phep/so-du', { params: { nhan_vien_id: toiId } })])
      .then(([a, b]) => { setDs(a.data); setSoDu(b.data); }).catch((e) => setLoi(loiCua(e)));
  }, [congTy, toiId]);
  useEffect(() => { tai(); }, [tai]);

  async function lam(duong, body, thongBao) {
    setLoi(''); setTb('');
    try { await api.post(duong, body); setTb(thongBao); tai(); } catch (e) { setLoi(loiCua(e)); }
  }
  const tuChoi = (d) => { const ly = window.prompt(`Lý do từ chối đơn của ${d.nhan_vien?.ho_ten}:`); if (ly !== null) lam(`/nghi-phep/${d.id}/duyet`, { dong_y: false, ghi_chu: ly }, 'Đã từ chối đơn'); };

  const hien = (ds || []).filter((d) => (tab === 'cua_toi' ? d.nhan_vien_id === toiId
    : tab === 'can_duyet' ? d.trang_thai === 'cho_duyet' && d.nhan_vien_id !== toiId : true));
  const soCho = (ds || []).filter((d) => d.trang_thai === 'cho_duyet' && d.nhan_vien_id !== toiId).length;
  const TAB = [['cua_toi', 'Đơn của tôi'], ...(duyetDuoc ? [['can_duyet', `Cần duyệt${soCho ? ` (${soCho})` : ''}`], ['tat_ca', 'Tất cả đơn']] : [])];

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['Chấm công & Lương', 'Nghỉ phép']} tieuDe="Nghỉ phép" moTa="Nhân viên tự gửi đơn; người quản lý duyệt. Đơn đã duyệt tự vào bảng lương." />
      <div className="mb-4 space-y-2"><BaoLoi>{loi}</BaoLoi>
        {tb && <p role="status" className="rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]">{tb}</p>}</div>

      {soDu && (
        <div className="mb-6 grid grid-cols-2 gap-3 md:grid-cols-4">
          {[['Phép năm ' + soDu.nam, soDu.quy], ['Đã nghỉ', soDu.da_dung], ['Đang chờ duyệt', soDu.cho_duyet], ['Còn lại', soDu.con]].map(([k, v], i) => (
            <div key={k} className={clsx('the p-4', i === 3 && 'bg-accent-50/50')}><div className="text-[12px] text-slate-500">{k}</div>
              <div className={clsx('so mt-1 text-2xl font-bold', i === 3 && 'text-accent-700')}>{Number(v)}<span className="ml-1 text-sm font-normal text-slate-500">ngày</span></div></div>
          ))}
        </div>
      )}

      <div className="grid gap-6 xl:grid-cols-[1fr_360px]">
        <div className="min-w-0 space-y-3">
        <div className="inline-flex rounded-lg border border-slate-200 bg-white p-0.5" role="tablist" aria-label="Cách xem">
          {[['lich', 'Lịch tháng', CalendarDays], ['danh_sach', 'Danh sách đơn', List]].map(([k, t, Icon]) => (
            <button key={k} role="tab" aria-selected={che === k} onClick={() => setChe(k)}
              className={clsx('flex items-center gap-1.5 rounded-md px-3 py-1.5 text-[13px] font-semibold', che === k ? 'bg-accent-600 text-white' : 'text-slate-600 hover:bg-slate-50')}>
              <Icon className="size-4" aria-hidden />{t}{k === 'danh_sach' && soCho > 0 && <span className="rounded-full bg-amber-400 px-1.5 text-[11px] text-white">{soCho}</span>}</button>))}
        </div>
        {che === 'lich' ? (ds ? <LichNghi congTyId={congTy.id} ds={ds} toiId={toiId} le={lich.le} congNgay={lich.congNgay} napNam={lich.napNam}
          onXinNghi={(n) => setKhoang({ tu: n, den: n })} /> : <div className="h-96 animate-pulse rounded-lg bg-slate-100" />) : (
        <section className="the min-w-0 overflow-hidden">
          <nav className="flex gap-5 border-b border-slate-200 px-5" aria-label="Lọc đơn">
            {TAB.map(([k, t]) => (
              <button key={k} onClick={() => setTab(k)} className={clsx('border-b-2 py-3 text-[13px] font-semibold', tab === k ? 'border-accent-600 text-accent-700' : 'border-transparent text-slate-600')}>{t}</button>
            ))}
          </nav>
          {!ds ? <div className="m-5 h-32 animate-pulse rounded bg-slate-100" /> : !hien.length ? <p className="p-8 text-center text-[13px] text-slate-500">Không có đơn nào.</p> : (
            <ul className="divide-y divide-slate-100">
              {hien.map((d) => {
                const [tt, mau] = TRANG_THAI_DON[d.trang_thai]; const cuaToi = d.nhan_vien_id === toiId;
                return (
                  <li key={d.id} className="flex flex-wrap items-start gap-3 px-5 py-4">
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-center gap-2">
                        {!cuaToi && <span className="font-semibold">{d.nhan_vien?.ho_ten}</span>}
                        <Nhan mau={LOAI_NGHI[d.loai].mau}>{LOAI_NGHI[d.loai].ten}</Nhan><Nhan mau={mau} tron>{tt}</Nhan>
                      </div>
                      <div className="so mt-1 text-[13px]">{ngayVN(d.tu_ngay)}{d.den_ngay !== d.tu_ngay && ` → ${ngayVN(d.den_ngay)}`}{d.nua_ngay && ` (${NUA[d.nua_ngay]})`}
                        <b className="ml-2">{Number(d.so_ngay)} ngày</b></div>
                      {d.ly_do && <div className="mt-1 text-[13px] text-slate-600">{d.ly_do}</div>}
                      {d.nguoi_duyet && <div className="mt-1 text-[12px] text-slate-500">{d.trang_thai === 'tu_choi' ? 'Từ chối' : 'Duyệt'} bởi {d.nguoi_duyet.ho_ten}{d.ghi_chu_duyet && ` · ${d.ghi_chu_duyet}`}</div>}
                    </div>
                    <div className="flex gap-2">
                      {(!cuaToi || tuDuyet) && duyetDuoc && d.trang_thai === 'cho_duyet' && <>
                        <button onClick={() => lam(`/nghi-phep/${d.id}/duyet`, { dong_y: true }, 'Đã duyệt đơn')} className="nut nut-chinh !h-8 !px-3"><Check className="size-4" aria-hidden />Duyệt</button>
                        <button onClick={() => tuChoi(d)} className="nut nut-phu !h-8 !px-3"><X className="size-4" aria-hidden />Từ chối</button></>}
                      {((cuaToi && (d.trang_thai === 'cho_duyet' || (d.trang_thai === 'da_duyet' && d.tu_ngay > homNay())))
                        || (!cuaToi && duyetDuoc && d.trang_thai === 'da_duyet')) && (
                        <button onClick={() => window.confirm('Huỷ đơn này?') && lam(`/nghi-phep/${d.id}/huy`, null, 'Đã huỷ đơn')} className="nut nut-phu !h-8 !px-3">Huỷ đơn</button>)}
                    </div>
                  </li>
                );
              })}
            </ul>
          )}
        </section>)}
        </div>
        <aside className="h-fit xl:sticky xl:top-20">{congTy && <GuiDon congTyId={congTy.id} xong={(t) => { setTb(t); tai(); }} khoang={khoang} setKhoang={setKhoang} lich={lich} />}</aside>
      </div>
    </div>
  );
}
