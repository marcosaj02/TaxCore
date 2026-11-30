@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Contas contábeis - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_GLAC
  provider contract transactional_query
  as projection on ZR_TXO_GLAC
{
  key GlacUuid,
      ChartOfAccounts,
      GlAccount,
      GlName,
      AccountGroup,
      IsBlocked,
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
