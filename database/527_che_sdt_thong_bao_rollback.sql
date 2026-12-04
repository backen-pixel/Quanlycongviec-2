-- Hoàn tác 527: bỏ trigger che SĐT trong thông báo; bo_sdt về thân 525 (không bắt SĐT có ngoặc). Tin đã che không khôi phục.
begin;

drop trigger if exists che_sdt_thong_bao on public.thong_bao;
drop function if exists public.che_sdt_thong_bao();

create or replace function public.bo_sdt(p text) returns text
language sql immutable set search_path to '' as $function$
  -- "Nguyễn Thị Lan — 0903 298 298 muốn làm tủ" → "Nguyễn Thị Lan muốn làm tủ"; chỉ còn SĐT → "(đã ẩn SĐT)"
  select case when p is not null then coalesce(nullif(
    regexp_replace(regexp_replace(regexp_replace(p,
      '\s*[—:-]?\s*(?:[sS][đĐdD][tT]\s*:?\s*)?(?:\+?84|0)(?:[ .-]?\d){9,10}', ' ', 'g'),
      '\s{2,}', ' ', 'g'),
      '^[\s—:-]+|[\s—:-]+$', '', 'g'), ''), '(đã ẩn SĐT)') end
$function$;

delete from public.schema_migrations where ten = '527_che_sdt_thong_bao';

commit;
