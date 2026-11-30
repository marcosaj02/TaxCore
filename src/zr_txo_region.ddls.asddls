@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de regiões (UF)'
define root view entity ZR_TXO_REGION
  as select from ztxo_region
{
  key region_uuid           as RegionUuid,
      country               as Country,
      region                as Region,
      region_name           as RegionName,
      group_name            as GroupName,
      is_active             as IsActive,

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
