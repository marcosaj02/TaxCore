@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Regiões'
define view entity ZC_TXO_API_REGION
  as select from ztxo_region
{
  key region_uuid       as RegionUuid,
      country           as Country,
      region            as Region,
      region_name       as RegionName,
      group_name        as GroupName,
      is_active         as IsActive,
      last_changed_at   as LastChangedAt
}
