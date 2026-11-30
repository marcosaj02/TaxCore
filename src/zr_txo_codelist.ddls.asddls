@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Listas técnicas'
define root view entity ZR_TXO_CODELIST
  as select from ztxo_codelist
{
  key cl_uuid               as ClUuid,
      list_name             as ListName,
      code                  as Code,
      description           as Description,
      sort_no               as SortNo,
      parent_code           as ParentCode,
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
