@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Job de carga massiva - Projeção'
@Metadata.allowExtensions: true
define root view entity ZC_TXO_UPLJOB
  provider contract transactional_query
  as projection on ZR_TXO_UPLJOB
{
  key JobUuid,
      EntityType,
      Channel,
      FileContent,
      FileName,
      FileType,
      MimeType,
      Strategy,
      Status,
      TotalRows,
      ValidRows,
      ErrorRows,
      StartedAt,
      FinishedAt,
      ErrorText,
      CorrelationId,
      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,

      _Item : redirected to composition child ZC_TXO_UPLITEM
}
