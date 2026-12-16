-- 602: LƯỚI TRỤC CHÍNH × 4 LUỒNG của trang một dự án (docs/36 B1, C1, C4 — làm theo bản vẽ thử design/prototype-truc-chinh-du-an.html).
--   luoi_truc_du_an(p_deal) — hàm ĐỌC, gom thứ chi_tiet_du_an (285) chưa trả để giao diện xếp việc vào ô (chặng × luồng):
--   · chang_deal: chặng trục chính (598) của cột deal đang đứng. Cột không gắn cờ thuộc chặng của cột có cờ gần nhất PHÍA TRƯỚC
--       (cùng pipeline, theo thu_tu); trước mọi cột có cờ → null. Chỉ khi mình xem đủ deal.
--   · viec: { id việc: { chang, luong } } cho việc trên thẻ mình xem đủ.
--       luong: 'tien' khi việc phát sinh giao Kế toán (ps_vai 538); thẻ CRM → 'hua'; thẻ Sản xuất / Lắp đặt → 'lam'.
--       chang: thẻ CRM → chặng của cột có cùng ma_chuan với việc (cùng pipeline thẻ đang đi), cùng luật "cột có cờ phía trước";
--              Sản xuất → 'san_xuat'; Lắp đặt → 'dang_lap'; không suy được → null (giao diện xếp vào chặng đang làm).
--   · vat_tu: yêu cầu vật tư (264) chưa huỷ của thẻ mình xem đủ — luồng Mua hàng. Trên deal (mua sớm, 299) → 'chot_ban_ve'; trên thẻ SX → 'san_xuat'.
--   Quyền + chuỗi thẻ lấy nguyên từ chi_tiet_du_an (gọi nó: không có quyền thì cùng câu lỗi), như 450. KHÔNG thấy thêm thẻ, không tiền.
--   KHÔNG NỚI. Không sửa hàm nào. Hoàn tác: 602_luoi_truc_du_an_rollback.sql.

create function public.luoi_truc_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare v jsonb := public.chi_tiet_du_an(p_deal); v_ids uuid[]; v_duoc uuid[]; v_buoc uuid;
begin
  v_ids := p_deal || array(select (e ->> 'id')::uuid from jsonb_array_elements(v -> 'the') e);
  select coalesce(array_agg(i), '{}') into v_duoc from unnest(v_ids) i where public.co_quyen_ban_ghi(i, 'xem');
  select buoc_id into v_buoc from public.ban_ghi where id = p_deal;
  return (
    with cot as (   -- mọi cột CRM của deal (mọi pipeline của module) kèm chặng theo luật "cột có cờ gần nhất phía trước"
      select c.id, c.pipeline_id, c.ma_chuan,
        (select g.chang_truc from public.module_buoc g where g.pipeline_id = c.pipeline_id and g.chang_truc is not null
           and g.dang_hoat_dong and g.thu_tu <= c.thu_tu order by g.thu_tu desc limit 1) as chang
      from public.module_buoc c where c.module_id = (select module_id from public.ban_ghi where id = p_deal))
    select jsonb_build_object(
      'chang_deal', case when p_deal = any (v_duoc) then (select cot.chang from cot where cot.id = v_buoc) end,
      'viec', (select coalesce(jsonb_object_agg(x.id, jsonb_build_object('chang', x.chang, 'luong', x.luong)), '{}') from (
          select vi.id,
            case when vi.ps_vai = 'ke_toan' then 'tien' when m.ma = 'crm' then 'hua' else 'lam' end as luong,
            case m.ma when 'san_xuat' then 'san_xuat' when 'ldvc' then 'dang_lap'
              else (select cot.chang from cot join public.module_buoc cur on cur.id = b.buoc_id
                    where cot.pipeline_id = cur.pipeline_id and cot.ma_chuan = vi.ma_chuan limit 1) end as chang
          from public.ban_ghi_viec vi join public.ban_ghi b on b.id = vi.ban_ghi_id join public.module m on m.id = b.module_id
          where vi.ban_ghi_id = any (v_duoc)) x),
      'vat_tu', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'so_luong', y.so_luong, 'don_vi', y.don_vi,
            'trang_thai', y.trang_thai, 'chang', case when y.ban_ghi_id = p_deal then 'chot_ban_ve' else 'san_xuat' end) order by y.tao_luc), '[]')
          from public.yeu_cau_vat_tu y where y.ban_ghi_id = any (v_duoc) and y.trang_thai <> 'huy')));
end $function$;

revoke execute on function public.luoi_truc_du_an(uuid) from public, anon;
grant execute on function public.luoi_truc_du_an(uuid) to authenticated;

