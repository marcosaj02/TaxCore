@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Centros de custo'
define view entity ZC_TXO_API_COSTCENTER
  as select from ztxo_cctr
{
  key cctr_uuid         as CctrUuid,
      controlling_area  as ControllingArea,
      cost_center       as CostCenter,
      cost_center_name  as CostCenterName,
      company_code      as CompanyCode,
      profit_center     as ProfitCenter,
      valid_from        as ValidFrom,
      valid_to          as ValidTo,
      status            as Status,
      last_changed_at   as LastChangedAt
}
where status = 'A' or status = 'I'
