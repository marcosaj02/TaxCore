@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Solicitações de aprovação'
@UI.headerInfo: { typeName: 'Solicitação', typeNamePlural: 'Solicitações de aprovação',
                  title: { type: #STANDARD, value: 'ChangeType' },
                  description: { type: #STANDARD, value: 'ObjectType' } }

define view entity ZC_TXO_APPROVAL_LIST
  as select from ztxo_approval
{
      @UI.hidden: true
  key appr_uuid        as ApprUuid,

      @UI.lineItem: [ { position: 10, importance: #HIGH } ]
      @UI.identification: [ { position: 10 } ]
      @UI.facet: [ { id: 'General', type: #IDENTIFICATION_REFERENCE, label: 'Detalhes da solicitação', position: 10 } ]
      @EndUserText.label: 'Tipo de objeto'
      object_type      as ObjectType,

      @UI.lineItem: [ { position: 20, importance: #HIGH } ]
      @UI.identification: [ { position: 20 } ]
      @EndUserText.label: 'Mudança'
      change_type      as ChangeType,

      @UI.lineItem: [ { position: 30, importance: #HIGH } ]
      @UI.identification: [ { position: 30 } ]
      @UI.selectionField: [ { position: 10 } ]
      @EndUserText.label: 'Situação (P, A ou R)'
      status           as Status,

      @UI.lineItem: [ { position: 40, importance: #HIGH } ]
      @UI.identification: [ { position: 40 } ]
      @EndUserText.label: 'Solicitado por'
      requested_by     as RequestedBy,

      @UI.lineItem: [ { position: 50, importance: #MEDIUM } ]
      @UI.identification: [ { position: 50 } ]
      @EndUserText.label: 'Solicitado em'
      requested_at     as RequestedAt,

      @UI.lineItem: [ { position: 60, importance: #MEDIUM } ]
      @UI.identification: [ { position: 60 } ]
      @EndUserText.label: 'Motivo'
      reason           as Reason,

      @UI.lineItem: [ { position: 70, importance: #MEDIUM } ]
      @UI.identification: [ { position: 70 } ]
      @EndUserText.label: 'Decidido por'
      decided_by       as DecidedBy,

      @UI.lineItem: [ { position: 80, importance: #MEDIUM } ]
      @UI.identification: [ { position: 80 } ]
      @EndUserText.label: 'Decidido em'
      decided_at       as DecidedAt,

      @UI.lineItem: [ { position: 90, importance: #LOW } ]
      @UI.identification: [ { position: 90 } ]
      @EndUserText.label: 'Comentário da decisão'
      decision_comment as DecisionComment,

      @UI.hidden: true
      object_uuid      as ObjectUuid
}
