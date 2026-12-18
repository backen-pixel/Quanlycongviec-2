import { useRef } from 'react';
import { taoBoGhi } from './cuaGhi';

/**
 * Hook giữ một bộ nhớ request_id cho cả vòng đời component.
 * Dùng: const ghi = useCuaGhi(); await guiGhi(ghi, api, lenhChotKy, { id, version });  (xem lenhGhi.js)
 */
export function useCuaGhi() {
  const r = useRef(null);
  if (!r.current) r.current = taoBoGhi();
  return r.current;
}
