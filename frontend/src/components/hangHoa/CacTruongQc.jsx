/** 563: các ô nhập theo mẫu quy cách của nhóm hàng (form hàng hoá, dòng hàng trên thẻ). gt = { mã: giá trị }, doi(gt mới). */
export default function CacTruongQc({ mau, gt, doi, tien = '' }) {
  const dat = (ma) => (e) => doi({ ...gt, [ma]: e.target.value });
  return (
    <div className="grid gap-3 sm:grid-cols-2">
      {(mau?.truong || []).map((t) => {
        const id = `qc-${tien}${t.ma}`;
        const v = gt?.[t.ma] ?? '';
        const nhan = <span className="nhan-truong">{t.nhan}{t.don_vi ? ` (${t.don_vi})` : ''}{t.bat_buoc && <span className="text-rose-600"> *</span>}</span>;
        if (t.kieu === 'chon' && !t.cho_go_khac) return (
          <label key={t.ma} className="block">{nhan}
            <select value={v} onChange={dat(t.ma)} className="o-nhap">
              <option value="">—</option>
              {/* giá trị cũ không còn trong danh sách vẫn hiện để không mất */}
              {v && !t.lua_chon?.includes(v) && <option value={v}>{v}</option>}
              {t.lua_chon?.map((l) => <option key={l}>{l}</option>)}
            </select></label>);
        return (
          <label key={t.ma} className="block">{nhan}
            <input value={v} onChange={dat(t.ma)} maxLength={100} list={t.kieu === 'chon' ? `${id}-ds` : undefined}
              inputMode={t.kieu === 'so' ? 'decimal' : undefined} className={`o-nhap${t.kieu === 'so' ? ' so text-right' : ''}`} />
            {t.kieu === 'chon' && <datalist id={`${id}-ds`}>{t.lua_chon?.map((l) => <option key={l} value={l} />)}</datalist>}</label>);
      })}
    </div>
  );
}
