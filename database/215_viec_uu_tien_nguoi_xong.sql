-- 215: VIỆC CỦA THẺ — ĐỘ ƯU TIÊN + AI TÍCH XONG (docs/17 gói B)
--   ban_ghi_viec thêm uu_tien (thap / thuong / cao, mặc định thuong — cùng bộ giá trị với ban_ghi.uu_tien) và xong_boi (người tích xong).
--   luu_viec_ban_ghi — dựng từ thân đang chạy: nhận 'uu_tien'; tích xong thì ghi xong_boi = người đang đăng nhập
--     (việc đã xong mà gửi xong lần nữa: giữ người và lúc cũ), bỏ tích thì xoá xong_luc lẫn xong_boi.
--   ds_viec_ban_ghi — dựng từ thân đang chạy: mỗi việc thêm 'ma_chuan', 'uu_tien', 'nguoi_xong' (tên người tích xong; 'xong_luc' đã có sẵn).
--   Không đổi chữ ký, không đổi quyền: vẫn co_quyen_ban_ghi 'sua' (lưu) / 'xem' (xem).
--   Hoàn tác: 215_viec_uu_tien_nguoi_xong_rollback.sql.
begin;

alter table public.ban_ghi_viec
  add column uu_tien text not null default 'thuong' check (uu_tien in ('thap', 'thuong', 'cao')),
  add column xong_boi uuid references public.nhan_vien(id) on delete set null;

CREATE OR REPLACE FUNCTION public.luu_viec_ban_ghi(p_ban_ghi uuid, p_id uuid, p_du_lieu jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v public.ban_ghi_viec; b public.ban_ghi; d jsonb := coalesce(p_du_lieu, '{}'); m jsonb;
begin
  if jsonb_typeof(d) <> 'object' then raise exception 'Dữ liệu không hợp lệ'; end if;
  if p_id is not null then
    select * into v from public.ban_ghi_viec where id = p_id;
    if not found then raise exception 'Không có việc này'; end if;
  else
    v.ban_ghi_id := p_ban_ghi; v.checklist := '[]'; v.tao_boi := public.toi(); v.chan_chuyen := false; v.uu_tien := 'thuong';
  end if;
  select * into b from public.ban_ghi where id = v.ban_ghi_id;
  if not found or not public.co_quyen_ban_ghi(b.id, 'sua') then raise exception 'Không có quyền sửa bản ghi này' using errcode = '42501'; end if;

  if d ? 'tieu_de' then v.tieu_de := trim(d ->> 'tieu_de'); end if;
  if coalesce(v.tieu_de, '') = '' then raise exception 'Nhập tên việc'; end if;
  if length(v.tieu_de) > 300 then raise exception 'Tên việc tối đa 300 ký tự'; end if;
  if d ? 'mo_ta' then v.mo_ta := nullif(trim(d ->> 'mo_ta'), ''); end if;
  if length(v.mo_ta) > 2000 then raise exception 'Ghi chú việc tối đa 2000 ký tự'; end if;
  if d ? 'chan_chuyen' then v.chan_chuyen := coalesce((d ->> 'chan_chuyen')::boolean, false); end if;
  -- việc tay gắn giai đoạn thẻ đang đứng (việc cũ chưa có mã: gắn khi sửa)
  v.ma_chuan := coalesce(v.ma_chuan, (select ma_chuan from public.module_buoc where id = b.buoc_id));
  if d ? 'han' then v.han := (d ->> 'han')::date; end if;
  if d ? 'uu_tien' then v.uu_tien := d ->> 'uu_tien'; end if;
  if v.uu_tien is null or v.uu_tien not in ('thap', 'thuong', 'cao') then raise exception 'Ưu tiên không hợp lệ'; end if;
  if d ? 'xong' then
    -- 215: ghi người tích xong; việc đã xong thì giữ người và lúc cũ; bỏ tích thì xoá cả hai
    if (d ->> 'xong')::boolean then
      if v.xong_luc is null then v.xong_luc := now(); v.xong_boi := public.toi(); end if;
    else v.xong_luc := null; v.xong_boi := null;
    end if;
  end if;
  if d ? 'checklist' then
    if jsonb_typeof(d -> 'checklist') <> 'array' or jsonb_array_length(d -> 'checklist') > 50 then raise exception 'Checklist tối đa 50 mục'; end if;
    for m in select * from jsonb_array_elements(d -> 'checklist') loop
      if jsonb_typeof(m -> 'ten') <> 'string' or length(trim(m ->> 'ten')) not between 1 and 300 or jsonb_typeof(m -> 'xong') <> 'boolean' then
        raise exception 'Mục checklist không hợp lệ';
      end if;
    end loop;
    v.checklist := (select coalesce(jsonb_agg(jsonb_build_object('ten', trim(x ->> 'ten'), 'xong', (x ->> 'xong')::boolean)), '[]')
                    from jsonb_array_elements(d -> 'checklist') x);
  end if;
  if d ? 'nguoi_lam_id' then
    v.nguoi_lam_id := (d ->> 'nguoi_lam_id')::uuid;
    if v.nguoi_lam_id is not null then
      if not exists (select 1 from public.thanh_vien where nhan_vien_id = v.nguoi_lam_id and cong_ty_id = b.cong_ty_id
          and tu_ngay <= current_date and (den_ngay is null or den_ngay >= current_date)) then
        raise exception 'Người làm không thuộc công ty này';
      end if;
      if v.nguoi_lam_id is distinct from b.phu_trach_id then
        insert into public.ban_ghi_nguoi (ban_ghi_id, nhan_vien_id, vai) values (b.id, v.nguoi_lam_id, 'tham_gia')
        on conflict (ban_ghi_id, nhan_vien_id) do update set vai = 'tham_gia';
      end if;
    end if;
  end if;

  if p_id is null then
    insert into public.ban_ghi_viec (ban_ghi_id, tieu_de, nguoi_lam_id, han, xong_luc, checklist, tao_boi, mo_ta, chan_chuyen, ma_chuan, uu_tien, xong_boi)
    values (v.ban_ghi_id, v.tieu_de, v.nguoi_lam_id, v.han, v.xong_luc, v.checklist, v.tao_boi, v.mo_ta, v.chan_chuyen, v.ma_chuan, v.uu_tien, v.xong_boi) returning id into v.id;
    if (select count(*) from public.ban_ghi_viec where ban_ghi_id = v.ban_ghi_id) > 200 then raise exception 'Mỗi thẻ tối đa 200 việc'; end if;
  else
    update public.ban_ghi_viec set tieu_de = v.tieu_de, nguoi_lam_id = v.nguoi_lam_id, han = v.han, xong_luc = v.xong_luc, checklist = v.checklist,
      mo_ta = v.mo_ta, chan_chuyen = v.chan_chuyen, ma_chuan = v.ma_chuan, uu_tien = v.uu_tien, xong_boi = v.xong_boi
    where id = p_id;
  end if;
  return v.id;
end $function$;

CREATE OR REPLACE FUNCTION public.ds_viec_ban_ghi(p_ban_ghi uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.co_quyen_ban_ghi(p_ban_ghi, 'xem') then raise exception 'Không có quyền xem bản ghi này' using errcode = '42501'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'tieu_de', v.tieu_de, 'nguoi_lam_id', v.nguoi_lam_id, 'nguoi_lam', nv.ho_ten,
      'han', v.han, 'xong', v.xong_luc is not null, 'xong_luc', v.xong_luc, 'checklist', v.checklist, 'tao_luc', v.tao_luc,
      'mo_ta', v.mo_ta, 'mau_id', v.mau_id, 'chan_chuyen', v.chan_chuyen,
      'ma_chuan', v.ma_chuan, 'uu_tien', v.uu_tien, 'nguoi_xong', nx.ho_ten)
      order by v.xong_luc is not null, v.han nulls last, v.tao_luc), '[]')
    from public.ban_ghi_viec v left join public.nhan_vien nv on nv.id = v.nguoi_lam_id
      left join public.nhan_vien nx on nx.id = v.xong_boi where v.ban_ghi_id = p_ban_ghi);
end $function$;

insert into public.schema_migrations (ten) values ('215_viec_uu_tien_nguoi_xong');
commit;
