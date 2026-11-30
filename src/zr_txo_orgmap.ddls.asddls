@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vínculo CNPJ - empresa e centro'
define view entity ZR_TXO_ORGMAP
  as select from ztxo_orgmap
  association to parent ZR_TXO_CNPJ as _Cnpj on $projection.CnpjUuid = _Cnpj.CnpjUuid
{
  key map_uuid              as MapUuid,
      cnpj_uuid             as CnpjUuid,
      company_code          as CompanyCode,
      plant                 as Plant,
      fiscal_unit           as FiscalUnit,
      business_place        as BusinessPlace,
      source_system         as SourceSystem,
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
