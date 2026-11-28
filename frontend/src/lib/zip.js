/** Bộ ghi ZIP "store" (không nén) cho tải tất cả tệp của thẻ (243) — tệp đa số là ảnh / PDF đã nén sẵn, nén lại không lợi bao nhiêu.
 *  Tên tệp UTF-8 (cờ bit 11) để giữ dấu tiếng Việt. shortcut: ZIP32 — tổng < 4 GB, < 65535 tệp; nơi gọi đã chặn ở 300 MB. */
const BANG = (() => {
  const b = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    b[n] = c >>> 0;
  }
  return b;
})();

export function crc32(u8) {
  let c = 0xffffffff;
  for (let i = 0; i < u8.length; i++) c = BANG[(c ^ u8[i]) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

/** tep: [{ ten: 'thư mục/tên.pdf', du_lieu: Uint8Array }] → Blob application/zip. */
export function taoZip(tep, luc = new Date()) {
  const enc = new TextEncoder();
  const gio = (luc.getHours() << 11) | (luc.getMinutes() << 5) | (luc.getSeconds() >> 1);
  const ngay = ((luc.getFullYear() - 1980) << 9) | ((luc.getMonth() + 1) << 5) | luc.getDate();
  const than = [];
  const muc = [];
  let viTri = 0;
  let coMuc = 0;
  for (const t of tep) {
    const ten = enc.encode(t.ten);
    const crc = crc32(t.du_lieu);
    const n = t.du_lieu.length;
    const d = new DataView(new ArrayBuffer(30));
    d.setUint32(0, 0x04034b50, true); d.setUint16(4, 20, true); d.setUint16(6, 0x0800, true); d.setUint16(8, 0, true);
    d.setUint16(10, gio, true); d.setUint16(12, ngay, true); d.setUint32(14, crc, true); d.setUint32(18, n, true); d.setUint32(22, n, true);
    d.setUint16(26, ten.length, true); d.setUint16(28, 0, true);
    than.push(d, ten, t.du_lieu);
    const m = new DataView(new ArrayBuffer(46));
    m.setUint32(0, 0x02014b50, true); m.setUint16(4, 20, true); m.setUint16(6, 20, true); m.setUint16(8, 0x0800, true); m.setUint16(10, 0, true);
    m.setUint16(12, gio, true); m.setUint16(14, ngay, true); m.setUint32(16, crc, true); m.setUint32(20, n, true); m.setUint32(24, n, true);
    m.setUint16(28, ten.length, true); m.setUint32(42, viTri, true);   // các ô còn lại (extra, comment, đĩa, thuộc tính) = 0
    muc.push(m, ten);
    coMuc += 46 + ten.length;
    viTri += 30 + ten.length + n;
  }
  const c = new DataView(new ArrayBuffer(22));
  c.setUint32(0, 0x06054b50, true); c.setUint16(8, tep.length, true); c.setUint16(10, tep.length, true);
  c.setUint32(12, coMuc, true); c.setUint32(16, viTri, true);
  return new Blob([...than, ...muc, c], { type: 'application/zip' });
}
