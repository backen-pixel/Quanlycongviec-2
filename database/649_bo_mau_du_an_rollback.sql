-- Hoàn tác 649: bỏ bộ mẫu dự án. Việc đã sinh trên deal GIỮ NGUYÊN (mất cột du_an_mau_id, chang_truc, luong — lưới xếp lại theo luật cũ).
begin;

drop trigger sinh_viec_mau_du_an on public.ban_ghi;
drop trigger sinh_viec_mau_du_an on public.ban_ghi_lien_ket;
drop function public.viec_mau_du_an_theo_the();
drop function public.chay_viec_mau_du_an(uuid);
drop function public.chang_du_an(uuid);
drop function public.luu_du_an_viec_mau(uuid, jsonb);
drop function public.xoa_du_an_viec_mau(uuid);

-- thân 621
create or replace function public.luoi_truc_du_an(p_deal uuid) returns jsonb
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
            case when vi.ps_vai = 'ke_toan' or vi.viec_he_thong is not null then 'tien' when m.ma = 'crm' then 'hua' else 'lam' end as luong,
            case when vi.viec_he_thong = 'kt_coc' then 'coc' when vi.viec_he_thong = 'kt_hd_cuoi' then 'cho_thu_tien'
              when m.ma = 'san_xuat' then 'san_xuat' when m.ma = 'ldvc' then 'dang_lap'
              else (select cot.chang from cot join public.module_buoc cur on cur.id = b.buoc_id
                    where cot.pipeline_id = cur.pipeline_id and cot.ma_chuan = vi.ma_chuan limit 1) end as chang
          from public.ban_ghi_viec vi join public.ban_ghi b on b.id = vi.ban_ghi_id join public.module m on m.id = b.module_id
          where vi.ban_ghi_id = any (v_duoc)) x),
      'vat_tu', (select coalesce(jsonb_agg(jsonb_build_object('id', y.id, 'ten', y.ten, 'so_luong', y.so_luong, 'don_vi', y.don_vi,
            'trang_thai', y.trang_thai, 'the', y.ban_ghi_id, 'chang', case when y.ban_ghi_id = p_deal then 'chot_ban_ve' else 'san_xuat' end,
            've_ngay', (select d.ngay_hen_giao from public.don_mua_dong l join public.don_mua d on d.id = l.don_mua_id
                        where l.yeu_cau_id = y.id and d.trang_thai <> 'huy' order by d.ngay_hen_giao desc nulls last limit 1),
            'can_ngay', coalesce(y.can_ngay, b.ngay_xong_kh, b.ngay_lap),
            'can_theo', case when y.can_ngay is not null then 'yeu_cau' when b.ngay_xong_kh is not null then 'xuong_xong' when b.ngay_lap is not null then 'ngay_lap' end)
            order by y.tao_luc), '[]')
          from public.yeu_cau_vat_tu y join public.ban_ghi b on b.id = y.ban_ghi_id where y.ban_ghi_id = any (v_duoc) and y.trang_thai <> 'huy')));
end $function$;

drop index public.ban_ghi_viec_du_an_mau;
alter table public.ban_ghi_viec drop column du_an_mau_id, drop column chang_truc, drop column luong;
drop function public.so_chang_truc(text);
drop table public.du_an_viec_mau;

delete from public.schema_migrations where ten = '649_bo_mau_du_an';
commit;
