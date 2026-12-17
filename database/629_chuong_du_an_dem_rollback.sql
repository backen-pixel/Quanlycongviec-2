-- Hoàn tác 629: bỏ thong_bao_du_an_dem; trả thong_bao_du_an về thân 440 (nhom_thong_bao gọi cho từng thẻ).
-- Trước khi chạy: giao diện phải đã quay về bản không gọi /luong/thong-bao/du-an/dem (bản có 629 tự lùi về danh sách đầy đủ khi đường này lỗi).
begin;

drop function public.thong_bao_du_an_dem(uuid);

create or replace function public.thong_bao_du_an(p_deal uuid default null) returns jsonb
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

commit;
