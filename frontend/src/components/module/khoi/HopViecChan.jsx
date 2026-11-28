/** Hộp việc chặn (240, như BlockingTasksAlertModal QLCV1): chuyển giai đoạn bị chặn → liệt kê việc có ổ khoá của giai đoạn đang đứng,
 *  làm xong ngay trong hộp (việc cần minh chứng: ghi kết quả hoặc tải tệp trước). Hết việc chặn → "Chuyển tiếp" gọi lại đúng lần chuyển. */
import { useEffect, useRef, useState } from 'react';
import { ArrowRight, Check, ClipboardList, Loader2, MessageSquare, Upload } from 'lucide-react';
import api, { loiCua } from '../../../lib/api';
import { BaoLoi, HopThoai, Nhan } from '../../HuyHieu';
import { taiTepThe } from './KhoiTep';
import { HopForm, chuNut, daDien, thieuBatBuoc } from './HopForm';
import { acceptLoaiTep, tenLoaiTep } from '../../../lib/module';

export default function HopViecChan({ id, buoc, duocSua, dong, chuyenTiep, daDoi }) {
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState('');   // id việc đang xử lý / 'chuyen'
  const [ghi, setGhi] = useState(null);   // { id, text } việc đang ghi kết quả
  const oTep = useRef(null);
  const tepCho = useRef(null);            // việc nhận tệp đang chọn
  const [form, setForm] = useState(null); // 242: việc đang mở hộp điền form

  const tai = () => api.get(`/ban-ghi/${id}/viec-chan`, { params: { buoc_id: buoc.id } }).then((r) => setDs(r.data)).catch((e) => { setDs((x) => x || []); setLoi(loiCua(e)); });
  useEffect(() => { tai(); }, [id, buoc.id]); // eslint-disable-line react-hooks/exhaustive-deps

  async function lam(vid, fn) {
    setDang(vid); setLoi('');
    try { await fn(); setGhi(null); } catch (e) { setLoi(loiCua(e)); } finally { await tai(); daDoi(); setDang(''); }
  }
  const xong = (v, them = {}) => lam(v.id, () => api.patch(`/ban-ghi/${id}/viec/${v.id}`, { xong: true, ...them }));
  const taiLen = (files) => {
    const v = tepCho.current;
    if (!v || !files.length) return;
    lam(v.id, async () => { for (const f of files) { const l = await taiTepThe(id, f, { viec_id: v.id }); if (l) throw new Error(l); } });
  };

  const het = ds && !ds.length;
  return (
    // Esc chỉ đóng hộp này, không đóng ngăn chi tiết thẻ phía sau
    <div onKeyDown={(e) => { if (e.key === 'Escape') { e.stopPropagation(); dong(); } }}>
      <HopThoai tieuDe={het ? 'Đã xong việc chặn' : 'Còn việc chặn chuyển giai đoạn'} moTa={`Chuyển sang giai đoạn "${buoc.ten}"`} dong={dong}
        chan={<><button onClick={dong} className="nut nut-phu">Đóng</button>
          <button onClick={async () => { setDang('chuyen'); if (await chuyenTiep()) dong(); else { setDang(''); tai(); } }} disabled={!het || !!dang} className="nut nut-chinh">
            {dang === 'chuyen' ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <ArrowRight className="size-4" aria-hidden />}Chuyển tiếp</button></>}>
        <div className="space-y-3">
          <BaoLoi>{loi}</BaoLoi>
          {ds === null ? <div className="h-16 animate-pulse rounded-lg bg-slate-100" /> : het ? (
            <p className="py-6 text-center text-[13px] text-slate-500">Không còn việc nào chặn. Bấm "Chuyển tiếp" để chuyển thẻ sang "{buoc.ten}".</p>
          ) : (<>
            <p className="text-[13px] text-slate-600">
              {duocSua ? 'Làm xong các việc dưới đây rồi bấm "Chuyển tiếp".' : 'Cần quyền sửa thẻ để đánh dấu xong các việc này — báo người phụ trách thẻ.'}</p>
            <ul className="divide-y divide-slate-100 rounded-lg border border-slate-200">
              {ds.map((v) => {
                const thieuMc = v.can_minh_chung && !v.co_minh_chung;
                return (
                  <li key={v.id} className="space-y-2 px-3 py-2.5">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="min-w-0 flex-1 text-[13px] font-medium">{v.tieu_de}</span>
                      {v.can_minh_chung && <Nhan mau={thieuMc ? 'vang' : 'xanh'}>{thieuMc ? 'Cần minh chứng' : 'Đã có minh chứng'}</Nhan>}
                      {/* 241: việc bắt loại tệp — phải có tệp đúng loại gắn việc (máy chủ kiểm khi bấm Xong) */}
                      {v.loai_tep?.length > 0 && <Nhan mau="vang">Cần tệp: {tenLoaiTep(v.loai_tep)}</Nhan>}
                      {/* 242: form còn trường bắt buộc trống thì máy chủ chặn Xong */}
                      {v.form && (thieuBatBuoc(v.form, v.form_du_lieu).length
                        ? <Nhan mau="vang">{daDien(v) ? 'Form điền dở' : 'Cần điền form'}</Nhan> : <Nhan mau="xanh">Đã điền form</Nhan>)}
                    </div>
                    {duocSua && (
                      <div className="flex flex-wrap items-center gap-2">
                        <button onClick={() => xong(v)} disabled={!!dang || thieuMc} title={thieuMc ? 'Ghi kết quả hoặc tải tệp trước' : 'Đánh dấu xong'} className="nut nut-phu !h-9 text-[13px]">
                          {dang === v.id ? <Loader2 className="size-4 animate-spin" aria-hidden /> : <Check className="size-4" aria-hidden />}Xong</button>
                        {v.can_minh_chung && (
                          <button onClick={() => setGhi(ghi?.id === v.id ? null : { id: v.id, text: '' })} disabled={!!dang} aria-expanded={ghi?.id === v.id} className="nut nut-phu !h-9 text-[13px]">
                            <MessageSquare className="size-4" aria-hidden />Ghi kết quả</button>)}
                        {v.form && (
                          <button onClick={() => setForm(v)} disabled={!!dang} className="nut nut-phu !h-9 text-[13px]">
                            <ClipboardList className="size-4" aria-hidden />{chuNut(v.form)}</button>)}
                        {(v.can_minh_chung || v.loai_tep?.length > 0) && (
                          <button onClick={() => { tepCho.current = v; oTep.current.accept = acceptLoaiTep(v.loai_tep) || ''; oTep.current.click(); }} disabled={!!dang} className="nut nut-phu !h-9 text-[13px]">
                            <Upload className="size-4" aria-hidden />Tải tệp</button>)}
                      </div>)}
                    {ghi?.id === v.id && (
                      <form onSubmit={(e) => { e.preventDefault(); if (ghi.text.trim()) xong(v, { ket_qua: ghi.text.trim() }); }} className="space-y-2">
                        <label className="block"><span className="nhan-truong">Ghi chú kết quả *</span>
                          <textarea value={ghi.text} onChange={(e) => setGhi({ ...ghi, text: e.target.value })} maxLength={2000} rows={2} autoFocus
                            className="o-nhap !h-auto py-2 text-[13px]" /></label>
                        <div className="flex justify-end">
                          <button disabled={!!dang || !ghi.text.trim()} className="nut nut-phu !h-9 text-[13px]"><Check className="size-4" aria-hidden />Lưu kết quả và xong</button>
                        </div>
                      </form>)}
                  </li>);
              })}
            </ul>
            <input ref={oTep} type="file" multiple hidden onChange={(e) => { const f = [...e.target.files]; e.target.value = ''; taiLen(f); }} />
            <p className="text-xs text-slate-500">Tệp tải ở đây gắn vào việc và hiện ở tab Tài liệu. Tối đa 20 MB mỗi tệp.</p>
          </>)}
        </div>
      </HopThoai>
      {form && <HopForm id={id} v={form} duocSua={duocSua} dong={() => setForm(null)} daLuu={() => { tai(); daDoi(); }} />}
    </div>
  );
}
