-- 440: THÔNG BÁO THEO DỰ ÁN (docs/27). Chuông dự án ở /du-an (gom theo dự án) và /du-an/:deal (chỉ dự án đó). Chuông chung giữ nguyên.
--   · thong_bao.gap: cờ "Gấp". Đặt bằng trigger BEFORE INSERT theo nội dung tin — KHÔNG sửa gui_thong_bao và hàng chục nơi gọi nó.
--     Quy tắc (so chữ, phân biệt hoa thường), tin gấp khi nội dung có:
--       "quá hạn"                        — thẻ / việc quá hạn (185, 404, 410), khách chưa chốt quá hạn (417), leo thang "Báo quản lý" (410),
--                                          Nhắc của Sale khi thẻ đã quá hạn (404)
--       "đề nghị đổi hạn " / "đề nghị dời ngày lắp " (chữ "đ" thường) — đề nghị đang CHỜ duyệt (415). Tin trả lời bắt đầu bằng "Đề nghị …:
--                                          đã duyệt / bị từ chối" (chữ "Đ" hoa) không gấp.
--       đầu tin "Ngày lắp của … đổi:"    — đổi ngày lắp (275, 279, 280, 416)
--       "bị chặn" / "đang chặn"          — việc bị chặn (chưa có nơi gửi; để sẵn cho tin sau này)
--     Muốn ép một tin gấp: insert thẳng gap = true (trigger chỉ bật thêm, không tắt). Tin đã có trước 440: gap = false.
--   · thong_bao_du_an(p_deal): thông báo của CHÍNH người gọi (toi()), gom theo deal gốc (the_deal_goc, 262). Tin không gắn thẻ, thẻ không thuộc
--     deal nào, hoặc deal mình không xem được (co_quyen_ban_ghi 'xem') → nhóm "Khác" (deal_id null; không lộ tên deal). p_deal → chỉ nhóm đó.
--   · danh_dau_thong_bao_du_an(p_deal): đánh dấu đã đọc mọi tin chưa đọc của mình trong một nhóm (null = nhóm Khác). Trả số tin.
--   Không đổi quyền ai, không mở thêm dữ liệu. Hoàn tác: 440_thong_bao_du_an_rollback.sql.
begin;

alter table public.thong_bao add column gap boolean not null default false;

create function public.thong_bao_dat_gap() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.gap := new.gap or new.noi_dung ~ '(quá hạn|bị chặn|đang chặn|đề nghị (đổi hạn|dời ngày lắp) |^Ngày lắp của .* đổi:)';
  return new;
end $$;
create trigger dat_gap before insert on public.thong_bao for each row execute function public.thong_bao_dat_gap();

-- Deal của một thông báo (theo thẻ gắn tin) mà người gọi xem được; null = nhóm "Khác". Nội bộ: client không gọi.
create function public.nhom_thong_bao(p_ban_ghi uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select b.id from public.ban_ghi b
  where b.id = public.the_deal_goc(p_ban_ghi) and b.da_xoa_luc is null and public.co_quyen_ban_ghi(b.id, 'xem')
$$;

create function public.thong_bao_du_an(p_deal uuid default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_toi uuid := public.toi();
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  return (
    -- shortcut: chỉ xét 300 tin mới nhất của mình (cùng chỉ mục thong_bao_nguoi_idx); cần xa hơn thì thêm phân trang
    with t as (select * from public.thong_bao where nhan_vien_id = v_toi order by tao_luc desc limit 300),
    m as (select x.ban_ghi_id, public.nhom_thong_bao(x.ban_ghi_id) as deal, (select md.ma from public.ban_ghi b join public.module md on md.id = b.module_id
            where b.id = x.ban_ghi_id) as module_ma
          from (select distinct ban_ghi_id from t where ban_ghi_id is not null) x),
    g as (select m.deal, m.module_ma, t.* from t left join m using (ban_ghi_id) where p_deal is null or m.deal = p_deal),
    n as (select g.deal, count(*) filter (where g.da_doc_luc is null) as chua_doc, count(*) filter (where g.da_doc_luc is null and g.gap) as so_gap,
            max(g.tao_luc) as moi,
            jsonb_agg(jsonb_build_object('id', g.id, 'noi_dung', g.noi_dung, 'ban_ghi_id', g.ban_ghi_id, 'module_ma', g.module_ma, 'gap', g.gap,
              'da_doc_luc', g.da_doc_luc, 'tao_luc', g.tao_luc) order by g.tao_luc desc) as tin
          from g group by g.deal)
    select coalesce(jsonb_agg(jsonb_build_object('deal_id', n.deal,
        'ten', coalesce((select public.nhan_ban_ghi(b) from public.ban_ghi b where b.id = n.deal), 'Khác'),
        'chua_doc', n.chua_doc, 'gap', n.so_gap, 'tin', n.tin)
      order by n.deal is null, n.so_gap > 0 desc, n.chua_doc > 0 desc, n.moi desc), '[]'::jsonb)
    from n);
end $$;

create function public.danh_dau_thong_bao_du_an(p_deal uuid) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_toi uuid := public.toi(); v_so integer;
begin
  if v_toi is null then raise exception 'Chưa đăng nhập' using errcode = '42501'; end if;
  update public.thong_bao set da_doc_luc = now()
  where nhan_vien_id = v_toi and da_doc_luc is null and public.nhom_thong_bao(ban_ghi_id) is not distinct from p_deal;
  get diagnostics v_so = row_count;
  return v_so;
end $$;

revoke execute on function public.thong_bao_dat_gap(), public.nhom_thong_bao(uuid) from public, anon, authenticated;
revoke execute on function public.thong_bao_du_an(uuid), public.danh_dau_thong_bao_du_an(uuid) from public, anon;
grant execute on function public.thong_bao_du_an(uuid), public.danh_dau_thong_bao_du_an(uuid) to authenticated;

commit;
