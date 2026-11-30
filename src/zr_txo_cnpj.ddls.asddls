@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'CNPJ / Estabelecimento fiscal'
define root view entity ZR_TXO_CNPJ
  as select from ztxo_cnpj
  composition [0..*] of ZR_TXO_IE as _Ie
  composition [0..*] of ZR_TXO_IM as _Im
  composition [0..*] of ZR_TXO_ADDR as _Addr
  composition [0..*] of ZR_TXO_SIGNAT as _Signat
  composition [0..*] of ZR_TXO_ORGMAP as _OrgMap
  composition [0..*] of ZR_TXO_ACCLINK as _AccLink
{
  key cnpj_uuid             as CnpjUuid,
      root_uuid             as RootUuid,
      cnpj                  as Cnpj,
      cnpj_root             as CnpjRoot,
      cnpj_order            as CnpjOrder,
      is_hq                 as IsHq,
      legal_name            as LegalName,
      trade_name            as TradeName,
      uf                    as Uf,
      municipality_code     as MunicipalityCode,
      cnae_main             as CnaeMain,
      legal_nature          as LegalNature,
      tax_regime            as TaxRegime,
      crt                   as Crt,
      fiscal_email          as FiscalEmail,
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

      _Ie,
      _Im,
      _Addr,
      _Signat,
      _OrgMap,
      _AccLink
}
