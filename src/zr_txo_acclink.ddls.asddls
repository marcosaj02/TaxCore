@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vínculos contábeis do CNPJ'
define view entity ZR_TXO_ACCLINK
  as select from ztxo_acclink
  association to parent ZR_TXO_CNPJ as _Cnpj on $projection.CnpjUuid = _Cnpj.CnpjUuid
{
  key acc_uuid              as AccUuid,
      cnpj_uuid             as CnpjUuid,
      company_code          as CompanyCode,
      controlling_area      as ControllingArea,
      cost_center           as CostCenter,
      ledger                as Ledger,
      chart_of_accounts     as ChartOfAccounts,
      currency              as Currency,
      valuation_area        as ValuationArea,
      valid_from            as ValidFrom,
      valid_to              as ValidTo,
      status                as Status,

      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Cnpj
}
