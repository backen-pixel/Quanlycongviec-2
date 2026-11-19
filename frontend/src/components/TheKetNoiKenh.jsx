/**
 * Kênh kết nối của module Marketing (030, docs/11): mỗi công ty tự nối Trang Facebook ("Kết nối bằng Facebook") hoặc Zalo OA ("Kết nối Zalo OA").
 * Người dùng: Quản lý công ty (quyền ket_noi_kenh.quan_ly) hoặc quản trị HST. Token không bao giờ hiện trên web.
 * tamId: id danh sách Trang / OA vừa lấy sau đăng nhập (?session=), maLoi: mã lỗi máy chủ đặt (?error=).
 */
import { useEffect, useState } from 'react';
import clsx from 'clsx';
import { CheckCircle2, CircleAlert, KeyRound, Loader2, RotateCcw, Stethoscope, Unplug } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { gioNgayVN } from '../lib/dinhDang';
import { BaoLoi, Nhan } from './HuyHieu';
import { kenhCua } from './mxh/kenh';

const TRANG_THAI = { tot: ['xanh', 'Đang nhận tin'], can_ket_noi_lai: ['vang', 'Cần kết nối lại'], da_go: ['xam', 'Đã gỡ'] };
// ?error= chỉ là mã do máy chủ đặt; chữ hiển thị nằm ở đây (không hiện chữ lạ từ URL)
const LOI_FB = {
  phien: 'Phiên kết nối không hợp lệ hoặc đã hết hạn — bấm "Kết nối bằng Facebook" lại.',
  trinh_duyet: 'Kết nối phải bắt đầu và kết thúc trên cùng trình duyệt — bấm "Kết nối bằng Facebook" lại.',
  huy: 'Đã huỷ đăng nhập Facebook hoặc chưa cho phép quyền.',
  khong_trang: 'Tài khoản Facebook này không quản lý Trang nào, hoặc chưa tick Trang khi cho phép.',
  facebook: 'Không lấy được danh sách Trang từ Facebook — thử lại sau.',
};
const LOI_ZL = {
  phien: 'Phiên kết nối không hợp lệ hoặc đã hết hạn — bấm "Kết nối Zalo OA" lại.',
  trinh_duyet: 'Kết nối phải bắt đầu và kết thúc trên cùng trình duyệt — bấm "Kết nối Zalo OA" lại.',
  huy: 'Đã huỷ hoặc chưa cho phép ứng dụng truy cập OA.',
  zalo: 'Không lấy được thông tin OA từ Zalo — thử lại sau.',
};
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const thongBaoXanh = 'rounded border border-[#a7f3d0] bg-[#ecfdf5] px-3 py-2 text-[13px] text-[#065f46]';

function KetQua({ kq, xong }) {
  return (
    <div className="space-y-3 rounded-lg border border-slate-200 p-4">
      <h3 className="font-semibold">Kết quả kết nối</h3>
      <ul className="space-y-1.5 text-[13px]">
        {kq.map((x) => <li key={x.id} className="flex flex-wrap items-center gap-2"><Nhan mau={x.ok ? 'xanh' : 'do'}>{x.ok ? 'Đã nối' : 'Chưa nối'}</Nhan>
          <b className="font-semibold">{x.ten || x.id}</b>{x.loi && <span className="text-slate-600">— {x.loi}</span>}</li>)}
      </ul>
      <div className="flex justify-end"><button onClick={xong} className="nut nut-chinh">Xong</button></div>
    </div>
  );
}

/** OA vừa cho phép trên Zalo: nhập OA Secret Key (để kiểm chữ ký webhook của OA) rồi nối. OA thuộc công ty khác thì DB chặn. */
function ChonOA({ tamId, moduleId, xong }) {
  const [d, setD] = useState(null);
  const [khoa, setKhoa] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [kq, setKq] = useState(null);
  useEffect(() => { api.get(`/ket-noi/facebook/tam/${tamId}`).then((r) => setD(r.data)).catch((e) => { setD(false); setLoi(loiCua(e)); }); }, [tamId]);
  const oa = d?.kenh === 'zalo' ? d.trang[0] : null;

  async function noi(e) {
    e.preventDefault();
    setDang(true); setLoi('');
    try { setKq((await api.post('/ket-noi/zalo/chon', { tam: tamId, module_id: moduleId, oa_secret: khoa.trim() })).data); } catch (err) { setLoi(loiCua(err)); }
    setDang(false);
  }

  if (kq) return <KetQua kq={kq} xong={xong} />;
  return (
    <form onSubmit={noi} className="space-y-3 rounded-lg border border-slate-200 p-4">
      <h3 className="font-semibold">Nối Zalo OA vào Marketing</h3>
      <BaoLoi>{loi}</BaoLoi>
      {d === null ? <div className="h-20 animate-pulse rounded-lg bg-slate-100" /> : oa && (
        <>
          <p className="flex flex-wrap items-center gap-2 text-[13px]"><b className="font-semibold">{oa.ten}</b><span className="text-xs text-slate-500">ID {oa.id}</span>
            {oa.da_noi === 'cong_ty_nay' && <Nhan mau="lam">Đã nối — nối lại để làm mới token</Nhan>}
            {oa.da_noi === 'cong_ty_khac' && <Nhan mau="vang">Đang nối với công ty khác</Nhan>}</p>
          <label className="block"><span className="nhan-truong">OA Secret Key *</span>
            <input required type="password" autoComplete="off" minLength={8} maxLength={200} value={khoa} onChange={(e) => setKhoa(e.target.value)} className="o-nhap" />
            </label>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={xong} className="nut nut-phu">Huỷ</button>
            <button disabled={dang || oa.da_noi === 'cong_ty_khac'} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Nối OA</button>
          </div>
        </>
      )}
    </form>
  );
}

/** Kiểm một Trang Facebook: token còn dùng được, đúng Trang, Trang đang gửi tin cho app nào (máy chủ hỏi Facebook). */
function KiemTrang({ k }) {
  const [kq, setKq] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  async function kiem() {
    setDang(true); setLoi(''); setKq(null);
    try { setKq((await api.get(`/ket-noi/${k.id}/kiem`)).data); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  const Dong = ({ ok, children }) => (
    <li className={clsx('flex items-start gap-1.5', ok === false ? 'text-[#991b1b]' : ok ? 'text-[#065f46]' : 'text-[#92400e]')}>
      {ok ? <CheckCircle2 className="mt-0.5 size-3.5 shrink-0" aria-hidden /> : <CircleAlert className="mt-0.5 size-3.5 shrink-0" aria-hidden />}<span>{children}</span></li>
  );
  return (
    <div className="space-y-2">
      <button onClick={kiem} disabled={dang} className="nut nut-phu !h-8 text-[12.5px]">
        {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Stethoscope className="size-4" aria-hidden />}Kiểm tra kết nối</button>
      <BaoLoi>{loi}</BaoLoi>
      {kq && (
        <ul className="space-y-1 rounded-lg bg-slate-50 px-3 py-2 text-xs">
          {!kq.tokenOk ? <Dong ok={false}>Token không dùng được: {kq.loi}</Dong> : <>
            <Dong ok={kq.dungTrang}>{kq.dungTrang ? `Token đúng Trang "${kq.ten}"` : `Token thuộc Trang khác ("${kq.ten}")`}</Dong>
            {kq.loiApp ? <Dong ok={false}>Không đọc được danh sách app: {kq.loiApp}</Dong>
              : !kq.ungDung.length ? <Dong ok={false}>Trang chưa đăng ký gửi tin cho app nào</Dong>
              : kq.ungDung.map((a) => (
                <Dong key={a.id} ok={kq.appQlcv2 ? a.id === String(kq.appQlcv2) : undefined}>
                  Gửi tin cho app "{a.ten || a.id}" (ID {a.id}){a.id === String(kq.appQlcv2) && ' — app QLCV2'}{a.truong.length > 0 && ` · ${a.truong.join(', ')}`}</Dong>))}
            {kq.daDangKyQlcv2 === null ? <Dong>Máy chủ chưa đặt FB_APP_ID nên chưa so được app nào là QLCV2</Dong>
              : !kq.daDangKyQlcv2 ? <Dong ok={false}>Trang chưa gửi tin về app QLCV2 — bấm "Kết nối bằng Facebook" để nối lại qua app QLCV2</Dong>
              : !kq.coTruongTin ? <Dong ok={false}>Đã đăng ký app QLCV2 nhưng thiếu trường messages</Dong>
              : <Dong ok>Kết nối đúng: tin của Trang gửi về QLCV2</Dong>}
          </>}
        </ul>
      )}
    </div>
  );
}

/** Cài đặt một Trang / OA (034): công ty sở hữu (chia lead chọn sẵn) + người phụ trách (lead mới giao ngay người này). */
function CaiDatTrang({ k, xong }) {
  const [lc, setLc] = useState(null);
  const [f, setF] = useState({ cong_ty_so_huu_id: k.cong_ty_so_huu_id || '', phu_trach_id: k.phu_trach_id || '', khu_vuc_id: k.khu_vuc_id || '' });
  const [loi, setLoi] = useState('');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  // người + khu vực theo công ty đang chọn
  useEffect(() => {
    let bo = false;
    api.get(`/ket-noi/${k.id}/lua-chon`, { params: { cong_ty_id: f.cong_ty_so_huu_id || undefined } })
      .then((r) => { if (!bo) setLc(r.data); }).catch((e) => { if (!bo) { setLc(false); setLoi(loiCua(e)); } });
    return () => { bo = true; };
  }, [k.id, f.cong_ty_so_huu_id]);
  const doi = (x) => (e) => { setF({ ...f, [x]: e.target.value }); setTb(''); };
  const doiCongTy = (e) => { setLc(null); setF({ cong_ty_so_huu_id: e.target.value, phu_trach_id: '', khu_vuc_id: '' }); setTb(''); };   // không cho chọn người của công ty cũ
  const daDoi = ['cong_ty_so_huu_id', 'phu_trach_id', 'khu_vuc_id'].some((x) => f[x] !== (k[x] || ''));
  async function luu() {
    setDang(true); setLoi(''); setTb('');
    try {
      await api.put(`/ket-noi/${k.id}/so-huu`, { cong_ty_so_huu_id: f.cong_ty_so_huu_id || null, phu_trach_id: f.phu_trach_id || null,
        khu_vuc_id: f.khu_vuc_id || null });
      setTb('Đã lưu'); await xong();
    } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }
  if (lc === null) return <div className="h-9 animate-pulse rounded-lg bg-slate-100" />;
  return (
    <div className="space-y-2 pt-1">
      <div className="flex flex-wrap items-end gap-2">
        <label className="min-w-[12rem] flex-1"><span className="nhan-truong">Công ty sở hữu</span>
          <select value={f.cong_ty_so_huu_id} onChange={doiCongTy} disabled={!lc} className="o-nhap !h-9 text-[13px]">
            <option value="">— Chưa chọn —</option>
            {lc && lc.cong_ty.map((c) => <option key={c.id} value={c.id}>{c.ten}</option>)}</select></label>
        <label className="min-w-[12rem] flex-1"><span className="nhan-truong">Người phụ trách</span>
          <select value={f.phu_trach_id} onChange={doi('phu_trach_id')} disabled={!lc} className="o-nhap !h-9 text-[13px]">
            <option value="">{f.cong_ty_so_huu_id ? '— Chưa giao —' : '— Tự giao —'}</option>
            {lc && lc.nguoi.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
        <label className="min-w-[10rem] flex-1"><span className="nhan-truong">Khu vực</span>
          <select value={f.khu_vuc_id} onChange={doi('khu_vuc_id')} disabled={!lc || !f.cong_ty_so_huu_id} className="o-nhap !h-9 text-[13px]">
            <option value="">— Không gắn —</option>
            {lc && (lc.khu_vuc || []).map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}</select></label>
        <button onClick={luu} disabled={dang || !daDoi} className="nut nut-chinh !h-9">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button>
      </div>
      {lc && !lc.nguoi.length && <p className="text-xs text-[#92400e]">{f.cong_ty_so_huu_id ? 'Công ty này chưa có nhân viên đang làm.' : 'Đơn vị nhận lead chưa có thành viên nào để chọn làm người phụ trách.'}</p>}      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className={thongBaoXanh}>{tb}</p>}
    </div>
  );
}

/** Danh sách Trang vừa lấy từ Facebook: tick để nối. Trang đã thuộc công ty khác thì khoá. */
function ChonTrang({ tamId, moduleId, xong }) {
  const [d, setD] = useState(null);
  const [chon, setChon] = useState([]);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const [kq, setKq] = useState(null);
  useEffect(() => {
    api.get(`/ket-noi/facebook/tam/${tamId}`).then((r) => {
      setD(r.data);
      setChon(r.data.trang.filter((t) => !t.da_noi).map((t) => t.id));
    }).catch((e) => { setD(false); setLoi(loiCua(e)); });
  }, [tamId]);

  async function noi() {
    setDang(true); setLoi('');
    try { setKq((await api.post('/ket-noi/facebook/chon', { tam: tamId, module_id: moduleId, trang: chon })).data); } catch (e) { setLoi(loiCua(e)); }
    setDang(false);
  }

  if (kq) return <KetQua kq={kq} xong={xong} />;
  return (
    <div className="space-y-3 rounded-lg border border-slate-200 p-4">
      <h3 className="font-semibold">Chọn Trang để nối vào Marketing</h3>
      <BaoLoi>{loi}</BaoLoi>
      {d === null ? <div className="h-20 animate-pulse rounded-lg bg-slate-100" /> : d && (
        <>
          <ul className="divide-y divide-slate-100">
            {d.trang.map((t) => (
              <li key={t.id}>
                <label className={clsx('flex items-center gap-3 py-2.5 text-[13px]', t.da_noi === 'cong_ty_khac' ? 'cursor-not-allowed opacity-60' : 'cursor-pointer')}>
                  <input type="checkbox" className="size-4" disabled={t.da_noi === 'cong_ty_khac'} checked={chon.includes(t.id)}
                    onChange={(e) => setChon(e.target.checked ? [...chon, t.id] : chon.filter((x) => x !== t.id))} />
                  <span className="min-w-0 flex-1"><span className="block truncate font-semibold">{t.ten}</span><span className="text-xs text-slate-500">ID {t.id}</span></span>
                  {t.da_noi === 'cong_ty_nay' && <Nhan mau="lam">Đã nối — chọn để làm mới token</Nhan>}
                  {t.da_noi === 'cong_ty_khac' && <Nhan mau="vang">Đang nối với công ty khác</Nhan>}
                </label>
              </li>
            ))}
          </ul>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={xong} className="nut nut-phu">Huỷ</button>
            <button onClick={noi} disabled={dang || !chon.length} className="nut nut-chinh">
              {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Nối {chon.length} Trang</button>
          </div>
        </>
      )}
    </div>
  );
}

export default function TheKetNoiKenh({ kenh = 'facebook', congTyId, moduleId, tamId, maLoi, xongTam }) {
  const kc = kenhCua(kenh);
  const bangLoi = kenh === 'zalo' ? LOI_ZL : LOI_FB;
  const [ds, setDs] = useState(null);           // null = đang tải, false = tải lỗi
  const [tinLoi, setTinLoi] = useState(null);
  const [loi, setLoi] = useState(maLoi ? bangLoi[maLoi] || bangLoi[kenh] : '');
  const [tb, setTb] = useState('');
  const [dang, setDang] = useState(false);
  const [hoiGo, setHoiGo] = useState(null);
  const [tay, setTay] = useState(false);        // form dán tay (dự phòng)
  const [f, setF] = useState({ tai_khoan: '', ten: '', token: '' });

  const tai = () => Promise.all([
    api.get('/ket-noi', { params: { cong_ty_id: congTyId } }),
    api.get('/ket-noi/loi', { params: { cong_ty_id: congTyId } }),
  ]).then(([k, l]) => { setDs(k.data.filter((x) => x.kenh === kenh)); setTinLoi(l.data); }).catch((e) => { setDs(false); setLoi(loiCua(e)); });
  useEffect(() => { tai(); }, [congTyId, kenh]); // eslint-disable-line react-hooks/exhaustive-deps

  async function lam(fn, thanhCong) {
    setDang(true); setLoi(''); setTb('');
    try { const r = await fn(); setTb(r?.data?.canh_bao || thanhCong); await tai(); return true; } catch (e) { setLoi(loiCua(e)); return false; } finally { setDang(false); }
  }
  async function batDau() {
    setDang(true); setLoi('');
    try { window.location.assign((await api.post(`/ket-noi/${kenh}/bat-dau`, { cong_ty_id: congTyId })).data.url); }
    catch (e) { setLoi(loiCua(e)); setDang(false); }
  }
  const luuTay = (e) => {
    e.preventDefault();
    lam(() => api.post('/ket-noi', { cong_ty_id: congTyId, kenh: 'facebook', tai_khoan: f.tai_khoan, ten: f.ten, module_id: moduleId, token: f.token.trim() }),
      'Đã nối Trang').then((ok) => ok && (setTay(false), setF({ tai_khoan: '', ten: '', token: '' })));
  };

  return (
    <div className="space-y-4">
      <BaoLoi>{loi}</BaoLoi>
      {tb && <p role="status" className={thongBaoXanh}>{tb}</p>}

      {tamId && UUID.test(tamId) && (kenh === 'zalo'
        ? <ChonOA tamId={tamId} moduleId={moduleId} xong={() => { xongTam(); tai(); }} />
        : <ChonTrang tamId={tamId} moduleId={moduleId} xong={() => { xongTam(); tai(); }} />)}

      {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : ds && (
        <>
          <ul className="divide-y divide-slate-100 rounded-lg border border-slate-200">
            {ds.map((k) => {
              const [mau, chu] = TRANG_THAI[k.trang_thai] || TRANG_THAI.tot;
              return (
                <li key={k.id} className="space-y-1.5 px-4 py-3 text-[13px]">
                  <div className="flex flex-wrap items-center gap-2">
                    <kc.Icon className="size-4 text-accent-600" aria-hidden />
                    <span className="min-w-0 flex-1"><b className="block truncate font-semibold">{k.ten}</b>
                      <span className="text-xs text-slate-500">ID {k.tai_khoan}{k.kiem_luc && ` · kiểm token ${gioNgayVN(k.kiem_luc)}`}</span></span>
                    <Nhan mau={mau}>{chu}</Nhan>
                    {k.trang_thai !== 'da_go' && (hoiGo === k.id ? (
                      <span className="flex gap-1.5">
                        <button onClick={() => setHoiGo(null)} className="nut nut-phu !h-9">Huỷ</button>
                        <button disabled={dang} onClick={() => lam(() => api.post(`/ket-noi/${k.id}/go`), `Đã gỡ "${k.ten}"`).then(() => setHoiGo(null))} className="nut nut-huy !h-9">Gỡ {kc.donVi}</button>
                      </span>
                    ) : <button onClick={() => setHoiGo(k.id)} className="nut nut-phu !h-9" aria-label={`Gỡ ${k.ten}`}><Unplug className="size-4" aria-hidden /><span className="max-sm:sr-only">Gỡ</span></button>)}
                  </div>
                  {k.trang_thai === 'can_ket_noi_lai' && <p className="text-[13px] text-[#92400e]">{k.loi_token || 'Token không còn dùng được'} — bấm "{kc.nut}" để làm mới.</p>}
                  {k.trang_thai !== 'da_go' && k.quyen?.length > 0 && !k.quyen.includes('pages_messaging') && (
                    <p className="text-xs text-[#92400e]">Thiếu quyền nhắn tin (pages_messaging)</p>
                  )}
                  {hoiGo === k.id && <p className="text-xs text-slate-600">Ngừng nhận tin từ {kc.donVi} này và xoá token. Khách, thẻ và hội thoại cũ vẫn giữ.</p>}
                  {k.trang_thai !== 'da_go' && kenh === 'facebook' && <KiemTrang k={k} />}
                  {k.trang_thai !== 'da_go' && <CaiDatTrang k={k} xong={tai} />}
                </li>
              );
            })}
            {!ds.length && <li className="px-4 py-6 text-center text-[13px] text-slate-500">{kenh === 'zalo' ? 'Chưa nối OA nào. Bấm "Kết nối Zalo OA", đăng nhập bằng tài khoản quản trị OA, cho phép rồi nhập OA Secret Key.'
                : 'Chưa nối Trang nào. Bấm "Kết nối bằng Facebook", đăng nhập bằng tài khoản quản trị Trang rồi chọn Trang.'}</li>}
          </ul>

          {tinLoi?.so > 0 && (
            <div role="alert" className="flex flex-wrap items-center gap-2 rounded border border-[#fde68a] bg-[#fffbeb] px-3 py-2 text-[13px] text-[#92400e]">
              <span className="min-w-0 flex-1">{tinLoi.so} tin chưa vào được hệ thống (lần cuối {gioNgayVN(tinLoi.luc)}): {tinLoi.loi_cuoi}</span>
              <button onClick={() => lam(() => api.post('/ket-noi/chay-lai', { cong_ty_id: congTyId }), 'Đã đưa tin lỗi vào xử lý lại')} disabled={dang} className="nut nut-phu !h-9">
                <RotateCcw className="size-4" aria-hidden />Chạy lại</button>
            </div>
          )}

          <div className="flex flex-wrap items-center gap-2">
            <button onClick={batDau} disabled={dang} className="nut nut-chinh">
              {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <kc.Icon className="size-4" aria-hidden />}{kc.nut}</button>
            {kenh === 'facebook' && <button onClick={() => setTay(!tay)} className="nut nut-phu"><KeyRound className="size-4" aria-hidden />Nhập tay ID + token</button>}
          </div>

          {tay && kenh === 'facebook' && (
            <form onSubmit={luuTay} className="space-y-3 rounded-lg border border-slate-200 p-4">
              <label className="block"><span className="nhan-truong">Tên Trang *</span>
                <input required maxLength={200} value={f.ten} onChange={(e) => setF({ ...f, ten: e.target.value })} className="o-nhap" /></label>
              <label className="block"><span className="nhan-truong">ID Trang *</span>
                <input required inputMode="numeric" pattern="[0-9]{5,30}" value={f.tai_khoan} onChange={(e) => setF({ ...f, tai_khoan: e.target.value })} className="o-nhap so" /></label>
              <label className="block"><span className="nhan-truong">Page access token *</span>
                <input required type="password" autoComplete="off" minLength={20} maxLength={2000} value={f.token} onChange={(e) => setF({ ...f, token: e.target.value })} className="o-nhap" /></label>
              <div className="flex justify-end gap-2">
                <button type="button" onClick={() => setTay(false)} className="nut nut-phu">Huỷ</button>
                <button disabled={dang} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Nối Trang</button>
              </div>
            </form>
          )}
        </>
      )}
    </div>
  );
}
