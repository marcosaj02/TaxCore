@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de empresas'
define root view entity ZR_TXO_COMP
  as select from ztxo_comp
{
  key comp_uuid             as CompUuid,
      company_code          as CompanyCode,
      company_name          as CompanyName,
      country               as Country,
      currency              as Currency,
      chart_of_accounts     as ChartOfAccounts,
      origin                as Origin,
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
      local_last_changed_at as LocalLastChangedAt
}
