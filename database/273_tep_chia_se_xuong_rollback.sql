-- Hoàn tác 273: gỡ chia sẻ tệp CRM sang xưởng / lắp đặt (mất đánh dấu chia sẻ), ds_tep_ban_ghi về thân 240.
begin;
drop policy qlcv_ban_ghi_tep_chia_se on storage.objects;
drop function public.tep_tu_crm(uuid);
drop function public.chia_se_tep(uuid, boolean);
drop function public.tep_chia_se_xem_duoc(text);
drop function public.xem_duoc_qua_lenh(uuid);
create or replace function public.ds_tep_ban_ghi(p_ban_ghi uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc, 'viec_id', t.viec_id, 'viec', v.tieu_de) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi left join public.ban_ghi_viec v on v.id = t.viec_id
    where t.ban_ghi_id = p_ban_ghi);
end $$;
alter table public.ban_ghi_tep drop column chia_se_xuong;
commit;
