@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Centros de custo - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_CCTR
  provider contract transactional_query
  as projection on ZR_TXO_CCTR
{
  key CctrUuid,
      ControllingArea,
      CostCenter,
      CostCenterName,
      CompanyCode,
      ProfitCenter,
      Origin,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
