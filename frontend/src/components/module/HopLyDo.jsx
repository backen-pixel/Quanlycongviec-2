import { useEffect, useState } from 'react';
import api from '../../lib/api';
import { HopThoai } from '../HuyHieu';

const KHAC = '\u0000khac';

/**
 * Hỏi lý do khi đưa thẻ vào cột thua / huỷ (181): chọn trong danh mục "Lý do thua" của module hoặc gõ lý do khác.
 * Dùng: const [hoiLyDo, hopLyDo] = useHoiLyDo(module.id); … const ly = await hoiLyDo('Lý do chuyển … sang …'); if (!ly) return; … {hopLyDo}
 * hoiLyDo(tieuDe, true): chỉ gõ tay, không lấy danh mục "Lý do thua" — cho lần chuyển không phải thua (trả thẻ về Lead: lý do chỉ ghi ở dòng thời gian).
 */
export function useHoiLyDo(moduleId) {
  const [mo, setMo] = useState(null);   // { tieuDe, tuDo, tra }
  const hoi = (tieuDe, tuDo) => new Promise((tra) => setMo({ tieuDe, tuDo, tra }));
  const hop = mo && <HopLyDo moduleId={moduleId} tieuDe={mo.tieuDe} tuDo={mo.tuDo} xong={(ly) => { mo.tra(ly); setMo(null); }} />;
  return [hoi, hop];
}

function HopLyDo({ moduleId, tieuDe, tuDo, xong }) {
  const [ds, setDs] = useState(tuDo ? [] : null);
  const [chon, setChon] = useState('');
  const [khac, setKhac] = useState('');
  useEffect(() => {
    if (!tuDo) api.get('/cai-dat-module/ly-do', { params: { module_id: moduleId } }).then((r) => setDs(r.data.filter((x) => x.dang_dung))).catch(() => setDs([]));
  }, [moduleId, tuDo]);
  const goTay = chon === KHAC || ds?.length === 0;
  const ly = (goTay ? khac : chon).trim();
  const du = ly.length >= 3;
  return (
    // Esc chỉ đóng hộp này, không đóng ngăn chi tiết thẻ phía sau
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); xong(null); } }}>
      <HopThoai tieuDe={tieuDe} moTa={tuDo ? 'Lý do được ghi vào dòng thời gian của thẻ.' : 'Lý do được lưu trên thẻ để lọc và báo cáo.'} dong={() => xong(null)}
        chan={<><button onClick={() => xong(null)} className="nut nut-phu">Huỷ</button>
          <button onClick={() => xong(ly)} disabled={!du} className="nut nut-chinh">Xác nhận chuyển</button></>}>
        {ds === null ? <div className="h-24 animate-pulse rounded-lg bg-slate-100" /> : (
          <form onSubmit={(e) => { e.preventDefault(); if (du) xong(ly); }} className="space-y-2 text-[13px]">
            {ds.length > 0 && (
              <fieldset className="space-y-1.5">
                <legend className="nhan-truong">Chọn lý do *</legend>
                {[...ds.map((x) => [x.ten, x.ten]), [KHAC, 'Lý do khác…']].map(([gt, ten], i) => (
                  <label key={gt} className="flex items-center gap-2 rounded-lg px-2 py-1.5 hover:bg-slate-50">
                    <input type="radio" name="ly-do" value={gt} checked={chon === gt} onChange={() => setChon(gt)} autoFocus={i === 0} className="size-4 accent-accent-600" />
                    {ten}</label>))}
              </fieldset>)}
            {goTay && (
              <label className="block"><span className="nhan-truong">{ds.length ? 'Lý do khác *' : 'Lý do *'}</span>
                <input value={khac} onChange={(e) => setKhac(e.target.value)} maxLength={500} className="o-nhap" autoFocus /></label>)}
            {goTay && khac.trim() && !du && <p className="text-[12px] text-rose-600">Ghi ít nhất 3 ký tự.</p>}
          </form>)}
      </HopThoai>
    </div>
  );
}
