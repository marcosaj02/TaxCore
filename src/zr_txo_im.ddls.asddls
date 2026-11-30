@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Inscrição Municipal'
define view entity ZR_TXO_IM
  as select from ztxo_im
  association to parent ZR_TXO_CNPJ as _Cnpj on $projection.CnpjUuid = _Cnpj.CnpjUuid
{
  key im_uuid               as ImUuid,
      cnpj_uuid             as CnpjUuid,
      municipality_code     as MunicipalityCode,
      municipal_reg         as MunicipalReg,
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
