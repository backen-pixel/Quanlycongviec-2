/** Khối "Việc giao chéo" (170) trên chi tiết thẻ (deal CRM, thẻ Sản xuất…): giao việc sang module Không gian chung, gắn với thẻ này.
 *  Hiện khi công ty dùng Không gian chung và (đã có việc giao chéo hoặc mình được tạo). Quyền thật do tao_viec_giao_cheo kiểm.
 *  230: ma="su_kien" → cùng khối thành "Lịch hẹn": tạo thẻ module Sự kiện từ thẻ này (tao_su_kien_tu_the), gợi ý sẵn tiêu đề
 *  "tên thẻ – tên khách" và địa điểm = địa chỉ khách; mỗi sự kiện hiện thêm loại / giờ / địa điểm. */
import { useEffect, useState, useRef } from 'react';
import clsx from 'clsx';
import { Link } from 'react-router-dom';
import { ArrowLeftRight, CalendarPlus, Loader2, Plus } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { useAuth } from '../../../lib/auth';
import { ngayVN } from '../../../lib/dinhDang';
import { useModules } from '../../../lib/module';
import ONgay from '../../ONgay';
import { BaoLoi } from '../../HuyHieu';
import { OTruong, useTruong } from '../KhoiTruong';

const tieuDe = 'flex items-center gap-2 text-[17px] font-semibold text-slate-900 [&>svg]:size-[18px] [&>svg]:shrink-0 [&>svg]:text-slate-500';
const F0 = { tieu_de: '', phu_trach_id: '', han_chot: '', truong: {} };
// chữ, route và trường của form theo module đích; mặc định (khong_gian_chung) y như 170
const KIEU = {
  khong_gian_chung: { Icon: ArrowLeftRight, ten: 'Việc giao chéo', nut: 'Giao việc', duong: 'giao-cheo', nhanTen: 'Việc cần làm', nhanNguoi: 'Giao cho', nhanNgay: 'Hạn / lịch hẹn',
    locTruong: (f) => f.kieu === 'chon_mot' || f.bat_buoc,   // Loại lỗi + trường bắt buộc
    trong: (m) => `Chưa giao việc nào sang ${m.ten}.` },
  su_kien: { Icon: CalendarPlus, ten: 'Lịch hẹn', nut: 'Tạo lịch hẹn', duong: 'su-kien', nhanTen: 'Tiêu đề', nhanNguoi: 'Người phụ trách', nhanNgay: 'Ngày', canNgay: true, goiY: true,
    locTruong: () => true,   // loại sự kiện, giờ, địa điểm (170) + trường quản trị tự thêm
    trong: () => 'Chưa có lịch hẹn nào. Bấm Tạo lịch hẹn để đặt lịch khảo sát, lắp đặt, gặp khách.' },
};
const hienTruong = (t) => `${t.ten}: ${t.kieu === 'ngay' ? ngayVN(t.gia_tri) : [].concat(t.gia_tri).join(', ')}`;

function Form({ the, kgc, cau, dau, nguoiDs, xong, huy }) {
  const { toi } = useAuth();   // ô người để trống = "— Tôi —" → gửi id của mình (trước gửi null → lịch hẹn / việc không có người phụ trách)
  const truong = useTruong(kgc.id).filter(cau.locTruong);
  const [f, setF] = useState({ ...F0, tieu_de: dau.tieu_de || '' });
  // ô chưa đụng tới thì lấy gợi ý (địa điểm = địa chỉ khách); đã xoá trắng thì thôi
  const giaTri = (x) => (x.id in f.truong ? f.truong[x.id] : dau.dia_diem && x.kieu === 'chu' && /địa điểm/i.test(x.ten) ? dau.dia_diem : undefined);
  const [dang, setDang] = useState(false);
  const [loi, setLoi] = useState('');
  const gui = async (e) => {
    e.preventDefault();
    setDang(true); setLoi('');
    try {
      await api.post(`/hanh-trinh/${the.id}/${cau.duong}`, { tieu_de: f.tieu_de, phu_trach_id: f.phu_trach_id || toi?.nhan_vien?.id || null, han_chot: f.han_chot || null,
        truong: Object.fromEntries(truong.map((x) => [x.id, giaTri(x)]).filter(([, v]) => v != null)) });
      setF(F0); xong();
    } catch (er) { setLoi(loiCua(er)); } finally { setDang(false); }
  };
  return (
    <form onSubmit={gui} className="mt-3 space-y-2 rounded-lg bg-slate-50 p-3">
      <BaoLoi>{loi}</BaoLoi>
      <label className="block"><span className="nhan-truong">{cau.nhanTen} *</span>
        <input value={f.tieu_de} onChange={(e) => setF({ ...f, tieu_de: e.target.value })} maxLength={300} required className="o-nhap !h-9 text-[13px]" /></label>
      <div className="grid gap-2 sm:grid-cols-2">
        <label className="block"><span className="nhan-truong">{cau.nhanNguoi}</span>
          <select value={f.phu_trach_id} onChange={(e) => setF({ ...f, phu_trach_id: e.target.value })} className="o-nhap !h-9 text-[13px]">
            <option value="">— Tôi —</option>
            {nguoiDs.map((n) => <option key={n.id} value={n.id}>{n.ho_ten}</option>)}</select></label>
        <label className="block"><span className="nhan-truong">{cau.nhanNgay}{cau.canNgay && ' *'}</span>
          <ONgay value={f.han_chot} required={cau.canNgay} onChange={(e) => setF({ ...f, han_chot: e.target.value })} className="o-nhap !h-9 text-[13px]" /></label>
        {truong.map((x) => (
          // div chứ không label: trường chọn nhiều là nhóm nút, label sẽ bấm hộ nút đầu; OTruong tự có aria-label
          <div key={x.id} className={clsx(x.kieu === 'chon_nhieu' && 'sm:col-span-2')}><span className="nhan-truong">{x.ten}{x.bat_buoc && ' *'}</span>
            <OTruong f={x} value={giaTri(x)} nho onDoi={(v) => setF((y) => ({ ...y, truong: { ...y.truong, [x.id]: v } }))} /></div>))}
      </div>
      <div className="flex justify-end gap-2">
        <button type="button" onClick={huy} className="nut nut-phu !h-9">Thôi</button>
        <button disabled={dang || !f.tieu_de.trim() || (cau.canNgay && !f.han_chot)} className="nut nut-chinh !h-9">
          {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Plus className="size-4" aria-hidden />}{cau.nut}</button>
      </div>
    </form>
  );
}

export default function KhoiGiaoCheo({ the, module, nguoiDs, xong, ma = 'khong_gian_chung', lanMo = 0 }) {
  const { coQuyen } = useAuth();
  const cau = KIEU[ma];
  const kgc = useModules(the.cong_ty_id)?.find((m) => m.ma === ma);
  const [mo, setMo] = useState(null);   // null = đóng; mở = gợi ý sẵn cho form { tieu_de, dia_diem }
  const ds = (the.lien_ket || []).filter((x) => x.chieu === 'di' && x.module_ma === ma);
  const taoDuoc = coQuyen(`${ma}.tao`, the.cong_ty_id);
  // 230: trường của từng sự kiện (loại, giờ, địa điểm) — lien_ket của chi tiết thẻ không có
  const [them, setThem] = useState({});
  const khoaDs = ds.map((x) => x.id).join();
  useEffect(() => {
    if (!cau.goiY || !khoaDs) return;
    api.get(`/hanh-trinh/${the.id}/su-kien`).then((r) => setThem(Object.fromEntries(r.data.map((x) => [x.id, x.truong])))).catch(() => {});
  }, [cau, the.id, khoaDs]);
  const moForm = async () => {
    const k = cau.goiY && module.chuc_nang?.doi_tac ? await api.get(`/ban-ghi/${the.id}/khach`).then((r) => r.data).catch(() => null) : null;
    setMo({ tieu_de: cau.goiY ? [the.tieu_de, k?.ten].filter(Boolean).join(' – ').slice(0, 300) : '', dia_diem: k?.dia_chi });
  };
  // nút "Tạo lịch hẹn" ở hàng thao tác đầu thẻ: mỗi lần bấm tăng lanMo → mở form
  const goc = useRef(null);
  useEffect(() => { if (lanMo && taoDuoc) moForm().then(() => setTimeout(() => goc.current?.scrollIntoView({ behavior: 'smooth', block: 'start' }), 50)); }, [lanMo]); // eslint-disable-line react-hooks/exhaustive-deps
  if (module.ma === ma || !kgc || (!ds.length && !taoDuoc)) return null;
  return (
    <div ref={goc} className="the scroll-mt-16 p-5">
      <div className="flex items-center gap-2">
        <h3 className={clsx(tieuDe, 'flex-1')}><cau.Icon aria-hidden />{cau.ten}</h3>
        {taoDuoc && !mo && <button onClick={moForm} className="nut nut-phu !h-8 !px-3"><Plus className="size-4" aria-hidden />{cau.nut}</button>}
      </div>
      {ds.length > 0 ? (
        <ul className="mt-3 divide-y divide-slate-100">
          {ds.map((x) => {
            const noiDung = <>
              <span className="block truncate font-medium text-slate-900">#{x.so} {x.tieu_de}</span>
              <span className="text-slate-500"><b className={clsx(x.buoc_loai === 'thang' ? 'text-emerald-700' : x.buoc_loai === 'huy' ? 'text-rose-600' : 'text-slate-700')}>{x.buoc}</b>
                {x.phu_trach && ` · ${x.phu_trach}`}{x.han_chot && ` · hẹn ${ngayVN(x.han_chot)}`}</span>
              {them[x.id]?.length > 0 && <span className="block break-words text-slate-500">{them[x.id].map(hienTruong).join(' · ')}</span>}
            </>;
            return <li key={x.id} className="py-2 text-[13px]">
              {x.mo_duoc ? <Link to={`/modules/${ma}?record=${x.id}`} className="block hover:text-accent-700">{noiDung}</Link> : <div>{noiDung}</div>}</li>;
          })}
        </ul>
      ) : !mo && <p className="mt-2 text-[13px] text-slate-500">{cau.trong(kgc)}</p>}
      {mo && <Form the={the} kgc={kgc} cau={cau} dau={mo} nguoiDs={nguoiDs} huy={() => setMo(null)} xong={() => { setMo(null); xong(); }} />}
    </div>
  );
}
