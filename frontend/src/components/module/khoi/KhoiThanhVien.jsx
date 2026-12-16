/**
 * Khối Thành viên của thẻ (249, như QLCV1 LeadMembersTab): người phụ trách + thành viên kèm vai Chịu trách nhiệm / Tham gia / Giám sát / Xem.
 * Đổi vai, bỏ người (hỏi trước), tìm khi đông; "Thêm thành viên": lọc phòng ban / khu vực, tìm tên (không dấu), tích nhiều người, quyền mặc định,
 * hàng chờ chỉnh vai từng người rồi thêm một lượt. Người trong công ty của thẻ; 282: quản trị hệ sinh thái thêm được người công ty khác
 * vào thẻ CRM / Sản xuất (lọc theo Công ty) — người ngoài có quyền theo vai: Xem / Giám sát = xem, Tham gia / Chịu trách nhiệm = sửa.
 */
import { useEffect, useMemo, useState } from 'react';
import clsx from 'clsx';
import { Crown, Eye, Loader2, Search, Shield, Trash2, UserPlus, Users, X } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { chuCaiDau } from '../../../lib/dinhDang';
import { BaoLoi, ChuCai, HopThoai, Nhan } from '../../HuyHieu';
import { TIEU_DE_KHOI } from '../Khoi';

// mã lưu trong ban_ghi_nguoi.vai → nhãn, biểu tượng, màu ('theo_doi' = người tạo tự theo dõi, hiện là "Xem")
export const VAI = {
  chiu_trach_nhiem: ['Chịu trách nhiệm', Crown, 'bg-rose-50 text-rose-700'],
  tham_gia: ['Tham gia', Users, 'bg-accent-50 text-accent-700'],
  giam_sat: ['Giám sát', Shield, 'bg-amber-50 text-amber-800'],
  theo_doi: ['Xem', Eye, 'bg-slate-100 text-slate-600'],
};
const boDau = (s) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/gi, 'd').toLowerCase().trim();

function ChonVai({ value, onChange, nhan, nho }) {
  return (
    <select value={value} onChange={(e) => onChange(e.target.value)} aria-label={nhan}
      className={clsx('rounded-lg border border-slate-200 bg-white font-medium text-slate-700 focus:border-accent-600 focus:outline-none', nho ? 'h-8 px-1.5 text-[12px]' : 'h-9 px-2 text-[13px]')}>
      {Object.entries(VAI).map(([k, [t]]) => <option key={k} value={k}>{t}</option>)}
    </select>
  );
}

export default function KhoiThanhVien({ the, module, duocSua, goi, dang }) {
  const [tim, setTim] = useState('');
  const [hopThem, setHopThem] = useState(false);
  const [hoiBo, setHoiBo] = useState(null);
  const ds = the.nguoi || [];
  const q = boDau(tim);
  const hien = q ? ds.filter((n) => boDau(n.ho_ten).includes(q)) : ds;
  const dem = Object.fromEntries(Object.keys(VAI).map((k) => [k, ds.filter((n) => n.vai === k).length]));
  const luu = (body) => goi(() => api.put(`/ban-ghi/${the.id}/thanh-vien`, body));

  return (
    <div className="the p-5">
      <div className="mb-3 flex flex-wrap items-center gap-2">
        <h3 className={clsx(TIEU_DE_KHOI, 'flex-1')}><Users aria-hidden />Thành viên <span className="so text-xs font-medium text-slate-400">{ds.length + (the.phu_trach_id ? 1 : 0)}</span></h3>
        {duocSua && <button type="button" onClick={() => setHopThem(true)} className="nut nut-chinh !h-9"><UserPlus className="size-4" aria-hidden />Thêm thành viên</button>}
      </div>
      {ds.length > 0 && (
        <div className="mb-3 flex flex-wrap items-center gap-1.5 text-[11.5px]" aria-label="Số thành viên theo vai">
          {Object.entries(VAI).filter(([k]) => dem[k]).map(([k, [t, Icon, mau]]) => (
            <span key={k} className={clsx('inline-flex items-center gap-1 rounded-full px-2 py-0.5 font-semibold', mau)}><Icon className="size-3" aria-hidden />{t} {dem[k]}</span>))}
        </div>)}
      {ds.length > 5 && (
        <label className="relative mb-2 block">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm thành viên…" aria-label="Tìm thành viên" className="o-nhap !h-9 pl-9 text-[13px]" /></label>)}
      <ul className="divide-y divide-slate-100">
        {the.phu_trach_id && !q && (
          <li className="flex items-center gap-2.5 py-2.5 text-sm">
            <ChuCai chu={chuCaiDau(the.phu_trach)} co="ti" /><span className="min-w-0 flex-1 truncate font-semibold">{the.phu_trach}</span>
            <Nhan mau="lam">Phụ trách</Nhan></li>)}
        {hien.map((n) => {
          const [t, Icon, mau] = VAI[n.vai] || VAI.tham_gia;
          return (
            <li key={n.id} className="flex items-center gap-2.5 py-2.5 text-sm">
              <ChuCai chu={chuCaiDau(n.ho_ten)} co="ti" /><span className="min-w-0 flex-1 truncate">{n.ho_ten}</span>
              {duocSua
                ? <ChonVai nho value={n.vai} nhan={`Vai của ${n.ho_ten}`} onChange={(vai) => luu({ them: [{ nhan_vien_id: n.id, vai }] })} />
                : <span className={clsx('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[11.5px] font-semibold', mau)}><Icon className="size-3" aria-hidden />{t}</span>}
              {duocSua && <button type="button" onClick={() => setHoiBo(n)} disabled={dang} className="rounded-lg p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600"
                aria-label={`Bỏ ${n.ho_ten} khỏi thẻ`} title="Bỏ khỏi thẻ"><Trash2 className="size-4" /></button>}
            </li>);
        })}
        {!the.phu_trach_id && !ds.length && <li className="py-6 text-center text-[13px] text-slate-500">Thẻ chưa có ai. Giao người phụ trách ở mục Thông tin{duocSua && ' hoặc bấm "Thêm thành viên"'}.</li>}
        {q && !hien.length && <li className="py-4 text-center text-[13px] text-slate-500">Không có thành viên nào khớp "{tim.trim()}".</li>}
      </ul>
      <p className="mt-3 text-xs text-slate-500">Thành viên xem được thẻ (theo phạm vi quyền), nhận thông báo khi được nhắc tên. @Tất cả gồm phụ trách, Chịu trách nhiệm, Tham gia, Giám sát.
        Người được giao việc tự vào danh sách (vai Tham gia, không hạ người đang Chịu trách nhiệm / Giám sát).</p>
      {hoiBo && (
        <HopThoai tieuDe="Bỏ khỏi thẻ?" moTa={hoiBo.ho_ten} dong={() => setHoiBo(null)}
          chan={<><button onClick={() => setHoiBo(null)} className="nut nut-phu">Huỷ</button>
            <button onClick={() => { const n = hoiBo; setHoiBo(null); luu({ bo: [n.id] }); }} className="nut nut-huy"><Trash2 className="size-4" aria-hidden />Bỏ khỏi thẻ</button></>}>
          <p className="text-[13px] text-slate-600">Người này không còn trong danh sách thành viên. Nếu họ đang được giao việc của thẻ thì lần lưu việc sau sẽ tự thêm lại.</p>
        </HopThoai>)}
      {hopThem && <HopThemThanhVien the={the} module={module} dong={() => setHopThem(false)} luu={async (them) => { if (await luu({ them })) setHopThem(false); }} dang={dang} />}
    </div>
  );
}

/** Hộp Thêm thành viên: lọc → tích nhiều người → quyền mặc định → hàng chờ chỉnh vai từng người → thêm một lượt. */
function HopThemThanhVien({ the, module, dong, luu, dang }) {
  const { toi, laQuanTriHst } = useAuth();
  const [nguoi, setNguoi] = useState(null);
  const [loi, setLoi] = useState('');
  // 282: quản trị HST + thẻ CRM / Sản xuất → chọn người cả hệ sinh thái (mặc định công ty của thẻ); còn lại chỉ công ty của thẻ
  const hst = (toi?.cong_ty || []).find((c) => c.id === the.cong_ty_id)?.he_sinh_thai_id;
  const cheo = !!hst && laQuanTriHst(hst) && ['crm', 'san_xuat'].includes(module?.ma);
  const dsCt = cheo ? toi.cong_ty.filter((c) => c.he_sinh_thai_id === hst && c.loai !== 'chung') : [];
  const [ct, setCt] = useState(the.cong_ty_id);
  const [pb, setPb] = useState('');
  const [kv, setKv] = useState('');
  const [tim, setTim] = useState('');
  const [chon, setChon] = useState(() => new Set());
  const [vaiMacDinh, setVaiMacDinh] = useState('tham_gia');
  const [cho, setCho] = useState([]);   // [{ id, ho_ten, vai }]
  useEffect(() => {
    api.get('/ban-ghi/nguoi', { params: cheo ? { he_sinh_thai_id: hst } : { cong_ty_id: the.cong_ty_id } })
      .then((r) => setNguoi(r.data)).catch((e) => { setNguoi([]); setLoi(loiCua(e)); });
  }, [the.cong_ty_id, cheo, hst]);
  const tenCt = useMemo(() => Object.fromEntries(dsCt.map((c) => [c.id, c.ten])), [dsCt]);
  const theoCt = useMemo(() => (nguoi || []).filter((n) => !ct || n.cong_ty_id === ct || !n.cong_ty_id)
    .filter((n, i, a) => a.findIndex((m) => m.id === n.id) === i), [nguoi, ct]);   // một người làm nhiều công ty: hiện một lần
  const daCo = useMemo(() => new Set([the.phu_trach_id, ...(the.nguoi || []).map((n) => n.id), ...cho.map((c) => c.id)].filter(Boolean)), [the, cho]);
  const dsPb = useMemo(() => [...new Map(theoCt.filter((n) => n.phong_ban_id).map((n) => [n.phong_ban_id, n.phong_ban])).entries()], [theoCt]);
  const dsKv = useMemo(() => [...new Map(theoCt.filter((n) => n.khu_vuc_id).map((n) => [n.khu_vuc_id, n.khu_vuc])).entries()], [theoCt]);
  const q = boDau(tim);
  const chonDuoc = theoCt.filter((n) => !daCo.has(n.id) && (!pb || n.phong_ban_id === pb) && (!kv || n.khu_vuc_id === kv)
    && (!q || [n.ho_ten, n.ma_nv, n.chuc_danh].some((s) => boDau(s).includes(q))));
  const doiChon = (id) => setChon((s) => { const x = new Set(s); if (x.has(id)) x.delete(id); else x.add(id); return x; });
  const vaoCho = () => {
    setCho((c) => [...c, ...chonDuoc.filter((n) => chon.has(n.id)).map((n) => ({ id: n.id, ho_ten: n.ho_ten, vai: vaiMacDinh }))]);
    setChon(new Set());
  };
  return (
    <HopThoai tieuDe="Thêm thành viên" rong="max-w-2xl" dong={dong}
      moTa={cheo ? 'Quản trị hệ sinh thái: chọn được người công ty khác. Người ngoài: Xem / Giám sát chỉ xem, Tham gia / Chịu trách nhiệm làm việc, tải tệp, sửa thông tin thẻ này — không nhắn khách, không sửa khách, không bàn giao. Chỉ quản trị hệ sinh thái đổi vai của họ.'
        : 'Chọn nhân viên của công ty sở hữu thẻ, gán vai rồi thêm một lượt. Người mới được báo.'}
      chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
        <button onClick={() => luu(cho.map((c) => ({ nhan_vien_id: c.id, vai: c.vai })))} disabled={!cho.length || dang} className="nut nut-chinh">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Thêm {cho.length || ''} thành viên</button></>}>
      <BaoLoi>{loi}</BaoLoi>
      <div className={clsx('grid gap-2', cheo ? 'sm:grid-cols-4' : 'sm:grid-cols-3')}>
        {cheo && <label className="block"><span className="nhan-truong">Công ty</span>
          <select value={ct} onChange={(e) => { setCt(e.target.value); setPb(''); setKv(''); }} className="o-nhap !h-9 text-[13px]" aria-label="Công ty">
            <option value="">Cả hệ sinh thái</option>
            {dsCt.map((c) => <option key={c.id} value={c.id}>{c.ten}{c.id === the.cong_ty_id ? ' (của thẻ)' : ''}</option>)}</select></label>}
        <label className="block"><span className="nhan-truong">Phòng ban</span>
          <select value={pb} onChange={(e) => setPb(e.target.value)} className="o-nhap !h-9 text-[13px]">
            <option value="">Tất cả</option>{dsPb.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">Khu vực</span>
          <select value={kv} onChange={(e) => setKv(e.target.value)} className="o-nhap !h-9 text-[13px]">
            <option value="">Tất cả</option>{dsKv.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">Quyền mặc định</span>
          <ChonVai value={vaiMacDinh} onChange={setVaiMacDinh} nhan="Quyền mặc định" /></label>
      </div>
      <div className="mt-2 flex flex-wrap items-center gap-2">
        <label className="relative min-w-[200px] flex-1">
          <Search className="pointer-events-none absolute left-3 top-1/2 size-4 -translate-y-1/2 text-slate-400" aria-hidden />
          <input value={tim} onChange={(e) => setTim(e.target.value)} placeholder="Tìm tên, mã NV, chức danh…" aria-label="Tìm nhân viên" className="o-nhap !h-9 pl-9 text-[13px]" /></label>
        <span className="so text-[12px] text-slate-500">{chonDuoc.length} NV{chon.size > 0 && ` · đã chọn ${chon.size}`}</span>
        <button type="button" onClick={() => setChon(new Set(chonDuoc.map((n) => n.id)))} disabled={!chonDuoc.length} className="nut nut-phu !h-8 !px-2.5 text-[12px]">Chọn tất cả</button>
        <button type="button" onClick={() => setChon(new Set())} disabled={!chon.size} className="nut nut-phu !h-8 !px-2.5 text-[12px]">Bỏ chọn</button>
      </div>
      <ul className="mt-2 max-h-60 divide-y divide-slate-100 overflow-y-auto rounded-xl border border-slate-200" aria-label="Nhân viên chọn được">
        {nguoi === null && <li className="py-6 text-center"><Loader2 className="mx-auto size-5 animate-spin text-slate-400" aria-hidden /></li>}
        {nguoi && !chonDuoc.length && <li className="py-6 text-center text-[13px] text-slate-500">{q || pb || kv ? 'Không có nhân viên nào theo bộ lọc.' : 'Mọi nhân viên đã là thành viên hoặc đang chờ thêm.'}</li>}
        {chonDuoc.map((n) => (
          <li key={n.id}><label className={clsx('flex cursor-pointer items-center gap-2.5 px-3 py-2 hover:bg-slate-50', chon.has(n.id) && 'bg-accent-50/50')}>
            <input type="checkbox" checked={chon.has(n.id)} onChange={() => doiChon(n.id)} className="size-4 accent-accent-600" />
            <ChuCai chu={chuCaiDau(n.ho_ten)} co="ti" />
            <span className="min-w-0 flex-1"><span className="block truncate text-[13.5px] font-semibold text-slate-800">{n.ho_ten}</span>
              <span className="block truncate text-[11.5px] text-slate-500">{[cheo && n.cong_ty_id !== the.cong_ty_id && tenCt[n.cong_ty_id], n.ma_nv, n.chuc_danh, n.phong_ban, n.khu_vuc].filter(Boolean).join(' · ')}</span></span>
          </label></li>))}
      </ul>
      <button type="button" onClick={vaoCho} disabled={!chon.size} className="nut nut-phu mt-2 w-full justify-center">
        <UserPlus className="size-4" aria-hidden />Đưa {chon.size || ''} người vào danh sách chờ</button>
      {cho.length > 0 && (
        <div className="mt-3 rounded-xl border border-accent-600/20 bg-accent-50/40 p-2.5">
          <p className="mb-1.5 text-[12px] font-semibold text-accent-700">Sẽ thêm {cho.length} người — chỉnh vai từng người nếu cần:</p>
          <ul className="space-y-1.5">
            {cho.map((c) => (
              <li key={c.id} className="flex items-center gap-2 rounded-lg bg-white px-2 py-1.5">
                <ChuCai chu={chuCaiDau(c.ho_ten)} co="ti" /><span className="min-w-0 flex-1 truncate text-[13px]">{c.ho_ten}</span>
                <ChonVai nho value={c.vai} nhan={`Vai của ${c.ho_ten}`} onChange={(vai) => setCho((x) => x.map((y) => (y.id === c.id ? { ...y, vai } : y)))} />
                <button type="button" onClick={() => setCho((x) => x.filter((y) => y.id !== c.id))} className="rounded-lg p-1.5 text-slate-500 hover:bg-rose-50 hover:text-rose-600"
                  aria-label={`Bỏ ${c.ho_ten} khỏi danh sách chờ`}><X className="size-4" /></button>
              </li>))}
          </ul>
        </div>)}
    </HopThoai>
  );
}
