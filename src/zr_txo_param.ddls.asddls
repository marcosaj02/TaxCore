@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Parâmetro fiscal por escopo'
define root view entity ZR_TXO_PARAM
  as select from ztxo_param
{
  key par_uuid              as ParUuid,
      scope_type            as ScopeType,
      scope_key             as ScopeKey,
      scope_uuid            as ScopeUuid,
      param_code            as ParamCode,
      param_value           as ParamValue,
      data_type             as DataType,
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
