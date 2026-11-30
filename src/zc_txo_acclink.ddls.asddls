@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vínculos contábeis do CNPJ - Projeção'
@Metadata.allowExtensions: true
define view entity ZC_TXO_ACCLINK
  as projection on ZR_TXO_ACCLINK
{
  key AccUuid,
      CnpjUuid,
      CompanyCode,
      ControllingArea,
      CostCenter,
      Ledger,
      ChartOfAccounts,
      Currency,
      ValuationArea,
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
