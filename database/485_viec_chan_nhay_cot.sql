-- 485: NHẢY CỘT PHẢI QUA CÙNG VIỆC CHẶN NHƯ ĐI TỪNG CỘT (bai-hoc.md 5.1 #3, ca 1, 7; lỗ H6).
--   chuyen_buoc (180) chỉ kiểm việc chặn của cột ĐANG ĐỨNG → kéo "Deal mới" thẳng sang "Đã ký hợp đồng" là qua mặt việc của các cột giữa.
--   Không sửa chuyen_buoc (5 hàm chung, CLAUDE.md 2.3). Làm như 460 chan_nhay_cong_giao: trigger before update of buoc_id, mọi phần (module).
--   · ma_bo_qua(cột cũ, cột mới): mã giai đoạn các cột bị bỏ qua khi ĐI TIẾP trong cùng pipeline (giữa hai cột, không tính cột huỷ / đã tắt).
--     Cột Lead bị bỏ qua khi thẻ sang Deal / Khách thì không tính: việc bộ Lead ẩn khi thẻ đã sang Deal (253 viec_dung_bo).
--   · chan_nhay_viec: còn việc chặn chưa xong ở cột bị bỏ qua → lỗi cùng mẫu chuyen_buoc ("… cần làm xong việc …") để giao diện mở hộp việc chặn.
--     KHÔNG chặn đường hệ thống: không đăng nhập (thợ chạy nền), đổi cột từ trong trigger khác (dong_bo_deal 262 kéo deal theo thẻ SX),
--     bước tự chuyển của cột cờ 056 (chuyen_buoc đã kiểm khi vào cột cờ). Đổi pipeline (khu vực, công ty) không phải nhảy cột.
--   · viec_chan (thân 245): hộp việc chặn liệt kê thêm việc của cột bị bỏ qua, để làm xong ngay trong hộp.
--   Không nới quyền: chỉ thêm điều kiện chặn. Hoàn tác: 485_viec_chan_nhay_cot_rollback.sql.
begin;

create function public.ma_bo_qua(p_cu uuid, p_moi uuid) returns text[]
language sql stable security definer set search_path = '' as $$
  select coalesce(array_agg(g.ma_chuan), '{}') from public.module_buoc c
  join public.module_buoc d on d.id = p_moi and d.pipeline_id = c.pipeline_id and d.loai <> 'huy'
  join public.module_buoc g on g.pipeline_id = c.pipeline_id and g.dang_hoat_dong and g.loai <> 'huy'
   and g.thu_tu > c.thu_tu and g.thu_tu < d.thu_tu and (g.nhom is distinct from 'lead' or d.nhom is not distinct from 'lead')
  where c.id = p_cu
$$;

create function public.chan_nhay_viec() returns trigger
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
create trigger chan_nhay_viec before update of buoc_id on public.ban_ghi for each row execute function public.chan_nhay_viec();

-- Hộp việc chặn (thân 245) + việc chặn của các cột bị bỏ qua (485)
CREATE OR REPLACE FUNCTION public.viec_chan(p_ban_ghi uuid, p_buoc uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.ban_ghi; d public.module_buoc; cu public.module_buoc; v_bo text[];
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  select * into b from public.ban_ghi where id = p_ban_ghi;
  select * into cu from public.module_buoc where id = b.buoc_id;
  select * into d from public.module_buoc where id = p_buoc and module_id = b.module_id;
  if d.id is null or d.loai = 'huy' or not coalesce(d.loai = 'thang' or d.thu_tu > cu.thu_tu, false) then return '[]'; end if;
  v_bo := public.ma_bo_qua(cu.id, d.id);   -- 485
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'can_minh_chung', v.can_minh_chung, 'loai_tep', v.loai_tep,
      'co_minh_chung', v.ket_qua is not null or exists (select 1 from public.ban_ghi_tep t where t.viec_id = v.id),
      'form', v.form, 'form_du_lieu', v.form_du_lieu,
      'ps_nguon', v.ps_nguon, 'ps_khoi', v.ps_khoi, 'ps_khoi_loi', v.ps_khoi_loi, 'ps_loai_id', v.ps_loai_id,
      'ps_loai', (select l.ten from public.module_phat_sinh_loai l where l.id = v.ps_loai_id),
      'phong_ban_id', v.phong_ban_id, 'phong_ban', (select pb.ten from public.phong_ban pb where pb.id = v.phong_ban_id), 'bat_dau_luc', v.bat_dau_luc) order by v.tao_luc), '[]')   -- 245
    from public.ban_ghi_viec v
    where v.ban_ghi_id = p_ban_ghi and v.chan_chuyen and v.xong_luc is null
      and (coalesce(v.ma_chuan, cu.ma_chuan) = cu.ma_chuan or v.ma_chuan = any (v_bo)));
end $function$;

revoke execute on function public.ma_bo_qua(uuid, uuid), public.chan_nhay_viec() from public, anon, authenticated;

insert into public.schema_migrations (ten) values ('485_viec_chan_nhay_cot');

commit;
