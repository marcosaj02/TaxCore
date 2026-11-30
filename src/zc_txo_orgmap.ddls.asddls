@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vínculo CNPJ x centro - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_ORGMAP
  as projection on ZR_TXO_ORGMAP
{
  key MapUuid,
      CnpjUuid,
      CompanyCode,
      Plant,
      FiscalUnit,
      BusinessPlace,
      SourceSystem,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,

      _Cnpj : redirected to parent ZC_TXO_CNPJ
}
