@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de centros de custo'
define root view entity ZR_TXO_CCTR
  as select from ztxo_cctr
{
  key cctr_uuid             as CctrUuid,
      controlling_area      as ControllingArea,
      cost_center           as CostCenter,
      cost_center_name      as CostCenterName,
      company_code          as CompanyCode,
      profit_center         as ProfitCenter,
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
