@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Vínculo contábil'
define view entity ZC_TXO_API_ACCLINK
  as select from ztxo_acclink
{
  key acc_uuid           as AccUuid,
      cnpj_uuid          as CnpjUuid,
      company_code       as CompanyCode,
      controlling_area   as ControllingArea,
      cost_center        as CostCenter,
      ledger             as Ledger,
      chart_of_accounts  as ChartOfAccounts,
      currency           as Currency,
      valuation_area     as ValuationArea,
      valid_from         as ValidFrom,
      valid_to           as ValidTo,
      status             as Status,
      last_changed_at    as LastChangedAt
}
where status = 'A' or status = 'I'
