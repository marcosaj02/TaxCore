@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de regiões - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_REGION
  provider contract transactional_query
  as projection on ZR_TXO_REGION
{
  key RegionUuid,
      Country,
      Region,
      RegionName,
      GroupName,
      IsActive,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
