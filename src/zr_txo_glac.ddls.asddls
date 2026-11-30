@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cadastro de contas contábeis'
define root view entity ZR_TXO_GLAC
  as select from ztxo_glac
{
  key glac_uuid             as GlacUuid,
      chart_of_accounts     as ChartOfAccounts,
      gl_account            as GlAccount,
      gl_name               as GlName,
      account_group         as AccountGroup,
      is_blocked            as IsBlocked,
      origin                as Origin,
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
      local_last_changed_at as LocalLastChangedAt
}
