-- Lui 611: chạy lại thân sao_chep_pipeline của 608 (main; chép đủ cờ giai đoạn nhưng không chép chang_truc).
--   Cách làm: áp lại đoạn "create or replace function public.sao_chep_pipeline" trong database/608_chep_pipeline_du_co.sql.
--   Không xoá cờ đã chép sang các pipeline.
do $$ begin raise notice 'Áp lại hàm sao_chep_pipeline từ 608_chep_pipeline_du_co.sql để lui 611'; end $$;
