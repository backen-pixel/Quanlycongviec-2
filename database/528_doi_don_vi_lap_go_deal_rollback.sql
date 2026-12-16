-- Hoàn tác 528: doi_doi_lap về thân 526 (đổi đơn vị lắp không gỡ đội cũ khỏi deal).
begin;

create or replace function public.doi_doi_lap() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_go uuid[]; n uuid; v_moi text; v_lich text; v_deal uuid;
begin
  -- chỉ đổi đội thật: đã có đội cũ, cùng công ty (đổi đơn vị lắp 402 / chuyển công ty 244 tự gỡ người và tự báo)
  if old.phu_trach_id is null or new.cong_ty_id is distinct from old.cong_ty_id or new.ket_thuc_luc is not null or new.da_xoa_luc is not null
     or (select ma from public.module where id = new.module_id) is distinct from 'ldvc' then
    return null;
  end if;
  with xoa as (delete from public.ban_ghi_nguoi where ban_ghi_id = new.id and vai = 'tham_gia' and nhan_vien_id is distinct from new.phu_trach_id
               returning nhan_vien_id)
  select array_agg(nhan_vien_id) into v_go from xoa;
  v_go := array(select distinct x from unnest(coalesce(v_go, '{}') || old.phu_trach_id) x where x is not null and x is distinct from new.phu_trach_id);
  -- 526 (soát C2): gỡ khỏi deal gốc đúng dòng do giao đội lắp thêm (279), trừ người còn đi thẻ Lắp đặt đang mở khác của deal
  v_deal := public.the_deal_goc(new.id);
  if v_deal is not null then
    delete from public.ban_ghi_nguoi n
    where n.ban_ghi_id = v_deal and n.vai = 'tham_gia' and n.do_lap_dat is not null and n.nhan_vien_id = any(v_go)
      and not exists (select 1 from public.ban_ghi l where l.id in (select public.ld_cua_deal(v_deal))
                        and (l.phu_trach_id = n.nhan_vien_id
                             or exists (select 1 from public.ban_ghi_nguoi m where m.ban_ghi_id = l.id and m.nhan_vien_id = n.nhan_vien_id)));
  end if;
  v_moi :=coalesce((select ho_ten from public.nhan_vien where id = new.phu_trach_id), 'chưa giao đội');
  v_lich := public.lich_the_lap(new);
  foreach n in array v_go loop
    continue when n = public.toi();
    perform public.gui_thong_bao(new.he_sinh_thai_id, n, left('Bạn không còn đi ' || public.nhan_ban_ghi(new) || ' — đã chuyển cho ' || v_moi
      || coalesce(' (' || v_lich || ')', ''), 500), new.id);
  end loop;
  if new.phu_trach_id is not null and new.phu_trach_id is distinct from public.toi() then
    perform public.gui_thong_bao(new.he_sinh_thai_id, new.phu_trach_id, left('Bạn được giao đội lắp ' || public.nhan_ban_ghi(new)
      || coalesce(' — ' || v_lich, '') || coalesce(' (thay ' || (select ho_ten from public.nhan_vien where id = old.phu_trach_id) || ')', ''), 500), new.id);
  end if;
  return null;
end $$;

delete from public.schema_migrations where ten = '528_doi_don_vi_lap_go_deal';

commit;
