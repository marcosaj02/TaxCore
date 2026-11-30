@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Inscrição Municipal - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_IM
  as projection on ZR_TXO_IM
{
  key ImUuid,
      CnpjUuid,
      MunicipalityCode,
      MunicipalReg,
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
