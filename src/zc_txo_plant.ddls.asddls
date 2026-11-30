@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de centros - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_PLANT
  provider contract transactional_query
  as projection on ZR_TXO_PLANT
{
  key PlantUuid,
      Plant,
      PlantName,
      CompanyCode,
      ValuationArea,
      Uf,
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
