@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Endereço do estabelecimento'
define view entity ZR_TXO_ADDR
  as select from ztxo_addr
  association to parent ZR_TXO_CNPJ as _Cnpj on $projection.CnpjUuid = _Cnpj.CnpjUuid
{
  key addr_uuid             as AddrUuid,
      cnpj_uuid             as CnpjUuid,
      addr_type             as AddrType,
      country               as Country,
      uf                    as Uf,
      municipality_code     as MunicipalityCode,
      city                  as City,
      district              as District,
      street                as Street,
      house_no              as HouseNo,
      complement            as Complement,
      postal_code           as PostalCode,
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
