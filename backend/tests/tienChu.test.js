// Số tiền bằng chữ trên tờ in chứng từ (frontend/src/lib/tienChu.js — module ES, nạp bằng import()).
const test = require('node:test');
const assert = require('node:assert');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

test('đọc số tiền bằng chữ tiếng Việt', async () => {
  const { tienBangChu } = await import(pathToFileURL(path.join(__dirname, '../../frontend/src/lib/tienChu.js')).href);
  const dung = {
    0: 'Không đồng',
    5: 'Năm đồng',
    15: 'Mười lăm đồng',
    21: 'Hai mươi mốt đồng',
    105: 'Một trăm linh năm đồng',
    1000: 'Một nghìn đồng',
    1005000: 'Một triệu không trăm linh năm nghìn đồng',
    1000001: 'Một triệu không trăm linh một đồng',
    4644000: 'Bốn triệu sáu trăm bốn mươi bốn nghìn đồng',
    1500000000: 'Một tỷ năm trăm triệu đồng',
    2000000005: 'Hai tỷ không trăm linh năm đồng',
    1000000000000: 'Một nghìn tỷ đồng',
    '25000000': 'Hai mươi lăm triệu đồng',
  };
  for (const [so, chu] of Object.entries(dung)) assert.strictEqual(tienBangChu(so), chu, so);
  assert.strictEqual(tienBangChu(-1000), 'Âm một nghìn đồng');
  assert.strictEqual(tienBangChu(null), 'Không đồng');
});
