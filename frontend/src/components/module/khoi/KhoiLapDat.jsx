/**
 * Lắp đặt (495–497) — các khối nhỏ gắn vào KhoiSanXuat:
 * TinhHinhLap (thẻ Lắp đặt, 495): đơn làm lại / đặt xưởng khác đang chờ, sự cố chưa đóng (đánh dấu "ghi sau hạn nhận hàng"), các lần giao
 *   không thành + nút "Giao không thành" (hàng về đâu, lý do, ngày lấy mới — máy chủ xoá ngày cũ, lùi trước cổng, báo Sale / xưởng / đội).
 * HopNghiemThu (495): kéo thẻ vào cột nghiệm thu khi còn việc mở → máy chủ chặn mềm; người kéo ghi lý do ≥ 10 ký tự để vẫn nghiệm thu.
 * SuCoChoXuong (thẻ Sản xuất, 495): sự cố "thiếu / sai hàng" từ đội lắp chưa có đơn — người có quyền bấm "Tạo đơn làm lại" (tên điền sẵn;
 *   535: ô ngày lắp lần 2 — có ngày thì đơn có ngày lắp riêng, không dời theo deal).
 * HopNgayLapRieng (531): đổi ngày lắp lần 2 của thẻ Sản xuất có ngày lắp riêng — ngày + lý do; thẻ Lắp đặt của đơn đổi theo.
 * ThongTinLap (497): địa chỉ lắp (trống = địa chỉ khách), số đo, mã màu của deal — Sale sửa ở deal (đã có lịch lắp thì ghi lý do),
 *   thẻ Sản xuất / Lắp đặt chỉ đọc. Quyền và luật do hàm SQL quyết.
 */
import { useEffect, useState } from 'react';
import { AlertTriangle, Loader2, PackageX, RotateCcw, Wrench } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { homNay, ngayVN } from '../../../lib/dinhDang';
import { HANG_VE, tenMucSuCo } from '../../../lib/lapDat';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import ONgay from '../../ONgay';

export const LOI_NGHIEM_THU = 'Còn việc chưa xong trước nghiệm thu';

export function HopNghiemThu({ the, buoc, lyDoChan, dong, xong }) {
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const gui = async () => {
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${the.id}/nghiem-thu`, { buoc_id: buoc.id, ly_do: ly.trim() }); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  };
  return (
    <HopThoai tieuDe="Còn việc chưa xong" dong={dong} moTa={<>Thẻ <b>{the.tieu_de}</b> vào cột <b>{buoc.ten}</b>.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Để sau</button>
        <button onClick={gui} disabled={ly.trim().length < 10 || dang} data-huong-dan="nghiem-thu-con-viec" className="nut nut-huy">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Vẫn nghiệm thu</button></>}>
      <div className="space-y-3">
        <p className="rounded-lg bg-amber-50 px-3 py-2.5 text-[13px] text-amber-800">{lyDoChan}</p>
        <p className="text-[13px] text-slate-600">Nghiệm thu rồi thì thẻ kết thúc, lần lắp sau không còn thẻ này theo dõi. Sale, xưởng và điều phối được báo kèm lý do.</p>
        <label className="block"><span className="nhan-truong">Lý do (ít nhất 10 ký tự — lưu vào nhật ký)</span>
          <textarea rows={3} value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} className="o-nhap !h-auto py-2"
            placeholder="vd. Khách ký nhận phần đã lắp, cánh tủ lắp ở thẻ lần 2" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

function HopGiaoKhongThanh({ the, dong, xong }) {
  const [f, setF] = useState({ hang_ve: '', ly_do: '', ngay_moi: '' });
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const gui = async () => {
    setDang(true); setLoi('');
    try { await api.post(`/ban-ghi/${the.id}/giao-khong-thanh`, { hang_ve: f.hang_ve, ly_do: f.ly_do.trim(), ngay_moi: f.ngay_moi || null }); xong(); }
    catch (e) { setLoi(loiCua(e)); setDang(false); }
  };
  return (
    <HopThoai tieuDe="Giao không thành" dong={dong} moTa={<>Thẻ <b>{the.tieu_de}</b>. Ngày lấy hàng cũ bị xoá; thẻ đã qua cổng giao hàng thì lùi về trước cổng.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={!f.hang_ve || f.ly_do.trim().length < 3 || dang} className="nut nut-huy">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Ghi giao không thành</button></>}>
      <div className="space-y-3">
        <fieldset><legend className="nhan-truong">Hàng về đâu *</legend>
          <div className="flex flex-wrap gap-3">{HANG_VE.map(([ma, chu]) => (
            <label key={ma} className="flex min-h-11 items-center gap-2 text-[13px]">
              <input type="radio" name="hang_ve" checked={f.hang_ve === ma} onChange={() => setF({ ...f, hang_ve: ma })} />{chu}</label>))}</div></fieldset>
        <label className="block"><span className="nhan-truong">Lý do *</span>
          <input value={f.ly_do} onChange={(e) => setF({ ...f, ly_do: e.target.value })} maxLength={500} className="o-nhap" placeholder="Khách vắng nhà, chưa chuyển đủ tiền…" /></label>
        <label className="block"><span className="nhan-truong">Ngày lấy hàng mới (để trống nếu chưa hẹn)</span>
          <ONgay value={f.ngay_moi} min={homNay()} onChange={(e) => setF({ ...f, ngay_moi: e.target.value || '' })} className="o-nhap" aria-label="Ngày lấy hàng mới" />
          <span className="mt-1 block text-xs text-slate-500">Không sau ngày lắp {ngayVN(the.ngay_lap)} — muộn hơn thì xin Sale dời ngày lắp trước.</span></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

export function TinhHinhLap({ the, duocSua, xong }) {
  const [x, setX] = useState(null);
  const [mo, setMo] = useState(false);
  useEffect(() => { api.get(`/ban-ghi/${the.id}/tinh-hinh-lap`).then((r) => setX(r.data)).catch(() => setX(false)); }, [the.id, the.cap_nhat_luc]);
  if (!x) return null;
  const gkt = x.giao_khong_thanh;
  return (
    <div className="space-y-2 text-[13px]">
      {x.don_cho.length > 0 && <div className="rounded-lg bg-amber-50 px-3 py-2 text-amber-900">
        <p className="flex items-center gap-1.5 font-semibold"><Wrench className="size-4" aria-hidden />Đơn làm lại đang chờ ({x.don_cho.length})</p>
        <ul className="mt-1 space-y-0.5">{x.don_cho.map((d) => (
          <li key={d.id}><span className="so">#{d.so}</span> {d.tieu_de} · {d.cong_ty} · {d.da_xong ? <b>xưởng đã xong</b> : d.buoc}
            {!d.da_xong && d.ngay_xong_kh && <> · xưởng dự kiến xong <span className="so">{ngayVN(d.ngay_xong_kh)}</span></>}
            {d.ngay_lap_2 && <> · <b>lắp lần 2 <span className="so">{ngayVN(d.ngay_lap_2)}</span></b></>}</li>))}</ul>
        <p className="mt-1 text-xs">Chưa nên nghiệm thu: hàng này đi theo thẻ Lắp đặt này{x.don_cho.some((d) => d.ngay_lap_2) ? ' — xếp ngày lấy hàng / lắp cho lần 2' : ''}.</p></div>}
      {x.su_co_mo.length > 0 && <div className="rounded-lg bg-rose-50 px-3 py-2 text-rose-800">
        <p className="flex items-center gap-1.5 font-semibold"><AlertTriangle className="size-4" aria-hidden />Sự cố chưa đóng ({x.su_co_mo.length})</p>
        <ul className="mt-1 space-y-0.5">{x.su_co_mo.map((s) => (
          <li key={s.id}>{tenMucSuCo(s.muc)}: {s.ghi_chu}{s.don_lam_lai && <> · đơn làm lại <span className="so">#{s.don_lam_lai}</span></>}
            {s.sau_han_nhan && <Nhan mau="vang">ghi sau hạn nhận hàng</Nhan>}</li>))}</ul></div>}
      {gkt.length > 0 && <div className="text-slate-700">
        <p className="flex items-center gap-1.5 font-semibold"><RotateCcw className="size-4 text-slate-400" aria-hidden />Giao không thành: {gkt.length} lần</p>
        <ul className="mt-0.5 space-y-0.5 text-xs text-slate-600">{gkt.map((g) => (
          <li key={g.lan}>Lần {g.lan}{g.ngay_giao_cu && <> · lấy hàng <span className="so">{ngayVN(g.ngay_giao_cu)}</span></>} · hàng về {g.hang_ve === 'xuong' ? 'xưởng' : 'kho đội'} · {g.ly_do}{g.nguoi && ` — ${g.nguoi}`}</li>))}</ul></div>}
      {duocSua && !the.ket_thuc_luc && <button type="button" onClick={() => setMo(true)} data-huong-dan="giao-khong-thanh"
        className="flex min-h-9 items-center gap-1 text-xs font-semibold text-rose-700 hover:underline pointer-coarse:min-h-11">
        <PackageX className="size-3.5" aria-hidden />Giao không thành…</button>}
      {mo && <HopGiaoKhongThanh the={the} dong={() => setMo(false)} xong={() => { setMo(false); xong(); }} />}
    </div>
  );
}

export function SuCoChoXuong({ the, xong }) {
  const [ds, setDs] = useState([]);
  const [tao, setTao] = useState(null);   // { id, ten, lap, hm: { [id dòng]: số lượng | '' (không chọn) } }
  const [hangMuc, setHangMuc] = useState(null);   // 543: hạng mục của thẻ Sản xuất để chọn phần làm lại
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const tai = () => api.get(`/ban-ghi/${the.id}/su-co-cho-xuong`).then((r) => setDs(r.data)).catch(() => setDs([]));
  useEffect(() => { tai(); }, [the.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const gui = async () => {
    setDang(true); setLoi('');
    const GIOI_HAN = { don_vi: 30, quy_cach: 200, mau_vat_lieu: 100 };   // khớp zod của route don-lam-lai
    const hang_muc = (hangMuc || []).filter((h) => Number(tao.hm[h.id]) > 0 && String(h.ten || '').trim()).map((h) => ({ ten: String(h.ten).trim().slice(0, 200),
      so_luong: Number(tao.hm[h.id]),
      ...Object.fromEntries(Object.keys(GIOI_HAN).filter((k) => String(h[k] || '').trim()).map((k) => [k, String(h[k]).trim().slice(0, GIOI_HAN[k])])) }));
    try { await api.post(`/hanh-trinh/phat-sinh/${tao.id}/don-lam-lai`, { tieu_de: tao.ten.trim(), ngay_lap: tao.lap || null, ...(hang_muc.length && { hang_muc }) }); setTao(null); await tai(); xong(); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  if (!ds.length) return null;
  return (
    <div className="rounded-lg bg-rose-50 px-3 py-2 text-[13px] text-rose-900">
      <p className="flex items-center gap-1.5 font-semibold"><AlertTriangle className="size-4" aria-hidden />Đội lắp báo thiếu / sai hàng ({ds.length})</p>
      <ul className="mt-1 space-y-1.5">{ds.map((s) => (
        <li key={s.id} className="flex flex-wrap items-center gap-2">
          <span className="min-w-0 flex-1">{s.ghi_chu} <span className="text-xs text-rose-700">· {s.the}</span>
            {s.sau_han_nhan && <Nhan mau="vang">ghi sau hạn nhận hàng</Nhan>}</span>
          {s.tao_duoc && <button type="button" onClick={() => { setTao({ id: s.id, ten: `Làm lại — ${s.ghi_chu}`.slice(0, 300), lap: '', hm: {} });
            if (hangMuc === null) api.get(`/ban-ghi/${the.id}/hang-muc`).then((r) => setHangMuc(r.data.filter((h) => h.id))).catch(() => setHangMuc([])); }} data-huong-dan="tao-don-lam-lai"
            className="nut nut-phu !h-9 shrink-0 text-[13px]">Tạo đơn làm lại</button>}
        </li>))}</ul>
      {tao && <HopThoai tieuDe="Tạo đơn làm lại" dong={() => setTao(null)} moTa="Thẻ Sản xuất mới (đơn phát sinh của thẻ này), nối với sự cố; đội lắp, điều phối và Sale được báo."
        chan={<><button onClick={() => setTao(null)} className="nut nut-phu">Huỷ</button>
          <button onClick={gui} disabled={!tao.ten.trim() || dang} className="nut nut-chinh">{dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Tạo đơn</button></>}>
        <label className="block"><span className="nhan-truong">Tên đơn</span>
          <input value={tao.ten} onChange={(e) => setTao({ ...tao, ten: e.target.value })} maxLength={300} className="o-nhap" /></label>
        <label className="mt-3 block"><span className="nhan-truong">Ngày lắp lần 2</span>
          <ONgay value={tao.lap} min={homNay()} onChange={(e) => setTao({ ...tao, lap: e.target.value || '' })} className="o-nhap" aria-label="Ngày lắp lần 2" />
          <span className="mt-1 block text-xs text-slate-500">{tao.lap ? 'Đơn có ngày lắp riêng: Sale đổi ngày lắp deal thì đơn này không dời theo.'
            : 'Để trống: đơn theo ngày lắp deal. Hàng lắp sau ngày đó thì nhập ngày lắp lần 2 ở đây.'}</span></label>
        {hangMuc?.length > 0 && (
          <fieldset className="mt-3">
            <legend className="nhan-truong">Hạng mục làm lại (đánh dấu và ghi số lượng phần làm lại)</legend>
            <ul className="max-h-48 space-y-1 overflow-y-auto">{hangMuc.map((h) => {
              const chon = tao.hm[h.id] !== undefined;
              return (
                <li key={h.id} className="flex items-center gap-2 text-[13px]">
                  <label className="flex min-w-0 flex-1 items-center gap-2"><input type="checkbox" checked={chon} className="size-4 accent-accent-600"
                    onChange={(e) => setTao({ ...tao, hm: e.target.checked ? { ...tao.hm, [h.id]: h.so_luong ?? 1 } : Object.fromEntries(Object.entries(tao.hm).filter(([k]) => k !== h.id)) })} />
                    <span className="truncate">{h.ten}{h.don_vi && ` (${h.don_vi})`}</span></label>
                  {chon && <input type="number" min="0" step="any" value={tao.hm[h.id]} onChange={(e) => setTao({ ...tao, hm: { ...tao.hm, [h.id]: e.target.value } })}
                    aria-label={`Số lượng làm lại: ${h.ten}`} className="o-nhap so !h-8 !w-24 text-[13px]" />}
                </li>);
            })}</ul>
            <span className="mt-1 block text-xs text-slate-500">Không chọn hạng mục nào: đơn không có hạng mục, ghi phần làm lại bằng lời ở tên đơn.</span>
          </fieldset>)}
        <BaoLoi>{loi}</BaoLoi>
      </HopThoai>}
    </div>
  );
}

export function HopNgayLapRieng({ the, dong, xong }) {
  const [ngay, setNgay] = useState(the.ngay_lap || '');
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const gui = async () => {
    setDang(true); setLoi('');
    try { await api.put(`/ban-ghi/${the.id}/ngay-lap-rieng`, { ngay_lap: ngay, ly_do: ly.trim() }); xong(); } catch (e) { setLoi(loiCua(e)); setDang(false); }
  };
  return (
    <HopThoai tieuDe="Đổi ngày lắp lần 2" dong={dong} moTa={<>Thẻ <b>{the.tieu_de}</b> đang lắp ngày <span className="so">{ngayVN(the.ngay_lap)}</span>. Thẻ Lắp đặt của đơn này đổi theo; xưởng, đội lắp và Sale được báo.</>}
      chan={<><button onClick={dong} className="nut nut-phu">Huỷ</button>
        <button onClick={gui} disabled={!ngay || ngay === the.ngay_lap || ly.trim().length < 3 || dang} className="nut nut-chinh">
          {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Đổi ngày lắp</button></>}>
      <div className="space-y-3">
        <label className="block"><span className="nhan-truong">Ngày lắp mới *</span>
          <ONgay value={ngay} min={homNay()} onChange={(e) => setNgay(e.target.value || '')} className="o-nhap" aria-label="Ngày lắp mới" /></label>
        <label className="block"><span className="nhan-truong">Lý do * (ít nhất 3 ký tự)</span>
          <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} className="o-nhap" placeholder="Khách hẹn lại, hàng làm lại xong trễ…" /></label>
        <BaoLoi>{loi}</BaoLoi>
      </div>
    </HopThoai>
  );
}

export function ThongTinLap({ the, laDeal, xong }) {
  const [x, setX] = useState(null);
  const [f, setF] = useState(null);
  const [ly, setLy] = useState('');
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(false);
  const tai = () => api.get(`/ban-ghi/${the.id}/thong-tin-lap`).then((r) => {
    setX(r.data); setF({ dia_chi_lap: r.data?.rieng ? r.data.dia_chi_lap : '', so_do: r.data?.so_do || '', ma_mau: r.data?.ma_mau || '' }); setLy('');
  }).catch(() => setX(false));
  useEffect(() => { tai(); }, [the.id]); // eslint-disable-line react-hooks/exhaustive-deps
  if (!x) return null;
  const sua = laDeal && x.sua;
  if (!sua) {
    if (!x.dia_chi_lap && !x.so_do && !x.ma_mau) return null;
    return (
      <dl className="grid grid-cols-[auto_1fr] gap-x-2 gap-y-0.5 text-[13px] text-slate-700">
        {x.dia_chi_lap && <><dt className="text-slate-500">Địa chỉ lắp</dt><dd>{x.dia_chi_lap}</dd></>}
        {x.so_do && <><dt className="text-slate-500">Số đo</dt><dd className="whitespace-pre-line">{x.so_do}</dd></>}
        {x.ma_mau && <><dt className="text-slate-500">Mã màu</dt><dd>{x.ma_mau}</dd></>}
      </dl>
    );
  }
  const cu = { dia_chi_lap: x.rieng ? x.dia_chi_lap : '', so_do: x.so_do || '', ma_mau: x.ma_mau || '' };
  const doi = Object.keys(cu).filter((k) => f[k].trim() !== cu[k]);
  const canLy = x.co_lich && doi.includes('dia_chi_lap');
  const luu = async () => {
    setDang(true); setLoi('');
    try {
      await api.put(`/ban-ghi/${the.id}/thong-tin-lap`, { ...Object.fromEntries(doi.map((k) => [k, f[k].trim() || null])), ...(ly.trim() && { ly_do: ly.trim() }) });
      await tai(); xong();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  };
  const o = (k) => (e) => setF({ ...f, [k]: e.target.value });
  return (
    <div className="space-y-2" data-huong-dan="dia-chi-lap">
      <label className="block"><span className="nhan-truong">Địa chỉ lắp</span>
        <input value={f.dia_chi_lap} onChange={o('dia_chi_lap')} maxLength={500} className="o-nhap" placeholder={x.dia_chi_khach ? `Trống = địa chỉ khách: ${x.dia_chi_khach}` : 'Trống = địa chỉ khách'} /></label>
      <div className="grid gap-2 sm:grid-cols-2">
        <label className="block"><span className="nhan-truong">Số đo</span>
          <input value={f.so_do} onChange={o('so_do')} maxLength={1000} className="o-nhap" placeholder="Tường bếp 3,0 m…" /></label>
        <label className="block"><span className="nhan-truong">Mã màu / vật liệu</span>
          <input value={f.ma_mau} onChange={o('ma_mau')} maxLength={300} className="o-nhap" placeholder="Xám MS-12…" /></label>
      </div>
      {canLy && <label className="block"><span className="nhan-truong">Lý do đổi địa chỉ (đã có lịch lắp — điều phối và đội được báo) *</span>
        <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} className="o-nhap" /></label>}
      {doi.length > 0 && <button type="button" onClick={luu} disabled={dang || (canLy && ly.trim().length < 3)} className="nut nut-chinh !h-9 text-[13px]">
        {dang && <Loader2 className="size-4 animate-spin" aria-hidden />}Lưu</button>}
      <BaoLoi>{loi}</BaoLoi>
    </div>
  );
}
