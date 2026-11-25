-- 182: KPI CHỐT / THUA / THẺ MỚI MỘT LẦN MỖI THẺ (docs/16: lỗi phát hiện khi đối chiếu)
--   Lỗi: kpi_so_diem chống trùng theo (nhat_ky_id, su_kien) — mỗi dòng nhật ký một lần — nên thẻ Thắng → mở lại → Thắng
--   cộng "chot" hai lần (tương tự "thua"). Sửa kpi_ghi_tu_nhat_ky (thân đang chạy, bản 110): với chot / thua / the_moi bỏ qua
--   khi thẻ đã có điểm cùng sự kiện. vao_buoc / chuyen_deal / chuyen_khach giữ nguyên (chuyen_* vốn chỉ một lần).
--   Dữ liệu cũ không sửa: điểm trùng đã ghi (DB dev 25/11: 0 thẻ) sẽ mất khi quản lý bấm "Tính lại" tháng đó.
--   Hoàn tác: 182_kpi_mot_lan_moi_the_rollback.sql.
begin;

create index kpi_so_diem_the_idx on public.kpi_so_diem (ban_ghi_id, su_kien);   -- kiểm "đã có điểm" mỗi dòng nhật ký

CREATE OR REPLACE FUNCTION public.kpi_ghi_tu_nhat_ky(k nhat_ky)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
  insert into public.kpi_so_diem (nhat_ky_id, su_kien, cong_ty_id, module_id, ban_ghi_id, buoc_id, nhan_vien_id, khu_vuc_id, diem, luc)
  select k.id, q.su_kien, (k.sau ->> 'cong_ty_id')::uuid, q.module_id, (k.sau ->> 'id')::uuid, q.buoc_id,
         (k.sau ->> 'phu_trach_id')::uuid, (k.sau ->> 'khu_vuc_id')::uuid, q.diem, k.luc
  from public.kpi_quy_tac q
  left join public.module_buoc moi on moi.id = (k.sau ->> 'buoc_id')::uuid
  left join public.module_buoc cu on cu.id = (k.truoc ->> 'buoc_id')::uuid
  where q.module_id = (k.sau ->> 'module_id')::uuid and q.dang_dung
    and k.sau ->> 'phu_trach_id' is not null
    and case q.su_kien
      when 'the_moi' then k.hanh_dong = 'INSERT'
      -- 110: so theo ma_chuan — vào bước cùng mã ở pipeline khu vực khác cũng tính; chỉ đổi pipeline (cùng mã) thì không
      when 'vao_buoc' then moi.ma_chuan = (select x.ma_chuan from public.module_buoc x where x.id = q.buoc_id and x.module_id = q.module_id)
        and cu.ma_chuan is distinct from moi.ma_chuan
      when 'chuyen_deal' then k.sau ->> 'chuyen_deal_luc' is not null and k.truoc ->> 'chuyen_deal_luc' is null
      when 'chuyen_khach' then k.sau ->> 'chuyen_khach_luc' is not null and k.truoc ->> 'chuyen_khach_luc' is null
      when 'chot' then moi.loai = 'thang' and cu.loai is distinct from 'thang'   -- đi giữa hai cột 'thang' (Chốt → Khách mới) không chốt lần hai
      when 'thua' then moi.loai = 'huy' and cu.loai is distinct from 'huy'
    end
    -- 182: chốt / thua / thẻ mới tính MỘT lần mỗi thẻ (Thắng → mở lại → Thắng không cộng lại)
    and not (q.su_kien in ('chot', 'thua', 'the_moi') and exists (select 1 from public.kpi_so_diem x
      where x.ban_ghi_id = (k.sau ->> 'id')::uuid and x.su_kien = q.su_kien))
  on conflict do nothing;
$function$
;

insert into public.schema_migrations (ten) values ('182_kpi_mot_lan_moi_the');
commit;
