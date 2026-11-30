@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - CNPJ'
define view entity ZC_TXO_API_CNPJ
  as select from ztxo_cnpj
{
  key cnpj_uuid          as CnpjUuid,
      root_uuid          as RootUuid,
      cnpj               as Cnpj,
      cnpj_root          as CnpjRoot,
      cnpj_order         as CnpjOrder,
      is_hq              as IsHq,
      legal_name         as LegalName,
      trade_name         as TradeName,
      uf                 as Uf,
      municipality_code  as MunicipalityCode,
      cnae_main          as CnaeMain,
      legal_nature       as LegalNature,
      tax_regime         as TaxRegime,
       crt                as Crt,
      valid_from         as ValidFrom,
      valid_to           as ValidTo,
      status             as Status,
      last_changed_at    as LastChangedAt
}
where status = 'A' or status = 'I'
