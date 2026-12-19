// Câu gợi ý của Trợ lý AI (frontend/src/lib/goiYAi.js) không được thành câu AI không trả lời nổi:
// mỗi câu phải có trong bộ kiểm (scripts/ai-cau-hoi.json), bộ kiểm chỉ nhắc công cụ có thật, câu "ở đâu / thế nào" phải tra ra việc trong kho.
const test = require('node:test');
const assert = require('node:assert');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const CAU = require('../scripts/ai-cau-hoi.json');
const { THEO_TEN } = require('../src/ai/congCu');
const { timHuongDan, manHinh } = require('../src/ai/huongDan');

const napGoiY = () => import(pathToFileURL(path.join(__dirname, '../../frontend/src/lib/goiYAi.js')));
const MD = [{ ma: 'crm', ten: 'CRM' }, { ma: 'san_xuat', ten: 'Sản xuất' }, { ma: 'ldvc', ten: 'Lắp đặt – Vận chuyển' }];

test('bộ kiểm: công cụ và màn nhắc tới đều có thật', () => {
  for (const c of CAU) {
    for (const t of c.can_cong_cu || []) assert.ok(THEO_TEN[t], `"${c.cau}": không có công cụ ${t}`);
    if (c.duong_dan) assert.ok(manHinh(c.duong_dan), `"${c.cau}": ${c.duong_dan} không phải màn nào`);
  }
});

test('mỗi câu gợi ý trên web có trong bộ kiểm, đúng màn của nó', async () => {
  const { HOM_NAY, THE_DANG_MO, GOI_Y_CHUNG, GOI_Y_THEO_MAN } = await napGoiY();
  const co = (cau, man) => CAU.some((c) => c.cau === cau && (!man || c.duong_dan === man));
  for (const cau of [HOM_NAY, THE_DANG_MO, ...GOI_Y_CHUNG]) assert.ok(co(cau), `Thiếu "${cau}" trong scripts/ai-cau-hoi.json`);
  for (const [man, ds] of GOI_Y_THEO_MAN) {
    assert.ok(manHinh(man), `${man} không phải màn nào`);
    assert.ok(ds.length >= 2 && ds.length <= 4, `${man}: 2–4 câu`);
    for (const cau of ds) assert.ok(co(cau), `Thiếu "${cau}" trong scripts/ai-cau-hoi.json`);
  }
});

test('câu gợi ý dạng hướng dẫn tra ra việc trong kho (không cần mô hình)', async () => {
  const { GOI_Y_CHUNG, GOI_Y_THEO_MAN } = await napGoiY();
  const goiY = new Set([...GOI_Y_CHUNG, ...GOI_Y_THEO_MAN.flatMap(([, ds]) => ds)]);
  const huongDan = CAU.filter((c) => goiY.has(c.cau) && c.can_cong_cu?.includes('huong_dan'));
  assert.ok(huongDan.length >= 8, 'đọc được câu hướng dẫn');
  for (const c of huongDan) assert.ok(timHuongDan(c.cau, MD).length, `Kho hướng dẫn không có việc nào khớp "${c.cau}"`);
});
