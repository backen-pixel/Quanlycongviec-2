/**
 * Tab Thu mua của deal CRM (299): up báo giá / sửa dòng hàng là danh sách cần mua tính lại ngay (phụ kiện, đá, kính, thiết bị — luật
 * loai_mua_ngoai, bỏ phí / chiết khấu / lắp đặt). Danh sách là DỰ KIẾN: bàn giao xưởng thì tự thành yêu cầu mua ở xưởng;
 * cần mua trước (ngoại lệ TT3) thì người có quyền Bàn giao tích dòng → "Gửi mua sớm" kèm lý do (yêu cầu ở công ty của deal).
 * Không có đơn giá ở đây (người xem deal không xem tiền cũng dùng được).
 */
import { useCallback, useEffect, useState } from 'react';
import { Loader2, Send, ShoppingCart } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { TH } from '../Khoi';
import { LOAI_MUA, TT_YC } from './KhoiSanXuat';

const so = (x) => Number(x).toLocaleString('vi-VN');

export default function KhoiThuMua({ the, hien, lan }) {
  const [d, setD] = useState(null);
  const [loi, setLoi] = useState('');
  const [chon, setChon] = useState(new Set());
  const [mo, setMo] = useState(false);
  const [ly, setLy] = useState('');
  const [dang, setDang] = useState(false);
  const [tb, setTb] = useState('');
  const tai = useCallback(() => {
    setLoi('');
    api.get(`/ban-ghi/${the.id}/du-kien-mua`).then((r) => setD(r.data)).catch((e) => { setD({ dong: [], yeu_cau: [] }); setLoi(loiCua(e)); });
  }, [the.id]);
  // tải khi tab hiện, và lại khi thẻ đổi (nhập báo giá Excel / sửa dòng hàng làm cap_nhat_luc đổi)
  useEffect(() => { if (hien) tai(); }, [hien, tai, lan]);
  if (!hien) return null;
  if (!d) return <div className="h-40 animate-pulse rounded-xl bg-slate-100" />;

  const chua = d.dong.filter((x) => !x.yeu_cau);
  const doi = (id) => setChon((s) => { const x = new Set(s); if (x.has(id)) x.delete(id); else x.add(id); return x; });
  async function gui() {
    setDang(true); setLoi('');
    try {
      const r = await api.post(`/ban-ghi/${the.id}/gui-mua-som`, { dong_ids: [...chon], ly_do: ly.trim() });
      setMo(false); setLy(''); setChon(new Set()); setTb(`Đã gửi ${r.data.so} món sang mua hàng.`); tai();
    } catch (e) { setLoi(loiCua(e)); } finally { setDang(false); }
  }
  const trangThai = (y) => (y
    ? <span className="flex flex-wrap items-center gap-1"><Nhan mau={TT_YC[y.trang_thai][1]}>{TT_YC[y.trang_thai][0]}</Nhan>{y.som && <Nhan mau="den">Gửi sớm</Nhan>}</span>
    : <span className="text-xs text-slate-500">{d.da_ban_giao ? 'Chưa có yêu cầu' : 'Dự kiến'}</span>);

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center gap-2">
        <h3 className="flex items-center gap-1.5 text-sm font-semibold text-slate-900"><ShoppingCart className="size-4" aria-hidden />Cần mua từ báo giá</h3>
        <span className="text-xs text-slate-500">{d.dong.length} món · phụ kiện, đá, kính, thiết bị</span>
        <span className="flex-1" />
        {d.gui_som && chua.length > 0 && (
          <button type="button" onClick={() => { setLoi(''); setMo(true); }} disabled={!chon.size} className="nut nut-phu !h-9 text-[13px]"
            title="Chưa bàn giao xưởng mà cần mua trước — ghi lý do">
            <Send className="size-4" aria-hidden />Gửi mua sớm{chon.size ? ` (${chon.size})` : ''}</button>)}
      </div>
      <p className="text-xs text-slate-500">
        {d.da_ban_giao ? 'Đã bàn giao xưởng: phụ kiện, đá, kính, thiết bị đã tự thành yêu cầu mua ở xưởng (trừ món đã gửi sớm).'
          : 'Danh sách dự kiến, tính lại mỗi lần up báo giá. Bàn giao xưởng thì tự thành yêu cầu mua; cần mua trước thì tích món và bấm Gửi mua sớm.'}</p>
      {tb && <p role="status" className="text-xs text-emerald-700">{tb}</p>}
      <BaoLoi>{loi}</BaoLoi>
      {d.dong.length === 0 ? (
        <p className="rounded-xl border border-dashed border-slate-300 py-8 text-center text-[13px] text-slate-500">
          Chưa có món nào cần mua. Up báo giá Excel (Thao tác → Báo giá Excel) hoặc thêm dòng hàng có nhóm Phụ kiện, Đá, Kính, Thiết bị.</p>
      ) : (
        <div className="overflow-x-auto">
          <table className="w-full text-left text-[13px]">
            <thead><tr>{d.gui_som && <th className={TH}><span className="sr-only">Chọn</span></th>}
              {['Món', 'Loại', 'SL', 'Trạng thái'].map((c) => <th key={c} className={TH}>{c}</th>)}</tr></thead>
            <tbody className="divide-y divide-slate-100">
              {d.dong.map((x) => (
                <tr key={x.id}>
                  {d.gui_som && <td className="py-2 pr-2">{!x.yeu_cau && <input type="checkbox" checked={chon.has(x.id)} onChange={() => doi(x.id)} className="size-4" aria-label={`Chọn ${x.ten}`} />}</td>}
                  <td className="py-2 pr-3"><span className="font-medium">{x.ten}</span>
                    {(x.nhom || x.quy_cach) && <span className="block text-xs text-slate-500">{[x.nhom, x.quy_cach].filter(Boolean).join(' · ')}</span>}</td>
                  <td className="py-2 pr-3"><Nhan mau="lam">{LOAI_MUA[x.loai] || x.loai}</Nhan></td>
                  <td className="so whitespace-nowrap py-2 pr-3">{so(x.so_luong)} {x.don_vi}</td>
                  <td className="py-2">{trangThai(x.yeu_cau)}</td>
                </tr>))}
            </tbody>
          </table>
        </div>)}
      {d.yeu_cau.length > 0 && (
        <div>
          <p className="mb-1 text-[12px] font-semibold text-slate-500">Yêu cầu mua đã gửi ({d.yeu_cau.length})</p>
          <ul className="space-y-1 text-[13px]">
            {d.yeu_cau.map((y) => (
              <li key={y.id} className="flex flex-wrap items-center gap-2">
                <span className="min-w-0 flex-1 truncate">{y.ten} <span className="so text-slate-500">· {so(y.so_luong)} {y.don_vi}</span></span>
                {y.loai && <Nhan mau="xam">{LOAI_MUA[y.loai] || y.loai}</Nhan>}
                <span className="text-xs text-slate-500">{y.som ? 'Gửi sớm' : `Xưởng #${y.the_so}`} · {y.cong_ty}</span>
                <Nhan mau={TT_YC[y.trang_thai][1]}>{TT_YC[y.trang_thai][0]}</Nhan>
              </li>))}
          </ul>
        </div>)}
      {mo && (
        <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); setMo(false); } }}>
          <HopThoai tieuDe="Gửi mua sớm" moTa={`${chon.size} món gửi sang người mua hàng của công ty, khi chưa bàn giao xưởng. Bàn giao sau sẽ không mua lại các món này.`}
            dong={() => setMo(false)}
            chan={<><button type="button" onClick={() => setMo(false)} className="nut nut-phu">Huỷ</button>
              <button type="button" onClick={gui} disabled={dang || ly.trim().length < 3} className="nut nut-chinh">
                {dang ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Send className="size-4" aria-hidden />}Gửi</button></>}>
            <label className="block"><span className="nhan-truong">Lý do *</span>
              <input value={ly} onChange={(e) => setLy(e.target.value)} maxLength={500} placeholder="Vd: đá phải đặt trước 10 ngày" className="o-nhap" autoFocus /></label>
            <BaoLoi>{loi}</BaoLoi>
          </HopThoai>
        </div>)}
    </div>
  );
}
