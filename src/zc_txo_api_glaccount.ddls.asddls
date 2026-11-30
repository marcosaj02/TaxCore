@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Contas contábeis'
define view entity ZC_TXO_API_GLACCOUNT
  as select from ztxo_glac
{
  key glac_uuid         as GlacUuid,
      chart_of_accounts as ChartOfAccounts,
      gl_account        as GlAccount,
      gl_name           as GlName,
      account_group     as AccountGroup,
      is_blocked        as IsBlocked,
      valid_from        as ValidFrom,
      valid_to          as ValidTo,
      status            as Status,
      last_changed_at   as LastChangedAt
}
where status = 'A' or status = 'I'
