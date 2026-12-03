-- Hoàn tác 476: trả thân 471 của su_co_truoc_them (phát sinh có phí / giảm loại "Sự cố…" trên thẻ Lắp đặt lại tự thành sự cố).
--   Dòng ghi trong lúc 476 chạy giữ nguyên (phát sinh thường).
begin;

create or replace function public.su_co_truoc_them() returns trigger
language plpgsql set search_path = '' as $$
declare b public.ban_ghi; v_muc text := nullif(current_setting('app.su_co', true), '');
begin
  select * into b from public.ban_ghi where id = new.ban_ghi_id;
  if (select ma from public.module where id = b.module_id) is distinct from 'ldvc' then return new; end if;
  if v_muc is null and new.loai_ten not like 'Sự cố%' then return new; end if;
  new.su_co := case when coalesce(v_muc, 'tai_cho') = 'tai_cho' and (new.co_phi or new.so_ngay_han is not null) then 'anh_huong' else coalesce(v_muc, 'tai_cho') end;
  perform public.bao_tin_su_co(b, new.su_co, 'Sự cố ở ' || public.nhan_ban_ghi(b) || ' ('
    || case new.su_co when 'tai_cho' then 'xử lý tại chỗ' when 'anh_huong' then 'ảnh hưởng ngày hoặc tiền' else 'thiếu / sai hàng' end || '): '
    || coalesce(new.ghi_chu, new.loai_ten) || coalesce(' · ảnh hưởng hạn +' || new.so_ngay_han || ' ngày', ''));
  return new;
end $$;
revoke execute on function public.su_co_truoc_them() from public, anon, authenticated;

commit;
