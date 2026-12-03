import { useEffect, useState } from 'react';
import { AlertTriangle, CheckCircle2 } from 'lucide-react';
import api from '../../lib/api';
import { thieuKhiThang } from '../../lib/thangDeal';
import { HopThoai } from '../HuyHieu';

/**
 * K12: hỏi lại trước khi thắng deal (bấm cột thắng trên thanh tiến trình, kéo / "Chuyển sang" trên Kanban).
 * Dùng: const [hoiThang, hopThang] = useHoiThang(module.chuc_nang?.chung_tu); … if (laThangDeal(cu, b) && !(await hoiThang(id, b.ten, tenThe))) return; … {hopThang}
 * Chỉ nhắc, không chặn: máy chủ (chuyen_buoc) vẫn quyết. Không lưu gì.
 */
export function useHoiThang(coChungTu) {
  const [mo, setMo] = useState(null);   // { id, cot, ten, tra }
  const hoi = (id, cot, ten) => new Promise((tra) => setMo({ id, cot, ten, tra }));
  const hop = mo && <HopThang {...mo} coChungTu={coChungTu} xong={(ok) => { mo.tra(ok); setMo(null); }} />;
  return [hoi, hop];
}

function HopThang({ id, cot, ten, coChungTu, xong }) {
  const [thieu, setThieu] = useState(null);
  useEffect(() => {
    let con = true;
    Promise.all([
      api.get(`/ban-ghi/${id}/viec`).then((r) => r.data || []).catch(() => null),
      coChungTu ? api.get(`/chung-tu/ban-ghi/${id}`).then((r) => r.data).catch(() => false) : null,
    ]).then(([viec, ct]) => con && setThieu(thieuKhiThang(viec, ct)));
    return () => { con = false; };
  }, [id, coChungTu]);
  return (
    // Esc chỉ đóng hộp này, không đóng ngăn chi tiết thẻ phía sau
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); xong(false); } }}>
      <HopThoai tieuDe={`Chuyển sang "${cot}"?`} moTa={`${ten ? `${ten}: ` : ''}deal sẽ thành khách đã ký và rời Kanban Deal.`} dong={() => xong(false)}
        chan={<><button onClick={() => xong(false)} className="nut nut-phu" autoFocus>Thôi</button>
          <button onClick={() => xong(true)} disabled={!thieu} className="nut nut-chinh" data-huong-dan="xac-nhan-thang-deal">{thieu?.length ? 'Vẫn chuyển' : 'Xác nhận chuyển'}</button></>}>
        {!thieu ? <div className="h-20 animate-pulse rounded-lg bg-slate-100" />
          : !thieu.length ? <p className="flex items-center gap-2 text-[13px] text-emerald-700"><CheckCircle2 className="size-4" aria-hidden />Không thấy việc bắt buộc nào còn thiếu.</p> : (
            <div className="rounded-lg border border-amber-200 bg-amber-50 px-3 py-2.5 text-[13px] text-amber-900">
              <p className="mb-1.5 flex items-center gap-1.5 font-semibold"><AlertTriangle className="size-4" aria-hidden />Còn thiếu:</p>
              <ul className="list-disc space-y-0.5 pl-5">{thieu.map((x) => <li key={x}>{x}</li>)}</ul>
            </div>)}
      </HopThoai>
    </div>
  );
}
