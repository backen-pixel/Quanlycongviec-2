-- 516: VÁ CHẶN C2 (docs/soat/luong.md) — Lead kéo thẳng vào giữa Deal lọt chặn nhảy cột (485, lỗ H6).
--   Trước: chan_nhay_viec chỉ tìm việc ĐÃ CÓ trên thẻ. Lead chưa gắn bộ việc Deal → không có việc nào → cho qua; sau đó trigger after (253)
--   mới gắn bộ Deal và sinh việc của các cột đã bị bỏ qua ở trạng thái "chờ giai đoạn" → kẹt mãi.
--   · chan_nhay_viec (thân 485): thẻ CHƯA gắn bộ việc của loại cột đích (lead / deal) → xét thêm MẪU việc chặn của bộ sẽ được gắn
--     (bo_tu_dong, cùng cách 253 chọn) ở các cột bị bỏ qua. Câu lỗi không có chữ "cần làm xong việc" (việc chưa sinh, hộp việc chặn sẽ rỗng):
--     bảo người dùng đi qua cột đó trước.
--   · Giữ nguyên mọi miễn của 485: không đăng nhập (thợ chạy nền), đổi cột từ trigger khác, bước tự chuyển của cột cờ 056, đổi pipeline.
--   Không sửa chuyen_buoc (5 hàm chung). Không nới quyền: chỉ thêm điều kiện chặn. Hoàn tác: 516_nhay_cot_viec_mau_rollback.sql.
begin;

create or replace function public.chan_nhay_viec() returns trigger
language plpgsql security definer set search_path = '' as $$
declare cu public.module_buoc; v_ma text[]; v_chan text; v_loai text;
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
  -- 516: bộ việc của cột đích chưa gắn (Lead → giữa Deal) → mẫu việc chặn của bộ sẽ gắn (253: bo_tu_dong) ở cột bị bỏ qua
  v_loai := public.loai_bo_cua_ma(new.module_id, (select ma_chuan from public.module_buoc where id = new.buoc_id));
  if exists (select 1 from public.module where id = new.module_id and chuc_nang @> '{"viec": true}')
     and not exists (select 1 from public.ban_ghi_viec_bo g join public.module_viec_bo x on x.id = g.bo_id where g.ban_ghi_id = new.id and x.loai = v_loai) then
    select string_agg('"' || m.tieu_de || '"', ', ' order by m.thu_tu) into v_chan from public.module_viec_mau m
    where m.bo_id = public.bo_tu_dong(new.id, v_loai) and m.chan_chuyen and m.ma_chuan = any (v_ma);
    if v_chan is not null then
      raise exception 'Chưa chuyển được sang "%": đi qua giai đoạn "%" trước — còn việc % phải làm xong',
        (select ten from public.module_buoc where id = new.buoc_id),
        (select g.ten from public.module_buoc g join public.module_viec_mau m on m.ma_chuan = g.ma_chuan
         where g.pipeline_id = cu.pipeline_id and g.dang_hoat_dong and g.loai <> 'huy' and m.bo_id = public.bo_tu_dong(new.id, v_loai)
           and m.chan_chuyen and m.ma_chuan = any (v_ma) order by g.thu_tu limit 1),
        v_chan;
    end if;
  end if;
  return new;
end $$;
revoke execute on function public.chan_nhay_viec() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('516_nhay_cot_viec_mau');

commit;
