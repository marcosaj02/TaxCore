@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Pendências de validação'
@UI.headerInfo: { typeName: 'Pendência', typeNamePlural: 'Pendências de validação',
                  title: { type: #STANDARD, value: 'RuleCode' },
                  description: { type: #STANDARD, value: 'EntityType' } }
define view entity ZC_TXO_VALISSUE_LIST
  as select from ztxo_valissue
{
      @UI.hidden: true
  key issue_uuid    as IssueUuid,

      @UI.lineItem: [ { position: 10, importance: #HIGH } ]
      @UI.identification: [ { position: 10 } ]
      @UI.selectionField: [ { position: 20 } ]
      @UI.facet: [ { id: 'General', type: #IDENTIFICATION_REFERENCE, label: 'Detalhes da pendência', position: 10 } ]
      @EndUserText.label: 'Origem'
      source_type   as SourceType,

      @UI.lineItem: [ { position: 20, importance: #HIGH } ]
      @UI.identification: [ { position: 20 } ]
      @UI.selectionField: [ { position: 30 } ]
      @EndUserText.label: 'Entidade'
      entity_type   as EntityType,

      @UI.lineItem: [ { position: 30, importance: #HIGH } ]
      @UI.identification: [ { position: 30 } ]
      @EndUserText.label: 'Regra'
      rule_code     as RuleCode,

      @UI.lineItem: [ { position: 40, importance: #HIGH } ]
      @UI.identification: [ { position: 40 } ]
      @EndUserText.label: 'Gravidade (E, W)'
      severity      as Severity,

      @UI.lineItem: [ { position: 50, importance: #HIGH } ]
      @UI.identification: [ { position: 50 } ]
      @UI.selectionField: [ { position: 10 } ]
      @EndUserText.label: 'Situação (O, R)'
      status        as Status,

      @UI.lineItem: [ { position: 60, importance: #HIGH } ]
      @UI.identification: [ { position: 60 } ]
      @EndUserText.label: 'Mensagem'
      message_text  as MessageText,

      @UI.lineItem: [ { position: 70, importance: #MEDIUM } ]
      @UI.identification: [ { position: 70 } ]
      @EndUserText.label: 'Responsável'
      owner         as Owner,

      @UI.lineItem: [ { position: 80, importance: #MEDIUM } ]
      @UI.identification: [ { position: 80 } ]
      @EndUserText.label: 'Criada em'
      created_at    as CreatedAt,

      @UI.lineItem: [ { position: 90, importance: #LOW } ]
      @UI.identification: [ { position: 90 } ]
      @EndUserText.label: 'Resolvida em'
      resolved_at   as ResolvedAt,

      @UI.hidden: true
      source_uuid   as SourceUuid,
      @UI.hidden: true
      entity_uuid   as EntityUuid
}
