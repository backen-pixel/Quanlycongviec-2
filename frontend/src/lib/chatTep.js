import { layClient } from './chat';

// Tệp chat nằm trong bucket riêng tư "chat/<hội thoại>/<ngẫu nhiên>/<tên>"; quyền đọc / tải lên kiểm trong DB (chỉ thành viên).
const KHO = 'chat';
export const TOI_DA = 20 * 1024 * 1024;
const daKy = new Map(); // đường dẫn → { url, het }

export const coTep = (n) => (n < 1024 ? `${n} B` : n < 1048576 ? `${Math.round(n / 1024)} KB` : `${(n / 1048576).toFixed(1)} MB`);
export const laAnh = (t) => (t.loai || '').startsWith('image/');

export function tenAnToan(ten) {
  const s = ten.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').replace(/[^\w.-]+/g, '_');
  return s.slice(-120) || 'tep';
}

/** Link xem có hạn (1 giờ) cho nhiều tệp một lần; nhớ đệm tới gần hết hạn. */
export async function linkTep(duongs) {
  const can = [...new Set(duongs)].filter((d) => !(daKy.get(d)?.het > Date.now() + 120000));
  if (can.length) {
    const sb = await layClient();
    const { data } = await sb.storage.from(KHO).createSignedUrls(can, 3600);
    (data || []).forEach((x) => { if (x.signedUrl) daKy.set(x.path, { url: x.signedUrl, het: Date.now() + 3600000 }); });
  }
  return Object.fromEntries(duongs.map((d) => [d, daKy.get(d)?.url]));
}

export async function taiLen(htId, file) {
  if (file.size > TOI_DA) throw new Error(`"${file.name}" lớn hơn 20 MB`);
  const sb = await layClient();
  const duong = `${htId}/${crypto.randomUUID()}/${tenAnToan(file.name)}`;
  const { error } = await sb.storage.from(KHO).upload(duong, file, { contentType: file.type || 'application/octet-stream', upsert: false });
  if (error) throw new Error(/mime|type/i.test(error.message) ? `Không gửi được loại tệp "${file.name}"` : `Không tải lên được "${file.name}"`);
  return { duong, ten: file.name };
}

/** Chuyển tiếp: tải tệp gốc về rồi tải lên thư mục cuộc trò chuyện đích (quyền đọc theo từng cuộc trò chuyện). */
export async function chepTep(tep, denHt) {
  const sb = await layClient();
  const { data, error } = await sb.storage.from(KHO).download(tep.duong);
  if (error) throw new Error(`Không chép được "${tep.ten}"`);
  return taiLen(denHt, new File([data], tep.ten, { type: tep.loai || data.type }));
}
