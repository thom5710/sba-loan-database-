-- Every row the pull script wrote must reach staging: compare per-file counts
-- with data/raw/manifest.json.
with manifest as (
    select f.parquet, f.rows
    from (select unnest(files) as f from read_json_auto('{{ var("manifest_path") }}'))
),
staged as (
    select source_file, count(*) as n from {{ ref('stg_sba__loans') }} group by 1
)
select m.parquet, m.rows, s.n
from manifest m
left join staged s
  on 'sba_foia_' || lower(replace(replace(s.source_file, 'FOIA_', ''), '.csv', '')) || '.parquet' = m.parquet
where s.n is distinct from m.rows
