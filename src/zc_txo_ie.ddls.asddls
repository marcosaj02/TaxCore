@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Inscrição Estadual - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_IE
  as projection on ZR_TXO_IE
{
  key IeUuid,
      CnpjUuid,
      Uf,
      StateReg,
      IsExempt,
      FiscalProfile,
      IsDefault,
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
