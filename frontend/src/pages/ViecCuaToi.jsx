/**
 * Việc của tôi (189, docs/16 nhánh II): mọi việc ban_ghi_viec chưa xong giao cho tôi, trên thẻ còn mở của công ty đang chọn,
 * qua mọi module tôi xem được. Nhóm Quá hạn / Hôm nay / Sắp tới / Không hạn. Tích xong tại chỗ (route việc sẵn có — cần quyền sửa thẻ).
 */
import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Loader2 } from 'lucide-react';
import api, { loiCua } from '../lib/api';
import { useAuth } from '../lib/auth';
import { ngayVN } from '../lib/dinhDang';
import { nhomHan } from '../lib/module';
import { BaoLoi, DauTrang, Nhan } from '../components/HuyHieu';

const NHOM = [['qua_han', 'Quá hạn', 'do'], ['hom_nay', 'Hôm nay', 'vang'], ['sap_toi', 'Sắp tới', 'lam'], ['khong_han', 'Không hạn', 'xam']];
const nhomCua = (han) => { const n = nhomHan(han); return n === 'tuan_nay' || n === 'sau' ? 'sap_toi' : n; };

export default function ViecCuaToi() {
  const { congTy } = useAuth();
  const [ds, setDs] = useState(null);
  const [loi, setLoi] = useState('');
  const [dang, setDang] = useState(null);   // id việc đang lưu
  const tai = useCallback(() => {
    if (!congTy?.id) return;
    api.get('/theo-doi-module/viec-cua-toi', { params: { cong_ty_id: congTy.id } })
      .then((r) => { setDs(r.data); setLoi(''); }).catch((e) => { setDs(false); setLoi(loiCua(e)); });
  }, [congTy?.id]);
  useEffect(() => { setDs(null); tai(); }, [tai]);

  async function xong(v) {
    setDang(v.id); setLoi('');
    try { await api.patch(`/ban-ghi/${v.ban_ghi_id}/viec/${v.id}`, { xong: true }); setDs((x) => x.filter((y) => y.id !== v.id)); }
    catch (e) { setLoi(loiCua(e)); } finally { setDang(null); }
  }

  return (
    <div className="p-4 md:p-8">
      <DauTrang duong={['CRM', 'Việc của tôi']} tieuDe="Việc của tôi" phu={congTy && <Nhan mau="lam">{congTy.ten}</Nhan>} />
      <p className="-mt-3 mb-5 text-[14px] text-slate-500">Việc chưa xong được giao cho bạn trên các thẻ còn mở, mọi module bạn xem được.</p>
      <BaoLoi>{loi}</BaoLoi>
      {ds === null && <div className="h-72 animate-pulse rounded-2xl bg-slate-100" />}
      {ds && !ds.length && <p className="the p-10 text-center text-[13px] text-slate-500">Bạn không còn việc nào chưa xong. Việc mới được giao sẽ hiện ở đây.</p>}
      {ds && ds.length > 0 && (
        <div className="space-y-4">
          {NHOM.map(([k, ten, mau]) => {
            const nhom = ds.filter((v) => nhomCua(v.han) === k);
            if (!nhom.length) return null;
            return (
              <section key={k} className="the overflow-hidden" aria-label={ten}>
                <h2 className="flex items-center gap-2 border-b border-slate-100 bg-slate-50/60 px-5 py-3.5 text-[16px] font-semibold">
                  {ten}<span className="so text-[13px] font-normal text-slate-500">({nhom.length})</span></h2>
                <ul className="divide-y divide-slate-100">
                  {nhom.map((v) => (
                    <li key={v.id} className="flex flex-wrap items-center gap-x-3 gap-y-1.5 px-5 py-3">
                      {dang === v.id ? <Loader2 className="size-4 shrink-0 animate-spin text-accent-600" aria-hidden />
                        : <input type="checkbox" checked={false} disabled={!!dang} onChange={() => xong(v)}
                            className="size-4 shrink-0 accent-accent-600" aria-label={`Đánh dấu xong: ${v.tieu_de}`} />}
                      <div className="min-w-0 flex-1 basis-60">
                        <p className="font-semibold text-slate-900">{v.tieu_de}</p>
                        <Link to={`/modules/${v.module_ma}?record=${v.ban_ghi_id}`} className="so text-[13px] text-slate-500 hover:text-accent-700 hover:underline">
                          {v.module} #{v.so} · {v.the}</Link>
                      </div>
                      {v.buoc && <span className="text-[12px] text-slate-500">{v.buoc}</span>}
                      {v.checklist?.length > 0 && <span className="so text-[12px] text-slate-500">{v.checklist.filter((m) => m.xong).length}/{v.checklist.length}</span>}
                      {v.ps_nguon && <Nhan mau="lam">Phát sinh</Nhan>}
                      {v.cung_lam && <Nhan mau="lam">Cùng làm</Nhan>}
                      {v.han && <Nhan mau={mau}><span className="so">{ngayVN(v.han)}{v.han_gio && ` ${v.han_gio}`}</span></Nhan>}
                    </li>))}
                </ul>
              </section>
            );
          })}
        </div>
      )}
      {ds && ds.length >= 500 && <p className="mt-3 text-[12px] text-slate-500">Chỉ hiện 500 việc gần hạn nhất.</p>}
    </div>
  );
}
