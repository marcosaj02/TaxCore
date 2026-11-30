@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Raiz de CNPJ'
define root view entity ZR_TXO_ROOT
  as select from ztxo_root
{
  key root_uuid             as RootUuid,
      root_cnpj             as RootCnpj,
      group_name            as GroupName,
      description           as Description,
      profile_type          as ProfileType,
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
