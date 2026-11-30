@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Centros'
define view entity ZC_TXO_API_PLANT
  as select from ztxo_plant
{
  key plant_uuid        as PlantUuid,
      plant             as Plant,
      plant_name        as PlantName,
      company_code      as CompanyCode,
      valuation_area    as ValuationArea,
      uf                as Uf,
      valid_from        as ValidFrom,
      valid_to          as ValidTo,
      status            as Status,
      last_changed_at   as LastChangedAt
}
where status = 'A' or status = 'I'
