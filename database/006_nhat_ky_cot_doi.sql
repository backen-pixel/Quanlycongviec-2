-- 006 — Sửa nhật ký thông tin riêng: lúc tạo dòng mới, trigger liệt kê MỌI cột (kể cả cột rỗng) là "đã đổi"
-- → nhật ký ghi "Cập nhật: CCCD, lương…" dù chưa ai nhập. Chỉ liệt kê cột có giá trị khác trước.

begin;

create or replace function public.ghi_nhat_ky() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_moi jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  v_cu  jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_dong jsonb := coalesce(v_moi, v_cu);
begin
  if tg_table_name = 'nhan_vien_rieng_tu' then
    -- không chép lương / CCCD / số tài khoản vào nhật ký: chỉ tên cột thật sự đổi giá trị
    v_moi := jsonb_build_object('cot_doi', (
      select coalesce(jsonb_agg(k), '[]'::jsonb) from jsonb_object_keys(v_moi) k
      where k <> 'nhan_vien_id'
        and (v_moi -> k) is distinct from coalesce(v_cu -> k, 'null'::jsonb)));
    v_cu := null;
  end if;
  insert into public.nhat_ky (nguoi, bang, ban_ghi_id, hanh_dong, truoc, sau, cong_ty_id, nhan_vien_id, he_sinh_thai_id, ly_do)
  values (
    auth.uid(), tg_table_name,
    coalesce(v_dong ->> 'id', v_dong ->> 'nhan_vien_id', (v_dong ->> 'vai_tro') || ':' || (v_dong ->> 'quyen'), v_dong ->> 'ma', ''),
    tg_op, v_cu, v_moi,
    case when tg_table_name = 'cong_ty' then (v_dong ->> 'id')::uuid else (v_dong ->> 'cong_ty_id')::uuid end,
    case when tg_table_name = 'nhan_vien' then (v_dong ->> 'id')::uuid else (v_dong ->> 'nhan_vien_id')::uuid end,
    coalesce((v_dong ->> 'he_sinh_thai_id')::uuid,
             (select c.he_sinh_thai_id from public.cong_ty c where c.id = (v_dong ->> 'cong_ty_id')::uuid)),
    nullif(current_setting('app.ly_do', true), '')
  );
  return null;
end $$;

insert into public.schema_migrations (ten) values ('006_nhat_ky_cot_doi');

commit;
