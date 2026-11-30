@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Inscrição Estadual'
define view entity ZR_TXO_IE
  as select from ztxo_ie
  association to parent ZR_TXO_CNPJ as _Cnpj on $projection.CnpjUuid = _Cnpj.CnpjUuid
{
  key ie_uuid               as IeUuid,
      cnpj_uuid             as CnpjUuid,
      uf                    as Uf,
      state_reg             as StateReg,
      is_exempt             as IsExempt,
      fiscal_profile        as FiscalProfile,
      is_default            as IsDefault,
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
      local_last_changed_at as LocalLastChangedAt,

      _Cnpj
}
