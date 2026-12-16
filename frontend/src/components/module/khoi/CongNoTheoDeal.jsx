/**
 * Màn Công nợ gộp theo deal (bai-hoc-2 5.1 #13): một dòng một deal = số hoá đơn, tổng, còn phải thu (đã trừ hoá đơn điều chỉnh giảm),
 * hạn thanh toán sớm nhất còn nợ. Bấm dòng để mở danh sách hoá đơn của deal. Số do ds_chung_tu trả theo quyền — không tính thêm gì.
 */
import { Fragment, useState } from 'react';
import { Link } from 'react-router-dom';
import { ChevronDown, ChevronRight } from 'lucide-react';
import { homNay, ngayVN, tienVN } from '../../../lib/dinhDang';
import { gopCongNo } from '../../../lib/tienDeal';
import PhanTrang from '../../PhanTrang';
import { TrangThai } from './KhoiChungTu';

/** 533: hoá đơn của phát sinh đã bị đảo / hoá đơn đảo (493) — trạng thái thu của hai hoá đơn này bù nhau, không phải nợ thật. */
export const NhanDao = ({ dao }) => (dao ? <span className="ml-1.5 inline-block rounded bg-slate-100 px-1.5 py-0.5 text-[11px] font-semibold text-slate-600">
  {dao === 'dao' ? 'Hoá đơn đảo' : 'Đã bị đảo'}</span> : null);

export default function CongNoTheoDeal({ ds }) {
  const [mo, setMo] = useState(() => new Set());
  const [trang, setTrang] = useState(1);
  const [soDong, setSoDong] = useState(20);
  const nhom = gopCongNo(ds, homNay());
  const hien = nhom.slice((trang - 1) * soDong, trang * soDong);
  const doi = (id) => setMo((s) => { const n = new Set(s); if (n.has(id)) n.delete(id); else n.add(id); return n; });
  return (
    <>
      <div className="overflow-x-auto" data-huong-dan="cong-no-theo-deal">
        <table className="w-full min-w-[640px] text-left text-[13px]">
          <thead className="border-b border-slate-200 bg-slate-50 [&_th]:nhan-nho">
            <tr><th className="px-4 py-3">Deal / khách</th><th className="px-4 py-3">Phụ trách</th>
              <th className="px-4 py-3">Hạn TT sớm nhất</th><th className="px-4 py-3 text-right">Tổng tiền</th><th className="px-4 py-3 text-right">Còn phải thu</th></tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {hien.map((g) => (
              <Fragment key={g.ban_ghi_id}>
                <tr onClick={() => doi(g.ban_ghi_id)} className="cursor-pointer hover:bg-slate-50" aria-expanded={mo.has(g.ban_ghi_id)}>
                  <td className="px-4 py-3"><span className="flex items-start gap-1.5">
                    {mo.has(g.ban_ghi_id) ? <ChevronDown className="mt-0.5 size-4 shrink-0 text-slate-400" aria-hidden /> : <ChevronRight className="mt-0.5 size-4 shrink-0 text-slate-400" aria-hidden />}
                    <span className="min-w-0">{g.khach && <span className="block font-semibold">{g.khach}</span>}
                      <span className={`block max-w-[20rem] truncate ${g.khach ? 'text-xs text-accent-700' : 'font-semibold'}`}>#{g.the_so} {g.tieu_de}</span>
                      <span className="so block text-xs text-slate-500">{g.hd.length} hoá đơn</span></span></span></td>
                  <td className="px-4 py-3">{g.phu_trach || '—'}</td>
                  <td className={`px-4 py-3 ${g.qua_han ? 'font-semibold text-rose-600' : ''}`}>{g.han ? `${g.qua_han ? 'Quá hạn ' : ''}${ngayVN(g.han)}` : '—'}
                    {g.so_qua > 0 && <span className="so block text-xs">{tienVN(g.so_qua)} quá hạn</span>}</td>
                  <td className="so whitespace-nowrap px-4 py-3 text-right">{tienVN(g.tong)}</td>
                  <td className={`so whitespace-nowrap px-4 py-3 text-right font-semibold ${g.con_no > 0 ? 'text-rose-600' : ''}`}>{tienVN(g.con_no)}</td>
                </tr>
                {mo.has(g.ban_ghi_id) && g.hd.map((x) => (
                  <tr key={x.id} className="bg-slate-50/60 text-[12.5px]">
                    <td className="py-2 pl-10 pr-4"><Link to={`/modules/crm/docs/${x.id}`} className="so font-semibold text-accent-700 hover:underline">{x.ma}</Link>
                      <span className="ml-2 text-slate-500">{ngayVN(x.ngay)}</span></td>
                    <td className="px-4 py-2"><TrangThai ma={x.trang_thai} /><NhanDao dao={x.dao} /></td>
                    <td className="px-4 py-2">{x.han ? ngayVN(x.han) : '—'}</td>
                    <td className="so px-4 py-2 text-right">{tienVN(x.tong_tien)}</td>
                    <td className="so px-4 py-2 text-right">{x.con_no == null ? '—' : tienVN(x.con_no)}</td>
                  </tr>))}
              </Fragment>))}
          </tbody>
          <tfoot className="border-t border-slate-200 bg-slate-50 text-[13px] font-semibold">
            <tr><td colSpan={3} className="px-4 py-2.5 text-right text-slate-500">Cộng {nhom.length} deal · {ds.length} hoá đơn</td>
              <td className="so px-4 py-2.5 text-right">{tienVN(nhom.reduce((a, g) => a + g.tong, 0))}</td>
              <td className="so px-4 py-2.5 text-right text-rose-600">{tienVN(nhom.reduce((a, g) => a + g.con_no, 0))}</td></tr>
          </tfoot>
        </table>
      </div>
      <div className="border-t border-slate-200 px-4 py-3">
        <PhanTrang trang={trang} tong={nhom.length} soDong={soDong} doiTrang={setTrang} doiSoDong={(n) => { setSoDong(n); setTrang(1); }} nhan="deal" /></div>
    </>
  );
}
