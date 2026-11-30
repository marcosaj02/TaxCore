@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'CNPJ / Estabelecimento fiscal - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_CNPJ
  provider contract transactional_query
  as projection on ZR_TXO_CNPJ
{
  key CnpjUuid,
      RootUuid,
      Cnpj,
      CnpjRoot,
      CnpjOrder,
      IsHq,
      LegalName,
      TradeName,
      Uf,
      MunicipalityCode,
      CnaeMain,
      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_LEGNAT', element: 'Code' }, useForValidation: true } ]
      LegalNature,
      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_TXO_VH_REGIME', element: 'Code' }, useForValidation: true } ]
      TaxRegime,
      Crt,
      FiscalEmail,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,

      _Ie : redirected to composition child ZC_TXO_IE,
      _Im : redirected to composition child ZC_TXO_IM,
      _Addr : redirected to composition child ZC_TXO_ADDR,
      _Signat : redirected to composition child ZC_TXO_SIGNAT,
      _OrgMap : redirected to composition child ZC_TXO_ORGMAP,
      _AccLink : redirected to composition child ZC_TXO_ACCLINK
}
