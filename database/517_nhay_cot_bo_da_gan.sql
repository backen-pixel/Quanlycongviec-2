-- 517: VÁ NÊN SỬA V2-N1 (docs/soat/luong.md, vòng 2) — nhảy cột ở Sản xuất / Lắp đặt / phần không nhóm cột vẫn lọt.
--   Trước: 516 chỉ xét mẫu việc chặn khi thẻ CHƯA gắn bộ. Thẻ SX tạo ra là gắn bộ ngay, nhưng việc của cột sau chỉ sinh khi thẻ vào cột đó
--   (235 ma_bo_viec: chỉ CRM có nhóm cột mới sinh trước) → 485 không thấy việc nào, 516 bỏ qua vì bộ đã gắn → kéo thẳng sang "Hoàn thành" lọt.
--   · chan_nhay_viec (thân 516): xét mẫu việc chặn ở cột bị bỏ qua của bộ ĐÃ GẮN cùng loại cột đích (chưa gắn thì bộ sẽ gắn — bo_tu_dong, như 516),
--     bỏ mẫu mà thẻ đã có việc sinh từ nó (việc đó đã được 485 xét: chưa xong thì chặn ở trên, xong rồi thì không chặn).
--   · Giữ nguyên mọi miễn của 485 / 516: không đăng nhập (thợ chạy nền), đổi cột từ trigger khác, bước tự chuyển của cột cờ 056, đổi pipeline.
--   Không sửa chuyen_buoc (5 hàm chung). Không nới quyền: chỉ thêm điều kiện chặn. Hoàn tác: 517_nhay_cot_bo_da_gan_rollback.sql.
begin;

create or replace function public.chan_nhay_viec() returns trigger
language plpgsql security definer set search_path = '' as $$
declare cu public.module_buoc; v_ma text[]; v_chan text; v_loai text; v_bo uuid[];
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
  -- 516 + 517: mẫu việc chặn ở cột bị bỏ qua mà thẻ chưa có việc sinh từ nó — của bộ đã gắn cùng loại cột đích, chưa gắn thì bộ sẽ gắn (253: bo_tu_dong)
  if not exists (select 1 from public.module where id = new.module_id and chuc_nang @> '{"viec": true}') then return new; end if;
  v_loai := public.loai_bo_cua_ma(new.module_id, (select ma_chuan from public.module_buoc where id = new.buoc_id));
  v_bo := coalesce((select array_agg(g.bo_id) from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id
                    where g.ban_ghi_id = new.id and x.loai = v_loai), array[public.bo_tu_dong(new.id, v_loai)]);
  select string_agg('"' || m.tieu_de || '"', ', ' order by m.thu_tu) into v_chan from public.module_viec_mau m
  where m.bo_id = any (v_bo) and m.chan_chuyen and m.ma_chuan = any (v_ma)
    and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = new.id and v.mau_id = m.id);
  if v_chan is not null then
    raise exception 'Chưa chuyển được sang "%": đi qua giai đoạn "%" trước — còn việc % phải làm xong',
      (select ten from public.module_buoc where id = new.buoc_id),
      (select g.ten from public.module_buoc g join public.module_viec_mau m on m.ma_chuan = g.ma_chuan
       where g.pipeline_id = cu.pipeline_id and g.dang_hoat_dong and g.loai <> 'huy' and m.bo_id = any (v_bo) and m.chan_chuyen and m.ma_chuan = any (v_ma)
         and not exists (select 1 from public.ban_ghi_viec v where v.ban_ghi_id = new.id and v.mau_id = m.id)
       order by g.thu_tu limit 1),
      v_chan;
  end if;
  return new;
end $$;
revoke execute on function public.chan_nhay_viec() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('517_nhay_cot_bo_da_gan');

commit;
