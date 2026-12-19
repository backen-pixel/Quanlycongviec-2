import { useEffect, useState } from 'react';

/** Giờ 24h gõ HH:MM (ô <input type="time"> của trình duyệt hiện SA/CH theo máy — trái docs/05 mục 7); chỉ báo ra khi đủ giờ hợp lệ.
 *  onChange(chuỗi 'HH:MM'). choRong: xoá hết chữ thì báo '' (giờ không bắt buộc). Dùng ở Lịch làm việc, Điều phối lắp, Báo cáo ngày. */
export default function OGio24({ value, onChange, choRong = false, ...rest }) {
  const [chu, setChu] = useState((value || '').slice(0, 5));
  useEffect(() => { setChu((value || '').slice(0, 5)); }, [value]);
  return <input {...rest} type="text" inputMode="numeric" maxLength={5} placeholder="HH:MM" value={chu} pattern="([01]\d|2[0-3]):[0-5]\d" title="Giờ dạng 24h, ví dụ 17:00"
    onChange={(e) => {
      const so = e.target.value.replace(/\D/g, '').slice(0, 4); const c = so.length > 2 ? `${so.slice(0, 2)}:${so.slice(2)}` : so;
      setChu(c);
      if (/^([01]\d|2[0-3]):[0-5]\d$/.test(c)) onChange(c); else if (!c && choRong) onChange('');
    }} />;
}
