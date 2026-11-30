@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Empresas'
define view entity ZC_TXO_API_COMPANY
  as select from ztxo_comp
{
  key comp_uuid         as CompUuid,
      company_code      as CompanyCode,
      company_name      as CompanyName,
      country           as Country,
      currency          as Currency,
      chart_of_accounts as ChartOfAccounts,
      valid_from        as ValidFrom,
      valid_to          as ValidTo,
      status            as Status,
      last_changed_at   as LastChangedAt
}
where status = 'A' or status = 'I'
