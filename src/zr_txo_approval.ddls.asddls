@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Solicitação de aprovação'
define root view entity ZR_TXO_APPROVAL
  as select from ztxo_approval
{
  key appr_uuid             as ApprUuid,
      object_type           as ObjectType,
      object_uuid           as ObjectUuid,
      change_type           as ChangeType,
      reason                as Reason,
      requested_by          as RequestedBy,
      requested_at          as RequestedAt,
      decided_by            as DecidedBy,
      decided_at            as DecidedAt,
      decision_comment      as DecisionComment,
      status                as Status,
      payload_json          as PayloadJson,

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
