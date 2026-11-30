/**
 * Tổng quan dự án — khối Sản xuất (docs/23 B1; phần san_xuat của tong_quan_erp, 288). Chỉ đọc, nhìn từ công ty bán.
 * Bốn số bấm được (mở danh sách ngắn ngay trong khối): chờ nhận · đang làm · trễ · xong tuần này. Dưới là từng xưởng: số thẻ theo cột
 * và tải 14 ngày tới so với sức làm mỗi ngày (cột đỏ = vượt sức làm). Thẻ của xưởng là công ty khác chỉ có tóm tắt — không mở được thì không có link.
 */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import clsx from 'clsx';
import { Factory } from 'lucide-react';
import { ngayVN } from '../../../lib/dinhDang';
import { Nhan } from '../../HuyHieu';
import { DsNgan, KhungKhoi, OSo, TenDuAn } from './khoiGop';
import useTongQuanErp, { phanCua } from './useTongQuanErp';

const LOC = {
  cho_nhan: ['Chờ xưởng nhận', (x) => !x.xong && !x.da_tiep_nhan],
  dang_lam: ['Đang sản xuất', (x) => !x.xong && x.da_tiep_nhan],
  tre: ['Sản xuất trễ', (x) => x.tre],
  xong_tuan: ['Xong tuần này', (x) => x.xong],
};
const KIEU = { phat_sinh: 'Đơn phát sinh', xuong_khac: 'Xưởng khác' };

/** Tải 14 ngày của một xưởng: mỗi ngày một cột, cao theo % sức làm; chưa đặt sức làm thì so với ngày nhiều nhất. */
function TaiXuong({ x }) {
  const tran = x.suc_lam || Math.max(1, ...x.tai.map((n) => n.so));
  const caoNhat = Math.max(0, ...x.tai.map((n) => n.so));
  return (
    <div>
      <div className="flex h-12 items-end gap-0.5" role="img"
        aria-label={x.suc_lam ? `Tải 14 ngày tới, ngày cao nhất ${caoNhat} trên ${x.suc_lam} đơn` : `Tải 14 ngày tới, ngày cao nhất ${caoNhat} đơn`}>
        {x.tai.map((n) => {
          const vuot = !!x.suc_lam && n.so > x.suc_lam;
          return (
            <span key={n.ngay} className="flex h-full flex-1 items-end rounded-sm bg-slate-100"
              title={`${ngayVN(n.ngay)}: ${n.so}${x.suc_lam ? `/${x.suc_lam}` : ''} đơn${vuot ? ' — vượt sức làm' : ''}${n.cua_minh ? ` · của mình ${n.cua_minh}` : ''}`}>
              <span className={clsx('w-full rounded-sm', vuot ? 'bg-red-500' : n.so ? 'bg-accent-600' : '')} style={{ height: `${Math.min(100, (n.so / tran) * 100)}%` }} />
            </span>);
        })}
      </div>
      <div className="mt-1 flex justify-between text-[11px] text-slate-500">
        <span>{ngayVN(x.tai[0]?.ngay).slice(0, 5)}</span>
        <span>{x.suc_lam ? `Sức làm ${x.suc_lam} đơn / ngày` : 'Xưởng chưa đặt sức làm'}</span>
        <span>{ngayVN(x.tai.at(-1)?.ngay).slice(0, 5)}</span>
      </div>
    </div>
  );
}

export default function KhoiSanXuat({ congTyId }) {
  const d = phanCua(useTongQuanErp(congTyId), 'san_xuat');
  const [mo, setMo] = useState('');
  const bat = (k, so) => (so > 0 ? () => setMo((m) => (m === k ? '' : k)) : undefined);
  return (
    <KhungKhoi icon={Factory} tieuDe="Sản xuất" to="/modules/san_xuat" d={d}
      phu={(v) => [v.phat_sinh_mo > 0 && `${v.phat_sinh_mo} đơn phát sinh`, v.xuong_khac_mo > 0 && `${v.xuong_khac_mo} đơn đặt xưởng khác`].filter(Boolean).join(' · ')}>
      {(v) => (
        <>
          <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
            <OSo nhan="Chờ nhận" so={v.cho_nhan} mau={v.cho_nhan > 0 ? 'text-amber-700' : undefined} onClick={bat('cho_nhan', v.cho_nhan)} mo={mo === 'cho_nhan'} />
            <OSo nhan="Đang làm" so={v.dang_lam} onClick={bat('dang_lam', v.dang_lam)} mo={mo === 'dang_lam'} />
            <OSo nhan="Trễ" so={v.tre} mau={v.tre > 0 ? 'text-red-700' : undefined} onClick={bat('tre', v.tre)} mo={mo === 'tre'} />
            <OSo nhan="Xong tuần này" so={v.xong_tuan} mau={v.xong_tuan > 0 ? 'text-emerald-700' : undefined} onClick={bat('xong_tuan', v.xong_tuan)} mo={mo === 'xong_tuan'} />
          </div>
          {mo && (
            <DsNgan tieuDe={LOC[mo][0]} ds={v.ds.filter(LOC[mo][1])}>
              {(x) => (
                <>
                  <TenDuAn x={x} />
                  <span className="text-slate-500">{[x.cong_ty, x.buoc, x.han && `hạn ${ngayVN(x.han)}`].filter(Boolean).join(' · ')}</span>
                  {x.kieu && <Nhan mau="lam">{KIEU[x.kieu]}</Nhan>}
                  {x.tre && <Nhan mau="do">Trễ</Nhan>}
                  {x.mo_duoc && <Link to={`/modules/san_xuat?record=${x.the_id}`} className="text-xs font-semibold text-accent-700 hover:underline">Mở thẻ</Link>}
                </>)}
            </DsNgan>)}
          {v.xuong.length > 0 && (
            <ul className="mt-3 space-y-3 border-t border-slate-100 pt-3">
              {v.xuong.map((x) => (
                <li key={x.cong_ty_id}>
                  <div className="mb-1.5 flex flex-wrap items-center gap-1.5 text-[13px]">
                    <span className="font-semibold">{x.cong_ty}</span>
                    {(x.cot || []).map((c) => <Nhan key={c.ten}>{c.ten} <span className="so">{c.so}</span></Nhan>)}
                    {x.tre > 0 && <Nhan mau="do">Trễ <span className="so">{x.tre}</span></Nhan>}
                  </div>
                  <TaiXuong x={x} />
                </li>))}
            </ul>)}
          <Link to="/modules/san_xuat/ke-hoach" className="mt-3 inline-block text-xs font-semibold text-accent-700 hover:underline">Xem kế hoạch xưởng</Link>
        </>)}
    </KhungKhoi>
  );
}
