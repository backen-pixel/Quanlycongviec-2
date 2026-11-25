-- 220: PHÂN NHÓM TỆP CỦA THẺ (docs/17 dòng "Tệp — Phân loại tài liệu").
--   · ban_ghi_tep.nhom: yeu_cau / ban_ve / hinh_anh / hop_dong / so_do / khac (mặc định khac). Tệp đã có: .dwg/.dxf → ban_ve, ảnh → hinh_anh.
--   · them_tep_ban_ghi thêm p_nhom ở CUỐI, mặc định null: không gửi thì tự xếp (.dwg/.dxf → ban_ve, ảnh → hinh_anh, còn lại khac —
--     xét đuôi TRƯỚC loại: máy có AutoCAD gửi .dwg với loại image/vnd.dwg, kho cho phép loại này mà không phải ảnh xem được)
--     nên nơi gọi cũ (4 tham số theo tên) vẫn chạy. Chữ ký đổi → drop bản 4 tham số (để PostgREST không gặp hai bản trùng tên) + grant lại.
--   · ds_tep_ban_ghi trả thêm nhom.
--   · sua_tep_ban_ghi(p_id, p_du_lieu): sửa nhom và / hoặc ghi_chu của một tệp — cần quyền SỬA thẻ chứa tệp.
--   Thân các hàm dựng lại từ bản đang chạy trên DB (pg_get_functiondef). Hoàn tác: 220_nhom_tep_rollback.sql.
begin;

alter table public.ban_ghi_tep add column nhom text not null default 'khac'
  constraint ban_ghi_tep_nhom_check check (nhom in ('yeu_cau', 'ban_ve', 'hinh_anh', 'hop_dong', 'so_do', 'khac'));
update public.ban_ghi_tep set nhom = case when duong ~* '\.(dwg|dxf)$' then 'ban_ve' else 'hinh_anh' end where loai like 'image/%' or duong ~* '\.(dwg|dxf)$';

drop function public.them_tep_ban_ghi(uuid, text, text, text);
create function public.them_tep_ban_ghi(p_ban_ghi uuid, p_duong text, p_ten text, p_ghi_chu text default null, p_nhom text default null)
returns uuid language plpgsql security definer set search_path = '' as $function$
declare o record; v uuid; v_loai text;
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;
  if p_nhom is not null and p_nhom not in ('yeu_cau', 'ban_ve', 'hinh_anh', 'hop_dong', 'so_do', 'khac') then raise exception 'Nhóm tệp không hợp lệ'; end if;
  -- tệp phải nằm trong thư mục của thẻ, do chính mình tải lên
  select name, metadata into o from storage.objects
  where bucket_id = 'ban_ghi' and name = p_duong and public.the_cua_tep(name) = p_ban_ghi
    and (owner = auth.uid() or owner_id = auth.uid()::text);
  if not found then raise exception 'Tệp không hợp lệ'; end if;
  if (select count(*) from public.ban_ghi_tep where ban_ghi_id = p_ban_ghi) >= 200 then raise exception 'Mỗi thẻ tối đa 200 tệp'; end if;
  v_loai := coalesce(o.metadata ->> 'mimetype', 'application/octet-stream');
  insert into public.ban_ghi_tep (ban_ghi_id, duong, ten, loai, co, ghi_chu, tao_boi, nhom)
  values (p_ban_ghi, o.name, left(coalesce(nullif(trim(p_ten), ''), storage.filename(o.name)), 200),
    v_loai, coalesce((o.metadata ->> 'size')::bigint, 0),
    nullif(trim(left(p_ghi_chu, 1000)), ''), public.toi(),
    coalesce(p_nhom, case when o.name ~* '\.(dwg|dxf)$' then 'ban_ve' when v_loai like 'image/%' then 'hinh_anh' else 'khac' end))
  returning id into v;
  return v;
end $function$;

create or replace function public.ds_tep_ban_ghi(p_ban_ghi uuid)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'duong', t.duong, 'ten', t.ten, 'loai', t.loai, 'co', t.co, 'nhom', t.nhom,
      'ghi_chu', t.ghi_chu, 'tao_boi', t.tao_boi, 'nguoi_tao', nv.ho_ten, 'tao_luc', t.tao_luc) order by t.tao_luc desc), '[]')
    from public.ban_ghi_tep t left join public.nhan_vien nv on nv.id = t.tao_boi where t.ban_ghi_id = p_ban_ghi);
end $function$;

create function public.sua_tep_ban_ghi(p_id uuid, p_du_lieu jsonb) returns void
language plpgsql security definer set search_path = '' as $function$
declare t public.ban_ghi_tep;
begin
  select * into t from public.ban_ghi_tep where id = p_id;
  -- không tìm thấy và không có quyền báo giống nhau: không lộ tệp nào có thật
  if not found or not public.co_quyen_ban_ghi(t.ban_ghi_id, 'sua') then raise exception 'Không có quyền sửa tệp này' using errcode = '42501'; end if;
  if p_du_lieu ? 'nhom' and coalesce(p_du_lieu ->> 'nhom', '') not in ('yeu_cau', 'ban_ve', 'hinh_anh', 'hop_dong', 'so_do', 'khac') then
    raise exception 'Nhóm tệp không hợp lệ';
  end if;
  update public.ban_ghi_tep set
    nhom = case when p_du_lieu ? 'nhom' then p_du_lieu ->> 'nhom' else nhom end,
    ghi_chu = case when p_du_lieu ? 'ghi_chu' then nullif(trim(left(p_du_lieu ->> 'ghi_chu', 1000)), '') else ghi_chu end
  where id = p_id;
end $function$;

revoke execute on function public.them_tep_ban_ghi(uuid, text, text, text, text), public.sua_tep_ban_ghi(uuid, jsonb) from public, anon;
grant execute on function public.them_tep_ban_ghi(uuid, text, text, text, text), public.sua_tep_ban_ghi(uuid, jsonb) to authenticated;

insert into public.schema_migrations (ten) values ('220_nhom_tep');
commit;
