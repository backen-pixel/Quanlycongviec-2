/**
 * Giữ máy chủ thức trên gói Free của Render (ngủ sau 15 phút không có lượt truy cập):
 * cứ GIU_THUC_PHUT phút (mặc định 10 ở production) tự gọi /api/suc-khoe qua địa chỉ CÔNG KHAI.
 * Gọi qua địa chỉ web (APP_URL) thì đi qua cả Static Site lẫn API; thêm địa chỉ API riêng (API_URL_GOC) nếu có.
 * Chỉ giữ được khi đang thức — đã ngủ thì phải có lượt truy cập đánh thức trước. GIU_THUC_PHUT=0 để tắt.
 */
function diaChiGoi(env = process.env) {
  const ds = [env.APP_URL, env.API_URL_GOC || env.RENDER_EXTERNAL_URL]
    .filter((u) => /^https?:\/\//.test(u || ''))
    .map((u) => `${u.replace(/\/+$/, '')}/api/suc-khoe`);
  return [...new Set(ds)];
}

/** Gọi một lượt; trả [{ url, ok, ma }] — lỗi mạng không ném ra (lượt sau gọi tiếp). */
async function goiMotLuot(dsUrl, goiMang = fetch) {
  return Promise.all(dsUrl.map(async (url) => {
    try {
      const r = await goiMang(url, { signal: AbortSignal.timeout(30000), headers: { 'User-Agent': 'QLCV2-giu-thuc' } });
      return { url, ok: r.ok, ma: r.status };
    } catch (e) { return { url, ok: false, ma: e.name === 'TimeoutError' ? 'timeout' : 'loi_mang' }; }
  }));
}

/** Bật hẹn giờ; trả hàm dừng. Không có địa chỉ hoặc phút ≤ 0 thì không làm gì. */
function batGiuThuc({ env = process.env, goiMang = fetch, log = console } = {}) {
  const phut = Number(env.GIU_THUC_PHUT ?? (env.NODE_ENV === 'production' ? 10 : 0));
  const ds = diaChiGoi(env);
  if (!(phut > 0) || !ds.length) return () => {};
  const h = setInterval(async () => {
    for (const k of await goiMotLuot(ds, goiMang)) if (!k.ok) log.warn(`[giữ thức] ${k.url} → ${k.ma}`);
  }, phut * 60_000);
  h.unref();   // không giữ tiến trình sống chỉ vì hẹn giờ này
  log.log(`Giữ thức: gọi ${ds.join(', ')} mỗi ${phut} phút`);
  return () => clearInterval(h);
}

module.exports = { diaChiGoi, goiMotLuot, batGiuThuc };
