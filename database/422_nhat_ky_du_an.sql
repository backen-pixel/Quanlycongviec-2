-- 422: NHẬT KÝ QUYẾT ĐỊNH / RỦI RO / BIÊN BẢN HỌP CỦA DỰ ÁN (báo cáo PM ERP 5.11) + cờ thao tác trên trang dự án (5.5).
--   · du_an_nhat_ky: gắn trên DEAL gốc (dự án = deal CRM + chuỗi thẻ). Mỗi dòng: loại, nội dung, ai ghi, khi nào. Chỉ thêm, không sửa, không xoá
--     (là sổ ghi; ghi nhầm thì ghi dòng mới đính chính). RLS bật, không chính sách, không grant — chỉ đọc / ghi qua hàm.
--   · ds_nhat_ky_du_an(deal): chỉ người XEM ĐƯỢC deal (co_quyen_ban_ghi 'xem'); xưởng / đội lắp chỉ thấy tóm tắt deal nên không thấy sổ này.
--   · ghi_nhat_ky_du_an(deal, loại, nội dung): cùng cổng 'xem' như bình luận trên thẻ (188) — ai xem được deal thì ghi được. Tối đa 1000 dòng / deal.
--   · quyen_du_an(deal): { sua } = co_quyen_ban_ghi(deal, 'sua') — trang dự án chỉ hiện nút Giao việc / Gia hạn khi đúng; hàm đích vẫn tự kiểm.
--   Không mở thêm dữ liệu thẻ công ty khác, không đổi quyền ai. Không đụng 5 hàm chung, nhac_han_crm, sua_ban_ghi.
--   Hoàn tác: 422_nhat_ky_du_an_rollback.sql (mất các dòng sổ đã ghi).
begin;

create table public.du_an_nhat_ky (
  id uuid primary key default gen_random_uuid(),
  deal_id uuid not null references public.ban_ghi(id) on delete cascade,
  loai text not null check (loai in ('quyet_dinh', 'rui_ro', 'hop')),
  noi_dung text not null check (length(trim(noi_dung)) between 1 and 2000),
  tao_boi uuid references public.nhan_vien(id) on delete set null,
  tao_luc timestamptz not null default now()
);
create index du_an_nhat_ky_deal_idx on public.du_an_nhat_ky (deal_id, tao_luc desc);
alter table public.du_an_nhat_ky enable row level security;
revoke all on public.du_an_nhat_ky from anon, authenticated;

-- deal CRM còn (chưa xoá) mà mình xem được; câu lỗi như nhau khi không có / không quyền (không lộ deal có tồn tại)
create function public.kiem_deal_du_an(p_deal uuid) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if public.toi() is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  if not exists (select 1 from public.ban_ghi b join public.module m on m.id = b.module_id and m.ma = 'crm' where b.id = p_deal and b.da_xoa_luc is null)
     or not public.co_quyen_ban_ghi(p_deal, 'xem') then
    raise exception 'Không có quyền xem dự án này' using errcode = '42501';
  end if;
end $$;
revoke all on function public.kiem_deal_du_an(uuid) from public, anon, authenticated;

create function public.ds_nhat_ky_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.kiem_deal_du_an(p_deal);
  return (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'loai', k.loai, 'noi_dung', k.noi_dung, 'nguoi', nv.ho_ten,
            'tao_luc', k.tao_luc, 'cua_toi', k.tao_boi = public.toi()) order by k.tao_luc desc), '[]')
          from public.du_an_nhat_ky k left join public.nhan_vien nv on nv.id = k.tao_boi where k.deal_id = p_deal);
end $$;
revoke execute on function public.ds_nhat_ky_du_an(uuid) from public, anon;
grant execute on function public.ds_nhat_ky_du_an(uuid) to authenticated;

create function public.ghi_nhat_ky_du_an(p_deal uuid, p_loai text, p_noi_dung text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_nd text := trim(p_noi_dung);
begin
  perform public.kiem_deal_du_an(p_deal);
  if p_loai is null or p_loai not in ('quyet_dinh', 'rui_ro', 'hop') then raise exception 'Loại ghi không hợp lệ'; end if;
  if coalesce(v_nd, '') = '' then raise exception 'Nhập nội dung'; end if;
  if length(v_nd) > 2000 then raise exception 'Nội dung tối đa 2000 ký tự'; end if;
  if (select count(*) from public.du_an_nhat_ky where deal_id = p_deal) >= 1000 then raise exception 'Sổ của dự án này đã đủ 1000 dòng'; end if;
  insert into public.du_an_nhat_ky (deal_id, loai, noi_dung, tao_boi) values (p_deal, p_loai, v_nd, public.toi()) returning id into v_id;
  return v_id;
end $$;
revoke execute on function public.ghi_nhat_ky_du_an(uuid, text, text) from public, anon;
grant execute on function public.ghi_nhat_ky_du_an(uuid, text, text) to authenticated;

create function public.quyen_du_an(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.kiem_deal_du_an(p_deal);
  return jsonb_build_object('sua', public.co_quyen_ban_ghi(p_deal, 'sua'));
end $$;
revoke execute on function public.quyen_du_an(uuid) from public, anon;
grant execute on function public.quyen_du_an(uuid) to authenticated;

commit;
