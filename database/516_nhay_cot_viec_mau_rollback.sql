-- Hoàn tác 516: trả thân 485 của chan_nhay_viec (chỉ xét việc đã có trên thẻ). Trigger giữ nguyên (của 485).
begin;

create or replace function public.chan_nhay_viec() returns trigger
language plpgsql security definer set search_path = '' as $$
declare cu public.module_buoc; v_ma text[]; v_chan text;
begin
  if new.buoc_id is not distinct from old.buoc_id or old.buoc_id is null then return new; end if;
  if public.toi() is null or pg_trigger_depth() > 1 then return new; end if;   -- đường hệ thống
  select * into cu from public.module_buoc where id = old.buoc_id;
  if cu.chuyen_sang is not null and (select nhom from public.module_buoc where id = new.buoc_id) = cu.chuyen_sang then return new; end if;
  v_ma := public.ma_bo_qua(old.buoc_id, new.buoc_id);
  if cardinality(v_ma) = 0 then return new; end if;
  select string_agg('"' || v.tieu_de || '"', ', ' order by v.tao_luc) into v_chan from public.ban_ghi_viec v
  where v.ban_ghi_id = new.id and v.chan_chuyen and v.xong_luc is null and v.ma_chuan = any (v_ma);
  if v_chan is not null then
    raise exception 'Chưa chuyển được sang "%": cần làm xong việc % (của giai đoạn bị bỏ qua)',
      (select ten from public.module_buoc where id = new.buoc_id), v_chan;
  end if;
  return new;
end $$;

delete from public.schema_migrations where ten = '516_nhay_cot_viec_mau';

commit;
