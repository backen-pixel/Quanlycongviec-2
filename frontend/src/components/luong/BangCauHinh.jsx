import clsx from 'clsx';
import { Plus, Trash2, X } from 'lucide-react';
import { GIAY_NOTE, LOAI_BUOC, MAU, NUT_LOGIC, PHEP, iconModule, ma } from './mau';

const O = ({ nhan, children, goiY }) => (
  <label className="block"><span className="nhan-truong">{nhan}</span>{children}{goiY && <span className="mt-1 block text-[11.5px] text-slate-500">{goiY}</span>}</label>
);

function CauHinhModule({ nut, dsModule, sua, chiDoc }) {
  const m = dsModule.find((x) => x.id === nut.data.module_id);
  const mau = MAU[m?.mau] || MAU.xam;
  return (
    <div className="space-y-4">
      <O nhan="Module" goiY="Đổi module thì các đường nối từ giai đoạn cũ sẽ bị gỡ.">
        <select value={nut.data.module_id || ''} disabled={chiDoc} onChange={(e) => sua({ module_id: e.target.value })} className="o-nhap">
          {!m && <option value="">— Chọn module —</option>}
          {dsModule.filter((x) => x.dang_hoat_dong || x.id === nut.data.module_id).map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}
        </select>
      </O>
      {m && <div>
        <div className="nhan-truong">Giai đoạn — kéo dây từ chấm bên phải để bàn giao</div>
        <ol className="space-y-1.5">{m.buoc.map((b, i) => (
          <li key={b.id} className={clsx('flex items-center justify-between rounded-lg px-3 py-2 text-[13px]', mau.nhat)}>
            <span><span className="so mr-2 text-slate-400">{i + 1}.</span>{b.ten}</span>
            <span className="text-[11px] font-semibold uppercase text-slate-500">{LOAI_BUOC[b.loai]}</span>
          </li>))}
        </ol>
        <p className="mt-2 text-[12px] text-slate-500">Sửa giai đoạn ở mục <b>Danh mục module</b> của trang Quy trình.</p>
      </div>}
    </div>
  );
}

function CauHinhReNhanh({ c, sua, chiDoc }) {
  const ds = c.nhanh || [];
  const doi = (i, k, v) => sua({ ...c, nhanh: ds.map((b, j) => (j === i ? { ...b, [k]: v } : b)) });
  return (
    <div className="space-y-3">
      <p className="text-[12.5px] text-slate-600">Xét từ trên xuống, gặp điều kiện đúng đầu tiên thì đi theo nhánh đó; không khớp nhánh nào thì đi <b>Còn lại</b>.</p>
      {ds.map((b, i) => (
        <div key={b.id} className="space-y-2 rounded-xl border border-amber-200 bg-amber-50/60 p-3">
          <div className="flex items-center justify-between text-[12px] font-semibold text-amber-800">{i ? 'Hoặc nếu' : 'Nếu'}
            {!chiDoc && ds.length > 1 && <button onClick={() => sua({ ...c, nhanh: ds.filter((_, j) => j !== i) })} className="rounded p-1 text-slate-400 hover:bg-white hover:text-rose-600" aria-label="Xoá nhánh"><X className="size-3.5" /></button>}
          </div>
          <input value={b.truong} disabled={chiDoc} onChange={(e) => doi(i, 'truong', e.target.value)} placeholder="Trường, ví dụ: gia_tri" className="o-nhap !h-9 text-[13px]" aria-label="Trường" />
          <div className="flex gap-2">
            <select value={b.phep} disabled={chiDoc} onChange={(e) => doi(i, 'phep', e.target.value)} className="o-nhap !h-9 !w-32 text-[13px]" aria-label="Phép so sánh">
              {PHEP.map(([k, t]) => <option key={k} value={k}>{t}</option>)}</select>
            <input value={b.gia_tri} disabled={chiDoc} onChange={(e) => doi(i, 'gia_tri', e.target.value)} placeholder="Giá trị" className="o-nhap !h-9 text-[13px]" aria-label="Giá trị" />
          </div>
        </div>
      ))}
      {!chiDoc && ds.length < 8 && <button onClick={() => sua({ ...c, nhanh: [...ds, { id: ma('b'), truong: '', phep: '=', gia_tri: '' }] })} className="nut nut-phu w-full"><Plus className="size-4" aria-hidden />Thêm nhánh</button>}
    </div>
  );
}

function CauHinhCanh({ canh, nguon, dsVaiTro, dsCongTy, sua, chiDoc }) {
  const c = canh.data?.cau_hinh || {};
  const doi = (k) => (e) => sua({ ...c, [k]: e.target.value });
  const laBanGiao = nguon?.type === 'module';
  return (
    <div className="space-y-4">
      <p className="rounded-lg bg-accent-50 p-3 text-[12.5px] text-navy-800">
        {laBanGiao ? 'Khi bản ghi tới giai đoạn này, hệ thống tạo bản ghi mới ở bước đích và giao cho người dưới đây.' : 'Đường đi tiếp sau bước logic.'}</p>
      <O nhan="Giao cho">
        <select value={c.giao_cho || ''} disabled={chiDoc} onChange={doi('giao_cho')} className="o-nhap">
          <option value="nguoi_phu_trach_nguon">Người phụ trách ở bước trước</option>
          {dsVaiTro.map((v) => <option key={v.ma} value={`vai_tro:${v.ma}`}>Vai trò: {v.ten}</option>)}
        </select>
      </O>
      {laBanGiao && <>
        <O nhan="Công ty nhận" goiY="Bàn giao sang công ty khác vẫn chỉ trong hệ sinh thái này.">
          <select value={c.cong_ty_dich || ''} disabled={chiDoc} onChange={doi('cong_ty_dich')} className="o-nhap">
            <option value="cung_cong_ty">Cùng công ty với bản ghi gốc</option>
            <option value="chon_khi_ban_giao">Người bàn giao chọn lúc chuyển (tạm thời: cùng công ty)</option>
            {dsCongTy.map((x) => <option key={x.id} value={x.id}>{x.ten}</option>)}
          </select>
        </O>
        <O nhan="Bên giao được xem gì sau khi bàn giao" goiY="Không bao giờ thấy tiền / dữ liệu nhạy cảm của bên nhận.">
          <select value={c.nguon_duoc_xem || ''} disabled={chiDoc} onChange={doi('nguon_duoc_xem')} className="o-nhap">
            <option value="tom_tat">Tóm tắt: giai đoạn hiện tại, ngày hẹn</option>
            <option value="khong">Không xem gì</option>
          </select>
        </O>
      </>}
    </div>
  );
}

/** Bảng bên phải khi chọn một nút / một đường nối (kiểu Dify). */
export default function BangCauHinh({ chon, nodes, dsModule, dsVaiTro, dsCongTy, suaNut, suaCanh, xoa, dong, chiDoc }) {
  const laCanh = chon.kieu === 'canh';
  const nut = laCanh ? null : chon.muc;
  const c = nut?.data?.cau_hinh || {};
  const suaCH = (ch) => suaNut(nut.id, { cau_hinh: ch });
  const m = nut?.type === 'module' ? dsModule.find((x) => x.id === nut.data.module_id) : null;
  const meta = laCanh ? null : nut.type === 'module' ? { ten: m?.ten || 'Module', icon: iconModule(m), mau: (MAU[m?.mau] || MAU.xam).dam } : NUT_LOGIC[nut.type];
  const Icon = meta?.icon;
  return (
    <aside className="absolute bottom-3 right-3 top-3 z-10 flex w-[340px] max-w-[calc(100%-1.5rem)] flex-col overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-[0_12px_32px_-8px_rgba(15,23,42,.25)]">
      <div className="flex items-center gap-2.5 border-b border-slate-100 px-4 py-3">
        {Icon && <span className={clsx('flex size-8 items-center justify-center rounded-lg text-white', meta.mau)}><Icon className="size-4" aria-hidden /></span>}
        <div className="min-w-0 flex-1"><div className="truncate font-semibold">{laCanh ? 'Đường nối / bàn giao' : meta.ten}</div>
          <div className="text-[11px] uppercase tracking-wide text-slate-400">{laCanh ? 'Cấu hình chuyển tiếp' : nut.type === 'module' ? 'Nút module' : 'Nút logic'}</div></div>
        {!chiDoc && <button onClick={xoa} className="rounded-lg p-2 text-slate-400 hover:bg-rose-50 hover:text-rose-600" aria-label="Xoá"><Trash2 className="size-4" /></button>}
        <button onClick={dong} className="rounded-lg p-2 text-slate-400 hover:bg-slate-100" aria-label="Đóng bảng cấu hình"><X className="size-4" /></button>
      </div>
      <div className="flex-1 overflow-y-auto p-4">
        {laCanh && <CauHinhCanh canh={chon.muc} nguon={nodes.find((n) => n.id === chon.muc.source)} dsVaiTro={dsVaiTro} dsCongTy={dsCongTy} sua={(ch) => suaCanh(chon.muc.id, ch)} chiDoc={chiDoc} />}
        {nut?.type === 'module' && <CauHinhModule nut={nut} dsModule={dsModule} sua={(p) => suaNut(nut.id, p)} chiDoc={chiDoc} />}
        {nut?.type === 're_nhanh' && <CauHinhReNhanh c={c} sua={suaCH} chiDoc={chiDoc} />}
        {nut?.type === 'duyet' && (
          <O nhan="Vai trò được duyệt" goiY="Người có vai trò này ở công ty của bản ghi sẽ thấy nút Đồng ý / Từ chối.">
            <select value={c.vai_tro || ''} disabled={chiDoc} onChange={(e) => suaCH({ ...c, vai_tro: e.target.value })} className="o-nhap">
              <option value="">— Chọn vai trò —</option>{dsVaiTro.map((v) => <option key={v.ma} value={v.ma}>{v.ten}</option>)}</select>
          </O>)}
        {nut?.type === 'thong_bao' && (
          <div className="space-y-4">
            <O nhan="Gửi cho">
              <select value={c.gui_cho || ''} disabled={chiDoc} onChange={(e) => suaCH({ ...c, gui_cho: e.target.value })} className="o-nhap">
                <option value="nguoi_phu_trach">Người phụ trách bản ghi</option>
                {dsVaiTro.map((v) => <option key={v.ma} value={`vai_tro:${v.ma}`}>Vai trò: {v.ten}</option>)}</select>
            </O>
            <O nhan="Nội dung"><textarea rows={4} value={c.noi_dung || ''} disabled={chiDoc} onChange={(e) => suaCH({ ...c, noi_dung: e.target.value })} placeholder="Ví dụ: Đơn đã chốt, chuẩn bị bóc tách kỹ thuật" className="o-nhap !h-auto py-2" /></O>
          </div>)}
        {nut?.type === 'ghi_chu' && (
          <O nhan="Màu giấy">
            <div className="flex gap-2">{Object.entries(GIAY_NOTE).map(([k, cls]) => (
              <button key={k} disabled={chiDoc} onClick={() => suaCH({ ...c, mau: k })} aria-label={`Màu ${k}`}
                className={clsx('size-8 rounded-lg border-2', cls, (c.mau || 'vang') === k && '!border-navy-900')} />))}</div>
          </O>)}
      </div>
    </aside>
  );
}
