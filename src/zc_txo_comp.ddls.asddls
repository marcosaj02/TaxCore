@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de empresas - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_COMP
  provider contract transactional_query
  as projection on ZR_TXO_COMP
{
  key CompUuid,
      CompanyCode,
      CompanyName,
      Country,
      Currency,
      ChartOfAccounts,
      Origin,
      ValidFrom,
      ValidTo,
      Status,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
