@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Vínculo CNPJ x centro'
define view entity ZC_TXO_API_ORGMAP
  as select from ztxo_orgmap
{
  key map_uuid           as MapUuid,
      cnpj_uuid          as CnpjUuid,
      company_code       as CompanyCode,
      plant              as Plant,
      fiscal_unit        as FiscalUnit,
       business_place     as BusinessPlace,
       source_system      as SourceSystem,
      valid_from         as ValidFrom,
      valid_to           as ValidTo,
      status             as Status,
      last_changed_at    as LastChangedAt
}
where status = 'A' or status = 'I'
