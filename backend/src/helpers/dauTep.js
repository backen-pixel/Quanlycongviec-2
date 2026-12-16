/**
 * Kiểm đầu tệp (magic bytes) có khớp đuôi không — bai-hoc.md 5.1 #13: tệp minh chứng ".xlsx" nội dung giả vẫn qua vì SQL chỉ kiểm đuôi.
 * dungDauTep(ten, buf): true = khớp · false = sai định dạng · null = đuôi không kiểm được (csv, dxf, heic…: chữ thuần / định dạng phức tạp).
 */
const tu = (lech, ...byte) => ({ lech, byte });   // mẫu: các byte bắt đầu ở vị trí `lech`
const ZIP = [tu(0, 0x50, 0x4b, 0x03, 0x04)];
const OLE = [tu(0, 0xd0, 0xcf, 0x11, 0xe0)];
const FTYP = [tu(4, 0x66, 0x74, 0x79, 0x70)];     // "ftyp" (mp4, mov)
const DAU = {
  pdf: [tu(0, 0x25, 0x50, 0x44, 0x46)],
  png: [tu(0, 0x89, 0x50, 0x4e, 0x47)],
  jpg: [tu(0, 0xff, 0xd8, 0xff)], jpeg: [tu(0, 0xff, 0xd8, 0xff)],
  gif: [tu(0, 0x47, 0x49, 0x46, 0x38)],
  webp: [tu(8, 0x57, 0x45, 0x42, 0x50)],         // "WEBP"
  xlsx: ZIP, docx: ZIP, pptx: ZIP, xls: OLE, doc: OLE,
  dwg: [tu(0, 0x41, 0x43, 0x31, 0x30)],          // "AC10"
  mp4: FTYP, mov: FTYP,
  webm: [tu(0, 0x1a, 0x45, 0xdf, 0xa3)],
};

const mauCua = (ten) => DAU[String(ten || '').toLowerCase().match(/\.([a-z0-9]+)$/)?.[1]];
/** Đuôi này có mẫu đầu tệp để kiểm không. */
const kiemDuoc = (ten) => !!mauCua(ten);

function dungDauTep(ten, buf) {
  const mau = mauCua(ten);
  if (!mau) return null;
  return mau.some(({ lech, byte }) => byte.every((b, i) => buf[lech + i] === b));
}

module.exports = { dungDauTep, kiemDuoc };
