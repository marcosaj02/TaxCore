@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'Indicadores da estrutura organizacional'
define view entity ZI_TXO_KPI
  as select from ztxo_root
{
  key cast( 'ROOTS' as abap.char(20) )    as KpiCode,
      cast( 'Raízes de CNPJ' as abap.char(40) ) as KpiLabel,
      cast( 10 as abap.int4 )             as SortNo,
      count(*)                            as KpiValue
}
where status = 'N' or status = 'V' or status = 'A'
union all select from ztxo_cnpj
{
  key cast( 'CNPJS_ACTIVE' as abap.char(20) ) as KpiCode,
      cast( 'CNPJs ativos' as abap.char(40) ) as KpiLabel,
      cast( 20 as abap.int4 )                 as SortNo,
      count(*)                                as KpiValue
}
where status = 'A'
union all select from ztxo_cnpj
{
  key cast( 'CNPJS_PENDING' as abap.char(20) ) as KpiCode,
      cast( 'CNPJs pendentes de aprovação' as abap.char(40) ) as KpiLabel,
      cast( 30 as abap.int4 )                  as SortNo,
      count(*)                                 as KpiValue
}
where status = 'V'
union all select from ztxo_comp
{
  key cast( 'COMPANIES' as abap.char(20) ) as KpiCode,
      cast( 'Empresas' as abap.char(40) )  as KpiLabel,
      cast( 40 as abap.int4 )              as SortNo,
      count(*)                             as KpiValue
}
where status = 'N' or status = 'V' or status = 'A'
union all select from ztxo_plant
{
  key cast( 'PLANTS' as abap.char(20) )    as KpiCode,
      cast( 'Centros' as abap.char(40) )   as KpiLabel,
      cast( 50 as abap.int4 )              as SortNo,
      count(*)                             as KpiValue
}
where status = 'N' or status = 'V' or status = 'A'
union all select from ztxo_cctr
{
  key cast( 'COST_CENTERS' as abap.char(20) ) as KpiCode,
      cast( 'Centros de custo' as abap.char(40) ) as KpiLabel,
      cast( 60 as abap.int4 )                 as SortNo,
      count(*)                                as KpiValue
}
where status = 'N' or status = 'V' or status = 'A'
union all select from ztxo_glac
{
  key cast( 'GL_ACCOUNTS' as abap.char(20) ) as KpiCode,
      cast( 'Contas contábeis' as abap.char(40) ) as KpiLabel,
      cast( 70 as abap.int4 )                as SortNo,
      count(*)                               as KpiValue
}
where status = 'N' or status = 'V' or status = 'A'
union all select from ztxo_signat
{
  key cast( 'SIGNATORIES' as abap.char(20) ) as KpiCode,
      cast( 'Responsáveis' as abap.char(40) ) as KpiLabel,
      cast( 80 as abap.int4 )                as SortNo,
      count(*)                               as KpiValue
}
where status = 'N' or status = 'V' or status = 'A'
union all select from ztxo_valissue
{
  key cast( 'ISSUES_OPEN' as abap.char(20) ) as KpiCode,
      cast( 'Pendências de validação abertas' as abap.char(40) ) as KpiLabel,
      cast( 90 as abap.int4 )                as SortNo,
      count(*)                               as KpiValue
}
where status = 'O'
