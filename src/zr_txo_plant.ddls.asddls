@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de centros e unidades'
define root view entity ZR_TXO_PLANT
  as select from ztxo_plant
{
  key plant_uuid            as PlantUuid,
      plant                 as Plant,
      plant_name            as PlantName,
      company_code          as CompanyCode,
      valuation_area        as ValuationArea,
      uf                    as Uf,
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
